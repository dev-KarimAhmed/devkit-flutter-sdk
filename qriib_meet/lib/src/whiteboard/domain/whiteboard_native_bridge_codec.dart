import 'dart:convert';

import 'package:meta/meta.dart';

import 'whiteboard_native_bridge_controller.dart';

const int whiteboardImageTransferChunkLength = 256 * 1024;

String buildWhiteboardDispatchJavaScript(
  Map<String, Object?> command, {
  required int failureSequence,
  required String failureCommand,
}) {
  final encodedCommand = _encodeJavaScriptStringLiteral(jsonEncode(command));
  final encodedFailureCommand = _encodeJavaScriptStringLiteral(failureCommand);

  return '''
(() => {
  const encodedCommand = $encodedCommand;
  const command = JSON.parse(encodedCommand);
  const failureSequence = $failureSequence;
  const failureCommand = $encodedFailureCommand;
  const postResult = (ok, error) => {
    try {
      window.QriibWhiteboard?.postMessage(JSON.stringify({
        type: 'commandResult',
        payload: {
          sequence: failureSequence,
          command: failureCommand,
          ok,
          error
        }
      }));
    } catch (_) {}
  };
  if (!window.qriibWhiteboard || !window.qriibWhiteboard.dispatch) {
    postResult(false, 'whiteboard bridge unavailable');
    return;
  }
  try {
    window.qriibWhiteboard.dispatch(command);
  } catch (error) {
    postResult(
      false,
      error && error.message ? error.message : 'whiteboard command dispatch failed'
    );
  }
})();
''';
}

String _encodeJavaScriptStringLiteral(String value) {
  return jsonEncode(value)
      .replaceAll('<', r'\u003C')
      .replaceAll('>', r'\u003E')
      .replaceAll('&', r'\u0026')
      .replaceAll('\u2028', r'\u2028')
      .replaceAll('\u2029', r'\u2029');
}

enum WhiteboardImageTransferPlanFailure {
  wrongCommandType,
  malformedPayload,
  decodedByteLengthMismatch,
  invalidBatch,
}

@immutable
class WhiteboardImageTransferPlan {
  final String batchId;
  final List<Map<String, Object?>> commands;

  WhiteboardImageTransferPlan._({
    required this.batchId,
    required List<Map<String, Object?>> commands,
  }) : commands = List<Map<String, Object?>>.unmodifiable(
          commands.map(_freezeTransferMap),
        );

  static WhiteboardImageTransferPlanResult fromCommand(
    WhiteboardNativeCommand command,
  ) {
    return createWhiteboardImageTransferPlan(command);
  }
}

@immutable
class WhiteboardImageTransferPlanResult {
  final WhiteboardImageTransferPlan? plan;
  final WhiteboardImageTransferPlanFailure? failure;
  final WhiteboardImageValidationError? validationError;

  const WhiteboardImageTransferPlanResult._({
    required this.plan,
    required this.failure,
    required this.validationError,
  });

  const WhiteboardImageTransferPlanResult.success(
    WhiteboardImageTransferPlan plan,
  ) : this._(
          plan: plan,
          failure: null,
          validationError: null,
        );

  const WhiteboardImageTransferPlanResult.failure(
    WhiteboardImageTransferPlanFailure failure, {
    WhiteboardImageValidationError? validationError,
  }) : this._(
          plan: null,
          failure: failure,
          validationError: validationError,
        );

  bool get isSuccess => plan != null;
}

WhiteboardImageTransferPlanResult createWhiteboardImageTransferPlan(
  WhiteboardNativeCommand command,
) {
  if (command.type != 'insertImages') {
    return const WhiteboardImageTransferPlanResult.failure(
      WhiteboardImageTransferPlanFailure.wrongCommandType,
    );
  }

  final rawImages = command.payload['images'];
  if (rawImages is! List) {
    return const WhiteboardImageTransferPlanResult.failure(
      WhiteboardImageTransferPlanFailure.malformedPayload,
    );
  }

  final images = <WhiteboardPreparedImage>[];
  final declaredByteLengths = <int>[];
  for (final rawImage in rawImages) {
    if (rawImage is! Map) {
      return const WhiteboardImageTransferPlanResult.failure(
        WhiteboardImageTransferPlanFailure.malformedPayload,
      );
    }
    final id = rawImage['id'];
    final mimeType = rawImage['mimeType'];
    final width = rawImage['width'];
    final height = rawImage['height'];
    final base64Data = rawImage['base64Data'];
    final decodedByteLength = rawImage['decodedByteLength'];
    if (id is! String ||
        mimeType is! String ||
        width is! int ||
        height is! int ||
        base64Data is! String ||
        decodedByteLength is! int) {
      return const WhiteboardImageTransferPlanResult.failure(
        WhiteboardImageTransferPlanFailure.malformedPayload,
      );
    }
    images.add(
      WhiteboardPreparedImage(
        id: id,
        mimeType: mimeType,
        width: width,
        height: height,
        base64Data: base64Data,
      ),
    );
    declaredByteLengths.add(decodedByteLength);
  }

  final validationError = validateWhiteboardImages(images);
  if (validationError != null) {
    return WhiteboardImageTransferPlanResult.failure(
      WhiteboardImageTransferPlanFailure.invalidBatch,
      validationError: validationError,
    );
  }

  for (var index = 0; index < images.length; index += 1) {
    if (_decodedBase64ByteLength(images[index].base64Data) !=
        declaredByteLengths[index]) {
      return const WhiteboardImageTransferPlanResult.failure(
        WhiteboardImageTransferPlanFailure.decodedByteLengthMismatch,
      );
    }
  }

  final batchId = 'flutter-${command.sequence}';
  final commands = <Map<String, Object?>>[];
  commands.add(<String, Object?>{
    'type': 'beginImageBatch',
    'payload': <String, Object?>{
      'batchId': batchId,
      'images': <Map<String, Object?>>[
        for (var index = 0; index < images.length; index += 1)
          <String, Object?>{
            'id': images[index].id,
            'mimeType': images[index].mimeType,
            'width': images[index].width,
            'height': images[index].height,
            'decodedByteLength': declaredByteLengths[index],
            'chunkCount': _whiteboardImageChunkCount(
              images[index].base64Data.length,
            ),
          },
      ],
    },
  });

  for (final image in images) {
    var chunkIndex = 0;
    for (var offset = 0;
        offset < image.base64Data.length;
        offset += whiteboardImageTransferChunkLength) {
      final proposedEnd = offset + whiteboardImageTransferChunkLength;
      final end = proposedEnd < image.base64Data.length
          ? proposedEnd
          : image.base64Data.length;
      commands.add(<String, Object?>{
        'type': 'appendImageChunk',
        'payload': <String, Object?>{
          'batchId': batchId,
          'imageId': image.id,
          'chunkIndex': chunkIndex,
          'chunk': image.base64Data.substring(offset, end),
        },
      });
      chunkIndex += 1;
    }
  }

  commands.add(<String, Object?>{
    'sequence': command.sequence,
    'type': 'commitImageBatch',
    'payload': <String, Object?>{'batchId': batchId},
  });

  return WhiteboardImageTransferPlanResult.success(
    WhiteboardImageTransferPlan._(
      batchId: batchId,
      commands: commands,
    ),
  );
}

int _whiteboardImageChunkCount(int encodedLength) {
  return (encodedLength + whiteboardImageTransferChunkLength - 1) ~/
      whiteboardImageTransferChunkLength;
}

int _decodedBase64ByteLength(String encoded) {
  final padding = encoded.endsWith('==')
      ? 2
      : encoded.endsWith('=')
          ? 1
          : 0;
  return (encoded.length ~/ 4 * 3) - padding;
}

Map<String, Object?> _freezeTransferMap(Map<String, Object?> source) {
  return Map<String, Object?>.unmodifiable(
    source.map(
      (key, value) => MapEntry<String, Object?>(
        key,
        _freezeTransferValue(value),
      ),
    ),
  );
}

Object? _freezeTransferValue(Object? value) {
  if (value is Map<String, Object?>) {
    return _freezeTransferMap(value);
  }
  if (value is List) {
    return List<Object?>.unmodifiable(value.map(_freezeTransferValue));
  }
  return value;
}

@immutable
class WhiteboardDecodedStyleState {
  final int selectionCount;
  final List<String> selectionTypes;
  final bool selectionHasLockedElements;
  final WhiteboardStyleCapabilities capabilities;
  final Set<String> mixedStyleProperties;
  final String? strokeColor;
  final String? backgroundColor;
  final String? fillStyle;
  final String? strokeStyle;
  final int? strokeWidth;
  final int? roughness;
  final int? opacity;
  final int? fontFamily;
  final int? fontSize;
  final String? textAlign;
  final String? startArrowhead;
  final String? endArrowhead;
  final String? roundness;

  WhiteboardDecodedStyleState({
    required this.selectionCount,
    required List<String> selectionTypes,
    required this.selectionHasLockedElements,
    required this.capabilities,
    required Set<String> mixedStyleProperties,
    required this.strokeColor,
    required this.backgroundColor,
    required this.fillStyle,
    required this.strokeStyle,
    required this.strokeWidth,
    required this.roughness,
    required this.opacity,
    required this.fontFamily,
    required this.fontSize,
    required this.textAlign,
    required this.startArrowhead,
    required this.endArrowhead,
    required this.roundness,
  })  : selectionTypes = List<String>.unmodifiable(selectionTypes),
        mixedStyleProperties = Set<String>.unmodifiable(mixedStyleProperties);

  WhiteboardStyleCapabilities get explicitStyleCapabilities => capabilities;
}

@immutable
class WhiteboardDecodedRemoteState {
  final WhiteboardDecodedStyleState styleState;
  final bool hasSelectionSnapshot;
  final String? activeTool;
  final bool? canEdit;
  final bool? activeToolLocked;
  final WhiteboardCanvasMode? canvasMode;
  final bool? isEditingText;
  final bool? isEditingLinear;
  final bool? historyKnown;
  final bool? canUndo;
  final bool? canRedo;
  final int? currentPage;
  final int? totalPages;
  final bool? canGoPrevPage;
  final bool? canGoNextPage;
  final bool? textEditorDomPresent;
  final bool? textEditorDomFocused;
  final int? textEditingValueLength;
  final int? textSelectionStart;
  final int? textSelectionEnd;
  final bool? textEditingComposing;
  final WhiteboardMinimapSnapshot? minimapSnapshot;
  final String? viewBackgroundColor;
  final bool? objectsSnapModeEnabled;
  final double? zoom;

  /// Retained only while older whiteboard payloads still send presence state.
  final bool? isLeading;

  /// Retained only while older whiteboard payloads still send presence state.
  final bool? isFollowing;

  const WhiteboardDecodedRemoteState({
    required this.styleState,
    required this.hasSelectionSnapshot,
    required this.activeTool,
    required this.canEdit,
    required this.activeToolLocked,
    required this.canvasMode,
    required this.isEditingText,
    required this.isEditingLinear,
    required this.historyKnown,
    required this.canUndo,
    required this.canRedo,
    required this.currentPage,
    required this.totalPages,
    required this.canGoPrevPage,
    required this.canGoNextPage,
    required this.textEditorDomPresent,
    required this.textEditorDomFocused,
    required this.textEditingValueLength,
    required this.textSelectionStart,
    required this.textSelectionEnd,
    required this.textEditingComposing,
    required this.minimapSnapshot,
    required this.viewBackgroundColor,
    required this.objectsSnapModeEnabled,
    required this.zoom,
    required this.isLeading,
    required this.isFollowing,
  });

  int? get selectionCount =>
      hasSelectionSnapshot ? styleState.selectionCount : null;

  List<String>? get selectionTypes =>
      hasSelectionSnapshot ? styleState.selectionTypes : null;

  bool? get selectionHasLockedElements =>
      hasSelectionSnapshot ? styleState.selectionHasLockedElements : null;

  void applyTo(WhiteboardNativeBridgeController controller) {
    controller.applyRemoteState(
      activeTool: activeTool,
      canEdit: canEdit,
      strokeColor: styleState.strokeColor,
      backgroundColor: styleState.backgroundColor,
      fillStyle: styleState.fillStyle,
      strokeStyle: styleState.strokeStyle,
      strokeWidth: styleState.strokeWidth,
      roughness: styleState.roughness,
      opacity: styleState.opacity,
      fontFamily: styleState.fontFamily,
      fontSize: styleState.fontSize,
      textAlign: styleState.textAlign,
      startArrowhead: styleState.startArrowhead,
      endArrowhead: styleState.endArrowhead,
      roundness: styleState.roundness,
      mixedStyleProperties: styleState.mixedStyleProperties,
      viewBackgroundColor: viewBackgroundColor,
      objectsSnapModeEnabled: objectsSnapModeEnabled,
      zoom: zoom,
      activeToolLocked: activeToolLocked,
      canvasMode: canvasMode,
      selectionCount: selectionCount,
      selectionHasLockedElements: selectionHasLockedElements,
      selectedElementTypes: selectionTypes,
      explicitStyleCapabilities: styleState.explicitStyleCapabilities,
      isEditingText: isEditingText,
      isEditingLinear: isEditingLinear,
      historyKnown: historyKnown,
      canUndo: canUndo,
      canRedo: canRedo,
      currentPage: currentPage,
      totalPages: totalPages,
      canGoPrevPage: canGoPrevPage,
      canGoNextPage: canGoNextPage,
      textEditorDomPresent: textEditorDomPresent,
      textEditorDomFocused: textEditorDomFocused,
      textEditingValueLength: textEditingValueLength,
      textSelectionStart: textSelectionStart,
      textSelectionEnd: textSelectionEnd,
      textEditingComposing: textEditingComposing,
      isLeading: isLeading,
      isFollowing: isFollowing,
      minimapSnapshot: minimapSnapshot,
    );
  }
}

Map<String, Object?> buildWhiteboardHostReadyPayload(
  WhiteboardNativeState state,
) {
  final payload = <String, Object?>{
    'platform': 'flutter',
    'nativeTools': true,
    'initialTool': state.activeTool.bridgeTool,
    'locked': state.activeToolLocked,
  };

  if (_hostReadyRestoresStylesFor(state.activeTool)) {
    payload['styles'] = <String, Object?>{
      'currentItemStrokeColor': state.strokeColor,
      'currentItemBackgroundColor': state.backgroundColor,
      'currentItemFillStyle': state.fillStyle,
      'currentItemStrokeStyle': state.strokeStyle,
      'currentItemStrokeWidth': state.strokeWidth,
      'currentItemRoughness': state.roughness,
      'currentItemOpacity': state.opacity,
      'currentItemFontFamily': state.fontFamily,
      'currentItemFontSize': state.fontSize,
      'currentItemTextAlign': state.textAlign,
      'currentItemStartArrowhead': state.startArrowhead,
      'currentItemEndArrowhead': state.endArrowhead,
      'currentItemRoundness': state.roundness,
    };
  }

  payload['canvasView'] = <String, Object?>{
    'theme': state.viewTheme,
    'gridEnabled': state.gridEnabled,
    'viewBackgroundColor': state.viewBackgroundColor,
  };
  return payload;
}

bool _hostReadyRestoresStylesFor(WhiteboardNativeTool tool) {
  return switch (tool) {
    WhiteboardNativeTool.pen ||
    WhiteboardNativeTool.rectangle ||
    WhiteboardNativeTool.diamond ||
    WhiteboardNativeTool.ellipse ||
    WhiteboardNativeTool.arrow ||
    WhiteboardNativeTool.line ||
    WhiteboardNativeTool.text =>
      true,
    _ => false,
  };
}

WhiteboardDecodedRemoteState decodeWhiteboardRemoteState(
  Map<dynamic, dynamic> payload,
) {
  final tool = _asMap(payload['tool']);
  final interaction = _asMap(payload['interaction']);
  final editingText = _asMap(
    interaction?['editingText'] ?? payload['editingText'],
  );
  final editingLinear = _asMap(interaction?['editingLinear']);
  final history = _asMap(payload['history']);
  final page = _asMap(payload['page']);
  final view = _asMap(payload['view']);
  final viewport = _asMap(payload['viewport']);
  final minimap = _asMap(payload['minimap']);
  final styles = _asMap(payload['styles']);
  final currentItem = _asMap(styles?['currentItem']);
  final presence = _asMap(payload['presence']);
  final follow = _asMap(presence?['follow']);
  final selection = _asMap(payload['selection']);

  return WhiteboardDecodedRemoteState(
    styleState: decodeWhiteboardStyleState(payload),
    hasSelectionSnapshot: selection != null,
    activeTool: _nullableString(
      tool?['type'] ?? payload['activeTool'] ?? payload['tool'],
    ),
    canEdit: _nullableBool(payload['canEdit']),
    activeToolLocked: _nullableBool(
      tool?['locked'] ?? payload['activeToolLocked'],
    ),
    canvasMode: _decodeCanvasMode(
      payload['canvasMode'] ?? interaction?['canvasMode'],
    ),
    isEditingText: _nullableBool(
      editingText?['effectiveActive'] ?? editingText?['active'],
    ),
    isEditingLinear: _nullableBool(editingLinear?['active']),
    historyKnown: _nullableBool(history?['known']),
    canUndo: _nullableBool(history?['canUndo']),
    canRedo: _nullableBool(history?['canRedo']),
    currentPage: _finiteInt(page?['current'] ?? payload['currentPage']),
    totalPages: _finiteInt(page?['total'] ?? payload['totalPages']),
    canGoPrevPage: _nullableBool(page?['canGoPrev']),
    canGoNextPage: _nullableBool(page?['canGoNext']),
    textEditorDomPresent: _nullableBool(editingText?['domPresent']),
    textEditorDomFocused: _nullableBool(editingText?['domFocused']),
    textEditingValueLength: _finiteInt(editingText?['valueLength']),
    textSelectionStart: _finiteInt(editingText?['selectionStart']),
    textSelectionEnd: _finiteInt(editingText?['selectionEnd']),
    textEditingComposing: _nullableBool(editingText?['composing']),
    minimapSnapshot: _decodeMinimapSnapshot(payload['minimap']),
    viewBackgroundColor: _nullableString(currentItem?['viewBackgroundColor']),
    objectsSnapModeEnabled: _nullableBool(
      view?['objectsSnapModeEnabled'] ?? payload['objectsSnapModeEnabled'],
    ),
    zoom: _finiteDouble(
      viewport?['zoom'] ?? view?['zoom'] ?? payload['zoom'] ?? minimap?['zoom'],
    ),
    isLeading: _nullableBool(
      follow?['isLeading'] ?? payload['isLeading'],
    ),
    isFollowing: _nullableBool(
      follow?['isFollowing'] ?? payload['isFollowing'],
    ),
  );
}

WhiteboardDecodedStyleState decodeWhiteboardStyleState(
  Map<dynamic, dynamic> payload,
) {
  final selection = _asMap(payload['selection']);
  final styles = _asMap(payload['styles']);
  final selectionCount = _nonNegativeInt(selection?['count']) ?? 0;
  final selectionTypes = _stringList(
    payload['selectionTypes'] ?? selection?['types'],
  );
  final selectionHasLockedElements =
      _nullableBool(selection?['hasLockedElements']) ??
          _selectionElementsContainLocked(selection?['elements']);
  final currentItem = _asMap(styles?['currentItem']);
  final selectedItem = _asMap(styles?['selection']);
  final visibleStyle = selectionCount > 0 ? selectedItem : currentItem;
  final mixedProperties = <String>{
    ..._stringList(styles?['mixedProperties']),
  };

  final capabilitiesMap = _asMap(payload['styleCapabilities']) ??
      _asMap(styles?['capabilities']) ??
      _asMap(payload['capabilities']);
  final capabilities = _decodeCapabilities(capabilitiesMap);

  Object? visibleValue(String key, {String? legacyKey}) {
    if (visibleStyle?.containsKey(key) ?? false) {
      return visibleStyle![key];
    }
    return legacyKey == null ? null : payload[legacyKey];
  }

  String? stringValue(String key, {String? legacyKey}) {
    final value = visibleValue(key, legacyKey: legacyKey);
    if (value == 'mixed') {
      mixedProperties.add(key);
      return null;
    }
    return value is String ? value : null;
  }

  int? intValue(String key, {String? legacyKey}) {
    final value = visibleValue(key, legacyKey: legacyKey);
    if (value == 'mixed') {
      mixedProperties.add(key);
      return null;
    }
    return _finiteInt(value);
  }

  String? roundnessValue() {
    if (!(visibleStyle?.containsKey('roundness') ?? false)) return null;
    final value = visibleStyle!['roundness'];
    if (value == 'mixed') {
      mixedProperties.add('roundness');
      return null;
    }
    if (value == null) return 'sharp';
    if (value == 'sharp' || value == 'round') return value as String;
    final map = _asMap(value);
    return _finiteInt(map?['type']) == null ? null : 'round';
  }

  return WhiteboardDecodedStyleState(
    selectionCount: selectionCount,
    selectionTypes: selectionTypes,
    selectionHasLockedElements: selectionHasLockedElements,
    capabilities: capabilities,
    mixedStyleProperties: mixedProperties,
    strokeColor: stringValue(
      'strokeColor',
      legacyKey: 'currentItemStrokeColor',
    ),
    backgroundColor: stringValue(
      'backgroundColor',
      legacyKey: 'currentItemBackgroundColor',
    ),
    fillStyle: stringValue('fillStyle'),
    strokeStyle: stringValue('strokeStyle'),
    strokeWidth: intValue(
      'strokeWidth',
      legacyKey: 'currentItemStrokeWidth',
    ),
    roughness: intValue('roughness'),
    opacity: intValue('opacity'),
    fontFamily: intValue('fontFamily'),
    fontSize: intValue('fontSize'),
    textAlign: stringValue('textAlign'),
    startArrowhead: stringValue('startArrowhead'),
    endArrowhead: stringValue('endArrowhead'),
    roundness: roundnessValue(),
  );
}

WhiteboardStyleCapabilities _decodeCapabilities(
  Map<dynamic, dynamic>? capabilities,
) {
  bool enabled(String key) => capabilities?[key] == true;

  return WhiteboardStyleCapabilities(
    strokeColor: enabled('strokeColor'),
    backgroundColor: enabled('backgroundColor'),
    fillStyle: enabled('fillStyle'),
    strokeWidth: enabled('strokeWidth'),
    strokeStyle: enabled('strokeStyle'),
    roughness: enabled('roughness'),
    roundness: enabled('roundness'),
    opacity: enabled('opacity'),
    fontFamily: enabled('fontFamily'),
    fontSize: enabled('fontSize'),
    textAlign: enabled('textAlign'),
    arrowheads: enabled('arrowheads'),
  );
}

Map<dynamic, dynamic>? _asMap(Object? value) {
  return value is Map ? value : null;
}

int? _finiteInt(Object? value) {
  if (value is! num || !value.isFinite) return null;
  return value.round();
}

double? _finiteDouble(Object? value) {
  if (value is! num || !value.isFinite) return null;
  return value.toDouble();
}

String? _nullableString(Object? value) {
  if (value is! String || value == 'mixed') return null;
  return value;
}

bool? _nullableBool(Object? value) {
  return value is bool ? value : null;
}

WhiteboardCanvasMode? _decodeCanvasMode(Object? value) {
  final mode = _nullableString(value);
  return mode == null ? null : WhiteboardCanvasModeBridge.fromBridgeMode(mode);
}

WhiteboardMinimapSnapshot? _decodeMinimapSnapshot(Object? value) {
  try {
    final map = _asMap(value);
    final scene = _asMap(map?['scene']);
    final viewport = _asMap(map?['viewport']);
    if (scene == null || viewport == null) return null;

    final sceneX = _finiteDouble(scene['x']);
    final sceneY = _finiteDouble(scene['y']);
    final sceneWidth = _finiteDouble(scene['width']);
    final sceneHeight = _finiteDouble(scene['height']);
    final viewportX = _finiteDouble(viewport['x']);
    final viewportY = _finiteDouble(viewport['y']);
    final viewportWidth = _finiteDouble(viewport['width']);
    final viewportHeight = _finiteDouble(viewport['height']);
    if (sceneX == null ||
        sceneY == null ||
        sceneWidth == null ||
        sceneHeight == null ||
        viewportX == null ||
        viewportY == null ||
        viewportWidth == null ||
        viewportHeight == null) {
      return null;
    }

    final zoom = map!.containsKey('zoom') ? _finiteDouble(map['zoom']) : 1.0;
    if (zoom == null) return null;

    return WhiteboardMinimapSnapshot(
      hasContent: _nullableBool(map['hasContent']) ?? false,
      sceneX: sceneX,
      sceneY: sceneY,
      sceneWidth: sceneWidth,
      sceneHeight: sceneHeight,
      viewportX: viewportX,
      viewportY: viewportY,
      viewportWidth: viewportWidth,
      viewportHeight: viewportHeight,
      zoom: zoom,
    );
  } catch (_) {
    return null;
  }
}

int? _nonNegativeInt(Object? value) {
  final decoded = _finiteInt(value);
  return decoded == null || decoded < 0 ? null : decoded;
}

List<String> _stringList(Object? value) {
  if (value is! List) return const <String>[];
  return value.whereType<String>().toList(growable: false);
}

bool _selectionElementsContainLocked(Object? value) {
  if (value is! List) return false;
  return value.any((element) => _asMap(element)?['locked'] == true);
}
