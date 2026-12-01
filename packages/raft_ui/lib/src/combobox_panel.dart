import 'form_controls.dart' show RaftBareInput;

import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'css_pixel_snap.dart';
import 'design_primitives.dart';
import 'icons.dart';
import 'localization.dart';
import 'menu_action_row.dart' show RaftMenuItemSurface;
import 'popover_surface.dart' show RaftPopoverSurface;
import 'recipe_surface.dart';
import 'recipes/combobox.g.dart';
import 'space.dart';
import 'theme.dart';

class RaftComboboxController {
  final TextEditingController query = TextEditingController();
  KeyEventResult Function(KeyEvent event)? _handler;

  KeyEventResult handleKey(KeyEvent event) =>
      _handler?.call(event) ?? KeyEventResult.ignored;

  void dispose() => query.dispose();
}

class RaftComboboxItem {
  const RaftComboboxItem(
    this.id,
    this.label, {
    this.description,
    this.hint,
    this.leading,
    this.leadingGap,
    this.keywords,
    this.group,
    this.glyph,
    this.enabled = true,
    this.wrapDescription = false,
  });

  final String id;
  final String label;

  final String? description;

  final String? hint;
  final Widget? leading;

  final double? leadingGap;

  final String? keywords;

  final String? group;
  final RaftGlyph? glyph;
  final bool enabled;

  final bool wrapDescription;
}

bool raftComboboxItemMatches(RaftComboboxItem item, String query) {
  final words = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty);
  final fields = [
    item.label,
    item.keywords ?? item.id,
    item.group ?? '',
    item.description ?? '',
  ].map((text) => text.toLowerCase()).toList();
  return words.every((word) => fields.any((text) => text.contains(word)));
}

class RaftComboboxPanel extends StatefulWidget {
  static const filterWidth = 320.0;

  static double filterWidthForViewport(double viewportWidth) =>
      (viewportWidth - RaftSpace.x4 * 2).clamp(0.0, filterWidth).toDouble();

  const RaftComboboxPanel({
    super.key,
    required this.label,
    required this.options,
    required this.onSelected,
    required this.onDismiss,
    this.glyph,
    this.enabled = true,
    this.snapToDevicePixels = false,
  }) : items = null,
       emptyLabel = 'No results',
       customLabel = null,
       onCustom = null,
       currentId = null,
       autofocus = false,
       highlightFirst = false,
       filterLocally = true,
       separateGroups = false,
       input = null,
       footer = null,
       controller = null;

  const RaftComboboxPanel.items({
    super.key,
    required this.label,
    required List<RaftComboboxItem> this.items,
    required this.onSelected,
    required this.onDismiss,
    this.customLabel,
    this.onCustom,
    this.currentId,
    this.autofocus = false,
    this.highlightFirst = false,
    this.filterLocally = true,
    this.separateGroups = false,
    this.input,
    this.footer,
    this.enabled = true,
    this.controller,
    this.emptyLabel = 'No results',
    this.snapToDevicePixels = false,
  }) : options = const {},
       glyph = null;

  final String label;

  final String? emptyLabel;
  final Map<String, String> options;
  final List<RaftComboboxItem>? items;
  final ValueChanged<String> onSelected;
  final VoidCallback onDismiss;
  final RaftGlyph? glyph;
  final bool enabled;
  final bool snapToDevicePixels;

  final String Function(String typed)? customLabel;
  final ValueChanged<String>? onCustom;

  final String? currentId;
  final bool autofocus;

  final bool highlightFirst;

  final bool filterLocally;

  final bool separateGroups;

  final Widget? input;
  final Widget? footer;

  final RaftComboboxController? controller;
  @override
  State<RaftComboboxPanel> createState() => _RaftComboboxPanelState();
}

class _RaftComboboxPanelState extends State<RaftComboboxPanel> {
  late final ownQuery = TextEditingController();
  TextEditingController get query => widget.controller?.query ?? ownQuery;
  final inputFocus = FocusNode();
  int highlighted = -1;
  final optionKeys = <String, GlobalKey>{};
  @override
  void initState() {
    super.initState();
    inputFocus.addListener(focusChanged);
    widget.controller
      ?..query.addListener(queryChanged)
      .._handler = (event) => navigate(inputFocus, event);
  }

  void queryChanged() {
    if (mounted) setState(() => highlighted = -1);
  }

  void focusChanged() {
    if (mounted) setState(() {});
  }

  static const _customPrefix = '\u0000custom:';

  List<RaftComboboxItem> get _all =>
      widget.items ??
      [
        for (final entry in widget.options.entries)
          RaftComboboxItem(entry.key, entry.value),
      ];

  void choose(String id) {
    if (!mounted || !widget.enabled) return;
    if (id.startsWith(_customPrefix)) {
      if (_rows.any((row) => row.id == id)) {
        widget.onCustom?.call(id.substring(_customPrefix.length));
      }
      return;
    }
    if (_all.any((item) => item.id == id && item.enabled)) {
      widget.onSelected(id);
    }
  }

  @override
  void didUpdateWidget(RaftComboboxPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.options != widget.options ||
        oldWidget.items != widget.items) {
      highlighted = -1;
    }
  }

  @override
  void dispose() {
    widget.controller
      ?..query.removeListener(queryChanged)
      .._handler = null;
    ownQuery.dispose();
    inputFocus.dispose();
    super.dispose();
  }

  List<RaftComboboxItem> get _rows {
    final text = query.text.trim();
    final all = _all;
    final matches = !widget.filterLocally
        ? all
        : widget.items == null
        ? all
              .where(
                (item) => item.label.toLowerCase().contains(text.toLowerCase()),
              )
              .toList()
        : all.where((item) => raftComboboxItemMatches(item, text)).toList();
    final offerCustom =
        widget.customLabel != null &&
        widget.onCustom != null &&
        text.isNotEmpty &&
        text != widget.currentId &&
        !all.any((item) => item.id == text);
    return [
      ...matches,
      if (offerCustom)
        RaftComboboxItem('$_customPrefix$text', widget.customLabel!(text)),
    ];
  }

  int activeIndex(List<RaftComboboxItem> choices) =>
      highlighted < 0 && widget.highlightFirst
      ? choices.indexWhere((row) => row.enabled)
      : highlighted;

  KeyEventResult navigate(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent || !widget.enabled) {
      return KeyEventResult.ignored;
    }
    final choices = _rows;
    final active = activeIndex(choices);
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onDismiss();
    } else if (choices.any((row) => row.enabled) &&
        (event.logicalKey == LogicalKeyboardKey.arrowDown ||
            event.logicalKey == LogicalKeyboardKey.arrowUp)) {
      setState(() {
        final down = event.logicalKey == LogicalKeyboardKey.arrowDown;
        var next = active < 0
            ? (down ? 0 : choices.length - 1)
            : (active + (down ? 1 : -1)) % choices.length;
        while (!choices[next].enabled) {
          next = (next + (down ? 1 : -1)) % choices.length;
        }
        highlighted = next;
      });
      final id = choices[highlighted].id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = optionKeys[id]?.currentContext;
        if (mounted && target != null) Scrollable.ensureVisible(target);
      });
    } else if (event.logicalKey == LogicalKeyboardKey.enter &&
        active >= 0 &&
        active < choices.length &&
        choices[active].enabled) {
      choose(choices[active].id);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), tokens = t.recipeTokens;
    final r = RaftComboboxRecipe.resolve(
      inputOwner: RaftComboboxRecipeInputOwner.group,
      states: t.recipeStates(
        responsive: true,
        focusVisible: inputFocus.hasFocus,
      ),
      tokens: tokens,
    );
    final base = RaftTypography.body(t, size: 14, line: 20);
    final input = r.input.text(tokens, base: base);
    final choices = _rows;
    final active = activeIndex(choices);
    final emptyLabel = widget.emptyLabel;
    final panel = DefaultTextStyle(
      style: base,
      child: Focus(
        canRequestFocus: false,
        onKeyEvent: navigate,
        child: RaftPopoverSurface(
          surfaceStyle: r.content,
          snapShadowToDevicePixels: widget.snapToDevicePixels,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.controller == null)
                RaftRecipeBox(
                  style: r.header,
                  tokens: tokens,
                  child: Text(
                    r.label.textTransform == 'uppercase'
                        ? raftText(context, widget.label).toUpperCase()
                        : raftText(context, widget.label),
                    style: r.label.text(tokens, base: base),
                  ),
                ),
              if (widget.controller == null && r.separator.display != 'none')
                RaftRecipeBox(style: r.separator, tokens: tokens),
              if (widget.controller == null)
                RaftRecipeBox(
                  style: r.inputGroup,
                  tokens: tokens,
                  child: RaftRecipeBox(
                    style: r.input,
                    tokens: tokens,
                    alignment: r.input.padding.vertical == 0
                        ? Alignment.centerLeft
                        : null,
                    child: RaftBareInput(
                      controller: query,
                      focusNode: inputFocus,
                      autofocus: widget.autofocus,
                      enabled: widget.enabled,
                      style: input,
                      textAlignVertical: r.input.padding.vertical == 0
                          ? TextAlignVertical.center
                          : null,
                      onChanged: (_) => setState(() => highlighted = -1),
                      hintText: raftText(context, 'Search...'),
                      hintStyle: input.copyWith(
                        color: t.colors['foreground-placeholder']!.withValues(
                          alpha: .7,
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.input case final input?)
                RaftRecipeBox(
                  style: r.inputGroup,
                  tokens: tokens,
                  declareSurface: widget.separateGroups,
                  alignment: Alignment.centerLeft,
                  child: input,
                ),
              Flexible(
                child: RaftRecipeBox(
                  style: r.list,
                  tokens: tokens,
                  child: SingleChildScrollView(
                    primary: false,
                    child: Semantics(
                      role: SemanticsRole.list,
                      explicitChildNodes: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < choices.length; i++) ...[
                            if (choices[i].group != null &&
                                (i == 0 ||
                                    choices[i - 1].group !=
                                        choices[i].group)) ...[
                              if (widget.separateGroups &&
                                  i > 0 &&
                                  choices[i - 1].group != null)
                                RaftMenuItemSurface(
                                  style: r.separator,
                                  tokens: tokens,
                                  applyText: false,
                                  child: const SizedBox.shrink(),
                                ),
                              RaftComboboxGroupLabel(choices[i].group!),
                            ] else if (i > 0 && (r.list.rowGap ?? 0) > 0)
                              SizedBox(height: r.list.rowGap),
                            RaftInteractive(
                              key: optionKeys.putIfAbsent(
                                choices[i].id,
                                GlobalKey.new,
                              ),
                              semanticRole: SemanticsRole.listItem,
                              selected: choices[i].id == widget.currentId,
                              semanticLabel: [
                                choices[i].label,
                                ?choices[i].description,
                              ].join(', '),
                              onPressed: widget.enabled && choices[i].enabled
                                  ? () => choose(choices[i].id)
                                  : null,
                              builder: (context, state) {
                                final enabled =
                                    widget.enabled && choices[i].enabled;
                                final selected =
                                    choices[i].id == widget.currentId;
                                final recipe = RaftComboboxRecipe.resolve(
                                  states: t.recipeStates(
                                    responsive: true,
                                    hovered: state.hovered && enabled,
                                    extra: {
                                      if (!enabled) 'data-disabled',
                                      if (selected) 'data-selected',
                                      if (i == active && enabled)
                                        'data-highlighted',
                                      if (i == choices.length - 1) 'last-child',
                                    },
                                  ),
                                  tokens: tokens,
                                );
                                final item = recipe.item;
                                final choice = choices[i];
                                final glyph = choice.glyph ?? widget.glyph;
                                final second =
                                    choices[i].description ??
                                    (choices[i].hint != choices[i].label
                                        ? choices[i].hint
                                        : null);
                                final row = RaftMenuItemSurface(
                                  style: item,
                                  tokens: tokens,
                                  child: Row(
                                    children: [
                                      if (choice.leading
                                          case final leading?) ...[
                                        leading,
                                        SizedBox(
                                          width:
                                              choice.leadingGap ??
                                              item.columnGap ??
                                              8,
                                        ),
                                      ],
                                      if (glyph != null)
                                        SizedBox.square(
                                          dimension: 20,
                                          child: Center(
                                            child: RaftIcon(
                                              glyph,
                                              size: choice.glyph == null
                                                  ? 12
                                                  : 14,
                                            ),
                                          ),
                                        ),
                                      if (glyph != null)
                                        SizedBox(
                                          width: choice.glyph != null
                                              ? 8
                                              : item.columnGap ?? 8,
                                        ),
                                      Expanded(
                                        child: second == null
                                            ? Text(
                                                choices[i].label,
                                                maxLines: choice.glyph != null
                                                    ? 1
                                                    : null,
                                                overflow: choice.glyph != null
                                                    ? TextOverflow.ellipsis
                                                    : null,
                                                textAlign:
                                                    widget.glyph != null &&
                                                        choice.glyph == null
                                                    ? TextAlign.end
                                                    : TextAlign.start,
                                              )
                                            : Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    choices[i].label,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  Text(
                                                    second,
                                                    maxLines:
                                                        choices[i]
                                                                .wrapDescription &&
                                                            choices[i]
                                                                    .description !=
                                                                null
                                                        ? null
                                                        : 1,
                                                    overflow:
                                                        choices[i]
                                                                .wrapDescription &&
                                                            choices[i]
                                                                    .description !=
                                                                null
                                                        ? TextOverflow.visible
                                                        : TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      height: 16 / 12,
                                                      color:
                                                          t.colors['foreground-muted'] ??
                                                          t.muted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                      ),
                                      if (selected) ...[
                                        SizedBox(width: item.columnGap ?? 0),
                                        RaftRecipeBox(
                                          style: recipe.itemIndicator,
                                          tokens: tokens,
                                          child: RaftIcon(
                                            RaftGlyph.check,
                                            size: recipe.itemIndicator
                                                .target('& > svg')!
                                                .width!,
                                            color: recipe.itemIndicator.color
                                                ?.resolve(tokens),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                                return row;
                              },
                            ),
                          ],
                          if (choices.isEmpty && emptyLabel != null)
                            RaftRecipeBox(
                              style: r.empty,
                              tokens: tokens,
                              child: Text(
                                raftText(context, emptyLabel),
                                textAlign: TextAlign.center,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ?widget.footer,
            ],
          ),
        ),
      ),
    );
    return widget.snapToDevicePixels ? RaftCssPixelSnap(child: panel) : panel;
  }
}

class RaftComboboxGroupLabel extends StatelessWidget {
  const RaftComboboxGroupLabel(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), tokens = t.recipeTokens;
    final r = RaftComboboxRecipe.resolve(
      inputOwner: RaftComboboxRecipeInputOwner.group,
      states: t.recipeStates(responsive: true),
      tokens: tokens,
    );
    final base = RaftTypography.body(t, size: 14, line: 20);
    return Semantics(
      header: true,
      child: RaftRecipeBox(
        style: r.groupLabel,
        tokens: tokens,
        child: Text(
          raftText(context, label),
          style: r.groupLabel.text(tokens, base: base),
        ),
      ),
    );
  }
}
