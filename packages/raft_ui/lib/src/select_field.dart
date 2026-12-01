import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:raft_theme/recipes/select.g.dart' as raft_select;

import 'design_primitives.dart';
import 'anchored_popup.dart';
import 'dismiss_scope.dart';
import 'icons.dart';
import 'localization.dart';
import 'menu_popup_backend.dart';
import 'panel_layout.dart' show RaftCssText;
import 'picker_trigger_button.dart';
import 'recipe_surface.dart';
import 'recipes/badge.g.dart' show RaftBadgeRecipeVariant;
import 'recipes/button_variants.g.dart';
import 'recipes/recipe_runtime.dart';
import 'recipes/select.g.dart';
import 'agent_profile.dart' show RaftInlineBadge, RaftRecipeBadge;
import 'form_controls.dart' show RaftField;
import 'theme.dart';
import 'raft/css_box.dart' show raftSnapBorder;

RaftSlotStyle raftMergeSlots(RaftSlotStyle a, RaftSlotStyle b) {
  final targets = <String, Map<String, CssValue>>{
    for (final e in a.targets.entries) e.key: {...e.value},
  };
  for (final e in b.targets.entries) {
    (targets[e.key] ??= {}).addAll(e.value);
  }
  return RaftSlotStyle(
    {...a.properties, ...b.properties},
    targets,
    [...a.classes, ...b.classes],
    b.tokens ?? a.tokens,
  );
}

@immutable
class RaftSelectItem<T> {
  const RaftSelectItem({
    required this.value,
    required this.label,
    this.enabled = true,
    this.cssText = false,
    this.labelKey,
    this.group,
    this.description,
    this.badge,
    this.suffix,
    this.suffixInList = true,
    this.listTrailing,
    this.listed = true,
  }) : onAction = null;

  const RaftSelectItem.action({
    required this.value,
    required this.label,
    required VoidCallback this.onAction,
    this.labelKey,
  }) : enabled = true,
       cssText = false,
       group = null,
       description = null,
       badge = null,
       suffix = null,
       suffixInList = true,
       listTrailing = null,
       listed = true;

  final T value;

  final bool listed;

  final String label;
  final bool enabled;

  final bool cssText;

  final Key? labelKey;

  final String? group;

  final String? description;

  final String? badge;

  final String? suffix;
  final bool suffixInList;
  final Widget? listTrailing;

  final VoidCallback? onAction;
  bool get isAction => onAction != null;

  bool get _decorated => badge != null || suffix != null;

  Widget _build(bool inList) {
    if (!_decorated) {
      return cssText
          ? RaftCssText(label, key: labelKey)
          : Text(label, key: labelKey);
    }
    final tail = inList && !suffixInList ? null : suffix;
    return Text.rich(
      key: labelKey,
      TextSpan(
        children: [
          TextSpan(text: label),
          if (badge != null) ...[
            const TextSpan(text: ' '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: RaftInlineBadge(
                badge: RaftRecipeBadge(
                  badge!,
                  variant: RaftBadgeRecipeVariant.success,
                ),
              ),
            ),
          ],
          if (tail != null) TextSpan(text: tail),
        ],
      ),
    );
  }

  Widget get child => _build(false);

  Widget get listChild => _build(true);

  String get semanticLabel =>
      '$label${badge == null ? '' : ' $badge'}${suffix ?? ''}';
}

class RaftLabeledSelect<T> extends StatelessWidget {
  const RaftLabeledSelect({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.fieldKey,
  });
  final String label;
  final T? value;
  final List<RaftSelectItem<T>> items;
  final ValueChanged<T?>? onChanged;

  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    return RaftField(
      label: raftText(context, label),
      child: RaftSelectField<T>(
        key: fieldKey,
        label: raftText(context, label),
        value: value,
        items: items,
        onChanged: onChanged,
      ),
    );
  }
}

class RaftSelectField<T> extends StatefulWidget {
  const RaftSelectField({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.label,
    this.placeholder = 'Select...',
    this.unmatchedLabel,
    this.chrome = RaftSelectRecipeChrome.default_,
    this.invalid = false,
    this.visualHeight = RaftMetrics.buttonMd,
    this.minimumTargetHeight,
    this.height,
    this.toolbarPicker = false,
    this.popupMinWidth,
    this.triggerBuilder,
  });

  final double? height;
  final T? value;

  final List<RaftSelectItem<T>> items;
  final ValueChanged<T?>? onChanged;

  final String? label;

  final String placeholder;

  final String? unmatchedLabel;
  final bool invalid;
  final RaftSelectRecipeChrome chrome;

  final double visualHeight;
  final double? minimumTargetHeight;
  final bool toolbarPicker;
  final double? popupMinWidth;
  final Widget Function(BuildContext, FocusNode, VoidCallback?)? triggerBuilder;

  @override
  State<RaftSelectField<T>> createState() => _RaftSelectFieldState<T>();
}

class _RaftSelectFieldState<T> extends State<RaftSelectField<T>> {
  final portal = OverlayPortalController();
  final link = LayerLink();
  final anchorKey = GlobalKey();
  final triggerFocus = FocusNode();
  Size triggerSize = Size.zero;

  bool get open => portal.isShowing;

  void toggle() {
    if (widget.items.isEmpty) return;
    setState(() => open ? portal.hide() : portal.show());
  }

  void close() {
    if (!open) return;
    setState(portal.hide);
    triggerFocus.requestFocus();
  }

  @override
  void didUpdateWidget(RaftSelectField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (open && (widget.onChanged == null || widget.items.isEmpty)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            open &&
            (widget.onChanged == null || widget.items.isEmpty)) {
          setState(portal.hide);
        }
      });
    }
  }

  @override
  void dispose() {
    triggerFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final enabled = widget.onChanged != null;
    final selected = widget.items
        .where(
          (e) => !e.isAction && e.value == widget.value && widget.value != null,
        )
        .firstOrNull;
    final hasValue =
        selected != null ||
        (widget.value != null && widget.unmatchedLabel != null);
    final onPressed = enabled ? toggle : null;
    final trigger =
        widget.triggerBuilder?.call(context, triggerFocus, onPressed) ??
        (widget.toolbarPicker
            ? RaftPickerTriggerButton(
                label:
                    selected?.label ??
                    (hasValue ? widget.unmatchedLabel! : widget.placeholder),
                semanticLabel: widget.label,
                onPressed: onPressed,
                focusNode: triggerFocus,
                invalid: widget.invalid,
                fitToolbar: true,
              )
            : RaftInteractive(
                onPressed: onPressed,
                focusNode: triggerFocus,
                semanticLabel: widget.label == null
                    ? null
                    : raftText(context, widget.label!),
                builder: (context, st) => _raftTrigger(
                  context,
                  t,
                  st,
                  enabled: enabled,
                  selected: selected,
                  hasValue: hasValue,
                ),
              ));
    return CompositedTransformTarget(
      key: anchorKey,
      link: link,
      child: OverlayPortal(
        controller: portal,
        overlayChildBuilder: (context) =>
            RaftBackDismiss(onDismiss: close, child: _popup(context, t)),
        child: LayoutBuilder(
          builder: (context, constraints) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final box = context.findRenderObject() as RenderBox?;
              if (box != null && box.hasSize) triggerSize = box.size;
            });
            return trigger;
          },
        ),
      ),
    );
  }

  Widget _raftTrigger(
    BuildContext context,
    RaftTokens t,
    RaftInteractionState st, {
    required bool enabled,
    required RaftSelectItem<T>? selected,
    required bool hasValue,
  }) {
    final rt = t.recipeTokens;
    final states = t.recipeStates(
      responsive: true,
      hovered: st.hovered,
      pressed: st.pressed,
      focusVisible: st.focusVisible,
      disabled: !enabled,
      extra: [
        if (open) 'data-popup-open',
        if (widget.invalid) 'data-invalid',
        if (!hasValue) 'data-placeholder',
      ],
    );
    final button = RaftButtonRecipe.resolve(
      variant: RaftButtonRecipeVariant.outline,
      size: RaftButtonRecipeSize.md,
      states: states,
      tokens: rt,
    ).root;
    final sel = RaftSelectRecipe.resolve(
      chrome: widget.chrome,
      states: states,
      tokens: rt,
    );
    final chevron = sel.icon.target('& > svg');
    return RaftRecipeBox(
      style: raftMergeSlots(button, sel.trigger),
      tokens: rt,
      decorationOverride: (decoration) => raftSnapBorder(context, decoration),
      width: double.infinity,
      height: widget.height,
      child: Row(
        children: [
          Expanded(
            child: DefaultTextStyle.merge(
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              child:
                  selected?.child ??
                  Text(hasValue ? widget.unmatchedLabel! : widget.placeholder),
            ),
          ),
          SizedBox(width: sel.trigger.columnGap),
          Opacity(
            opacity: sel.icon.opacity ?? 1,
            child: RaftIcon(
              RaftGlyph.chevronDown,
              size: chevron?.width ?? 16,
              color: sel.icon.color?.resolve(rt),
            ),
          ),
        ],
      ),
    );
  }

  Widget _raftPopup(BuildContext context, RaftTokens t) {
    final rt = t.recipeTokens;
    final base = RaftSelectRecipe.resolve(
      chrome: widget.chrome,
      states: t.recipeStates(responsive: true),
      tokens: rt,
    );
    final preferredItem = widget.items.indexWhere(
      (item) => !item.isAction && item.enabled && item.value == widget.value,
    );
    final entries = <RaftMenuPopupEntry>[];
    final itemOf = <int?>[];
    final structured = widget.items.any(
      (item) => item.group != null || item.isAction,
    );
    String? openGroup;
    for (var i = 0; i < widget.items.length; i++) {
      final item = widget.items[i];
      if (!item.listed) continue;
      if (structured) {
        final group = item.isAction ? null : item.group;
        if (i > 0 && (item.isAction || group != openGroup)) {
          entries.add(
            RaftMenuPopupEntry.separator(key: ValueKey('separator:$i')),
          );
          itemOf.add(null);
        }
        if (group != null && group != openGroup) {
          entries.add(
            RaftMenuPopupEntry.heading(
              key: ValueKey('group:$group'),
              label: group,
            ),
          );
          itemOf.add(null);
        }
        openGroup = group;
      }
      entries.add(
        RaftMenuPopupEntry(
          key: ValueKey(item.value),
          label: item.semanticLabel,
          labelChild: item.listChild,
          trailing: item.listTrailing,
          enabled: item.enabled,
          selected: !item.isAction && item.value == widget.value,
          description: item.description,
          action: item.isAction,
          indicator: RaftIcon(
            RaftGlyph.check,
            size: base.itemIndicator.target('& > svg')!.width!,
          ),
        ),
      );
      itemOf.add(i);
    }
    final preferred = itemOf.indexOf(preferredItem < 0 ? null : preferredItem);
    final needsExtras =
        structured || widget.items.any((e) => e.description != null);
    return Positioned.fill(
      child: TapRegion(
        onTapOutside: (_) => close(),
        child: RaftDismissScope(
          onDismiss: close,
          takeFocus: true,
          child: Stack(
            children: [
              RaftAnchoredPopup(
                anchorKey: anchorKey,
                movement: Scrollable.maybeOf(this.context)?.position,
                child: RaftMenuPopupBackend(
                  key: const ValueKey('raft-select-popup'),
                  anchorWidth: math.max(
                    triggerSize.width,
                    widget.popupMinWidth ?? 0,
                  ),
                  triggerFocus: triggerFocus,
                  preferredIndex: preferredItem < 0 || preferred < 0
                      ? null
                      : preferred,
                  semanticRole: SemanticsRole.list,
                  itemSemanticRole: SemanticsRole.listItem,
                  selectionSemantics: true,
                  entries: entries,
                  resolveSlots: (state) {
                    final states = t.recipeStates(
                      responsive: true,
                      hovered: !state.disabled && state.hovered,
                      focusVisible: !state.disabled && state.focusVisible,
                      extra: [
                        if (state.disabled) 'data-disabled',
                        if (state.selected) 'data-selected',
                        if (!state.disabled && state.highlighted)
                          'data-highlighted',
                        if (state.lastChild) 'last-child',
                      ],
                    );
                    final sel = RaftSelectRecipe.resolve(
                      chrome: widget.chrome,
                      states: states,
                      tokens: rt,
                    );
                    final listInsets = sel.list.padding + sel.listFrame.margin;
                    final more = !needsExtras
                        ? null
                        : raft_select.RaftSelectRecipe.resolve(
                            chrome: raft_select.RaftSelectRecipeChrome.values
                                .where((e) => e.css == widget.chrome.css)
                                .firstOrNull,
                            states: states,
                            tokens: rt,
                          );
                    return RaftMenuPopupSlots(
                      content: sel.content,
                      list: sel.list.copyWith(
                        properties: {
                          ...sel.list.properties,
                          'padding-left': CssNum(listInsets.left, 'px'),
                          'padding-right': CssNum(listInsets.right, 'px'),
                        },
                      ),
                      item: sel.item,
                      itemIndicator: sel.itemIndicator,
                      itemLeading: sel.itemLeading,
                      itemText: sel.itemText,
                      itemDescription: more?.itemDescription,
                      actionItem: more?.actionItem,
                      groupLabel: more?.groupLabel,
                      separator: more?.separator,
                    );
                  },
                  onActivate: (index) {
                    if (index < 0 || index >= itemOf.length) return;
                    final at = itemOf[index];
                    if (at == null) return;
                    final item = widget.items[at];
                    if (!item.enabled) return;
                    if (item.onAction case final action?) {
                      action();
                      return;
                    }
                    if (widget.onChanged == null) return;
                    widget.onChanged!(item.value);
                    close();
                  },
                  onDismiss: close,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _popup(BuildContext context, RaftTokens t) {
    if (widget.onChanged == null || widget.items.isEmpty)
      return const SizedBox.shrink();
    return _raftPopup(context, t);
  }
}
