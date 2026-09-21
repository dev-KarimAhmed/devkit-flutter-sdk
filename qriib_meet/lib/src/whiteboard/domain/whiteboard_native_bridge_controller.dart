import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

@immutable
class WhiteboardViewPreferences {
  final String whiteboardViewTheme;
  final bool whiteboardGridEnabled;
  final String whiteboardViewBackgroundColor;

  const WhiteboardViewPreferences({
    this.whiteboardViewTheme = 'light',
    this.whiteboardGridEnabled = false,
    this.whiteboardViewBackgroundColor = '#ffffff',
  });
}

const Object _unsetPanel = Object();
const Object _unsetCommand = Object();
const Object _unsetCapabilities = Object();
const Object _unsetCommandResult = Object();

const int _maxWhiteboardImageCount = 12;
const int _maxWhiteboardImageDimension = 2048;
const int _maxWhiteboardImageBytes = 2 * 1024 * 1024;
const int _maxWhiteboardImageBatchBytes = 12 * 1024 * 1024;
const Set<String> _supportedWhiteboardImageMimeTypes = <String>{
  'image/jpeg',
  'image/png',
  'image/webp',
};

@immutable
class WhiteboardPreparedImage {
  final String id;
  final String mimeType;
  final int width;
  final int height;
  final String base64Data;

  const WhiteboardPreparedImage({
    required this.id,
    required this.mimeType,
    required this.width,
    required this.height,
    required this.base64Data,
  });
}

enum WhiteboardImageValidationError {
  emptyBatch,
  tooManyImages,
  unsupportedMimeType,
  invalidDimensions,
  invalidBase64,
  duplicateId,
  imageTooLarge,
  batchTooLarge,
}

enum WhiteboardImageInsertStatus {
  accepted,
  readOnly,
  bridgeUnavailable,
  invalidBatch,
}

@immutable
class WhiteboardImageInsertResult {
  final WhiteboardImageInsertStatus status;
  final WhiteboardImageValidationError? validationError;

  const WhiteboardImageInsertResult({
    required this.status,
    this.validationError,
  });
}

WhiteboardImageValidationError? validateWhiteboardImages(
  List<WhiteboardPreparedImage> images,
) {
  return _validateAndMeasureWhiteboardImages(images).error;
}

@immutable
class _WhiteboardImageValidation {
  final WhiteboardImageValidationError? error;
  final List<int> decodedByteLengths;

  const _WhiteboardImageValidation.invalid(this.error)
      : assert(error != null),
        decodedByteLengths = const <int>[];

  _WhiteboardImageValidation.valid(List<int> decodedByteLengths)
      : error = null,
        decodedByteLengths = List<int>.unmodifiable(decodedByteLengths);
}

_WhiteboardImageValidation _validateAndMeasureWhiteboardImages(
  List<WhiteboardPreparedImage> images,
) {
  if (images.isEmpty) {
    return const _WhiteboardImageValidation.invalid(
      WhiteboardImageValidationError.emptyBatch,
    );
  }
  if (images.length > _maxWhiteboardImageCount) {
    return const _WhiteboardImageValidation.invalid(
      WhiteboardImageValidationError.tooManyImages,
    );
  }

  final ids = <String>{};
  final decodedByteLengths = <int>[];
  var decodedBatchBytes = 0;

  for (final image in images) {
    if (!_supportedWhiteboardImageMimeTypes.contains(image.mimeType)) {
      return const _WhiteboardImageValidation.invalid(
        WhiteboardImageValidationError.unsupportedMimeType,
      );
    }
    if (image.width < 1 ||
        image.width > _maxWhiteboardImageDimension ||
        image.height < 1 ||
        image.height > _maxWhiteboardImageDimension) {
      return const _WhiteboardImageValidation.invalid(
        WhiteboardImageValidationError.invalidDimensions,
      );
    }
    if (image.id.isEmpty || !ids.add(image.id)) {
      return const _WhiteboardImageValidation.invalid(
        WhiteboardImageValidationError.duplicateId,
      );
    }
    if (!_hasStrictBase64AlphabetAndPadding(image.base64Data)) {
      return const _WhiteboardImageValidation.invalid(
        WhiteboardImageValidationError.invalidBase64,
      );
    }

    late final int decodedBytes;
    try {
      decodedBytes = base64Decode(image.base64Data).length;
    } on FormatException {
      return const _WhiteboardImageValidation.invalid(
        WhiteboardImageValidationError.invalidBase64,
      );
    }

    if (decodedBytes > _maxWhiteboardImageBytes) {
      return const _WhiteboardImageValidation.invalid(
        WhiteboardImageValidationError.imageTooLarge,
      );
    }
    decodedByteLengths.add(decodedBytes);
    decodedBatchBytes += decodedBytes;
    if (decodedBatchBytes > _maxWhiteboardImageBatchBytes) {
      return const _WhiteboardImageValidation.invalid(
        WhiteboardImageValidationError.batchTooLarge,
      );
    }
  }

  return _WhiteboardImageValidation.valid(decodedByteLengths);
}

bool _hasStrictBase64AlphabetAndPadding(String value) {
  if (value.isEmpty || value.length.isOdd || value.length % 4 != 0) {
    return false;
  }

  var payloadEnd = value.length;
  var padding = 0;
  while (payloadEnd > 0 && value.codeUnitAt(payloadEnd - 1) == 0x3D) {
    padding += 1;
    payloadEnd -= 1;
  }
  if (padding > 2 || payloadEnd < 2) return false;

  for (var index = 0; index < payloadEnd; index += 1) {
    final codeUnit = value.codeUnitAt(index);
    final isUppercase = codeUnit >= 0x41 && codeUnit <= 0x5A;
    final isLowercase = codeUnit >= 0x61 && codeUnit <= 0x7A;
    final isDigit = codeUnit >= 0x30 && codeUnit <= 0x39;
    if (!isUppercase &&
        !isLowercase &&
        !isDigit &&
        codeUnit != 0x2B &&
        codeUnit != 0x2F) {
      return false;
    }
  }

  return true;
}

enum WhiteboardNativeTool {
  hand,
  selection,
  pen,
  rectangle,
  diamond,
  ellipse,
  arrow,
  line,
  text,
  laser,
  eraser,
}

extension WhiteboardNativeToolBridge on WhiteboardNativeTool {
  String get bridgeTool {
    return switch (this) {
      WhiteboardNativeTool.hand => 'hand',
      WhiteboardNativeTool.selection => 'selection',
      WhiteboardNativeTool.pen => 'freedraw',
      WhiteboardNativeTool.rectangle => 'rectangle',
      WhiteboardNativeTool.diamond => 'diamond',
      WhiteboardNativeTool.ellipse => 'ellipse',
      WhiteboardNativeTool.arrow => 'arrow',
      WhiteboardNativeTool.line => 'line',
      WhiteboardNativeTool.text => 'text',
      WhiteboardNativeTool.laser => 'laser',
      WhiteboardNativeTool.eraser => 'eraser',
    };
  }

  bool get isShapeTool {
    return switch (this) {
      WhiteboardNativeTool.rectangle ||
      WhiteboardNativeTool.diamond ||
      WhiteboardNativeTool.ellipse ||
      WhiteboardNativeTool.arrow ||
      WhiteboardNativeTool.line =>
        true,
      _ => false,
    };
  }

  static WhiteboardNativeTool fromBridgeTool(String? tool) {
    return switch (tool) {
      'hand' => WhiteboardNativeTool.hand,
      'freedraw' => WhiteboardNativeTool.pen,
      'rectangle' => WhiteboardNativeTool.rectangle,
      'diamond' => WhiteboardNativeTool.diamond,
      'ellipse' => WhiteboardNativeTool.ellipse,
      'arrow' => WhiteboardNativeTool.arrow,
      'line' => WhiteboardNativeTool.line,
      'text' => WhiteboardNativeTool.text,
      'laser' => WhiteboardNativeTool.laser,
      'eraser' => WhiteboardNativeTool.eraser,
      _ => WhiteboardNativeTool.selection,
    };
  }
}

enum WhiteboardNativePanel {
  style,
  shape,
  pages,
  meeting,
  more,
}

enum WhiteboardStyleProperty {
  shape,
  strokeColor,
  backgroundColor,
  strokeWidth,
  fillStyle,
  strokeStyle,
  roughness,
  roundness,
  opacity,
  fontFamily,
  fontSize,
  textAlign,
  startArrowhead,
  endArrowhead,
  repeat,
}

enum WhiteboardCanvasMode {
  idle,
  drawing,
  selecting,
  editingText,
  editingLinear,
  dragging,
  resizing,
  rotating,
}

extension WhiteboardCanvasModeBridge on WhiteboardCanvasMode {
  String get bridgeMode {
    return switch (this) {
      WhiteboardCanvasMode.idle => 'idle',
      WhiteboardCanvasMode.drawing => 'drawing',
      WhiteboardCanvasMode.selecting => 'selecting',
      WhiteboardCanvasMode.editingText => 'editingText',
      WhiteboardCanvasMode.editingLinear => 'editingLinear',
      WhiteboardCanvasMode.dragging => 'dragging',
      WhiteboardCanvasMode.resizing => 'resizing',
      WhiteboardCanvasMode.rotating => 'rotating',
    };
  }

  static WhiteboardCanvasMode fromBridgeMode(String? mode) {
    return switch (mode) {
      'drawing' => WhiteboardCanvasMode.drawing,
      'selecting' => WhiteboardCanvasMode.selecting,
      'editingText' => WhiteboardCanvasMode.editingText,
      'editingLinear' => WhiteboardCanvasMode.editingLinear,
      'dragging' => WhiteboardCanvasMode.dragging,
      'resizing' => WhiteboardCanvasMode.resizing,
      'rotating' => WhiteboardCanvasMode.rotating,
      _ => WhiteboardCanvasMode.idle,
    };
  }
}

enum WhiteboardNativeLayerCommand {
  sendBackward,
  bringForward,
  sendToBack,
  bringToFront,
}

@immutable
class WhiteboardStyleCapabilities {
  final bool strokeColor;
  final bool backgroundColor;
  final bool fillStyle;
  final bool strokeWidth;
  final bool strokeStyle;
  final bool roughness;
  final bool roundness;
  final bool opacity;
  final bool fontFamily;
  final bool fontSize;
  final bool textAlign;
  final bool arrowheads;

  const WhiteboardStyleCapabilities({
    this.strokeColor = false,
    this.backgroundColor = false,
    this.fillStyle = false,
    this.strokeWidth = false,
    this.strokeStyle = false,
    this.roughness = false,
    this.roundness = false,
    this.opacity = false,
    this.fontFamily = false,
    this.fontSize = false,
    this.textAlign = false,
    this.arrowheads = false,
  });

  bool get hasAny =>
      strokeColor ||
      backgroundColor ||
      fillStyle ||
      strokeWidth ||
      strokeStyle ||
      roughness ||
      roundness ||
      opacity ||
      fontFamily ||
      fontSize ||
      textAlign ||
      arrowheads;

  int get visibleSectionCount {
    var count = 0;
    if (strokeColor) count += 1;
    if (backgroundColor) count += 1;
    if (strokeWidth) count += 1;
    if (fillStyle) count += 1;
    if (strokeStyle) count += 1;
    if (roughness) count += 1;
    if (roundness) count += 1;
    if (fontFamily) count += 1;
    if (fontSize) count += 1;
    if (textAlign) count += 1;
    if (arrowheads) count += 1;
    if (opacity) count += 1;
    return count;
  }

  WhiteboardStyleCapabilities intersect(WhiteboardStyleCapabilities other) {
    return WhiteboardStyleCapabilities(
      strokeColor: strokeColor && other.strokeColor,
      backgroundColor: backgroundColor && other.backgroundColor,
      fillStyle: fillStyle && other.fillStyle,
      strokeWidth: strokeWidth && other.strokeWidth,
      strokeStyle: strokeStyle && other.strokeStyle,
      roughness: roughness && other.roughness,
      roundness: roundness && other.roundness,
      opacity: opacity && other.opacity,
      fontFamily: fontFamily && other.fontFamily,
      fontSize: fontSize && other.fontSize,
      textAlign: textAlign && other.textAlign,
      arrowheads: arrowheads && other.arrowheads,
    );
  }

  WhiteboardStyleCapabilities withRoughnessEnabled() {
    if (roughness) return this;
    return WhiteboardStyleCapabilities(
      strokeColor: strokeColor,
      backgroundColor: backgroundColor,
      fillStyle: fillStyle,
      strokeWidth: strokeWidth,
      strokeStyle: strokeStyle,
      roughness: true,
      roundness: roundness,
      opacity: opacity,
      fontFamily: fontFamily,
      fontSize: fontSize,
      textAlign: textAlign,
      arrowheads: arrowheads,
    );
  }

  WhiteboardStyleCapabilities withoutTextMetrics() {
    return WhiteboardStyleCapabilities(
      strokeColor: strokeColor,
      backgroundColor: backgroundColor,
      fillStyle: fillStyle,
      strokeWidth: strokeWidth,
      strokeStyle: strokeStyle,
      roughness: roughness,
      roundness: roundness,
      opacity: opacity,
      arrowheads: arrowheads,
    );
  }

  static const none = WhiteboardStyleCapabilities();

  static const freedraw = WhiteboardStyleCapabilities(
    strokeColor: true,
    strokeWidth: true,
    roughness: true,
    opacity: true,
  );

  static const shape = WhiteboardStyleCapabilities(
    strokeColor: true,
    backgroundColor: true,
    fillStyle: true,
    strokeWidth: true,
    strokeStyle: true,
    roughness: true,
    roundness: true,
    opacity: true,
  );

  static const ellipse = WhiteboardStyleCapabilities(
    strokeColor: true,
    backgroundColor: true,
    fillStyle: true,
    strokeWidth: true,
    strokeStyle: true,
    roughness: true,
    opacity: true,
  );

  static const line = WhiteboardStyleCapabilities(
    strokeColor: true,
    strokeWidth: true,
    strokeStyle: true,
    roughness: true,
    roundness: true,
    opacity: true,
  );

  static const arrow = WhiteboardStyleCapabilities(
    strokeColor: true,
    strokeWidth: true,
    strokeStyle: true,
    roughness: true,
    roundness: true,
    opacity: true,
    arrowheads: true,
  );

  static const image = WhiteboardStyleCapabilities(opacity: true);

  static const text = WhiteboardStyleCapabilities(
    strokeColor: true,
    opacity: true,
    fontFamily: true,
    fontSize: true,
    textAlign: true,
  );

  static WhiteboardStyleCapabilities forElementType(String type) {
    return switch (type) {
      'freedraw' => freedraw,
      'rectangle' || 'diamond' => shape,
      'ellipse' => ellipse,
      'line' => line,
      'arrow' => arrow,
      'text' => text,
      'image' => image,
      _ => none,
    };
  }
}

@immutable
class WhiteboardMinimapSnapshot {
  final bool hasContent;
  final double sceneX;
  final double sceneY;
  final double sceneWidth;
  final double sceneHeight;
  final double viewportX;
  final double viewportY;
  final double viewportWidth;
  final double viewportHeight;
  final double zoom;

  const WhiteboardMinimapSnapshot({
    required this.hasContent,
    required this.sceneX,
    required this.sceneY,
    required this.sceneWidth,
    required this.sceneHeight,
    required this.viewportX,
    required this.viewportY,
    required this.viewportWidth,
    required this.viewportHeight,
    required this.zoom,
  });

  const WhiteboardMinimapSnapshot.empty()
      : hasContent = false,
        sceneX = 0,
        sceneY = 0,
        sceneWidth = 1,
        sceneHeight = 1,
        viewportX = 0,
        viewportY = 0,
        viewportWidth = 1,
        viewportHeight = 1,
        zoom = 1;

  bool get isRenderable {
    return hasContent &&
        sceneWidth > 0 &&
        sceneHeight > 0 &&
        viewportWidth > 0 &&
        viewportHeight > 0;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is WhiteboardMinimapSnapshot &&
            hasContent == other.hasContent &&
            sceneX == other.sceneX &&
            sceneY == other.sceneY &&
            sceneWidth == other.sceneWidth &&
            sceneHeight == other.sceneHeight &&
            viewportX == other.viewportX &&
            viewportY == other.viewportY &&
            viewportWidth == other.viewportWidth &&
            viewportHeight == other.viewportHeight &&
            zoom == other.zoom;
  }

  @override
  int get hashCode => Object.hash(
        hasContent,
        sceneX,
        sceneY,
        sceneWidth,
        sceneHeight,
        viewportX,
        viewportY,
        viewportWidth,
        viewportHeight,
        zoom,
      );
}

@immutable
class WhiteboardNativeCommand {
  final int sequence;
  final String type;
  final Map<String, Object?> payload;

  const WhiteboardNativeCommand({
    required this.sequence,
    required this.type,
    this.payload = const {},
  });

  Map<String, Object?> toJson() {
    return {
      'sequence': sequence,
      'type': type,
      'payload': payload,
    };
  }
}

@immutable
class WhiteboardNativeCommandResult {
  final int sequence;
  final String type;
  final bool ok;
  final String? error;
  final int? roundTripMs;

  const WhiteboardNativeCommandResult({
    required this.sequence,
    required this.type,
    required this.ok,
    this.error,
    this.roundTripMs,
  });
}

enum _WhiteboardToolStyleFamily { pen, shape, text }

enum _WhiteboardSelectionShapeFamily { geometry, linear }

@immutable
class _WhiteboardToolStyle {
  final String strokeColor;
  final String backgroundColor;
  final String fillStyle;
  final String strokeStyle;
  final int strokeWidth;
  final int roughness;
  final int opacity;
  final int fontFamily;
  final int fontSize;
  final String textAlign;
  final String? startArrowhead;
  final String? endArrowhead;
  final String? roundness;

  const _WhiteboardToolStyle({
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
  });

  factory _WhiteboardToolStyle.fromState(WhiteboardNativeState state) {
    return _WhiteboardToolStyle(
      strokeColor: state.strokeColor,
      backgroundColor: state.backgroundColor,
      fillStyle: state.fillStyle,
      strokeStyle: state.strokeStyle,
      strokeWidth: state.strokeWidth,
      roughness: state.roughness,
      opacity: state.opacity,
      fontFamily: state.fontFamily,
      fontSize: state.fontSize,
      textAlign: state.textAlign,
      startArrowhead: state.startArrowhead,
      endArrowhead: state.endArrowhead,
      roundness: state.roundness,
    );
  }

  WhiteboardNativeState applyTo(WhiteboardNativeState state) {
    return state.copyWith(
      strokeColor: strokeColor,
      backgroundColor: backgroundColor,
      fillStyle: fillStyle,
      strokeStyle: strokeStyle,
      strokeWidth: strokeWidth,
      roughness: roughness,
      opacity: opacity,
      fontFamily: fontFamily,
      fontSize: fontSize,
      textAlign: textAlign,
      startArrowhead: startArrowhead,
      endArrowhead: endArrowhead,
      roundness: roundness,
      mixedStyleProperties: const {},
    );
  }

  Map<String, Object?> toBridgePayload() {
    return {
      'currentItemStrokeColor': strokeColor,
      'currentItemBackgroundColor': backgroundColor,
      'currentItemFillStyle': fillStyle,
      'currentItemStrokeStyle': strokeStyle,
      'currentItemStrokeWidth': strokeWidth,
      'currentItemRoughness': roughness,
      'currentItemOpacity': opacity,
      'currentItemFontFamily': fontFamily,
      'currentItemFontSize': fontSize,
      'currentItemTextAlign': textAlign,
      'currentItemStartArrowhead': startArrowhead,
      'currentItemEndArrowhead': endArrowhead,
      'currentItemRoundness': roundness,
    };
  }
}

@immutable
class WhiteboardNativeState {
  final WhiteboardNativeTool activeTool;
  final WhiteboardNativeTool selectedShapeTool;
  final WhiteboardNativePanel? activePanel;
  final WhiteboardStyleProperty? focusedStyleProperty;
  final bool bridgeReady;
  final bool canEdit;
  final String strokeColor;
  final String backgroundColor;
  final String fillStyle;
  final String strokeStyle;
  final int strokeWidth;
  final int roughness;
  final int opacity;
  final int fontFamily;
  final int fontSize;
  final String textAlign;
  final String? startArrowhead;
  final String? endArrowhead;
  final String? roundness;
  final Set<String> mixedStyleProperties;
  final String viewBackgroundColor;
  final String viewTheme;
  final bool gridEnabled;
  final bool minimapPinned;
  final bool objectsSnapModeEnabled;
  final double zoom;
  final bool isLeading;
  final bool isFollowing;
  final WhiteboardMinimapSnapshot minimapSnapshot;
  final bool activeToolLocked;
  final WhiteboardCanvasMode canvasMode;
  final int selectionCount;
  final bool selectionHasLockedElements;
  final List<String> selectedElementTypes;
  final WhiteboardStyleCapabilities? explicitStyleCapabilities;
  final bool isEditingText;
  final bool isEditingLinear;
  final bool historyKnown;
  final bool canUndo;
  final bool canRedo;
  final int currentPage;
  final int totalPages;
  final bool canGoPrevPage;
  final bool canGoNextPage;
  final bool textEditorDomPresent;
  final bool textEditorDomFocused;
  final int textEditingValueLength;
  final int? textSelectionStart;
  final int? textSelectionEnd;
  final bool textEditingComposing;
  final WhiteboardNativeCommand? pendingCommand;
  final WhiteboardNativeCommandResult? lastCommandResult;
  final String? lastCommandError;
  final int? lastCommandRoundTripMs;

  WhiteboardNativeState({
    this.activeTool = WhiteboardNativeTool.hand,
    this.selectedShapeTool = WhiteboardNativeTool.rectangle,
    this.activePanel,
    this.focusedStyleProperty,
    this.bridgeReady = false,
    this.canEdit = false,
    this.strokeColor = '#1e1e1e',
    this.backgroundColor = 'transparent',
    this.fillStyle = 'hachure',
    this.strokeStyle = 'solid',
    this.strokeWidth = 2,
    this.roughness = 1,
    this.opacity = 100,
    this.fontFamily = 1,
    this.fontSize = 20,
    this.textAlign = 'left',
    this.startArrowhead,
    this.endArrowhead,
    this.roundness,
    Set<String> mixedStyleProperties = const {},
    this.viewBackgroundColor = '#ffffff',
    this.viewTheme = 'light',
    this.gridEnabled = false,
    this.minimapPinned = false,
    this.objectsSnapModeEnabled = false,
    this.zoom = 1.0,
    this.isLeading = false,
    this.isFollowing = false,
    this.minimapSnapshot = const WhiteboardMinimapSnapshot.empty(),
    this.activeToolLocked = false,
    this.canvasMode = WhiteboardCanvasMode.idle,
    this.selectionCount = 0,
    this.selectionHasLockedElements = false,
    this.selectedElementTypes = const [],
    this.explicitStyleCapabilities,
    this.isEditingText = false,
    this.isEditingLinear = false,
    this.historyKnown = false,
    this.canUndo = false,
    this.canRedo = false,
    this.currentPage = 1,
    this.totalPages = 1,
    this.canGoPrevPage = false,
    this.canGoNextPage = false,
    this.textEditorDomPresent = false,
    this.textEditorDomFocused = false,
    this.textEditingValueLength = 0,
    this.textSelectionStart,
    this.textSelectionEnd,
    this.textEditingComposing = false,
    this.pendingCommand,
    this.lastCommandResult,
    this.lastCommandError,
    this.lastCommandRoundTripMs,
  }) : mixedStyleProperties = Set<String>.unmodifiable(
          mixedStyleProperties,
        );

  bool get hasSelection => selectionCount > 0;

  bool get canMutateSelection =>
      canEdit && hasSelection && !selectionHasLockedElements;

  List<String> get styleContextTypes {
    if (hasSelection) return selectedElementTypes;
    if (isEditingText) return const ['text'];
    return switch (activeTool) {
      WhiteboardNativeTool.pen => const ['freedraw'],
      WhiteboardNativeTool.rectangle => const ['rectangle'],
      WhiteboardNativeTool.diamond => const ['diamond'],
      WhiteboardNativeTool.ellipse => const ['ellipse'],
      WhiteboardNativeTool.arrow => const ['arrow'],
      WhiteboardNativeTool.line => const ['line'],
      WhiteboardNativeTool.text => const ['text'],
      _ => const [],
    };
  }

  WhiteboardStyleCapabilities get styleCapabilities {
    if (hasSelection && selectionHasLockedElements) {
      return WhiteboardStyleCapabilities.none;
    }
    final types = styleContextTypes;
    final explicit = explicitStyleCapabilities;
    if (types.isEmpty) return explicit ?? WhiteboardStyleCapabilities.none;
    var fallback = WhiteboardStyleCapabilities.forElementType(types.first);
    for (final type in types.skip(1)) {
      fallback = fallback.intersect(
        WhiteboardStyleCapabilities.forElementType(type),
      );
    }
    var capabilities = explicit ?? fallback;
    if (types.contains('ellipse')) {
      capabilities = capabilities.intersect(fallback);
    }
    if (!hasSelection && activeTool == WhiteboardNativeTool.pen) {
      capabilities = capabilities.withRoughnessEnabled();
    }
    if (hasSelection && selectedElementTypes.contains('text')) {
      capabilities = capabilities.withoutTextMetrics();
    }
    return capabilities;
  }

  bool get canOpenStylePanel => canEdit && styleCapabilities.hasAny;

  bool supportsStyleProperty(WhiteboardStyleProperty property) {
    if (hasSelection && selectionHasLockedElements) return false;
    final capabilities = styleCapabilities;
    final selectedTypes = selectedElementTypes.toSet();
    final compatibleShapeSelection = selectedTypes.isNotEmpty &&
        (selectedTypes.every(
              const {'rectangle', 'diamond', 'ellipse'}.contains,
            ) ||
            selectedTypes.every(const {'line', 'arrow'}.contains));
    return switch (property) {
      WhiteboardStyleProperty.shape =>
        (!hasSelection && activeTool.isShapeTool) || compatibleShapeSelection,
      WhiteboardStyleProperty.strokeColor => capabilities.strokeColor,
      WhiteboardStyleProperty.backgroundColor => capabilities.backgroundColor,
      WhiteboardStyleProperty.strokeWidth => capabilities.strokeWidth,
      WhiteboardStyleProperty.fillStyle => capabilities.fillStyle,
      WhiteboardStyleProperty.strokeStyle => capabilities.strokeStyle,
      WhiteboardStyleProperty.roughness => capabilities.roughness,
      WhiteboardStyleProperty.roundness => capabilities.roundness,
      WhiteboardStyleProperty.opacity => capabilities.opacity,
      WhiteboardStyleProperty.fontFamily => capabilities.fontFamily,
      WhiteboardStyleProperty.fontSize => capabilities.fontSize,
      WhiteboardStyleProperty.textAlign => capabilities.textAlign,
      WhiteboardStyleProperty.startArrowhead ||
      WhiteboardStyleProperty.endArrowhead =>
        capabilities.arrowheads,
      WhiteboardStyleProperty.repeat => !hasSelection &&
          (activeTool == WhiteboardNativeTool.pen ||
              activeTool.isShapeTool ||
              activeTool == WhiteboardNativeTool.text),
    };
  }

  bool get hasTextContext {
    return isEditingText ||
        activeTool == WhiteboardNativeTool.text ||
        selectedElementTypes.contains('text');
  }

  bool get hasLinearContext {
    return isEditingLinear ||
        selectedElementTypes.contains('arrow') ||
        selectedElementTypes.contains('line') ||
        activeTool == WhiteboardNativeTool.arrow ||
        activeTool == WhiteboardNativeTool.line;
  }

  WhiteboardNativeState copyWith({
    WhiteboardNativeTool? activeTool,
    WhiteboardNativeTool? selectedShapeTool,
    Object? activePanel = _unsetPanel,
    Object? focusedStyleProperty = _unsetPanel,
    bool? bridgeReady,
    bool? canEdit,
    String? strokeColor,
    String? backgroundColor,
    String? fillStyle,
    String? strokeStyle,
    int? strokeWidth,
    int? roughness,
    int? opacity,
    int? fontFamily,
    int? fontSize,
    String? textAlign,
    Object? startArrowhead = _unsetPanel,
    Object? endArrowhead = _unsetPanel,
    Object? roundness = _unsetPanel,
    Set<String>? mixedStyleProperties,
    String? viewBackgroundColor,
    String? viewTheme,
    bool? gridEnabled,
    bool? minimapPinned,
    bool? objectsSnapModeEnabled,
    double? zoom,
    bool? isLeading,
    bool? isFollowing,
    WhiteboardMinimapSnapshot? minimapSnapshot,
    bool? activeToolLocked,
    WhiteboardCanvasMode? canvasMode,
    int? selectionCount,
    bool? selectionHasLockedElements,
    List<String>? selectedElementTypes,
    Object? explicitStyleCapabilities = _unsetCapabilities,
    bool? isEditingText,
    bool? isEditingLinear,
    bool? historyKnown,
    bool? canUndo,
    bool? canRedo,
    int? currentPage,
    int? totalPages,
    bool? canGoPrevPage,
    bool? canGoNextPage,
    bool? textEditorDomPresent,
    bool? textEditorDomFocused,
    int? textEditingValueLength,
    Object? textSelectionStart = _unsetPanel,
    Object? textSelectionEnd = _unsetPanel,
    bool? textEditingComposing,
    Object? pendingCommand = _unsetCommand,
    Object? lastCommandResult = _unsetCommandResult,
    Object? lastCommandError = _unsetPanel,
    Object? lastCommandRoundTripMs = _unsetPanel,
  }) {
    return WhiteboardNativeState(
      activeTool: activeTool ?? this.activeTool,
      selectedShapeTool: selectedShapeTool ?? this.selectedShapeTool,
      activePanel: identical(activePanel, _unsetPanel)
          ? this.activePanel
          : activePanel as WhiteboardNativePanel?,
      focusedStyleProperty: identical(focusedStyleProperty, _unsetPanel)
          ? this.focusedStyleProperty
          : focusedStyleProperty as WhiteboardStyleProperty?,
      bridgeReady: bridgeReady ?? this.bridgeReady,
      canEdit: canEdit ?? this.canEdit,
      strokeColor: strokeColor ?? this.strokeColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      fillStyle: fillStyle ?? this.fillStyle,
      strokeStyle: strokeStyle ?? this.strokeStyle,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      roughness: roughness ?? this.roughness,
      opacity: opacity ?? this.opacity,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      textAlign: textAlign ?? this.textAlign,
      startArrowhead: identical(startArrowhead, _unsetPanel)
          ? this.startArrowhead
          : startArrowhead as String?,
      endArrowhead: identical(endArrowhead, _unsetPanel)
          ? this.endArrowhead
          : endArrowhead as String?,
      roundness: identical(roundness, _unsetPanel)
          ? this.roundness
          : roundness as String?,
      mixedStyleProperties: mixedStyleProperties ?? this.mixedStyleProperties,
      viewBackgroundColor: viewBackgroundColor ?? this.viewBackgroundColor,
      viewTheme: viewTheme ?? this.viewTheme,
      gridEnabled: gridEnabled ?? this.gridEnabled,
      minimapPinned: minimapPinned ?? this.minimapPinned,
      objectsSnapModeEnabled:
          objectsSnapModeEnabled ?? this.objectsSnapModeEnabled,
      zoom: zoom ?? this.zoom,
      isLeading: isLeading ?? this.isLeading,
      isFollowing: isFollowing ?? this.isFollowing,
      minimapSnapshot: minimapSnapshot ?? this.minimapSnapshot,
      activeToolLocked: activeToolLocked ?? this.activeToolLocked,
      canvasMode: canvasMode ?? this.canvasMode,
      selectionCount: selectionCount ?? this.selectionCount,
      selectionHasLockedElements:
          selectionHasLockedElements ?? this.selectionHasLockedElements,
      selectedElementTypes: selectedElementTypes ?? this.selectedElementTypes,
      explicitStyleCapabilities: identical(
        explicitStyleCapabilities,
        _unsetCapabilities,
      )
          ? this.explicitStyleCapabilities
          : explicitStyleCapabilities as WhiteboardStyleCapabilities?,
      isEditingText: isEditingText ?? this.isEditingText,
      isEditingLinear: isEditingLinear ?? this.isEditingLinear,
      historyKnown: historyKnown ?? this.historyKnown,
      canUndo: canUndo ?? this.canUndo,
      canRedo: canRedo ?? this.canRedo,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      canGoPrevPage: canGoPrevPage ?? this.canGoPrevPage,
      canGoNextPage: canGoNextPage ?? this.canGoNextPage,
      textEditorDomPresent: textEditorDomPresent ?? this.textEditorDomPresent,
      textEditorDomFocused: textEditorDomFocused ?? this.textEditorDomFocused,
      textEditingValueLength:
          textEditingValueLength ?? this.textEditingValueLength,
      textSelectionStart: identical(textSelectionStart, _unsetPanel)
          ? this.textSelectionStart
          : textSelectionStart as int?,
      textSelectionEnd: identical(textSelectionEnd, _unsetPanel)
          ? this.textSelectionEnd
          : textSelectionEnd as int?,
      textEditingComposing: textEditingComposing ?? this.textEditingComposing,
      pendingCommand: identical(pendingCommand, _unsetCommand)
          ? this.pendingCommand
          : pendingCommand as WhiteboardNativeCommand?,
      lastCommandResult: identical(lastCommandResult, _unsetCommandResult)
          ? this.lastCommandResult
          : lastCommandResult as WhiteboardNativeCommandResult?,
      lastCommandError: identical(lastCommandError, _unsetPanel)
          ? this.lastCommandError
          : lastCommandError as String?,
      lastCommandRoundTripMs: identical(lastCommandRoundTripMs, _unsetPanel)
          ? this.lastCommandRoundTripMs
          : lastCommandRoundTripMs as int?,
    );
  }
}

class WhiteboardNativeBridgeController
    extends ValueNotifier<WhiteboardNativeState> {
  WhiteboardNativeBridgeController({
    WhiteboardNativeState? initialState,
    WhiteboardViewPreferences preferences = const WhiteboardViewPreferences(),
  }) : super(
          initialState ??
              WhiteboardNativeState(
                viewTheme: preferences.whiteboardViewTheme,
                gridEnabled: preferences.whiteboardGridEnabled,
                viewBackgroundColor: preferences.whiteboardViewBackgroundColor,
              ),
        );

  WhiteboardNativeState get state => value;
  set state(WhiteboardNativeState next) => value = next;

  int _nextSequence = 0;
  final Map<int, int> _commandStartedAtMs = {};
  final Map<int, Completer<WhiteboardImageInsertResult>>
      _imageInsertCompleters = {};
  final Map<_WhiteboardToolStyleFamily, _WhiteboardToolStyle> _toolStyles = {};

  _WhiteboardToolStyleFamily? _styleFamilyForTool(WhiteboardNativeTool tool) {
    return switch (tool) {
      WhiteboardNativeTool.pen => _WhiteboardToolStyleFamily.pen,
      WhiteboardNativeTool.rectangle ||
      WhiteboardNativeTool.diamond ||
      WhiteboardNativeTool.ellipse ||
      WhiteboardNativeTool.arrow ||
      WhiteboardNativeTool.line =>
        _WhiteboardToolStyleFamily.shape,
      WhiteboardNativeTool.text => _WhiteboardToolStyleFamily.text,
      _ => null,
    };
  }

  _WhiteboardSelectionShapeFamily? _selectionShapeFamilyForTool(
    WhiteboardNativeTool tool,
  ) {
    return switch (tool) {
      WhiteboardNativeTool.rectangle ||
      WhiteboardNativeTool.diamond ||
      WhiteboardNativeTool.ellipse =>
        _WhiteboardSelectionShapeFamily.geometry,
      WhiteboardNativeTool.arrow ||
      WhiteboardNativeTool.line =>
        _WhiteboardSelectionShapeFamily.linear,
      _ => null,
    };
  }

  _WhiteboardSelectionShapeFamily? _selectionShapeFamilyForElementType(
    String type,
  ) {
    return switch (type) {
      'rectangle' ||
      'diamond' ||
      'ellipse' =>
        _WhiteboardSelectionShapeFamily.geometry,
      'arrow' || 'line' => _WhiteboardSelectionShapeFamily.linear,
      _ => null,
    };
  }

  void _rememberStyleForState(WhiteboardNativeState value) {
    if (value.hasSelection || value.mixedStyleProperties.isNotEmpty) return;
    final family = _styleFamilyForTool(value.activeTool);
    if (family == null) return;
    _toolStyles[family] = _WhiteboardToolStyle.fromState(value);
  }

  WhiteboardNativeState _applyRememberedToolStyle(
    WhiteboardNativeState value,
    WhiteboardNativeTool tool,
  ) {
    final family = _styleFamilyForTool(tool);
    if (family == null) return value;
    return _toolStyles[family]?.applyTo(value) ?? value;
  }

  Map<String, Object?>? _rememberedStylePayloadForTool(
    WhiteboardNativeTool tool,
  ) {
    final family = _styleFamilyForTool(tool);
    if (family == null) return null;
    return _toolStyles[family]?.toBridgePayload();
  }

  void _setStyle(
    WhiteboardNativeState nextState,
    Map<String, Object?> payload,
    String mixedStyleProperty,
  ) {
    final remainingMixedProperties = <String>{
      ...nextState.mixedStyleProperties,
    }..remove(mixedStyleProperty);
    state = nextState.copyWith(
      mixedStyleProperties: remainingMixedProperties,
      pendingCommand: _command('setStyle', payload),
    );
    _rememberStyleForState(state);
  }

  void setBridgeReady(bool ready) {
    if (state.bridgeReady == ready) return;
    final nextState = state.copyWith(bridgeReady: ready);
    state = ready
        ? nextState.copyWith(
            pendingCommand: _command(
              'setCanvasView',
              _canvasViewPayload(nextState),
            ),
          )
        : nextState;
  }

  Map<String, Object?> _canvasViewPayload(WhiteboardNativeState value) {
    return {
      'theme': value.viewTheme,
      'gridEnabled': value.gridEnabled,
      'viewBackgroundColor': value.viewBackgroundColor,
    };
  }

  void _applyCanvasView(WhiteboardNativeState nextState) {
    state = nextState.copyWith(
      pendingCommand: nextState.bridgeReady
          ? _command('setCanvasView', _canvasViewPayload(nextState))
          : state.pendingCommand,
    );
  }

  bool _isSupportedViewTheme(String? value) {
    return value == 'light' || value == 'dark';
  }

  String _normalizedViewBackground(String value, String fallback) {
    return switch (value) {
      '#ffffff' => value,
      _ => fallback,
    };
  }

  String _defaultBackgroundForTheme(String theme) {
    _isSupportedViewTheme(theme);
    return '#ffffff';
  }

  void applyMeetingPreferences(WhiteboardViewPreferences preferences) {
    setCanvasView(
      theme: preferences.whiteboardViewTheme,
      gridEnabled: preferences.whiteboardGridEnabled,
      backgroundColor: preferences.whiteboardViewBackgroundColor,
    );
  }

  void setCanEdit(bool canEdit) {
    if (canEdit) {
      if (state.canEdit == canEdit) return;
      state = state.copyWith(canEdit: canEdit);
      return;
    }

    final nextCommand = state.bridgeReady
        ? _command('applyReadOnlyMode')
        : state.pendingCommand;
    if (!state.canEdit &&
        state.activeTool == WhiteboardNativeTool.hand &&
        !state.activeToolLocked &&
        state.activePanel == null &&
        state.selectionCount == 0 &&
        state.selectedElementTypes.isEmpty &&
        state.pendingCommand == nextCommand) {
      return;
    }
    state = state.copyWith(
      canEdit: false,
      activeTool: WhiteboardNativeTool.hand,
      activeToolLocked: false,
      activePanel: null,
      focusedStyleProperty: null,
      selectionCount: 0,
      selectionHasLockedElements: false,
      selectedElementTypes: const [],
      pendingCommand: nextCommand,
    );
  }

  void applyRemoteState({
    String? activeTool,
    bool? canEdit,
    String? strokeColor,
    String? backgroundColor,
    String? fillStyle,
    String? strokeStyle,
    int? strokeWidth,
    int? roughness,
    int? opacity,
    int? fontFamily,
    int? fontSize,
    String? textAlign,
    Object? startArrowhead = _unsetPanel,
    Object? endArrowhead = _unsetPanel,
    Object? roundness = _unsetPanel,
    Set<String>? mixedStyleProperties,
    String? viewBackgroundColor,
    bool? minimapPinned,
    bool? objectsSnapModeEnabled,
    double? zoom,
    bool? activeToolLocked,
    WhiteboardCanvasMode? canvasMode,
    int? selectionCount,
    bool? selectionHasLockedElements,
    List<String>? selectedElementTypes,
    WhiteboardStyleCapabilities? explicitStyleCapabilities,
    bool? isEditingText,
    bool? isEditingLinear,
    bool? historyKnown,
    bool? canUndo,
    bool? canRedo,
    int? currentPage,
    int? totalPages,
    bool? canGoPrevPage,
    bool? canGoNextPage,
    bool? textEditorDomPresent,
    bool? textEditorDomFocused,
    int? textEditingValueLength,
    Object? textSelectionStart = _unsetPanel,
    Object? textSelectionEnd = _unsetPanel,
    bool? textEditingComposing,
    bool? isLeading,
    bool? isFollowing,
    WhiteboardMinimapSnapshot? minimapSnapshot,
  }) {
    final nextTool = activeTool == null
        ? null
        : WhiteboardNativeToolBridge.fromBridgeTool(activeTool);
    final previousSignature = _stateSignature(state);
    var nextState = state.copyWith(
      activeTool: nextTool,
      selectedShapeTool:
          nextTool?.isShapeTool == true ? nextTool! : state.selectedShapeTool,
      canEdit: canEdit,
      strokeColor: strokeColor,
      backgroundColor: backgroundColor,
      fillStyle: fillStyle,
      strokeStyle: strokeStyle,
      strokeWidth: strokeWidth,
      roughness: roughness,
      opacity: opacity,
      fontFamily: fontFamily,
      fontSize: fontSize,
      textAlign: textAlign,
      startArrowhead: startArrowhead,
      endArrowhead: endArrowhead,
      roundness: roundness,
      mixedStyleProperties: mixedStyleProperties,
      viewBackgroundColor: viewBackgroundColor,
      minimapPinned: minimapPinned,
      objectsSnapModeEnabled: objectsSnapModeEnabled,
      zoom: zoom,
      activeToolLocked: activeToolLocked,
      canvasMode: canvasMode,
      selectionCount: selectionCount,
      selectionHasLockedElements: selectionHasLockedElements,
      selectedElementTypes: selectedElementTypes,
      explicitStyleCapabilities: explicitStyleCapabilities,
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
    if (nextState.activePanel == WhiteboardNativePanel.style &&
        !nextState.canOpenStylePanel) {
      nextState = nextState.copyWith(
        activePanel: null,
        focusedStyleProperty: null,
      );
    }
    final focusedStyleProperty = nextState.focusedStyleProperty;
    if (focusedStyleProperty != null &&
        !nextState.supportsStyleProperty(focusedStyleProperty)) {
      nextState = nextState.copyWith(focusedStyleProperty: null);
    }
    if (previousSignature == _stateSignature(nextState)) return;
    state = nextState;
    _rememberStyleForState(nextState);
  }

  void applyCommandResult({
    required int sequence,
    required String type,
    required bool ok,
    String? error,
  }) {
    final startedAtMs = _commandStartedAtMs.remove(sequence);
    final roundTripMs = startedAtMs == null
        ? null
        : DateTime.now().millisecondsSinceEpoch - startedAtMs;
    final currentCommand = state.pendingCommand;
    final clearsPendingCommand = currentCommand?.sequence == sequence;
    final matchesPendingCommand =
        clearsPendingCommand && currentCommand?.type == type;
    final requestsPinnedMinimap = matchesPendingCommand &&
        type == 'setCanvasView' &&
        ok &&
        state.bridgeReady &&
        state.minimapPinned;
    final result = WhiteboardNativeCommandResult(
      sequence: sequence,
      type: type,
      ok: ok,
      error: error,
      roundTripMs: roundTripMs,
    );

    state = state.copyWith(
      pendingCommand: requestsPinnedMinimap
          ? _command('requestMinimap')
          : clearsPendingCommand
              ? null
              : currentCommand,
      lastCommandResult: result,
      lastCommandError: ok ? null : error ?? 'command failed',
      lastCommandRoundTripMs: roundTripMs,
    );
    final imageCompleter = _imageInsertCompleters.remove(sequence);
    if (imageCompleter != null && !imageCompleter.isCompleted) {
      imageCompleter.complete(
        WhiteboardImageInsertResult(
          status: ok
              ? WhiteboardImageInsertStatus.accepted
              : WhiteboardImageInsertStatus.bridgeUnavailable,
        ),
      );
    }
  }

  void markCommandDispatchFailed(
    WhiteboardNativeCommand command,
    Object error,
  ) {
    applyCommandResult(
      sequence: command.sequence,
      type: command.type,
      ok: false,
      error: error.toString(),
    );
  }

  String _stateSignature(WhiteboardNativeState value) {
    return <Object?>[
      value.activeTool.name,
      value.selectedShapeTool.name,
      value.activePanel?.name,
      value.focusedStyleProperty?.name,
      value.bridgeReady,
      value.canEdit,
      value.strokeColor,
      value.backgroundColor,
      value.fillStyle,
      value.strokeStyle,
      value.strokeWidth,
      value.roughness,
      value.opacity,
      value.fontFamily,
      value.fontSize,
      value.textAlign,
      value.startArrowhead,
      value.endArrowhead,
      value.roundness,
      (value.mixedStyleProperties.toList()..sort()).join(','),
      value.viewBackgroundColor,
      value.viewTheme,
      value.gridEnabled,
      value.minimapPinned,
      value.objectsSnapModeEnabled,
      value.zoom,
      value.isLeading,
      value.isFollowing,
      value.minimapSnapshot,
      value.activeToolLocked,
      value.canvasMode.name,
      value.selectionCount,
      value.selectionHasLockedElements,
      value.selectedElementTypes.join(','),
      _styleCapabilitiesSignature(value.explicitStyleCapabilities),
      value.isEditingText,
      value.isEditingLinear,
      value.historyKnown,
      value.canUndo,
      value.canRedo,
      value.currentPage,
      value.totalPages,
      value.canGoPrevPage,
      value.canGoNextPage,
      value.textEditorDomPresent,
      value.textEditorDomFocused,
      value.textEditingValueLength,
      value.textSelectionStart,
      value.textSelectionEnd,
      value.textEditingComposing,
    ].join('|');
  }

  String _styleCapabilitiesSignature(WhiteboardStyleCapabilities? value) {
    if (value == null) return 'null';
    return <Object?>[
      value.strokeColor,
      value.backgroundColor,
      value.fillStyle,
      value.strokeWidth,
      value.strokeStyle,
      value.roughness,
      value.roundness,
      value.opacity,
      value.fontFamily,
      value.fontSize,
      value.textAlign,
      value.arrowheads,
    ].join(',');
  }

  void selectTool(WhiteboardNativeTool tool) {
    if (!state.canEdit && tool != WhiteboardNativeTool.hand) return;
    _rememberStyleForState(state);
    final nextPanel = state.activePanel == WhiteboardNativePanel.style &&
            _styleFamilyForTool(tool) != null
        ? WhiteboardNativePanel.style
        : null;
    final rememberedStylePayload = _rememberedStylePayloadForTool(tool);
    final commandPayload = <String, Object?>{
      'tool': tool.bridgeTool,
      'locked': false,
      if (rememberedStylePayload != null) 'styles': rememberedStylePayload,
    };
    final nextState = _applyRememberedToolStyle(
      state.copyWith(
        activeTool: tool,
        selectedShapeTool: tool.isShapeTool ? tool : state.selectedShapeTool,
        activePanel: nextPanel,
        focusedStyleProperty: null,
        mixedStyleProperties: const {},
      ),
      tool,
    );
    state = nextState.copyWith(
      activeTool: tool,
      selectedShapeTool: tool.isShapeTool ? tool : state.selectedShapeTool,
      activeToolLocked: false,
      activePanel: nextPanel,
      focusedStyleProperty: null,
      explicitStyleCapabilities: null,
      pendingCommand: _command(
        'setTool',
        commandPayload,
      ),
    );
  }

  void setSelectedShape(WhiteboardNativeTool target) {
    final targetFamily = _selectionShapeFamilyForTool(target);
    if (!state.canEdit || targetFamily == null) return;

    if (!state.hasSelection) {
      selectTool(target);
      return;
    }

    if (!state.canMutateSelection) return;

    final selectedTypes = state.selectedElementTypes;
    if (selectedTypes.isEmpty ||
        selectedTypes.any(
          (type) => _selectionShapeFamilyForElementType(type) != targetFamily,
        )) {
      return;
    }

    state = state.copyWith(
      selectedShapeTool: target,
      selectedElementTypes: <String>[target.bridgeTool],
      explicitStyleCapabilities: null,
      pendingCommand: _command(
        'setSelectionShape',
        {'shape': target.bridgeTool},
      ),
    );
  }

  void setRepeatTool(bool locked) {
    final tool = state.activeTool;
    if (!state.canEdit || _styleFamilyForTool(tool) == null) return;

    _rememberStyleForState(state);
    final stylePayload = _rememberedStylePayloadForTool(tool) ??
        _WhiteboardToolStyle.fromState(state).toBridgePayload();
    state = state.copyWith(
      activeToolLocked: locked,
      pendingCommand: _command(
        'setTool',
        <String, Object?>{
          'tool': tool.bridgeTool,
          'locked': locked,
          'styles': stylePayload,
        },
      ),
    );
  }

  void openPanel(WhiteboardNativePanel panel) {
    state = state.copyWith(
      activePanel: panel,
      focusedStyleProperty: null,
    );
  }

  void togglePanel(WhiteboardNativePanel panel) {
    final willClose = state.activePanel == panel;
    state = state.copyWith(
      activePanel: willClose ? null : panel,
      focusedStyleProperty: null,
    );
  }

  void closePanel() {
    if (state.activePanel == null) return;
    state = state.copyWith(
      activePanel: null,
      focusedStyleProperty: null,
    );
  }

  void focusStyleProperty(WhiteboardStyleProperty property) {
    if (state.activePanel != WhiteboardNativePanel.style ||
        !state.canOpenStylePanel ||
        !state.supportsStyleProperty(property)) {
      return;
    }
    state = state.copyWith(focusedStyleProperty: property);
  }

  void showStylePropertyIndex() {
    if (state.focusedStyleProperty == null) return;
    state = state.copyWith(focusedStyleProperty: null);
  }

  void setStrokeColor(String color) {
    if (!state.canEdit || !state.styleCapabilities.strokeColor) return;
    _setStyle(
      state.copyWith(strokeColor: color),
      {'currentItemStrokeColor': color},
      'strokeColor',
    );
  }

  void setBackgroundColor(String color) {
    if (!state.canEdit || !state.styleCapabilities.backgroundColor) return;
    _setStyle(
      state.copyWith(backgroundColor: color),
      {'currentItemBackgroundColor': color},
      'backgroundColor',
    );
  }

  void setStrokeWidth(int width) {
    if (!state.canEdit || !state.styleCapabilities.strokeWidth) return;
    _setStyle(
      state.copyWith(strokeWidth: width),
      {'currentItemStrokeWidth': width},
      'strokeWidth',
    );
  }

  void setFillStyle(String fillStyle) {
    if (!state.canEdit || !state.styleCapabilities.fillStyle) return;
    _setStyle(
      state.copyWith(fillStyle: fillStyle),
      {'currentItemFillStyle': fillStyle},
      'fillStyle',
    );
  }

  void setStrokeStyle(String strokeStyle) {
    if (!state.canEdit || !state.styleCapabilities.strokeStyle) return;
    _setStyle(
      state.copyWith(strokeStyle: strokeStyle),
      {'currentItemStrokeStyle': strokeStyle},
      'strokeStyle',
    );
  }

  void setRoughness(int roughness) {
    if (!state.canEdit || !state.styleCapabilities.roughness) return;
    _setStyle(
      state.copyWith(roughness: roughness),
      {'currentItemRoughness': roughness},
      'roughness',
    );
  }

  void setRoundness(String roundness) {
    if (!state.canEdit || !state.styleCapabilities.roundness) return;
    if (roundness != 'sharp' && roundness != 'round') return;
    _setStyle(
      state.copyWith(roundness: roundness),
      {'currentItemRoundness': roundness},
      'roundness',
    );
  }

  void setOpacity(int opacity) {
    if (!state.canEdit || !state.styleCapabilities.opacity) return;
    _setStyle(
      state.copyWith(opacity: opacity),
      {'currentItemOpacity': opacity},
      'opacity',
    );
  }

  void setFontFamily(int fontFamily) {
    if (!state.canEdit || !state.styleCapabilities.fontFamily) return;
    _setStyle(
      state.copyWith(fontFamily: fontFamily),
      {'currentItemFontFamily': fontFamily},
      'fontFamily',
    );
  }

  void setFontSize(int fontSize) {
    if (!state.canEdit || !state.styleCapabilities.fontSize) return;
    _setStyle(
      state.copyWith(fontSize: fontSize),
      {'currentItemFontSize': fontSize},
      'fontSize',
    );
  }

  void setTextAlign(String textAlign) {
    if (!state.canEdit || !state.styleCapabilities.textAlign) return;
    _setStyle(
      state.copyWith(textAlign: textAlign),
      {'currentItemTextAlign': textAlign},
      'textAlign',
    );
  }

  void setStartArrowhead(String? arrowhead) {
    if (!state.canEdit || !state.styleCapabilities.arrowheads) return;
    _setStyle(
      state.copyWith(startArrowhead: arrowhead),
      {'currentItemStartArrowhead': arrowhead},
      'startArrowhead',
    );
  }

  void setEndArrowhead(String? arrowhead) {
    if (!state.canEdit || !state.styleCapabilities.arrowheads) return;
    _setStyle(
      state.copyWith(endArrowhead: arrowhead),
      {'currentItemEndArrowhead': arrowhead},
      'endArrowhead',
    );
  }

  WhiteboardImageInsertResult insertImages(
    List<WhiteboardPreparedImage> images,
  ) {
    if (!state.canEdit) {
      return const WhiteboardImageInsertResult(
        status: WhiteboardImageInsertStatus.readOnly,
      );
    }
    if (!state.bridgeReady || !state.historyKnown) {
      return const WhiteboardImageInsertResult(
        status: WhiteboardImageInsertStatus.bridgeUnavailable,
      );
    }

    final validation = _validateAndMeasureWhiteboardImages(images);
    final validationError = validation.error;
    if (validationError != null) {
      return WhiteboardImageInsertResult(
        status: WhiteboardImageInsertStatus.invalidBatch,
        validationError: validationError,
      );
    }

    final imagePayloads = <Map<String, Object?>>[
      for (var index = 0; index < images.length; index += 1)
        <String, Object?>{
          'id': images[index].id,
          'mimeType': images[index].mimeType,
          'width': images[index].width,
          'height': images[index].height,
          'base64Data': images[index].base64Data,
          'decodedByteLength': validation.decodedByteLengths[index],
        },
    ];
    state = state.copyWith(
      pendingCommand: _command(
        'insertImages',
        <String, Object?>{'images': imagePayloads},
      ),
    );
    return const WhiteboardImageInsertResult(
      status: WhiteboardImageInsertStatus.accepted,
    );
  }

  Future<WhiteboardImageInsertResult> insertImagesAndWait(
    List<WhiteboardPreparedImage> images, {
    Duration timeout = const Duration(seconds: 12),
  }) {
    final immediate = insertImages(images);
    if (immediate.status != WhiteboardImageInsertStatus.accepted) {
      return Future<WhiteboardImageInsertResult>.value(immediate);
    }
    final command = state.pendingCommand;
    if (command == null || command.type != 'insertImages') {
      return Future<WhiteboardImageInsertResult>.value(
        const WhiteboardImageInsertResult(
          status: WhiteboardImageInsertStatus.bridgeUnavailable,
        ),
      );
    }
    final completer = Completer<WhiteboardImageInsertResult>();
    _imageInsertCompleters[command.sequence] = completer;
    return completer.future.timeout(
      timeout,
      onTimeout: () {
        if (identical(_imageInsertCompleters[command.sequence], completer)) {
          _imageInsertCompleters.remove(command.sequence);
        }
        return const WhiteboardImageInsertResult(
          status: WhiteboardImageInsertStatus.bridgeUnavailable,
        );
      },
    );
  }

  void clearSelection() {
    state = state.copyWith(
      selectionCount: 0,
      selectionHasLockedElements: false,
      selectedElementTypes: const [],
      activePanel: null,
      focusedStyleProperty: null,
      pendingCommand: _command('clearSelection'),
    );
  }

  @override
  void dispose() {
    for (final completer in _imageInsertCompleters.values) {
      if (!completer.isCompleted) {
        completer.complete(
          const WhiteboardImageInsertResult(
            status: WhiteboardImageInsertStatus.bridgeUnavailable,
          ),
        );
      }
    }
    _imageInsertCompleters.clear();
    super.dispose();
  }

  void deleteSelection() {
    if (!state.canMutateSelection) return;
    state = state.copyWith(
      selectionCount: 0,
      selectionHasLockedElements: false,
      selectedElementTypes: const [],
      activePanel: null,
      focusedStyleProperty: null,
      pendingCommand: _command('deleteSelection'),
    );
  }

  void duplicateSelection() {
    if (!state.canMutateSelection) return;
    state = state.copyWith(
      activePanel: null,
      focusedStyleProperty: null,
      pendingCommand: _command('duplicateSelection'),
    );
  }

  void changeLayer(WhiteboardNativeLayerCommand command) {
    if (!state.canMutateSelection) return;
    state = state.copyWith(
      activePanel: null,
      focusedStyleProperty: null,
      pendingCommand: _command(command.name),
    );
  }

  void finalizeEditing() {
    state = state.copyWith(
      isEditingText: false,
      isEditingLinear: false,
      textEditorDomFocused: false,
      activePanel: null,
      focusedStyleProperty: null,
      pendingCommand: _command('finalizeEditing'),
    );
  }

  void ensureTextVisible({
    required double keyboardBottomInset,
    double accessoryHeight = 52,
    double margin = 18,
    double topInset = 8,
  }) {
    if (!state.isEditingText) return;
    state = state.copyWith(
      pendingCommand: _command(
        'ensureTextVisible',
        {
          'keyboardBottomInset': keyboardBottomInset,
          'accessoryHeight': accessoryHeight,
          'margin': margin,
          'topInset': topInset,
        },
      ),
    );
  }

  void prepareForFocusExit() {
    state = state.copyWith(
      selectionCount: 0,
      selectionHasLockedElements: false,
      selectedElementTypes: const [],
      activePanel: null,
      focusedStyleProperty: null,
      pendingCommand: _command('prepareFocusExit'),
    );
  }

  void hostChromePointerDown() {
    state = state.copyWith(
      pendingCommand: _command(
        'hostChromePointerDown',
        {'source': 'flutter-dock'},
      ),
    );
  }

  void hostChromePointerUp() {
    state = state.copyWith(
      pendingCommand: _command(
        'hostChromePointerUp',
        {'source': 'flutter-dock'},
      ),
    );
  }

  void hostChromePointerCancel() {
    state = state.copyWith(
      pendingCommand: _command(
        'hostChromePointerCancel',
        {'source': 'flutter-dock'},
      ),
    );
  }

  void goToPage(int page) {
    if (page < 1 || page > state.totalPages) return;
    state = state.copyWith(
      currentPage: page,
      activePanel: WhiteboardNativePanel.pages,
      pendingCommand: _command('goToPage', {'page': page}),
    );
  }

  void addPage() {
    if (!state.canEdit) return;
    state = state.copyWith(
      activePanel: WhiteboardNativePanel.pages,
      pendingCommand: _command('addPage'),
    );
  }

  void undo() {
    if (!state.canEdit) return;
    if (!state.historyKnown || !state.canUndo) return;
    state = state.copyWith(pendingCommand: _command('undo'));
  }

  void redo() {
    if (!state.canEdit) return;
    if (!state.historyKnown || !state.canRedo) return;
    state = state.copyWith(pendingCommand: _command('redo'));
  }

  void setCanvasView({
    String? theme,
    bool? gridEnabled,
    String? backgroundColor,
  }) {
    final nextTheme = _isSupportedViewTheme(theme) ? theme! : state.viewTheme;
    final nextGridEnabled = gridEnabled ?? state.gridEnabled;
    final nextBackground = backgroundColor == null
        ? (theme == null
            ? state.viewBackgroundColor
            : _defaultBackgroundForTheme(nextTheme))
        : _normalizedViewBackground(backgroundColor, state.viewBackgroundColor);
    final nextState = state.copyWith(
      viewTheme: nextTheme,
      gridEnabled: nextGridEnabled,
      viewBackgroundColor: nextBackground,
    );
    if (_stateSignature(nextState) == _stateSignature(state)) return;
    _applyCanvasView(nextState);
  }

  void toggleGrid() {
    setCanvasView(gridEnabled: !state.gridEnabled);
  }

  void setViewTheme(String theme) {
    setCanvasView(theme: theme);
  }

  void setViewBackgroundColor(String color) {
    setCanvasView(backgroundColor: color);
  }

  void toggleFollow() {
    state = state.copyWith(pendingCommand: _command('toggleFollow'));
  }

  void requestMinimap() {
    if (!state.bridgeReady) return;
    state = state.copyWith(pendingCommand: _command('requestMinimap'));
  }

  void setMinimapPinned(bool pinned) {
    if (state.minimapPinned == pinned) return;
    state = state.copyWith(minimapPinned: pinned);
    if (pinned) requestMinimap();
  }

  void toggleMinimapPinned() {
    setMinimapPinned(!state.minimapPinned);
  }

  void setObjectSnapEnabled(bool enabled) {
    if (state.objectsSnapModeEnabled == enabled) return;
    state = state.copyWith(
      objectsSnapModeEnabled: enabled,
      pendingCommand: state.bridgeReady
          ? _command('setObjectSnap', {'enabled': enabled})
          : state.pendingCommand,
    );
  }

  void zoomIn() {
    if (!state.bridgeReady) return;
    state = state.copyWith(pendingCommand: _command('zoomIn'));
  }

  void zoomOut() {
    if (!state.bridgeReady) return;
    state = state.copyWith(pendingCommand: _command('zoomOut'));
  }

  void resetZoom() {
    if (!state.bridgeReady) return;
    state = state.copyWith(pendingCommand: _command('resetZoom'));
  }

  void fitToContent() {
    state = state.copyWith(pendingCommand: _command('fitToContent'));
  }

  void clearCanvas() {
    if (!state.canEdit) return;
    state = state.copyWith(
      activePanel: null,
      focusedStyleProperty: null,
      selectionCount: 0,
      selectionHasLockedElements: false,
      selectedElementTypes: const [],
      pendingCommand: _command('clear'),
    );
  }

  WhiteboardNativeCommand _command(
    String type, [
    Map<String, Object?> payload = const {},
  ]) {
    _nextSequence += 1;
    _commandStartedAtMs[_nextSequence] = DateTime.now().millisecondsSinceEpoch;
    if (_commandStartedAtMs.length > 80) {
      _commandStartedAtMs.remove(_commandStartedAtMs.keys.first);
    }
    return WhiteboardNativeCommand(
      sequence: _nextSequence,
      type: type,
      payload: payload,
    );
  }
}
