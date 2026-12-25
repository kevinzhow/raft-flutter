import 'anchored_popup.dart';

import 'dismiss_scope.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'icons.dart';
import 'menu_action_row.dart';
import 'popover_surface.dart';
import 'mounted_task_chip.dart';
import 'task_status_badge.dart';
import 'design_primitives.dart';
import 'recipe_surface.dart';
import 'raft/badge.dart';
import 'raft/ui_tokens.dart';
import 'panel_layout.dart' show RaftCssText, raftCssBaseline;
import 'space.dart';
import 'surface_background_scope.dart';
import 'tap_slop.dart' show RenderTapArea, raftTapSlopVisualBoundsOnly;
import '../recipes.dart';
import 'text_scaling.dart' show RaftScaled;
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;

/// One option of a [RaftInlineBadgeEditor] menu.
@immutable
class RaftInlineBadgeOption {
  const RaftInlineBadgeOption({
    required this.id,
    required this.label,
    this.disabled = false,
  });
  final String id;
  final String label;
  final bool disabled;
}

/// Product InlineBadgeEditor (packages/web/src/components/InlineBadgeEditor.tsx):
/// a raft-ui Badge rendered as a button (label + Pencil 10 at 40% opacity) that
/// opens a DropdownMenuPopup of MenuItem rows below it, each with a trailing
/// Check 14 that is only visible on the selected option.
///
/// [open] is controlled like the Web prop; when null the widget owns the state.
class RaftInlineBadgeEditor extends StatefulWidget {
  const RaftInlineBadgeEditor({
    super.key,
    required this.label,
    required this.selectedId,
    required this.options,
    required this.onSelect,
    this.background,
    this.foreground,
    this.badgeVariant,
    this.taskStatus,
    this.open,
    this.onOpenChanged,
    this.menuMinWidth = 140,
    this.alignRight = false,
    this.enabled = true,
    this.tooltip,
    this.panelBuilder,
    this.indicator = RaftGlyph.pencil,
    this.inlineProperty = false,
    this.personProperty = false,
  });
  final String label, selectedId;
  final RaftGlyph indicator;

  /// The inline task properties use the editable StatusChip recipe.
  final bool inlineProperty;

  /// An assigned person reads as a DescriptionList value beside their avatar.
  final bool personProperty;

  /// Replaces the plain option list with a caller panel (Web `searchable`:
  /// the same SelectionPopover as the search filters). It receives a close
  /// callback; [options] then only feed semantics and selection checks.
  final Widget Function(BuildContext context, VoidCallback close)? panelBuilder;
  final List<RaftInlineBadgeOption> options;
  final ValueChanged<String> onSelect;

  /// Resolved `badgeClassName` background/foreground (theme dependent). Not
  /// used with [taskStatus], whose colours come from the `task-status-*` tokens.
  final Color? background, foreground;
  final RaftBadgeRecipeVariant? badgeVariant;

  /// Web `badgeStatus`: the trigger is raft-ui's `TaskStatusBadge` for this
  /// status (icon + label + pencil on the task-status tokens) instead of the
  /// generic soft Badge.
  final RaftMessageTaskStatus? taskStatus;
  final bool? open;
  final ValueChanged<bool>? onOpenChanged;
  final bool alignRight, enabled;

  /// `dropdownMinWidth` (`min-w-[140px]` for task status).
  final double menuMinWidth;
  final String? tooltip;

  @override
  State<RaftInlineBadgeEditor> createState() => _RaftInlineBadgeEditorState();
}

class _RaftInlineBadgeEditorState extends State<RaftInlineBadgeEditor> {
  final portal = OverlayPortalController();
  final link = LayerLink();
  final anchorKey = GlobalKey();
  bool ownedOpen = false;
  final triggerFocus = FocusNode();
  final menuKey = GlobalKey<_RaftInlineBadgeMenuState>();
  bool? keyboardEdge;
  bool get isOpen => widget.enabled && (widget.open ?? ownedOpen);

  @override
  void dispose() {
    triggerFocus.dispose();
    super.dispose();
  }

  void openFromKeyboard({bool last = false}) {
    if (!widget.enabled) return;
    if (isOpen && menuKey.currentState != null) {
      menuKey.currentState!.focusEdge(last: last);
    } else {
      keyboardEdge = last;
      _setOpen(true);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void didUpdateWidget(RaftInlineBadgeEditor old) {
    super.didUpdateWidget(old);
    if (old.open == true &&
        !isOpen &&
        widget.enabled &&
        menuKey.currentState?.ownsFocus == true) {
      triggerFocus.requestFocus();
    }
    if (!widget.enabled) {
      ownedOpen = false;
      keyboardEdge = null;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  void _sync() {
    if (!mounted) return;
    if (isOpen && !portal.isShowing) portal.show();
    if (!isOpen && portal.isShowing) portal.hide();
  }

  void _setOpen(bool value, {bool restoreFocus = true}) {
    if (value && !widget.enabled) return;
    if (!value) {
      keyboardEdge = null;
      if (restoreFocus && widget.enabled) triggerFocus.requestFocus();
    }
    if (widget.open == null) setState(() => ownedOpen = value);
    widget.onOpenChanged?.call(value);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    // Badge (appearance soft, variant from caller) merged with the editor's
    // className: `mt-0.5 inline-flex items-center gap-1
    // theme-brutal:border-2 theme-brutal:border-black px-2 py-0.5 text-xs
    // font-bold theme-brutal:text-black`.
    final badge = RaftBadgeRecipe.resolve(
      appearance: RaftBadgeRecipeAppearance.soft,
      states: widget.badgeVariant == null
          ? RaftRecipeStates.none
          : t.recipeStates(responsive: true),
      tokens: rt,
    ).root;
    // `rounded-full` resolves to a float-max radius; a finite one paints the
    // same pill (an RRect with an infinite radius degrades to a rectangle).
    final badgeRadius = badge.borderRadius == null
        ? null
        : BorderRadius.circular(
            badge.borderRadius!.topLeft.x.clamp(0, 9999).toDouble(),
          );
    final inherited = DefaultTextStyle.of(context).style
        .merge(badge.textStyle(rt));
    final inlineProperty = widget.inlineProperty;
    final person = widget.personProperty;
    final borderless = inlineProperty || person;
    final label = person
        ? t.scale(RaftTypeScale.callout, color: widget.foreground)
        : inherited.copyWith(
            // Badge sets no family: inherit the caller's mounted shell style.
            fontFamily: inherited.fontFamily,
            decoration: TextDecoration.none,
            fontSize: 12, // text-xs
            height: 16 / 12,
            fontWeight: inlineProperty ? FontWeight.w600 : FontWeight.w700,
            color: widget.foreground,
            letterSpacing: badge.letterSpacing,
          );
    // `badgeStatus`: raft-ui TaskStatusBadge (the TaskChip look) with the same
    // `mt-0.5`, a hover brightness shift and the 2px line-strong focus ring.
    Widget statusTrigger(
      RaftInteractionState state,
      RaftMessageTaskStatus status,
    ) {
      final chip = RaftMessageTaskChipRecipe(t, status);
      return Padding(
        padding: EdgeInsets.only(top: inlineProperty ? 0 : 2),
        child: CustomPaint(
          foregroundPainter: state.focusVisible
              ? _BadgeFocusOutline(t.semantic.lineStrong, chip.radius)
              : null,
          child: Stack(
            children: [
              RaftTaskStatusBadge(
                status: status,
                label: widget.label,
                backdrop: inlineProperty ? t.panel : null,
                trailing: t.option('task.status', or: 'symbol') == 'square'
                    ? inlineProperty
                          // TaskStatusBadge trailing SVG uses -mx-0.5.
                          ? const SizedBox(
                              width: 8,
                              height: 12,
                              child: OverflowBox(
                                minWidth: 12,
                                maxWidth: 12,
                                child: RaftIcon(
                                  RaftGlyph.chevronDown,
                                  size: 12,
                                ),
                              ),
                            )
                          : const RaftIcon(RaftGlyph.chevronDown, size: 12)
                    : RaftBadgeEditPencil(color: chip.iconForeground),
              ),
              if (state.hovered && widget.enabled)
                Positioned.fill(
                  child: IgnorePointer(
                    // hover:brightness-[0.96] (elegant) / 0.90 (brutal).
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(
                          alpha: 1 - chip.hoverBrightness,
                        ),
                        borderRadius: chip.radius,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    Widget triggerLabel = RaftCssText(
      widget.label,
      maxLines: person ? 1 : null,
      overflow: person ? TextOverflow.ellipsis : null,
      style: label,
    );
    var personHitInset = 0.0;
    if (person && t.desktop && !RaftScaled.grows(context)) {
      final badgeHeight = RaftBadgeRecipe.resolve(
        appearance: RaftBadgeRecipeAppearance.soft,
        states: t.recipeStates(responsive: true),
        tokens: rt,
      ).root.height;
      final lineHeight =
          MediaQuery.textScalerOf(context).scale(label.fontSize!) *
          label.height!;
      if (badgeHeight != null && badgeHeight < lineHeight) {
        // The top-aligned callout overflows the Badge in CSS. Keep the
        // surrounding control's full callout height for hit testing.
        personHitInset = (lineHeight - badgeHeight) / 2;
        triggerLabel = SizedBox(
          height: badgeHeight,
          child: OverflowBox(
            alignment: AlignmentDirectional.topStart,
            fit: OverflowBoxFit.deferToChild,
            minHeight: 0,
            maxHeight: double.infinity,
            child: triggerLabel,
          ),
        );
      }
    }

    Widget recipeTrigger(
      RaftInteractionState state,
      RaftBadgeRecipeVariant variant,
    ) {
      const appearance = RaftBadgeRecipeAppearance.soft;
      final colors = RaftBadgeColors.resolve(
        t.ui,
        appearance,
        variant,
        hovered: state.hovered || state.pressed,
        disabled: !widget.enabled,
        surface: RaftSurfaceBackgroundScope.of(context),
      );
      return Padding(
        padding: const EdgeInsets.only(top: RaftSpace.half),
        child: CustomPaint(
          foregroundPainter: state.focusVisible
              ? _BadgeFocusOutline(t.semantic.lineStrong, badgeRadius)
              : null,
          child: RaftBadge(
            label: widget.label,
            appearance: appearance,
            variant: variant,
            disabled: !widget.enabled,
            fill: colors.fill,
            trailing: RaftIcon(
              RaftGlyph.chevronDown,
              size: 12,
              color: colors.foreground,
            ),
          ),
        ),
      );
    }

    Widget trigger(RaftInteractionState state) => Padding(
      padding: EdgeInsets.only(
        top: person ? personHitInset : 2,
        bottom: personHitInset,
      ),
      child: CustomPaint(
        foregroundPainter: state.focusVisible
            ? _BadgeFocusOutline(t.semantic.lineStrong, badgeRadius)
            : null,
        child: Container(
          // brutal Badge `h-5`; elegant has no fixed height (py-0.5 + 16px line).
          // The height is a minimum: a taller line box (Android Chinese control
          // profile, larger text) grows the capsule instead of being clipped.
          constraints: BoxConstraints(
            minHeight: person
                ? 0
                : inlineProperty
                ? 22
                : badge.height ?? 0,
          ),
          // px-2 py-0.5; with the brutal fixed h-5 the 16px line is centred
          // (items-center) and overflows into the padding, so only elegant keeps
          // the vertical inset in layout.
          padding: EdgeInsets.symmetric(
            horizontal: borderless ? RaftSpace.x1_5 : RaftSpace.x2,
            vertical: !borderless && badge.height == null ? RaftSpace.half : 0,
          ),
          decoration: BoxDecoration(
            color: widget.background,
            borderRadius: badgeRadius,
            border: borderless ? null : Border.all(color: Colors.transparent),
          ),
          foregroundDecoration: state.hovered && widget.enabled
              // Product InlineBadgeEditor: hover:brightness-90 in both families.
              ? BoxDecoration(
                  color: Colors.black.withValues(alpha: .1),
                  borderRadius: badgeRadius,
                )
              : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4, // gap-1
            children: [
              // A person's name truncates; a status wraps when larger text
              // makes it wider than the line.
              Flexible(child: triggerLabel),
              Opacity(
                opacity: borderless ? 1 : .4,
                child: RaftIcon(
                  widget.indicator,
                  size: borderless
                      ? 14
                      : widget.indicator == RaftGlyph.chevronDown
                      ? 12
                      : 10,
                  color: widget.foreground!,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final movement = Scrollable.maybeOf(context)?.position;
    assert(
      widget.taskStatus != null ||
          widget.badgeVariant != null ||
          (widget.background != null && widget.foreground != null),
      'A badge editor needs a task status, a badge variant, or both colors.',
    );
    return OverlayPortal(
      controller: portal,
      overlayChildBuilder: (context) => !isOpen
          ? const SizedBox.shrink()
          : RaftBackDismiss(
              onDismiss: () => _setOpen(false, restoreFocus: false),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _setOpen(false, restoreFocus: false),
                    ),
                  ),
                  Positioned.fill(
                    child: RaftAnchoredPopup(
                      anchorKey: anchorKey,
                      movement: movement,
                      alignRight: widget.alignRight,
                      gap: 4,
                      collisionPadding: 8,
                      child: CallbackShortcuts(
                        bindings: {
                          const SingleActivator(
                            LogicalKeyboardKey.escape,
                          ): () =>
                              _setOpen(false),
                        },
                        child: widget.panelBuilder != null
                            ? widget.panelBuilder!(
                                context,
                                () => _setOpen(false),
                              )
                            : RaftInlineBadgeMenu(
                                key: menuKey,
                                autofocus: keyboardEdge != null,
                                focusLast: keyboardEdge ?? false,
                                onDismiss: () => _setOpen(false),
                                minWidth: widget.menuMinWidth,
                                selectedId: widget.selectedId,
                                options: widget.options,
                                onSelect: (id) {
                                  if (!mounted ||
                                      !widget.enabled ||
                                      !isOpen ||
                                      !widget.options.any(
                                        (o) => o.id == id && !o.disabled,
                                      )) {
                                    return;
                                  }
                                  _setOpen(false);
                                  widget.onSelect(id);
                                },
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
      child: CompositedTransformTarget(
        key: anchorKey,
        link: link,
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: (_, event) {
            if (event is! KeyDownEvent || !widget.enabled) {
              return KeyEventResult.ignored;
            }
            if (event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.space) {
              if (isOpen) {
                _setOpen(false);
              } else {
                openFromKeyboard();
              }
              return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.arrowDown ||
                event.logicalKey == LogicalKeyboardKey.arrowUp) {
              openFromKeyboard(
                last: event.logicalKey == LogicalKeyboardKey.arrowUp,
              );
              return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.escape && isOpen) {
              _setOpen(false);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: Semantics(
            expanded: isOpen,
            child: RaftInteractive(
              focusNode: triggerFocus,
              semanticLabel: widget.tooltip ?? widget.label,
              tooltip: widget.tooltip,
              onPressed: widget.enabled
                  ? () {
                      if (triggerFocus.hasFocus) keyboardEdge = null;
                      _setOpen(!isOpen);
                    }
                  : null,
              builder: (context, state) => ExcludeSemantics(
                child: Opacity(
                  opacity: widget.enabled || widget.badgeVariant != null
                      ? 1
                      : .6,
                  child: switch ((widget.taskStatus, widget.badgeVariant)) {
                    (final status?, _) => statusTrigger(state, status),
                    (_, final variant?) => recipeTrigger(state, variant),
                    _ => trigger(state),
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The InlineBadgeEditor dropdown: raft-ui DropdownMenuPopup (`content` slot,
/// `overflow-y-auto min-w-[140px]`) holding product MenuItem rows
/// (packages/web/src/components/ui/MenuItem.tsx: Button size=sm variant=ghost
/// + `flex w-full items-center gap-2 px-3 py-2 text-sm font-medium
/// text-foreground-strong theme-brutal:text-black`) with a trailing Check 14.
class RaftInlineBadgeMenu extends StatefulWidget {
  const RaftInlineBadgeMenu({
    super.key,
    required this.options,
    required this.selectedId,
    required this.onSelect,
    this.minWidth = 120,
    this.autofocus = false,
    this.focusLast = false,
    this.onDismiss,
  });
  final List<RaftInlineBadgeOption> options;
  final String selectedId;
  final ValueChanged<String> onSelect;
  final double minWidth;
  final bool autofocus, focusLast;
  final VoidCallback? onDismiss;
  @override
  State<RaftInlineBadgeMenu> createState() => _RaftInlineBadgeMenuState();
}

class _RaftInlineBadgeMenuState extends State<RaftInlineBadgeMenu> {
  final nodes = <String, FocusNode>{};
  List<RaftInlineBadgeOption> get eligible =>
      widget.options.where((o) => !o.disabled).toList();
  bool get ownsFocus => nodes.values.any((node) => node.hasFocus);
  @override
  void initState() {
    super.initState();
    updateNodes();
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) focusEdge(last: widget.focusLast);
      });
    }
  }

  void updateNodes() {
    final ids = widget.options.map((o) => o.id).toSet();
    for (final id in nodes.keys.toList()) {
      if (!ids.contains(id)) nodes.remove(id)!.dispose();
    }
    for (final o in widget.options) {
      nodes.putIfAbsent(o.id, () => FocusNode());
      nodes[o.id]!.canRequestFocus = !o.disabled;
    }
  }

  @override
  void didUpdateWidget(RaftInlineBadgeMenu old) {
    super.didUpdateWidget(old);
    final focusedIds = nodes.entries
        .where((entry) => entry.value.hasFocus)
        .map((entry) => entry.key)
        .toSet();
    updateNodes();
    if (focusedIds.isNotEmpty &&
        !eligible.any((option) => focusedIds.contains(option.id))) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) focusEdge();
      });
    }
  }

  @override
  void dispose() {
    for (final node in nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void focusEdge({bool last = false}) {
    if (eligible.isEmpty) return;
    nodes[(last ? eligible.last : eligible.first).id]!.requestFocus();
  }

  KeyEventResult keyEvent(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      widget.onDismiss?.call();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home || key == LogicalKeyboardKey.end) {
      focusEdge(last: key == LogicalKeyboardKey.end);
      return KeyEventResult.handled;
    }
    if (key != LogicalKeyboardKey.arrowDown &&
        key != LogicalKeyboardKey.arrowUp) {
      return KeyEventResult.ignored;
    }
    final rows = eligible;
    if (rows.isEmpty) return KeyEventResult.handled;
    final index = rows.indexWhere((o) => nodes[o.id]!.hasFocus);
    final next = index < 0
        ? (key == LogicalKeyboardKey.arrowUp ? rows.length - 1 : 0)
        : (index + (key == LogicalKeyboardKey.arrowUp ? -1 : 1)) % rows.length;
    nodes[rows[next].id]!.requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    final content = RaftDropdownMenuRecipe.resolve(
      states: t.recipeStates(),
      tokens: rt,
    ).content;
    // InlineBadgeEditor supplies its own dropdownMinWidth. This is a source
    // width composition, not a second surface or row treatment.
    final surface = RaftSlotStyle(
      {...content.properties, 'min-width': CssNum(widget.minWidth, 'px')},
      content.targets,
      content.classes,
      rt,
    );
    return FocusScope(
      onKeyEvent: keyEvent,
      child: Semantics(
        role: SemanticsRole.menu,
        child: RaftPopoverSurface(
          surfaceStyle: surface,
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final option in widget.options)
                  _InlineBadgeMenuRow(
                    key: ValueKey(option.id),
                    option: option,
                    selected: option.id == widget.selectedId,
                    // ignore: raft_lints/avoid_render_index_assertion -- updateNodes() synchronizes every live option before build.
                    focusNode: nodes[option.id]!,
                    onPressed: () {
                      if (!mounted ||
                          !widget.options.any(
                            (o) => o.id == option.id && !o.disabled,
                          )) {
                        return;
                      }
                      widget.onSelect(option.id);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineBadgeMenuRow extends StatefulWidget {
  const _InlineBadgeMenuRow({
    super.key,
    required this.option,
    required this.selected,
    required this.onPressed,
    required this.focusNode,
  });
  final RaftInlineBadgeOption option;
  final bool selected;
  final VoidCallback onPressed;
  final FocusNode focusNode;
  @override
  State<_InlineBadgeMenuRow> createState() => _InlineBadgeMenuRowState();
}

class _InlineBadgeMenuRowState extends State<_InlineBadgeMenuRow> {
  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(focusChanged);
  }

  void focusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(_InlineBadgeMenuRow old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      old.focusNode.removeListener(focusChanged);
      widget.focusNode.addListener(focusChanged);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(focusChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RaftInteractive(
      focusNode: widget.focusNode,
      button: false,
      onPressed: widget.option.disabled ? null : widget.onPressed,
      builder: (context, state) {
        return Semantics(
          role: SemanticsRole.menuItem,
          selected: widget.selected,
          label: widget.option.label,
          enabled: !widget.option.disabled,
          focusable: !widget.option.disabled,
          focused: widget.option.disabled ? null : widget.focusNode.hasFocus,
          excludeSemantics: true,
          child: RaftMenuActionRow(
            label: widget.option.label,
            enabled: !widget.option.disabled,
            hovered: state.hovered,
            focusVisible: state.focusVisible,
            trailing: Opacity(
              opacity: widget.selected ? 1 : 0,
              // InlineBadgeMenuItem.tsx: `<Check size={16} />`.
              child: const RaftIcon(RaftGlyph.check, size: 16),
            ),
          ),
        );
      },
    );
  }
}

class _BadgeFocusOutline extends CustomPainter {
  const _BadgeFocusOutline(this.color, this.radius);
  final Color color;
  final BorderRadius? radius;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    (radius ?? BorderRadius.zero).toRRect(Offset.zero & size).inflate(3),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );
  @override
  bool shouldRepaint(_BadgeFocusOutline old) =>
      old.color != color || old.radius != radius;
}

/// An inline-level control placed in a block container, as the Web DOM does
/// (e.g. TaskCard's `<div class="relative shrink-0">` around the badge
/// button): the control sits on the baseline of a CSS line box whose strut is
/// the inherited [style] (font, size, line-height). The line box can be taller
/// than the control, which is what offsets it inside the block.
class RaftInlineLineBox extends StatelessWidget {
  const RaftInlineLineBox({
    super.key,
    required this.style,
    required this.child,
  });
  final TextStyle style;
  final Widget child;
  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: style,
    child: _InlineLineBox(
      style: style,
      textScaler: MediaQuery.textScalerOf(context),
      child: child,
    ),
  );
}

class _InlineLineBox extends SingleChildRenderObjectWidget {
  const _InlineLineBox({
    required this.style,
    required this.textScaler,
    required super.child,
  });
  final TextStyle style;
  final TextScaler textScaler;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderInlineLineBox(style, textScaler);
  @override
  void updateRenderObject(BuildContext context, _RenderInlineLineBox render) {
    render
      ..style = style
      ..textScaler = textScaler;
  }
}

/// CSS inline layout combines the document strut with the control's baseline;
/// it does not round either inline box to a Flutter paragraph's line height.
class _RenderInlineLineBox extends RenderProxyBox {
  _RenderInlineLineBox(this._style, this._textScaler);
  TextStyle _style;
  TextScaler _textScaler;
  double _top = 0, _baseline = 0;
  set style(TextStyle value) {
    if (_style == value) return;
    _style = value;
    markNeedsLayout();
  }

  set textScaler(TextScaler value) {
    if (_textScaler == value) return;
    _textScaler = value;
    markNeedsLayout();
  }

  (double, double, double) _line(Size childSize, double childBaseline) {
    final fontSize = _textScaler.scale(_style.fontSize ?? 16);
    final lineHeight = fontSize * (_style.height ?? 1.5);
    final strutBaseline = raftCssBaseline(_style.copyWith(fontSize: fontSize));
    final ascent = childBaseline > strutBaseline
        ? childBaseline
        : strutBaseline;
    final childDescent = childSize.height - childBaseline;
    final strutDescent = lineHeight - strutBaseline;
    final descent = childDescent > strutDescent ? childDescent : strutDescent;
    return (ascent + descent, ascent - childBaseline, ascent);
  }

  @override
  void performLayout() {
    child!.layout(constraints.loosen(), parentUsesSize: true);
    final (height, top, baseline) = _line(
      child!.size,
      child!.getDistanceToBaseline(TextBaseline.alphabetic) ??
          child!.size.height,
    );
    _top = top;
    _baseline = baseline;
    size = constraints.constrain(Size(child!.size.width, height));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final loose = constraints.loosen();
    final measured = child!.getDryLayout(loose);
    final (height, _, _) = _line(
      measured,
      child!.getDryBaseline(loose, TextBaseline.alphabetic) ?? measured.height,
    );
    return constraints.constrain(Size(measured.width, height));
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => _baseline;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final loose = constraints.loosen();
    final measured = child!.getDryLayout(loose);
    return _line(
      measured,
      child!.getDryBaseline(loose, baseline) ?? measured.height,
    ).$3;
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      context.paintChild(child!, offset + Offset(0, _top));

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: Offset(0, _top),
        position: position,
        hitTest: (result, transformed) =>
            child!.hitTest(result, position: transformed),
      );

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(0, _top, 0, 1);
}

/// Grows the hit-test and semantics rectangle of [child] to [minSize]
/// (centred) without changing layout, so a Web-sized control keeps the
/// native touch target while every pixel stays where the Web puts it.
class RaftTouchTargetExpander extends SingleChildRenderObjectWidget {
  const RaftTouchTargetExpander({
    super.key,
    required this.minSize,
    required super.child,
  });
  final Size minSize;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTouchTargetExpander(minSize);
  @override
  void updateRenderObject(
    BuildContext context,
    _RenderTouchTargetExpander renderObject,
  ) => renderObject.minSize = minSize;
}

class _RenderTouchTargetExpander extends RenderProxyBox with RenderTapArea {
  _RenderTouchTargetExpander(this._minSize);
  Size _minSize;
  set minSize(Size value) {
    if (value == _minSize) return;
    _minSize = value;
    markNeedsSemanticsUpdate();
  }

  Rect get _target {
    final w = size.width < _minSize.width ? _minSize.width : size.width;
    final h = size.height < _minSize.height ? _minSize.height : size.height;
    return Rect.fromCenter(
      center: size.center(Offset.zero),
      width: w,
      height: h,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!_target.contains(position)) return false;
    if (!size.contains(position) && raftTapSlopVisualBoundsOnly(this)) {
      return false;
    }
    final clamped = Offset(
      // Box hit tests are half-open: the far edge itself is outside.
      position.dx.clamp(0, size.width - 0.01).toDouble(),
      position.dy.clamp(0, size.height - 0.01).toDouble(),
    );
    if (hitTestChildren(result, position: clamped) || hitTestSelf(clamped)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }

  @override
  Rect get tapArea => _target;

  @override
  Rect get semanticBounds => _target;

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    // Own the control's node so its rectangle is the expanded target.
    config
      ..isSemanticBoundary = true
      ..isMergingSemanticsOfDescendants = true;
  }
}
