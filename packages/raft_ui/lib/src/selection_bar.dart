import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design_primitives.dart';
import 'icons.dart';
import 'localization.dart';
import 'raft/button.dart';
import 'raft/fit_toolbar.dart';
import 'popover_anchor.dart';
import 'raft/ui_tokens.dart';
import 'recipes/recipe_runtime.dart' show CssNum, RaftSlotStyle;
import 'system_inset.dart';
import 'theme.dart';
import 'token_geometry.dart';
import 'tokens/tokens.dart';

const int raftSelectionBarSecondaryStep = 20;
const int raftSelectionBarLabelStep = 30;
const int raftSelectionBarMoreStep = 40;

@immutable
class RaftSelectionBarAction {
  const RaftSelectionBarAction({
    required this.id,
    required this.label,
    required this.glyph,
    this.onPressed,
    this.onOpen,
    this.menuEntries,
    this.menu = false,
    this.secondary = false,
    this.enabled = true,
    this.moreEntries = const [],
    this.popover,
  });

  final String id;

  final String label;
  final RaftGlyph glyph;

  final VoidCallback? onPressed;

  final void Function(BuildContext anchor)? onOpen;

  final List<RaftMenuEntry>? menuEntries;

  final Widget Function(BuildContext context, VoidCallback close)? popover;

  final bool menu;

  final bool secondary;
  final bool enabled;

  final List<RaftMenuEntry> moreEntries;
}

class RaftSelectionBarDock extends StatelessWidget {
  const RaftSelectionBarDock({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    child: Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 12 + raftBottomInset(context)),
      child: Center(child: child),
    ),
  );
}

class RaftSelectionBar extends StatelessWidget {
  const RaftSelectionBar({
    super.key,
    required this.count,
    required this.semanticLabel,
    required this.actions,
    required this.onClear,
    this.clearLabel,
    this.moreLabel,
  });

  final int count;

  final String semanticLabel;
  final List<RaftSelectionBarAction> actions;
  final VoidCallback onClear;

  final String? clearLabel, moreLabel;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final desktop = t.desktop;
    final air = desktop ? RaftDesktopMetrics.headerAir : RaftLight.headerAir;
    final height = desktop
        ? RaftDesktopMetrics.headerHeight
        : RaftLight.headerHeight;
    final clear = clearLabel ?? raftText(context, 'Clear selection (Esc)');
    final more = moreLabel ?? raftText(context, 'More');
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onClear},
      child: DecoratedBox(
        key: const ValueKey('selection-bar'),
        decoration: BoxDecoration(
          color: t.popover,
          borderRadius: t.corner('radius.container', fallback: 10),
          boxShadow: [
            for (final layer in t.shadowLayers('shadow.float').reversed)
              if (!layer.inset) layer.toBoxShadow(),
            BoxShadow(color: t.colors['line-seam']!, spreadRadius: 1),
          ],
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: air),
              child: RaftFitToolbar(
                shrinkWrap: true,
                semanticLabel: semanticLabel,
                gap: desktop ? 4 : 0,
                children: [
                  RaftFitGroup(
                    firstLine: true,
                    items: [
                      _BarCount(count: count),
                      for (final action in actions) _BarAction(action),
                      _BarMore(label: more),
                      _BarClose(label: clear, onPressed: onClear),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

({double size, double radius, double square}) _bar(RaftTokens t) => t.desktop
    ? (
        size: RaftDesktopMetrics.barButtonSize,
        radius: RaftDesktopMetrics.controlRadius,
        square: RaftDesktopMetrics.controlHeight,
      )
    : (
        size: RaftLight.barButtonSize,
        radius: RaftLight.barButtonRadius,
        square: RaftLight.barButtonSize,
      );

RaftSlotStyle _barStyle(
  RaftSlotStyle style, {
  required double radius,
  double? left,
  double? right,
}) => style.copyWith(
  properties: {
    ...style.properties,
    if (left != null) 'padding-left': CssNum(left, 'px'),
    if (right != null) 'padding-right': CssNum(right, 'px'),
    for (final corner in const [
      'top-left',
      'top-right',
      'bottom-left',
      'bottom-right',
    ])
      'border-$corner-radius': CssNum(radius, 'px'),
  },
);

class _BarCount extends RaftFitItem {
  const _BarCount({required this.count});
  final int count;

  @override
  Widget buildForm(
    BuildContext context,
    RaftFitForm form, {
    required bool probe,
    List<RaftMenuEntry> moreEntries = const [],
  }) {
    final t = RaftTokens.of(context);
    final template = raftText(context, '{number} selected');
    final at = template.indexOf('{number}');
    final before = at < 0 ? template : template.substring(0, at);
    final after = at < 0 ? '' : template.substring(at + '{number}'.length);
    final style = t
        .scale(
          RaftTypeScale.callout,
          weight: FontWeight.w700,
          color: t.ui.foreground,
        )
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final text = Text.rich(
      key: probe ? null : const ValueKey('selection-bar-count'),
      TextSpan(
        style: style,
        children: [
          TextSpan(text: before),
          if (at >= 0)
            TextSpan(
              text: '$count',
              style: TextStyle(fontFamily: t.monoFont),
            ),
          TextSpan(text: after),
        ],
      ),
      maxLines: 1,
      softWrap: false,
    );
    return Padding(
      padding: EdgeInsetsDirectional.only(start: 8, end: t.desktop ? 8 : 0),
      child: Semantics(
        container: true,
        liveRegion: true,
        label: template.replaceAll('{number}', '$count'),
        child: ExcludeSemantics(child: text),
      ),
    );
  }
}

class _BarAction extends RaftFitItem {
  _BarAction(this.action)
    : super(
        labelOrder: raftSelectionBarLabelStep,
        moreOrder: action.secondary
            ? raftSelectionBarSecondaryStep
            : raftSelectionBarMoreStep,
        moreItem: _moreEntries(action),
      );
  final RaftSelectionBarAction action;

  static List<RaftMenuEntry> _moreEntries(RaftSelectionBarAction a) {
    if (a.moreEntries.isNotEmpty) return a.moreEntries;
    final entries = a.menuEntries;
    if (entries != null) return entries;
    if (a.menu || a.onOpen != null || a.popover != null) return const [];
    return [
      RaftMenuEntry(
        label: a.label,
        glyph: a.glyph,
        onPressed: a.enabled ? a.onPressed : null,
      ),
    ];
  }

  @override
  bool get hasLabelForm => true;

  @override
  Widget buildForm(
    BuildContext context,
    RaftFitForm form, {
    required bool probe,
    List<RaftMenuEntry> moreEntries = const [],
  }) {
    final t = RaftTokens.of(context);
    final bar = _bar(t);
    final hasMenu =
        action.menu ||
        action.menuEntries != null ||
        action.onOpen != null ||
        action.popover != null;
    final showLabel = t.desktop && form == RaftFitForm.full;

    Widget button(FocusNode? focusNode, VoidCallback? press) => RaftButton(
      key: probe || action.menuEntries != null
          ? null
          : ValueKey('selection-bar-action-${action.id}'),
      uiVariant: RaftButtonVariant.ghost,
      uiSize: RaftButtonSize.md,
      glyph: action.glyph,
      label: showLabel ? action.label : '',
      semanticLabel: action.label,
      tooltip: !probe && t.desktop && !showLabel ? action.label : null,
      trailingGlyph: showLabel && hasMenu ? RaftGlyph.chevronDown : null,
      iconInlineStart: false,
      focusNode: focusNode,
      disabled: !action.enabled,
      onPressed: action.enabled ? press : null,
      physicalHeight: bar.size,
      visualWidth: showLabel ? null : bar.square,
      styleBuilder: (context, state, style) => _barStyle(
        style,
        radius: bar.radius,
        left: showLabel ? 10 : 0,
        right: showLabel ? (hasMenu ? 10 : 12) : 0,
      ),
    );

    final entries = action.menuEntries;
    if (probe) return button(null, () {});
    if (entries != null) {
      return RaftDropdownMenu(
        key: ValueKey('selection-bar-action-${action.id}'),
        label: action.label,
        entries: entries,
        side: RaftDropdownSide.top,
        align: RaftDropdownAlign.start,
        sideOffset: 8,
        enabled: action.enabled,
        triggerBuilder: (context, focusNode, press) => button(focusNode, press),
      );
    }
    if (action.popover != null) {
      return _BarPopover(popover: action.popover!, button: button);
    }
    return Builder(
      builder: (anchor) => button(
        null,
        () => action.onOpen != null
            ? action.onOpen!(anchor)
            : action.onPressed?.call(),
      ),
    );
  }
}

class _BarPopover extends StatefulWidget {
  const _BarPopover({required this.popover, required this.button});
  final Widget Function(BuildContext context, VoidCallback close) popover;
  final Widget Function(FocusNode? focusNode, VoidCallback? press) button;

  @override
  State<_BarPopover> createState() => _BarPopoverState();
}

class _BarPopoverState extends State<_BarPopover> {
  final _menu = MenuController();
  final _anchor = GlobalKey();
  final _focus = FocusNode(debugLabel: 'selection-bar-popover');

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RaftPopoverAnchor(
    controller: _menu,
    anchorKey: _anchor,
    childFocusNode: _focus,
    gap: 8,
    collisionPadding: 8,
    popup: Builder(builder: (context) => widget.popover(context, _menu.close)),
    builder: (context, controller, child) => KeyedSubtree(
      key: _anchor,
      child: widget.button(
        _focus,
        () => controller.isOpen ? controller.close() : controller.open(),
      ),
    ),
  );
}

class _BarMore extends RaftFitItem {
  const _BarMore({required this.label});
  final String label;

  @override
  bool get isMore => true;

  @override
  Widget buildForm(
    BuildContext context,
    RaftFitForm form, {
    required bool probe,
    List<RaftMenuEntry> moreEntries = const [],
  }) {
    final t = RaftTokens.of(context);
    final bar = _bar(t);
    Widget trigger(FocusNode? focusNode, VoidCallback? press) => RaftButton(
      uiVariant: RaftButtonVariant.ghost,
      uiSize: RaftButtonSize.iconMd,
      glyph: RaftGlyph.ellipsis,
      semanticLabel: label,
      tooltip: probe ? null : label,
      focusNode: focusNode,
      onPressed: press ?? () {},
      physicalHeight: bar.size,
      visualWidth: bar.square,
      styleBuilder: (context, state, style) =>
          _barStyle(style, radius: bar.radius),
    );
    if (probe) return trigger(null, null);
    return RaftDropdownMenu(
      key: const ValueKey('selection-bar-more'),
      label: label,
      entries: moreEntries,
      side: RaftDropdownSide.top,
      align: RaftDropdownAlign.end,
      sideOffset: 8,
      triggerBuilder: (context, focusNode, press) => trigger(focusNode, press),
    );
  }
}

class _BarClose extends RaftFitItem {
  const _BarClose({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget buildForm(
    BuildContext context,
    RaftFitForm form, {
    required bool probe,
    List<RaftMenuEntry> moreEntries = const [],
  }) {
    final t = RaftTokens.of(context);
    final bar = _bar(t);
    return RaftButton(
      key: probe ? null : const ValueKey('selection-bar-clear'),
      uiVariant: RaftButtonVariant.ghost,
      uiSize: RaftButtonSize.iconMd,
      glyph: RaftGlyph.x,
      semanticLabel: label,
      tooltip: probe ? null : label,
      onPressed: onPressed,
      physicalHeight: bar.size,
      visualWidth: bar.size,
      styleBuilder: (context, state, style) =>
          _barStyle(style, radius: bar.radius),
    );
  }
}
