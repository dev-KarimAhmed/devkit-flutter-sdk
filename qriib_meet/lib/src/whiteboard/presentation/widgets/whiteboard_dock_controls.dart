import '../../../meetings/qriib_meeting_localization.dart';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import '../../domain/whiteboard_native_bridge_controller.dart';

const double whiteboardDockTouchTarget = 48;
const double whiteboardPropertyShelfDockExtension = 70;
const double whiteboardPropertySurfaceHeight = 52;
const double whiteboardFocusedAnchorWidth = 54;
const double _whiteboardToolGap = 4;
const double _whiteboardRailPadding = 8;
const double _whiteboardSelectionIdentityWidth = 40;
const double _whiteboardSelectionRailPadding = 8;
const int _whiteboardSelectionActionCount = 6;
const int _whiteboardSelectionGapCount = 6;
const double _whiteboardSelectionContentWidth =
    _whiteboardSelectionRailPadding * 2 +
        _whiteboardSelectionActionCount * whiteboardDockTouchTarget +
        _whiteboardSelectionIdentityWidth +
        _whiteboardSelectionGapCount * _whiteboardToolGap;

Color parseWhiteboardColor(String value) {
  if (value == 'transparent') return Colors.transparent;
  final normalized = value.startsWith('#') ? value.substring(1) : value;
  final parsed = int.tryParse(normalized, radix: 16);
  if (parsed == null) return const Color(0xFF1E1E1E);
  return Color(0xFF000000 | parsed);
}

@immutable
class WhiteboardShelfOverflow {
  final bool leading;
  final bool trailing;

  const WhiteboardShelfOverflow({
    required this.leading,
    required this.trailing,
  });

  bool get hasOverflow => leading || trailing;

  @override
  bool operator ==(Object other) {
    return other is WhiteboardShelfOverflow &&
        other.leading == leading &&
        other.trailing == trailing;
  }

  @override
  int get hashCode => Object.hash(leading, trailing);
}

WhiteboardShelfOverflow whiteboardShelfOverflowFor({
  required double extentBefore,
  required double extentAfter,
}) {
  return WhiteboardShelfOverflow(
    leading: extentBefore > 1,
    trailing: extentAfter > 1,
  );
}

@immutable
class WhiteboardPropertyHandoff {
  final double indexOpacity;
  final double indexScale;
  final double focusedOpacity;
  final double tokenProgress;

  const WhiteboardPropertyHandoff({
    required this.indexOpacity,
    required this.indexScale,
    required this.focusedOpacity,
    required this.tokenProgress,
  });
}

WhiteboardPropertyHandoff whiteboardPropertyHandoffFor(double progress) {
  final value = progress.clamp(0.0, 1.0).toDouble();
  final indexExit = Curves.easeOutCubic.transform(
    (value / 0.38).clamp(0.0, 1.0).toDouble(),
  );
  final focusedEntry = Curves.easeOutCubic.transform(
    ((value - 0.38) / 0.62).clamp(0.0, 1.0).toDouble(),
  );
  return WhiteboardPropertyHandoff(
    indexOpacity: 1 - indexExit,
    indexScale: 1 - 0.015 * indexExit,
    focusedOpacity: focusedEntry,
    tokenProgress: Curves.easeInOutCubic.transform(value),
  );
}

Duration whiteboardPropertyMorphDurationFor(double distance) {
  final milliseconds = 185 + math.min(55, distance.abs() * 0.18).round();
  return Duration(milliseconds: milliseconds);
}

class WhiteboardCreationRail extends StatefulWidget {
  final WhiteboardNativeState state;
  final ValueChanged<WhiteboardNativeTool> onToolTap;
  final VoidCallback onMoreTap;
  final VoidCallback onLaserTap;

  const WhiteboardCreationRail({
    super.key,
    required this.state,
    required this.onToolTap,
    required this.onMoreTap,
    required this.onLaserTap,
  });

  @override
  State<WhiteboardCreationRail> createState() => _WhiteboardCreationRailState();
}

class _WhiteboardCreationRailState extends State<WhiteboardCreationRail> {
  final ScrollController _scrollController = ScrollController();
  bool _atEnd = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateEndState);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_updateEndState)
      ..dispose();
    super.dispose();
  }

  void _updateEndState() {
    if (!_scrollController.hasClients) return;
    final atEnd = _scrollController.position.extentAfter < 1;
    if (atEnd == _atEnd) return;
    setState(() => _atEnd = atEnd);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final items = <Widget>[
      WhiteboardDockToolButton(
        key: const ValueKey('whiteboard-tool-hand'),
        tooltip: 'Pan canvas',
        icon: Icons.pan_tool_alt_rounded,
        isActive: state.activeTool == WhiteboardNativeTool.hand,
        onTap: () => widget.onToolTap(WhiteboardNativeTool.hand),
      ),
      WhiteboardDockToolButton(
        key: const ValueKey('whiteboard-tool-selection'),
        tooltip: 'Select',
        icon: Icons.near_me_rounded,
        isActive: state.activeTool == WhiteboardNativeTool.selection,
        isLocked: !state.canEdit,
        onTap: () => widget.onToolTap(WhiteboardNativeTool.selection),
      ),
      WhiteboardDockToolButton(
        key: const ValueKey('whiteboard-tool-pen'),
        tooltip: 'Pen',
        icon: Icons.draw_rounded,
        isActive: state.activeTool == WhiteboardNativeTool.pen,
        isLocked: !state.canEdit,
        hasProperties: true,
        isPropertyShelfOpen: state.activePanel == WhiteboardNativePanel.style,
        signature: state.activeTool == WhiteboardNativeTool.pen
            ? WhiteboardMaterialSignature.fromState(state)
            : null,
        onTap: () => widget.onToolTap(WhiteboardNativeTool.pen),
      ),
      WhiteboardDockToolButton(
        key: const ValueKey('whiteboard-tool-shape'),
        tooltip: 'Shape',
        tool: state.selectedShapeTool,
        isActive: state.activeTool.isShapeTool,
        isLocked: !state.canEdit,
        hasProperties: true,
        isPropertyShelfOpen: state.activePanel == WhiteboardNativePanel.style,
        signature: state.activeTool.isShapeTool
            ? WhiteboardMaterialSignature.fromState(state)
            : null,
        onTap: () => widget.onToolTap(state.selectedShapeTool),
      ),
      WhiteboardDockToolButton(
        key: const ValueKey('whiteboard-tool-text'),
        tooltip: 'Text',
        icon: Icons.text_fields_rounded,
        isActive: state.activeTool == WhiteboardNativeTool.text,
        isLocked: !state.canEdit,
        hasProperties: true,
        isPropertyShelfOpen: state.activePanel == WhiteboardNativePanel.style,
        signature: state.activeTool == WhiteboardNativeTool.text
            ? WhiteboardMaterialSignature.fromState(state)
            : null,
        onTap: () => widget.onToolTap(WhiteboardNativeTool.text),
      ),
      WhiteboardDockToolButton(
        key: const ValueKey('whiteboard-tool-eraser'),
        tooltip: 'Eraser',
        icon: FluentIcons.eraser_24_filled,
        isActive: state.activeTool == WhiteboardNativeTool.eraser,
        isLocked: !state.canEdit,
        onTap: () => widget.onToolTap(WhiteboardNativeTool.eraser),
      ),
      if (state.activeTool == WhiteboardNativeTool.laser)
        WhiteboardDockToolButton(
          key: const ValueKey('whiteboard-tool-laser'),
          tooltip: 'Exit laser',
          icon: Icons.flashlight_on_rounded,
          isActive: true,
          onTap: widget.onLaserTap,
        )
      else
        WhiteboardDockToolButton(
          key: const ValueKey('whiteboard-tool-more'),
          tooltip: 'More',
          icon: Icons.more_horiz_rounded,
          isActive: state.activePanel == WhiteboardNativePanel.more,
          onTap: widget.onMoreTap,
        ),
    ];
    final contentWidth = items.length * whiteboardDockTouchTarget +
        (items.length - 1) * _whiteboardToolGap +
        _whiteboardRailPadding * 2;

    return LayoutBuilder(
      builder: (context, constraints) {
        final scrollable = contentWidth > constraints.maxWidth + 0.5;
        return Stack(
          alignment: Alignment.center,
          children: [
            SingleChildScrollView(
              key: const ValueKey('whiteboard-creation-scroll'),
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              physics: scrollable
                  ? const BouncingScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: _whiteboardRailPadding,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var index = 0; index < items.length; index++) ...[
                      if (index > 0) const SizedBox(width: _whiteboardToolGap),
                      items[index],
                    ],
                  ],
                ),
              ),
            ),
            if (scrollable && !_atEnd)
              const PositionedDirectional(
                key: ValueKey('whiteboard-rail-trailing-fade'),
                top: 0,
                end: 0,
                bottom: 0,
                width: 34,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: AlignmentDirectional.centerStart,
                        end: AlignmentDirectional.centerEnd,
                        colors: [
                          Color(0x00050505),
                          Color(0xE6050505),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class WhiteboardSelectionRail extends StatefulWidget {
  final WhiteboardNativeState state;
  final VoidCallback onClose;
  final VoidCallback onStyle;
  final VoidCallback onDuplicate;
  final VoidCallback onArrange;
  final VoidCallback onMore;
  final VoidCallback onDelete;

  const WhiteboardSelectionRail({
    super.key,
    required this.state,
    required this.onClose,
    required this.onStyle,
    required this.onDuplicate,
    required this.onArrange,
    required this.onMore,
    required this.onDelete,
  });

  @override
  State<WhiteboardSelectionRail> createState() =>
      _WhiteboardSelectionRailState();
}

class _WhiteboardSelectionRailState extends State<WhiteboardSelectionRail> {
  final ScrollController _controller = ScrollController();
  bool _atEnd = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_updateEndState);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_updateEndState)
      ..dispose();
    super.dispose();
  }

  void _updateEndState() {
    if (!_controller.hasClients) return;
    final value = _controller.position.extentAfter < 1;
    if (value == _atEnd) return;
    setState(() => _atEnd = value);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final styleTool = _selectionStyleTool(state);
    final styleIcon = _selectionStyleIcon(state);
    final styleSignature = _selectionMaterialSignature(state);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scrollable =
            _whiteboardSelectionContentWidth > constraints.maxWidth + 0.5;
        return Stack(
          alignment: Alignment.center,
          children: [
            SingleChildScrollView(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              physics: scrollable
                  ? const BouncingScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: _whiteboardSelectionRailPadding,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _WhiteboardSelectionAction(
                      key: const ValueKey('whiteboard-selection-close'),
                      tooltip: 'Clear selection',
                      icon: Icons.close_rounded,
                      onTap: widget.onClose,
                    ),
                    const SizedBox(width: _whiteboardToolGap),
                    _WhiteboardSelectionIdentity(
                      count: state.selectionCount,
                    ),
                    const SizedBox(width: _whiteboardToolGap),
                    WhiteboardDockToolButton(
                      key: const ValueKey('whiteboard-selection-style'),
                      tooltip: 'Style',
                      icon: styleTool == null ? styleIcon : null,
                      tool: styleTool,
                      isActive: true,
                      isLocked: !state.canOpenStylePanel,
                      hasProperties: true,
                      isPropertyShelfOpen:
                          state.activePanel == WhiteboardNativePanel.style,
                      signature: styleSignature,
                      onTap: widget.onStyle,
                    ),
                    const SizedBox(width: _whiteboardToolGap),
                    _WhiteboardSelectionAction(
                      key: const ValueKey('whiteboard-selection-duplicate'),
                      tooltip: 'Duplicate',
                      icon: Icons.control_point_duplicate_rounded,
                      isLocked: !state.canMutateSelection,
                      onTap: widget.onDuplicate,
                    ),
                    const SizedBox(width: _whiteboardToolGap),
                    _WhiteboardSelectionAction(
                      key: const ValueKey('whiteboard-selection-arrange'),
                      tooltip: 'Arrange',
                      icon: Icons.layers_rounded,
                      isLocked: !state.canMutateSelection,
                      onTap: widget.onArrange,
                    ),
                    const SizedBox(width: _whiteboardToolGap),
                    _WhiteboardSelectionAction(
                      key: const ValueKey('whiteboard-selection-more'),
                      tooltip: 'More selection actions',
                      icon: Icons.more_horiz_rounded,
                      isLocked: !state.canMutateSelection,
                      onTap: widget.onMore,
                    ),
                    const SizedBox(width: _whiteboardToolGap),
                    _WhiteboardSelectionAction(
                      key: const ValueKey('whiteboard-selection-delete'),
                      tooltip: 'Delete',
                      icon: Icons.delete_outline_rounded,
                      isLocked: !state.canMutateSelection,
                      destructive: true,
                      onTap: widget.onDelete,
                    ),
                  ],
                ),
              ),
            ),
            if (scrollable && !_atEnd)
              const PositionedDirectional(
                key: ValueKey('whiteboard-selection-trailing-fade'),
                top: 0,
                end: 0,
                bottom: 0,
                width: 30,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: AlignmentDirectional.centerStart,
                        end: AlignmentDirectional.centerEnd,
                        colors: [Color(0x00050505), Color(0xE6050505)],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _WhiteboardSelectionIdentity extends StatelessWidget {
  final int count;

  const _WhiteboardSelectionIdentity({required this.count});

  @override
  Widget build(BuildContext context) {
    final localizedCount = MaterialLocalizations.of(context).formatDecimal(
      count,
    );
    final isArabic = QriibMeetingStrings.of(context).isArabic;
    final semanticsLabel = isArabic
        ? count == 1
            ? 'تم تحديد عنصر واحد'
            : 'تم تحديد $localizedCount عناصر'
        : count == 1
            ? '1 object selected'
            : '$localizedCount objects selected';
    return Semantics(
      label: semanticsLabel,
      image: true,
      excludeSemantics: true,
      child: SizedBox(
        key: const ValueKey('whiteboard-selection-identity'),
        width: _whiteboardSelectionIdentityWidth,
        height: whiteboardDockTouchTarget,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            const Icon(
              FluentIcons.shapes_24_regular,
              color: Colors.white,
              size: 22,
            ),
            PositionedDirectional(
              end: 0,
              bottom: 2,
              child: Container(
                key: const ValueKey('whiteboard-selection-count'),
                constraints: const BoxConstraints(minWidth: 17),
                height: 17,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF222222),
                  border: Border.all(
                    color: const Color(0xFF050505),
                    width: 2.5,
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  localizedCount,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8.5,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

WhiteboardNativeTool? _selectionStyleTool(WhiteboardNativeState state) {
  final types = state.selectedElementTypes.toSet();
  if (types.length != 1) return null;
  return _shapeToolForElementType(types.single) ??
      switch (types.single) {
        'freedraw' => WhiteboardNativeTool.pen,
        'text' => WhiteboardNativeTool.text,
        _ => null,
      };
}

IconData _selectionStyleIcon(WhiteboardNativeState state) {
  final types = state.selectedElementTypes.toSet();
  if (types.length == 1 && types.single == 'image') {
    return Icons.image_outlined;
  }
  return Icons.tune_rounded;
}

WhiteboardMaterialSignature? _selectionMaterialSignature(
  WhiteboardNativeState state,
) {
  final capabilities = state.styleCapabilities;
  final materialKeys = <String>{
    if (capabilities.strokeColor) 'strokeColor',
    if (capabilities.backgroundColor) 'backgroundColor',
    if (capabilities.strokeWidth) 'strokeWidth',
    if (capabilities.opacity) 'opacity',
  };
  if ((!capabilities.strokeColor &&
          !capabilities.backgroundColor &&
          !capabilities.strokeWidth &&
          !capabilities.opacity) ||
      state.mixedStyleProperties.any(materialKeys.contains)) {
    return null;
  }
  return WhiteboardMaterialSignature(
    strokeColor: capabilities.strokeColor
        ? parseWhiteboardColor(state.strokeColor)
        : const Color(0xFFD9DDE5),
    fillColor: capabilities.backgroundColor
        ? parseWhiteboardColor(state.backgroundColor)
        : const Color(0xFF7D8491),
    strokeWidth: capabilities.strokeWidth ? state.strokeWidth : 1,
    opacity: capabilities.opacity ? state.opacity : 100,
  );
}

class _WhiteboardSelectionAction extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final bool isLocked;
  final bool destructive;

  const _WhiteboardSelectionAction({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.isLocked = false,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return WhiteboardDockToolButton(
      tooltip: tooltip,
      icon: icon,
      isLocked: isLocked,
      isDestructive: destructive,
      onTap: onTap,
    );
  }
}

List<WhiteboardStyleProperty> whiteboardStylePropertiesFor(
  WhiteboardNativeState state,
) {
  final capabilities = state.styleCapabilities;
  final properties = <WhiteboardStyleProperty>[];
  final selectionTypes = state.selectedElementTypes.toSet();
  final geometrySelection = selectionTypes.isNotEmpty &&
      selectionTypes.every(
        const {'rectangle', 'diamond', 'ellipse'}.contains,
      );
  final linearSelection = selectionTypes.isNotEmpty &&
      selectionTypes.every(const {'line', 'arrow'}.contains);
  if ((!state.hasSelection && state.activeTool.isShapeTool) ||
      geometrySelection ||
      linearSelection) {
    properties.add(WhiteboardStyleProperty.shape);
  }
  if (capabilities.strokeColor) {
    properties.add(WhiteboardStyleProperty.strokeColor);
  }
  if (capabilities.backgroundColor) {
    properties.add(WhiteboardStyleProperty.backgroundColor);
  }
  if (capabilities.strokeWidth) {
    properties.add(WhiteboardStyleProperty.strokeWidth);
  }
  if (capabilities.fillStyle) {
    properties.add(WhiteboardStyleProperty.fillStyle);
  }
  if (capabilities.strokeStyle) {
    properties.add(WhiteboardStyleProperty.strokeStyle);
  }
  if (capabilities.roughness) {
    properties.add(WhiteboardStyleProperty.roughness);
  }
  if (capabilities.roundness) {
    properties.add(WhiteboardStyleProperty.roundness);
  }
  if (capabilities.opacity) {
    properties.add(WhiteboardStyleProperty.opacity);
  }
  if (capabilities.fontFamily) {
    properties.add(WhiteboardStyleProperty.fontFamily);
  }
  if (capabilities.fontSize) {
    properties.add(WhiteboardStyleProperty.fontSize);
  }
  if (capabilities.textAlign) {
    properties.add(WhiteboardStyleProperty.textAlign);
  }
  if (capabilities.arrowheads) {
    properties
      ..add(WhiteboardStyleProperty.startArrowhead)
      ..add(WhiteboardStyleProperty.endArrowhead);
  }
  if (!state.hasSelection &&
      (state.activeTool == WhiteboardNativeTool.pen ||
          state.activeTool.isShapeTool ||
          state.activeTool == WhiteboardNativeTool.text)) {
    properties.add(WhiteboardStyleProperty.repeat);
  }
  return properties;
}

class WhiteboardPropertyShelf extends StatefulWidget {
  final WhiteboardNativeState state;
  final WhiteboardNativeBridgeController controller;
  final VoidCallback onBeforeAction;

  const WhiteboardPropertyShelf({
    super.key,
    required this.state,
    required this.controller,
    required this.onBeforeAction,
  });

  @override
  State<WhiteboardPropertyShelf> createState() =>
      _WhiteboardPropertyShelfState();
}

class _WhiteboardPropertyShelfState extends State<WhiteboardPropertyShelf>
    with SingleTickerProviderStateMixin {
  final _shelfKey = GlobalKey();
  final Map<WhiteboardStyleProperty, GlobalKey> _propertyKeys = {};
  late final AnimationController _controller;
  WhiteboardStyleProperty? _transitionProperty;
  Rect? _sourceRect;

  @override
  void initState() {
    super.initState();
    _transitionProperty = widget.state.focusedStyleProperty;
    _controller = AnimationController(
      vsync: this,
      duration: whiteboardPropertyMorphDurationFor(0),
    )
      ..value = _transitionProperty == null ? 0 : 1
      ..addStatusListener((status) {
        if (status == AnimationStatus.dismissed && mounted) {
          setState(() => _transitionProperty = null);
        }
      });
  }

  @override
  void didUpdateWidget(covariant WhiteboardPropertyShelf oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldFocused = oldWidget.state.focusedStyleProperty;
    final focused = widget.state.focusedStyleProperty;
    if (oldFocused == focused) return;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (focused != null) {
      _transitionProperty = focused;
      _sourceRect = _rectFor(focused);
      final targetCenter = _targetCenterX();
      if (_sourceRect != null && targetCenter != null) {
        _controller.duration = whiteboardPropertyMorphDurationFor(
          _sourceRect!.center.dx - targetCenter,
        );
      }
      if (reducedMotion) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    } else if (oldFocused != null) {
      _transitionProperty = oldFocused;
      if (reducedMotion) {
        _controller.value = 0;
      } else {
        _controller.reverse();
      }
    }
  }

  Rect? _rectFor(WhiteboardStyleProperty property) {
    final shelfBox = _shelfKey.currentContext?.findRenderObject() as RenderBox?;
    final sourceBox = _propertyKeys[property]
        ?.currentContext
        ?.findRenderObject() as RenderBox?;
    if (shelfBox == null || sourceBox == null) return null;
    final origin = sourceBox.localToGlobal(Offset.zero, ancestor: shelfBox);
    return origin & sourceBox.size;
  }

  double? _targetCenterX() {
    final shelfBox = _shelfKey.currentContext?.findRenderObject() as RenderBox?;
    if (shelfBox == null) return null;
    return Directionality.of(context) == TextDirection.ltr
        ? _whiteboardRailPadding + whiteboardFocusedAnchorWidth / 2
        : shelfBox.size.width -
            _whiteboardRailPadding -
            whiteboardFocusedAnchorWidth / 2;
  }

  void _run(VoidCallback action) {
    widget.onBeforeAction();
    action();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final properties = whiteboardStylePropertiesFor(state);
    final focused = state.focusedStyleProperty;
    final validFocused = focused != null &&
        focused != WhiteboardStyleProperty.repeat &&
        properties.contains(focused);
    final activeProperty = validFocused ? focused : _transitionProperty;
    for (final property in properties) {
      _propertyKeys.putIfAbsent(property, () => GlobalKey());
    }

    return SizedBox(
      key: _shelfKey,
      height: 66,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final motion = whiteboardPropertyHandoffFor(_controller.value);
          return LayoutBuilder(
            builder: (context, constraints) {
              final direction = Directionality.of(context);
              final targetCenter = direction == TextDirection.ltr
                  ? _whiteboardRailPadding + whiteboardFocusedAnchorWidth / 2
                  : constraints.maxWidth -
                      _whiteboardRailPadding -
                      whiteboardFocusedAnchorWidth / 2;
              final sourceRect = _sourceRect ??
                  Rect.fromCenter(
                    center: Offset(targetCenter, 33),
                    width: whiteboardFocusedAnchorWidth,
                    height: whiteboardPropertySurfaceHeight,
                  );
              final tokenWidth = lerpDouble(
                sourceRect.width,
                whiteboardFocusedAnchorWidth,
                motion.tokenProgress,
              )!;
              final tokenCenter = lerpDouble(
                sourceRect.center.dx,
                targetCenter,
                motion.tokenProgress,
              )!;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  if (_controller.value < 1)
                    IgnorePointer(
                      ignoring: _controller.value > 0,
                      child: ExcludeSemantics(
                        key: const ValueKey(
                          'whiteboard-property-index-semantics',
                        ),
                        excluding: _controller.value > 0,
                        child: Opacity(
                          opacity: motion.indexOpacity,
                          child: Transform.scale(
                            scale: motion.indexScale,
                            child: _WhiteboardPropertyIndex(
                              key: const ValueKey('whiteboard-property-index'),
                              state: state,
                              properties: properties,
                              propertyKeys: _propertyKeys,
                              onRepeatChanged: (locked) => _run(
                                () => widget.controller.setRepeatTool(locked),
                              ),
                              onTap: (property) => _run(
                                () => widget.controller
                                    .focusStyleProperty(property),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (activeProperty != null && _controller.value > 0)
                    IgnorePointer(
                      ignoring: motion.focusedOpacity < 0.85,
                      child: ExcludeSemantics(
                        key: const ValueKey(
                          'whiteboard-focused-property-semantics',
                        ),
                        excluding: motion.focusedOpacity < 0.98,
                        child: Opacity(
                          opacity: motion.focusedOpacity,
                          child: _FocusedWhiteboardProperty(
                            key: ValueKey(
                              'whiteboard-focused-${activeProperty.name}',
                            ),
                            state: state,
                            property: activeProperty,
                            controller: widget.controller,
                            onBeforeAction: widget.onBeforeAction,
                            showAnchor: _controller.value >= 1,
                          ),
                        ),
                      ),
                    ),
                  if (activeProperty != null &&
                      _controller.value > 0 &&
                      _controller.value < 1)
                    Positioned(
                      top: 7,
                      left: tokenCenter - tokenWidth / 2,
                      child: _WhiteboardPropertyMorphToken(
                        property: activeProperty,
                        state: state,
                        progress: motion.tokenProgress,
                        width: tokenWidth,
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _WhiteboardPropertyIndex extends StatelessWidget {
  final WhiteboardNativeState state;
  final List<WhiteboardStyleProperty> properties;
  final Map<WhiteboardStyleProperty, GlobalKey> propertyKeys;
  final ValueChanged<bool> onRepeatChanged;
  final ValueChanged<WhiteboardStyleProperty> onTap;

  const _WhiteboardPropertyIndex({
    super.key,
    required this.state,
    required this.properties,
    required this.propertyKeys,
    required this.onRepeatChanged,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (properties.isEmpty) {
      return Center(
        child: Text(
          QriibMeetingStrings.of(context).text('No style options'),
          style: TextStyle(
            color: Color(0x99FFFFFF),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return _WhiteboardHorizontalShelf(
      padding: const EdgeInsets.symmetric(
        horizontal: _whiteboardRailPadding,
        vertical: 7,
      ),
      children: [
        for (final property in properties)
          if (property == WhiteboardStyleProperty.repeat)
            _WhiteboardRepeatToggle(
              key: propertyKeys[property],
              value: state.activeToolLocked,
              onChanged: onRepeatChanged,
            )
          else
            _WhiteboardPropertyIndexButton(
              key: ValueKey('whiteboard-property-${property.name}'),
              renderKey: propertyKeys[property]!,
              property: property,
              state: state,
              onTap: () => onTap(property),
            ),
      ],
    );
  }
}

class _WhiteboardRepeatToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _WhiteboardRepeatToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: value,
      label: QriibMeetingStrings.of(context).text('Repeat tool'),
      child: GestureDetector(
        key: const ValueKey('whiteboard-property-repeat-toggle'),
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Container(
          height: whiteboardPropertySurfaceHeight,
          constraints: const BoxConstraints(minWidth: 72),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.105),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.all_inclusive_rounded,
                      color: Colors.white,
                      size: 17,
                    ),
                    SizedBox(width: 3),
                    Text(
                      QriibMeetingStrings.of(context).text('Repeat'),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        height: 1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              AnimatedContainer(
                key: ValueKey(
                  value
                      ? 'whiteboard-repeat-switch-on'
                      : 'whiteboard-repeat-switch-off',
                ),
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOutCubic,
                width: 22,
                height: 12,
                padding: const EdgeInsets.all(2),
                alignment: value
                    ? AlignmentDirectional.centerEnd
                    : AlignmentDirectional.centerStart,
                decoration: BoxDecoration(
                  color: value
                      ? const Color(0xFF4B8CFF)
                      : Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(dimension: 8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WhiteboardPropertyIndexButton extends StatelessWidget {
  final WhiteboardStyleProperty property;
  final WhiteboardNativeState state;
  final VoidCallback onTap;
  final GlobalKey renderKey;

  const _WhiteboardPropertyIndexButton({
    super.key,
    required this.renderKey,
    required this.property,
    required this.state,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isMixed = _isMixed(state, property);
    final label = isMixed ? 'Mixed' : _propertyValueLabel(property, state);
    return SizedBox(
      key: renderKey,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          key: const ValueKey('whiteboard-property-card'),
          height: 52,
          constraints: const BoxConstraints(minWidth: 58),
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.105),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _PropertyIcon(property: property, state: state, size: 19),
              const SizedBox(height: 3),
              Text(
                QriibMeetingStrings.of(context).text(label),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isMixed
                      ? Colors.white.withValues(alpha: 0.62)
                      : Colors.white,
                  fontSize: 9.5,
                  height: 1,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

BoxDecoration _focusedPropertyAnchorDecoration(double progress) {
  final selected = progress.clamp(0.0, 1.0).toDouble();
  return BoxDecoration(
    color: Color.lerp(
      Colors.white.withValues(alpha: 0.105),
      const Color(0x214980FF),
      selected,
    ),
    border: Border.all(
      color: Color.lerp(
        Colors.transparent,
        const Color(0xFF4B8CFF),
        selected,
      )!,
      width: 1.7 * selected,
    ),
    borderRadius: BorderRadius.circular(15),
  );
}

class _FocusedPropertyAnchorContent extends StatelessWidget {
  final WhiteboardStyleProperty property;
  final WhiteboardNativeState state;
  final Key? backKey;

  const _FocusedPropertyAnchorContent({
    required this.property,
    required this.state,
    this.backKey,
  });

  @override
  Widget build(BuildContext context) {
    final backIcon = Directionality.of(context) == TextDirection.ltr
        ? Icons.chevron_left_rounded
        : Icons.chevron_right_rounded;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          backIcon,
          key: backKey,
          color: Colors.white,
          size: 16,
        ),
        const SizedBox(width: 3),
        _PropertyIcon(property: property, state: state, size: 19),
      ],
    );
  }
}

class _WhiteboardPropertyMorphToken extends StatelessWidget {
  final WhiteboardStyleProperty property;
  final WhiteboardNativeState state;
  final double progress;
  final double width;

  const _WhiteboardPropertyMorphToken({
    required this.property,
    required this.state,
    required this.progress,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    final selected = Curves.easeOutCubic.transform(progress);
    return IgnorePointer(
      child: Container(
        key: const ValueKey('whiteboard-property-morph-token'),
        width: width,
        height: whiteboardPropertySurfaceHeight,
        decoration: _focusedPropertyAnchorDecoration(selected),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: 1 - selected,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _PropertyIcon(property: property, state: state, size: 19),
                  const SizedBox(height: 3),
                  Text(
                    QriibMeetingStrings.of(context).text(
                        _isMixed(state, property)
                            ? 'Mixed'
                            : _propertyValueLabel(property, state)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      height: 1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Opacity(
              opacity: selected,
              child: _FocusedPropertyAnchorContent(
                property: property,
                state: state,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusedWhiteboardProperty extends StatelessWidget {
  final WhiteboardNativeState state;
  final WhiteboardStyleProperty property;
  final WhiteboardNativeBridgeController controller;
  final VoidCallback onBeforeAction;
  final bool showAnchor;

  const _FocusedWhiteboardProperty({
    super.key,
    required this.state,
    required this.property,
    required this.controller,
    required this.onBeforeAction,
    required this.showAnchor,
  });

  void _run(VoidCallback action) {
    onBeforeAction();
    action();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: _whiteboardRailPadding,
        vertical: 7,
      ),
      child: Row(
        children: [
          Opacity(
            key: const ValueKey(
              'whiteboard-focused-property-anchor-visibility',
            ),
            opacity: showAnchor ? 1 : 0,
            child: IgnorePointer(
              key: const ValueKey(
                'whiteboard-focused-property-anchor-pointer',
              ),
              ignoring: !showAnchor,
              child: ExcludeSemantics(
                excluding: !showAnchor,
                child: GestureDetector(
                  key: const ValueKey('whiteboard-focused-property-anchor'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _run(controller.showStylePropertyIndex),
                  child: Container(
                    key: const ValueKey(
                      'whiteboard-focused-property-surface',
                    ),
                    width: whiteboardFocusedAnchorWidth,
                    height: whiteboardPropertySurfaceHeight,
                    decoration: _focusedPropertyAnchorDecoration(1),
                    child: _FocusedPropertyAnchorContent(
                      property: property,
                      state: state,
                      backKey: const ValueKey(
                        'whiteboard-focused-property-back',
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            key: const ValueKey('whiteboard-property-divider'),
            width: 1,
            height: 32,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            color: Colors.white.withValues(alpha: 0.13),
          ),
          Expanded(
            child: KeyedSubtree(
              key: const ValueKey('whiteboard-focused-values'),
              child: _WhiteboardHorizontalShelf(
                padding: EdgeInsets.zero,
                children: _valueChoices(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _valueChoices() {
    final mixed = _isMixed(state, property);
    switch (property) {
      case WhiteboardStyleProperty.shape:
        final selectedTypes = state.selectedElementTypes.toSet();
        final selectedShape = _shapeToolForStyleContext(state);
        final linear = state.hasSelection
            ? selectedTypes.isNotEmpty &&
                selectedTypes.every(const {'line', 'arrow'}.contains)
            : state.activeTool == WhiteboardNativeTool.line ||
                state.activeTool == WhiteboardNativeTool.arrow;
        final shapes = linear
            ? const [WhiteboardNativeTool.line, WhiteboardNativeTool.arrow]
            : const [
                WhiteboardNativeTool.rectangle,
                WhiteboardNativeTool.ellipse,
                WhiteboardNativeTool.diamond,
              ];
        return [
          for (final shape in shapes)
            _WhiteboardShelfChoice(
              key: ValueKey('whiteboard-shape-${shape.name}'),
              label: _toolLabel(shape),
              selected: !mixed && selectedShape == shape,
              onTap: () => _run(
                () => state.hasSelection
                    ? controller.setSelectedShape(shape)
                    : controller.selectTool(shape),
              ),
              child: WhiteboardToolGlyph(
                tool: shape,
                color: !mixed && selectedShape == shape
                    ? Colors.black
                    : Colors.white,
                size: 21,
              ),
            ),
        ];
      case WhiteboardStyleProperty.strokeColor:
        return _colorChoices(
          const [
            '#1E1E1E',
            '#E03131',
            '#1971C2',
            '#2F9E44',
            '#F08C00',
            '#9C36B5',
          ],
          state.strokeColor,
          mixed,
          controller.setStrokeColor,
        );
      case WhiteboardStyleProperty.backgroundColor:
        return _colorChoices(
          const [
            'transparent',
            '#FFFFFF',
            '#FFF3BF',
            '#D0EBFF',
            '#EBD3FF',
            '#FFD8A8',
          ],
          state.backgroundColor,
          mixed,
          controller.setBackgroundColor,
        );
      case WhiteboardStyleProperty.strokeWidth:
        return [
          for (final width in const [1, 2, 4])
            _WhiteboardShelfChoice(
              label: switch (width) {
                1 => 'Thin',
                2 => 'Regular',
                _ => 'Bold'
              },
              selected: !mixed && state.strokeWidth == width,
              onTap: () => _run(() => controller.setStrokeWidth(width)),
              child: _StrokeWidthGlyph(
                width: width.toDouble(),
                color: !mixed && state.strokeWidth == width
                    ? Colors.black
                    : Colors.white,
              ),
            ),
        ];
      case WhiteboardStyleProperty.fillStyle:
        return _textChoices<String>(
          const {
            'hachure': 'Hachure',
            'solid': 'Solid',
            'cross-hatch': 'Cross'
          },
          state.fillStyle,
          mixed,
          controller.setFillStyle,
        );
      case WhiteboardStyleProperty.strokeStyle:
        return _textChoices<String>(
          const {'solid': 'Solid', 'dashed': 'Dashed', 'dotted': 'Dotted'},
          state.strokeStyle,
          mixed,
          controller.setStrokeStyle,
        );
      case WhiteboardStyleProperty.roughness:
        return _textChoices<int>(
          const {0: 'Clean', 1: 'Soft', 2: 'Sketchy'},
          state.roughness,
          mixed,
          controller.setRoughness,
        );
      case WhiteboardStyleProperty.roundness:
        return _textChoices<String>(
          const {'sharp': 'Sharp', 'round': 'Round'},
          state.roundness ?? 'sharp',
          mixed,
          controller.setRoundness,
        );
      case WhiteboardStyleProperty.opacity:
        return _textChoices<int>(
          const {40: '40%', 70: '70%', 100: '100%'},
          state.opacity,
          mixed,
          controller.setOpacity,
        );
      case WhiteboardStyleProperty.fontFamily:
        return _textChoices<int>(
          const {1: 'Hand', 2: 'Sans', 3: 'Mono'},
          state.fontFamily,
          mixed,
          controller.setFontFamily,
        );
      case WhiteboardStyleProperty.fontSize:
        return _textChoices<int>(
          const {16: 'Small', 20: 'Regular', 28: 'Large'},
          state.fontSize,
          mixed,
          controller.setFontSize,
        );
      case WhiteboardStyleProperty.textAlign:
        return _textChoices<String>(
          const {'left': 'Left', 'center': 'Center', 'right': 'Right'},
          state.textAlign,
          mixed,
          controller.setTextAlign,
        );
      case WhiteboardStyleProperty.startArrowhead:
        return _nullableTextChoices(
          state.startArrowhead,
          mixed,
          controller.setStartArrowhead,
        );
      case WhiteboardStyleProperty.endArrowhead:
        return _nullableTextChoices(
          state.endArrowhead,
          mixed,
          controller.setEndArrowhead,
        );
      case WhiteboardStyleProperty.repeat:
        return const [];
    }
  }

  List<Widget> _colorChoices(
    List<String> colors,
    String selected,
    bool mixed,
    ValueChanged<String> onSelected,
  ) {
    return [
      for (final color in colors)
        WhiteboardColorChoice(
          key: ValueKey('whiteboard-color-$color'),
          color: color,
          selected: !mixed && color.toLowerCase() == selected.toLowerCase(),
          onTap: () => _run(() => onSelected(color)),
        ),
    ];
  }

  List<Widget> _textChoices<T>(
    Map<T, String> choices,
    T selected,
    bool mixed,
    ValueChanged<T> onSelected,
  ) {
    return [
      for (final entry in choices.entries)
        _WhiteboardShelfChoice(
          label: entry.value,
          selected: !mixed && entry.key == selected,
          onTap: () => _run(() => onSelected(entry.key)),
        ),
    ];
  }

  List<Widget> _nullableTextChoices(
    String? selected,
    bool mixed,
    ValueChanged<String?> onSelected,
  ) {
    const choices = <(String?, String)>[
      (null, 'None'),
      ('arrow', 'Arrow'),
      ('triangle', 'Triangle'),
      ('dot', 'Dot'),
      ('bar', 'Bar'),
    ];
    return [
      for (final choice in choices)
        _WhiteboardShelfChoice(
          label: choice.$2,
          selected: !mixed && choice.$1 == selected,
          onTap: () => _run(() => onSelected(choice.$1)),
        ),
    ];
  }
}

class _WhiteboardHorizontalShelf extends StatefulWidget {
  final EdgeInsets padding;
  final List<Widget> children;

  const _WhiteboardHorizontalShelf({
    required this.padding,
    required this.children,
  });

  @override
  State<_WhiteboardHorizontalShelf> createState() =>
      _WhiteboardHorizontalShelfState();
}

class _WhiteboardHorizontalShelfState
    extends State<_WhiteboardHorizontalShelf> {
  final ScrollController _controller = ScrollController();
  WhiteboardShelfOverflow _overflow = const WhiteboardShelfOverflow(
    leading: false,
    trailing: false,
  );
  bool _overflowUpdateScheduled = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_updateOverflow);
    _scheduleOverflowUpdate();
  }

  @override
  void didUpdateWidget(covariant _WhiteboardHorizontalShelf oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleOverflowUpdate();
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_updateOverflow)
      ..dispose();
    super.dispose();
  }

  void _scheduleOverflowUpdate() {
    if (_overflowUpdateScheduled) return;
    _overflowUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _overflowUpdateScheduled = false;
      if (mounted) _updateOverflow();
    });
  }

  void _updateOverflow() {
    if (!_controller.hasClients || !_controller.position.hasContentDimensions) {
      return;
    }
    final next = whiteboardShelfOverflowFor(
      extentBefore: _controller.position.extentBefore,
      extentAfter: _controller.position.extentAfter,
    );
    if (next == _overflow) return;
    setState(() => _overflow = next);
  }

  LinearGradient _edgeMaskGradient() {
    if (_overflow.leading && _overflow.trailing) {
      return const LinearGradient(
        begin: AlignmentDirectional.centerStart,
        end: AlignmentDirectional.centerEnd,
        colors: [
          Colors.transparent,
          Colors.black,
          Colors.black,
          Colors.transparent,
        ],
        stops: [0, 0.08, 0.92, 1],
      );
    }
    if (_overflow.leading) {
      return const LinearGradient(
        begin: AlignmentDirectional.centerStart,
        end: AlignmentDirectional.centerEnd,
        colors: [Colors.transparent, Colors.black, Colors.black],
        stops: [0, 0.08, 1],
      );
    }
    return const LinearGradient(
      begin: AlignmentDirectional.centerStart,
      end: AlignmentDirectional.centerEnd,
      colors: [Colors.black, Colors.black, Colors.transparent],
      stops: [0, 0.92, 1],
    );
  }

  @override
  Widget build(BuildContext context) {
    _scheduleOverflowUpdate();
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = math.max(
          0.0,
          constraints.maxWidth - widget.padding.horizontal,
        );
        double minimumExtentFor(Widget child) {
          if (child is WhiteboardColorChoice) {
            return whiteboardPropertySurfaceHeight;
          }
          if (child is _WhiteboardRepeatToggle) return 72;
          return 58;
        }

        final minimumContentWidth = widget.children.fold<double>(
          0,
          (sum, child) => sum + minimumExtentFor(child),
        );
        final gaps = math.max(0, widget.children.length - 1) * 7.0;
        final fits = minimumContentWidth + gaps <= availableWidth;
        if (fits) {
          if (_overflow.hasOverflow) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _overflow.hasOverflow) {
                setState(() {
                  _overflow = const WhiteboardShelfOverflow(
                    leading: false,
                    trailing: false,
                  );
                });
              }
            });
          }
          return Padding(
            padding: widget.padding,
            child: Row(
              children: [
                for (var index = 0;
                    index < widget.children.length;
                    index++) ...[
                  if (index > 0) const SizedBox(width: 7),
                  Expanded(child: widget.children[index]),
                ],
              ],
            ),
          );
        }
        final scrollView = SingleChildScrollView(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          physics: _overflow.hasOverflow
              ? const BouncingScrollPhysics()
              : const NeverScrollableScrollPhysics(),
          padding: widget.padding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var index = 0; index < widget.children.length; index++) ...[
                if (index > 0) const SizedBox(width: 7),
                widget.children[index],
              ],
            ],
          ),
        );
        if (!_overflow.hasOverflow) return scrollView;
        return ShaderMask(
          key: const ValueKey('whiteboard-shelf-edge-mask'),
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) => _edgeMaskGradient().createShader(
            bounds,
            textDirection: Directionality.of(context),
          ),
          child: scrollView,
        );
      },
    );
  }
}

class WhiteboardColorChoice extends StatelessWidget {
  final String color;
  final bool selected;
  final VoidCallback onTap;

  const WhiteboardColorChoice({
    super.key,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final transparent = color == 'transparent';
    final value = parseWhiteboardColor(color);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox.square(
        dimension: whiteboardPropertySurfaceHeight,
        child: Center(
          child: Container(
            width: selected ? 36 : 30,
            height: selected ? 36 : 30,
            padding: EdgeInsets.all(selected ? 3 : 1.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? const Color(0xFF050505) : Colors.transparent,
            ),
            child: Container(
              padding: EdgeInsets.all(selected ? 3 : 0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.transparent,
                border: Border.all(
                  color: selected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.28),
                  width: selected ? 2.4 : 1.5,
                ),
              ),
              child: DecoratedBox(
                key: const ValueKey('whiteboard-color-orb-center'),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: transparent ? Colors.transparent : value,
                ),
                child: transparent
                    ? const Icon(
                        Icons.block_rounded,
                        color: Colors.white70,
                        size: 17,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WhiteboardShelfChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? child;

  const _WhiteboardShelfChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('whiteboard-contained-value-card'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        height: whiteboardPropertySurfaceHeight,
        constraints: const BoxConstraints(minWidth: 54),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color:
              selected ? Colors.white : Colors.white.withValues(alpha: 0.105),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: child ??
              Text(
                QriibMeetingStrings.of(context).text(label),
                style: TextStyle(
                  color: selected ? Colors.black : Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
        ),
      ),
    );
  }
}

class _PropertyIcon extends StatelessWidget {
  final WhiteboardStyleProperty property;
  final WhiteboardNativeState state;
  final double size;

  const _PropertyIcon({
    required this.property,
    required this.state,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    if (property == WhiteboardStyleProperty.strokeColor ||
        property == WhiteboardStyleProperty.backgroundColor) {
      final color = property == WhiteboardStyleProperty.strokeColor
          ? state.strokeColor
          : state.backgroundColor;
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: parseWhiteboardColor(color),
          border: Border.all(color: Colors.white.withValues(alpha: 0.38)),
        ),
      );
    }
    if (property == WhiteboardStyleProperty.shape) {
      return WhiteboardToolGlyph(
        tool: _shapeToolForStyleContext(state),
        color: Colors.white,
        size: size,
      );
    }
    return Icon(_propertyIcon(property), color: Colors.white, size: size);
  }
}

class _StrokeWidthGlyph extends StatelessWidget {
  final double width;
  final Color color;

  const _StrokeWidthGlyph({required this.width, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 18,
      child: Center(
        child: Container(
          height: width,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ),
    );
  }
}

bool _isMixed(WhiteboardNativeState state, WhiteboardStyleProperty property) {
  final key = switch (property) {
    WhiteboardStyleProperty.strokeColor => 'strokeColor',
    WhiteboardStyleProperty.backgroundColor => 'backgroundColor',
    WhiteboardStyleProperty.strokeWidth => 'strokeWidth',
    WhiteboardStyleProperty.fillStyle => 'fillStyle',
    WhiteboardStyleProperty.strokeStyle => 'strokeStyle',
    WhiteboardStyleProperty.roughness => 'roughness',
    WhiteboardStyleProperty.roundness => 'roundness',
    WhiteboardStyleProperty.opacity => 'opacity',
    WhiteboardStyleProperty.fontFamily => 'fontFamily',
    WhiteboardStyleProperty.fontSize => 'fontSize',
    WhiteboardStyleProperty.textAlign => 'textAlign',
    WhiteboardStyleProperty.startArrowhead => 'startArrowhead',
    WhiteboardStyleProperty.endArrowhead => 'endArrowhead',
    WhiteboardStyleProperty.shape || WhiteboardStyleProperty.repeat => '',
  };
  if (property == WhiteboardStyleProperty.shape && state.hasSelection) {
    return state.selectedElementTypes.toSet().length > 1;
  }
  return key.isNotEmpty && state.mixedStyleProperties.contains(key);
}

String _propertyValueLabel(
  WhiteboardStyleProperty property,
  WhiteboardNativeState state,
) {
  return switch (property) {
    WhiteboardStyleProperty.shape =>
      _toolLabel(_shapeToolForStyleContext(state)),
    WhiteboardStyleProperty.strokeColor => 'Stroke',
    WhiteboardStyleProperty.backgroundColor => 'Fill',
    WhiteboardStyleProperty.strokeWidth => '${state.strokeWidth} pt',
    WhiteboardStyleProperty.fillStyle => switch (state.fillStyle) {
        'cross-hatch' => 'Cross',
        'solid' => 'Solid',
        _ => 'Hachure',
      },
    WhiteboardStyleProperty.strokeStyle => switch (state.strokeStyle) {
        'dashed' => 'Dashed',
        'dotted' => 'Dotted',
        _ => 'Solid',
      },
    WhiteboardStyleProperty.roughness => switch (state.roughness) {
        0 => 'Clean',
        2 => 'Sketchy',
        _ => 'Soft',
      },
    WhiteboardStyleProperty.roundness =>
      state.roundness == 'round' ? 'Round' : 'Sharp',
    WhiteboardStyleProperty.opacity => '${state.opacity}%',
    WhiteboardStyleProperty.fontFamily => switch (state.fontFamily) {
        2 => 'Sans',
        3 => 'Mono',
        _ => 'Hand',
      },
    WhiteboardStyleProperty.fontSize => '${state.fontSize}',
    WhiteboardStyleProperty.textAlign => switch (state.textAlign) {
        'center' => 'Center',
        'right' => 'Right',
        _ => 'Left',
      },
    WhiteboardStyleProperty.startArrowhead => state.startArrowhead ?? 'None',
    WhiteboardStyleProperty.endArrowhead => state.endArrowhead ?? 'None',
    WhiteboardStyleProperty.repeat => state.activeToolLocked ? 'On' : 'Off',
  };
}

WhiteboardNativeTool? _shapeToolForElementType(String type) {
  return switch (type) {
    'rectangle' => WhiteboardNativeTool.rectangle,
    'diamond' => WhiteboardNativeTool.diamond,
    'ellipse' => WhiteboardNativeTool.ellipse,
    'arrow' => WhiteboardNativeTool.arrow,
    'line' => WhiteboardNativeTool.line,
    _ => null,
  };
}

WhiteboardNativeTool _shapeToolForStyleContext(WhiteboardNativeState state) {
  if (!state.hasSelection) return state.selectedShapeTool;
  final types = state.selectedElementTypes.toSet();
  if (types.length != 1) return state.selectedShapeTool;
  return _shapeToolForElementType(types.single) ?? state.selectedShapeTool;
}

IconData _propertyIcon(WhiteboardStyleProperty property) {
  return switch (property) {
    WhiteboardStyleProperty.shape => Icons.category_rounded,
    WhiteboardStyleProperty.strokeColor => Icons.border_color_rounded,
    WhiteboardStyleProperty.backgroundColor => Icons.format_color_fill_rounded,
    WhiteboardStyleProperty.strokeWidth => Icons.line_weight_rounded,
    WhiteboardStyleProperty.fillStyle => Icons.texture_rounded,
    WhiteboardStyleProperty.strokeStyle => Icons.more_horiz_rounded,
    WhiteboardStyleProperty.roughness => Icons.gesture_rounded,
    WhiteboardStyleProperty.roundness => Icons.rounded_corner_rounded,
    WhiteboardStyleProperty.opacity => Icons.opacity_rounded,
    WhiteboardStyleProperty.fontFamily => Icons.font_download_rounded,
    WhiteboardStyleProperty.fontSize => Icons.format_size_rounded,
    WhiteboardStyleProperty.textAlign => Icons.format_align_center_rounded,
    WhiteboardStyleProperty.startArrowhead => Icons.first_page_rounded,
    WhiteboardStyleProperty.endArrowhead => Icons.last_page_rounded,
    WhiteboardStyleProperty.repeat => Icons.all_inclusive_rounded,
  };
}

String _toolLabel(WhiteboardNativeTool tool) {
  return switch (tool) {
    WhiteboardNativeTool.rectangle => 'Rectangle',
    WhiteboardNativeTool.diamond => 'Diamond',
    WhiteboardNativeTool.ellipse => 'Ellipse',
    WhiteboardNativeTool.arrow => 'Arrow',
    WhiteboardNativeTool.line => 'Line',
    _ => tool.name,
  };
}

class WhiteboardDockToolButton extends StatelessWidget {
  final String tooltip;
  final IconData? icon;
  final WhiteboardNativeTool? tool;
  final VoidCallback onTap;
  final bool isActive;
  final bool isLocked;
  final bool isDestructive;
  final bool hasProperties;
  final bool isPropertyShelfOpen;
  final WhiteboardMaterialSignature? signature;

  const WhiteboardDockToolButton({
    super.key,
    required this.tooltip,
    this.icon,
    this.tool,
    required this.onTap,
    this.isActive = false,
    this.isLocked = false,
    this.isDestructive = false,
    this.hasProperties = false,
    this.isPropertyShelfOpen = false,
    this.signature,
  }) : assert(icon != null || tool != null);

  @override
  Widget build(BuildContext context) {
    final foreground = isDestructive
        ? const Color(0xFFFF6B72).withValues(alpha: isLocked ? 0.32 : 1)
        : isActive
            ? Colors.black
            : Colors.white;
    final content = Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        if (signature != null)
          const CustomPaint(
            size: Size.square(whiteboardDockTouchTarget),
            painter: WhiteboardSignedToolBackgroundPainter(
              color: Colors.white,
            ),
          )
        else
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: whiteboardDockTouchTarget,
            height: whiteboardDockTouchTarget,
            decoration: BoxDecoration(
              color: isActive
                  ? Colors.white
                  : isDestructive
                      ? const Color(0xFF2B1013)
                          .withValues(alpha: isLocked ? 0.42 : 1)
                      : Colors.white.withValues(alpha: isLocked ? 0.055 : 0.12),
              borderRadius: BorderRadius.circular(
                isActive ? 15 : whiteboardDockTouchTarget / 2,
              ),
            ),
          ),
        Opacity(
          opacity: isLocked ? 0.32 : 1,
          child: tool == null
              ? Icon(icon, color: foreground, size: 22)
              : WhiteboardToolGlyph(
                  tool: tool!,
                  color: foreground,
                  size: 22,
                ),
        ),
        if (signature case final signature?)
          Positioned(
            key: const ValueKey('whiteboard-style-signature'),
            left: 1,
            top: 1,
            child: CustomPaint(
              key: const ValueKey('whiteboard-style-signature-paint'),
              size: const Size.square(14),
              painter: WhiteboardMaterialSignaturePainter(
                strokeColor: signature.strokeColor,
                fillColor: signature.fillColor,
                strokeWidth: signature.strokeWidth,
                opacity: signature.opacity,
              ),
            ),
          ),
        if (hasProperties && isActive && !isLocked)
          Positioned(
            key: const ValueKey('whiteboard-property-affordance'),
            top: -10,
            left: 0,
            right: 0,
            child: Icon(
              key: const ValueKey('whiteboard-property-chevron'),
              isPropertyShelfOpen
                  ? Icons.keyboard_arrow_down_rounded
                  : Icons.keyboard_arrow_up_rounded,
              size: 15,
              color: Colors.white.withValues(alpha: 0.78),
            ),
          ),
      ],
    );

    return Tooltip(
      message: QriibMeetingStrings.of(context).text(tooltip),
      child: Semantics(
        button: true,
        enabled: !isLocked,
        selected: isActive,
        label: QriibMeetingStrings.of(context).text(tooltip),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: isLocked ? null : onTap,
          child: SizedBox.square(
            dimension: whiteboardDockTouchTarget,
            child: content,
          ),
        ),
      ),
    );
  }
}

class WhiteboardMaterialSignature {
  final Color strokeColor;
  final Color fillColor;
  final int strokeWidth;
  final int opacity;

  const WhiteboardMaterialSignature({
    required this.strokeColor,
    required this.fillColor,
    required this.strokeWidth,
    required this.opacity,
  });

  factory WhiteboardMaterialSignature.fromState(WhiteboardNativeState state) {
    return WhiteboardMaterialSignature(
      strokeColor: parseWhiteboardColor(state.strokeColor),
      fillColor: parseWhiteboardColor(state.backgroundColor),
      strokeWidth: state.strokeWidth,
      opacity: state.opacity,
    );
  }
}

class WhiteboardSignedToolBackgroundPainter extends CustomPainter {
  final Color color;

  const WhiteboardSignedToolBackgroundPainter({required this.color});

  Path pathForSize(Size size) {
    final button = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(math.min(15, size.shortestSide * 0.34)),
        ),
      );
    final cutout = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(
            size.width * (8 / 48),
            size.height * (8 / 48),
          ),
          radius: size.shortestSide * (10.2 / 48),
        ),
      );
    return Path.combine(PathOperation.difference, button, cutout);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      pathForSize(size),
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(
    covariant WhiteboardSignedToolBackgroundPainter oldDelegate,
  ) {
    return oldDelegate.color != color;
  }
}

class WhiteboardMaterialSignaturePainter extends CustomPainter {
  final Color strokeColor;
  final Color fillColor;
  final int strokeWidth;
  final int opacity;

  const WhiteboardMaterialSignaturePainter({
    required this.strokeColor,
    required this.fillColor,
    required this.strokeWidth,
    required this.opacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final alpha = opacity.clamp(0, 100) / 100;
    final effectiveFill = fillColor == Colors.transparent
        ? const Color(0xFFB9BDC5).withValues(alpha: 0.22)
        : fillColor.withValues(alpha: alpha);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = effectiveFill
        ..style = PaintingStyle.fill,
    );
    final width = switch (strokeWidth.clamp(1, 4)) {
      1 => 1.7,
      2 => 2.3,
      3 => 2.9,
      _ => 3.4,
    };
    canvas.drawCircle(
      center,
      math.max(0, radius - width / 2).toDouble(),
      Paint()
        ..color = strokeColor.withValues(alpha: alpha)
        ..strokeWidth = width
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant WhiteboardMaterialSignaturePainter oldDelegate) {
    return oldDelegate.strokeColor != strokeColor ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.opacity != opacity;
  }
}

class WhiteboardToolGlyph extends StatelessWidget {
  final WhiteboardNativeTool tool;
  final Color color;
  final double size;

  const WhiteboardToolGlyph({
    super.key,
    required this.tool,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    if (tool == WhiteboardNativeTool.diamond) {
      return CustomPaint(
        size: Size.square(size * 0.82),
        painter: _WhiteboardDiamondPainter(color),
      );
    }
    return Icon(_iconForTool(tool), color: color, size: size);
  }
}

IconData _iconForTool(WhiteboardNativeTool tool) {
  return switch (tool) {
    WhiteboardNativeTool.hand => Icons.pan_tool_alt_rounded,
    WhiteboardNativeTool.selection => Icons.near_me_rounded,
    WhiteboardNativeTool.pen => Icons.draw_rounded,
    WhiteboardNativeTool.rectangle => Icons.crop_square_rounded,
    WhiteboardNativeTool.diamond => Icons.crop_square_rounded,
    WhiteboardNativeTool.ellipse => Icons.circle_outlined,
    WhiteboardNativeTool.arrow => Icons.arrow_forward_rounded,
    WhiteboardNativeTool.line => Icons.horizontal_rule_rounded,
    WhiteboardNativeTool.text => Icons.text_fields_rounded,
    WhiteboardNativeTool.laser => Icons.flashlight_on_rounded,
    WhiteboardNativeTool.eraser => FluentIcons.eraser_24_filled,
  };
}

class _WhiteboardDiamondPainter extends CustomPainter {
  final Color color;

  const _WhiteboardDiamondPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, size.height * 0.08)
      ..lineTo(size.width * 0.92, size.height / 2)
      ..lineTo(size.width / 2, size.height * 0.92)
      ..lineTo(size.width * 0.08, size.height / 2)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = math.max(1.8, size.shortestSide * 0.095)
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _WhiteboardDiamondPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// Unified floating dock controls for the Whiteboard, combining CreationRail, SelectionRail, and PropertyShelf.
class WhiteboardDockControls extends StatelessWidget {
  final WhiteboardNativeBridgeController controller;

  const WhiteboardDockControls({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final isSelectionMode = state.hasSelection;
        final isStyleOpen = state.activePanel == WhiteboardNativePanel.style;

        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isStyleOpen) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xF21C1E26),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    padding:
                        const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                    child: WhiteboardPropertyShelf(
                      state: state,
                      controller: controller,
                      onBeforeAction: () {},
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xF21C1E26),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.38),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: isSelectionMode
                      ? WhiteboardSelectionRail(
                          state: state,
                          onClose: () => controller.clearSelection(),
                          onStyle: () => controller
                              .togglePanel(WhiteboardNativePanel.style),
                          onDuplicate: () => controller.duplicateSelection(),
                          onArrange: () => controller.changeLayer(
                              WhiteboardNativeLayerCommand.bringForward),
                          onMore: () => controller
                              .togglePanel(WhiteboardNativePanel.style),
                          onDelete: () => controller.deleteSelection(),
                        )
                      : WhiteboardCreationRail(
                          state: state,
                          onToolTap: (tool) {
                            if (state.activeTool == tool &&
                                state.canOpenStylePanel) {
                              controller
                                  .togglePanel(WhiteboardNativePanel.style);
                              return;
                            }
                            controller.selectTool(tool);
                          },
                          onMoreTap: () => controller
                              .togglePanel(WhiteboardNativePanel.style),
                          onLaserTap: () => controller.selectTool(
                            state.canEdit
                                ? WhiteboardNativeTool.selection
                                : WhiteboardNativeTool.hand,
                          ),
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
