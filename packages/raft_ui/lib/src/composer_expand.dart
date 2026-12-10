import 'card.dart' show RaftCard;

import 'raft/segmented_control.dart'
    show RaftSegmentedControl, RaftSegmentedOption;

import 'package:flutter/material.dart';

import 'composer_recipe.dart';
import 'composer_tool_button.dart';
import 'design_primitives.dart';
import 'dialog_card.dart' show RaftRecipeButton;
import 'icons.dart';
import 'localization.dart';
import 'markdown_editing.dart';
import 'message_body.dart';
import 'presentation.dart';
import 'raft/button.dart';
import 'sheet.dart';
import 'recipes/button_variants.g.dart';
import 'separator.dart';
import 'settings_layout.dart' show RaftSpace;
import 'text_scaling.dart' show RaftScaled;
import 'tap_slop.dart';
import 'theme.dart';

// The expandable composer: the expand button on the inline editor, the
// Markdown toolbar, and the expanded editor (desktop dialog / phone page).

/// Frames the inline editor: from [expandAtLines] lines on, a small expand
/// button sits at the editor's top-right and the text keeps clear of it.
///
/// The line count is always measured with the button's slot reserved, so
/// showing the button never changes whether it is shown (no flicker at the
/// threshold). The editor stays at the same position in the tree whether or
/// not the button is shown, so focus and the IME connection survive.
class RaftComposerExpandable extends StatelessWidget {
  const RaftComposerExpandable({
    super.key,
    required this.text,
    required this.recipe,
    required this.onExpand,
    required this.builder,
    this.editorInset,
    this.canExpand = true,
  });

  /// Lines at which the expand button appears ("more than two lines").
  static const expandAtLines = 3;

  final String text;
  final RaftComposerRecipe recipe;
  final bool canExpand;

  /// The authored input inset after allocating a CSS negative action margin.
  /// Counting lines and placing the input must use the same available width.
  final EdgeInsets? editorInset;
  final VoidCallback? onExpand;

  /// Builds the editor with the inset it must use.
  final Widget Function(EdgeInsets inset) builder;

  static const _face = RaftMetrics.buttonXs;
  static const _slot = _face + RaftSpace.x1;

  static int lineCount(
    String text,
    TextStyle style,
    double width,
    TextScaler scaler,
  ) {
    if (text.isEmpty || width <= 0) return 1;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: width);
    final lines = painter.computeLineMetrics().length;
    painter.dispose();
    return lines;
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final base = editorInset ?? recipe.editorInset;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - base.horizontal - _slot;
        final show =
            canExpand &&
            lineCount(text, recipe.editorText, width, scaler) >= expandAtLines;
        final inset = show ? base.copyWith(right: base.right + _slot) : base;
        return Stack(
          children: [
            builder(inset),
            if (show)
              Positioned(
                top: (base.top - RaftSpace.x1).clamp(0.0, double.infinity),
                right: (base.right - RaftSpace.x1).clamp(0.0, double.infinity),
                child: RaftComposerToolButton(
                  key: const ValueKey('composer-expand'),
                  glyph: RaftGlyph.maximize2,
                  tooltip: 'Expand Editor',
                  face: _face,
                  framed: true,
                  prominent: true,
                  onPressed: onExpand,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The expanded editor's spacing. One inner padding and one vertical beat,
/// shared by every row of the card, so the toolbar, the editor text, the
/// preview and the action row line up on the left and the right, and the gaps
/// between rows are equal. Both come from the raft_ui spacing scale; nothing
/// in the expanded editor adds its own number.
abstract final class RaftComposerExpandedLayout {
  /// Left and right padding inside the card: toolbar, text, preview, actions.
  static const pad = RaftSpace.x3;

  /// The vertical beat: above and below the toolbar, above the text, below it,
  /// and below the action row.
  static const gap = RaftSpace.x2;

  /// The toolbar button face (the edge that must meet [pad]).
  static const toolFace = RaftMetrics.buttonSm;
}

typedef _ComposerFormatTool = (
  RaftGlyph glyph,
  String tooltip,
  TextEditingValue Function(TextEditingValue) edit,
);

/// The Markdown toolbar: only styles the message renderer draws. Each button
/// edits the draft through [RaftMarkdownFormat] and leaves the editor focused.
class RaftComposerFormatToolbar extends StatelessWidget {
  const RaftComposerFormatToolbar({
    super.key,
    required this.controller,
    this.editorFocus,
    this.menuSide = RaftDropdownSide.bottom,
    this.preview,
    this.onPreview,
  });
  final TextEditingController controller;
  final FocusNode? editorFocus;
  final RaftDropdownSide menuSide;

  /// Desktop only: whether the preview pane is showing, and its toggle.
  final bool? preview;
  final VoidCallback? onPreview;

  // ComposerFormatBar folds the block group below its 30rem container query.
  static const _compactWidth = 30 * 16.0;

  bool get _composing {
    final range = controller.value.composing;
    return range.isValid && !range.isCollapsed;
  }

  void _apply(TextEditingValue Function(TextEditingValue) op) {
    // An IME composition is the input method's until it commits.
    if (_composing) return;
    controller.value = op(controller.value);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(width: RaftSpace.half);
    const separator = Padding(
      padding: EdgeInsets.symmetric(horizontal: RaftSpace.x1),
      child: SizedBox(
        height: RaftSpace.x4,
        child: RaftSeparator(axis: Axis.vertical),
      ),
    );
    final text = <_ComposerFormatTool>[
      (RaftGlyph.bold, 'Bold', (v) => RaftMarkdownFormat.wrap(v, '**')),
      (RaftGlyph.italic, 'Italic', (v) => RaftMarkdownFormat.wrap(v, '*')),
      (
        RaftGlyph.strikethrough,
        'Strikethrough',
        (v) => RaftMarkdownFormat.wrap(v, '~~'),
      ),
    ];
    final _ComposerFormatTool code = (
      RaftGlyph.code,
      'Inline Code',
      (v) => RaftMarkdownFormat.wrap(v, '`', placeholder: 'code'),
    );
    final link = (RaftGlyph.link, 'Link', RaftMarkdownFormat.link);

    final _ComposerFormatTool numbered = (
      RaftGlyph.listOrdered,
      'Numbered List',
      (v) => RaftMarkdownFormat.linePrefix(v, '1. ', ordered: true),
    );
    final _ComposerFormatTool bulleted = (
      RaftGlyph.list,
      'Bulleted List',
      (v) => RaftMarkdownFormat.linePrefix(v, '- '),
    );
    final _ComposerFormatTool quote = (
      RaftGlyph.textQuote,
      'Quote',
      (v) => RaftMarkdownFormat.linePrefix(v, '> '),
    );
    final codeBlock = (
      RaftGlyph.terminal,
      'Code Block',
      RaftMarkdownFormat.codeBlock,
    );

    final heading = (RaftGlyph.heading, 'Heading', RaftMarkdownFormat.heading);
    final _ComposerFormatTool tasks = (
      RaftGlyph.listChecks,
      'Task List',
      (v) => RaftMarkdownFormat.linePrefix(v, '- [ ] '),
    );
    final _ComposerFormatTool table = (
      RaftGlyph.table,
      'Table',
      (v) => RaftMarkdownFormat.insert(v, RaftMarkdownFormat.table),
    );
    final _ComposerFormatTool divider = (
      RaftGlyph.minus,
      'Divider',
      (v) => RaftMarkdownFormat.insert(v, RaftMarkdownFormat.rule),
    );
    final _ComposerFormatTool mention = (
      RaftGlyph.atSign,
      'Mention',
      (v) => RaftMarkdownFormat.trigger(v, '@'),
    );
    final _ComposerFormatTool channel = (
      RaftGlyph.hash,
      'Channel or Task',
      (v) => RaftMarkdownFormat.trigger(v, '#'),
    );

    List<Widget> group(List<_ComposerFormatTool> tools) => [
      for (final (index, (glyph, tooltip, edit)) in tools.indexed) ...[
        if (index > 0) gap,
        RaftComposerToolButton(
          glyph: glyph,
          tooltip: tooltip,
          onPressed: () => _apply(edit),
        ),
      ],
    ];
    RaftMenuEntry entry(_ComposerFormatTool tool) {
      final (glyph, tooltip, edit) = tool;
      return RaftMenuEntry(
        glyph: glyph,
        label: raftText(context, tooltip),
        onPressed: () {
          _apply(edit);
          final focus = editorFocus;
          if (focus != null && focus.context != null) focus.requestFocus();
        },
      );
    }

    final moreLabel = raftText(context, 'More formatting');
    return Semantics(
      container: true,
      label: raftText(context, 'Formatting'),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RaftComposerExpandedLayout.pad,
          vertical: RaftComposerExpandedLayout.gap,
        ),
        child: Row(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < _compactWidth) {
                    return Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ...group(text),
                        separator,
                        ...group([code, link]),
                        separator,
                        RaftDropdownMenu(
                          label: moreLabel,
                          side: menuSide,
                          enabled: !_composing,
                          triggerBuilder: (_, focus, open) => RaftButton(
                            key: const ValueKey('composer-format-more'),
                            glyph: RaftGlyph.ellipsis,
                            tooltip: moreLabel,
                            semanticLabel: moreLabel,
                            uiVariant: RaftButtonVariant.ghost,
                            uiSize: RaftButtonSize.iconMd,
                            focusNode: focus,
                            focusOnPointer: false,
                            onPressed: open,
                          ),
                          entries: [
                            for (final tool in [
                              numbered,
                              bulleted,
                              quote,
                              codeBlock,
                            ])
                              entry(tool),
                            const RaftMenuEntry.separator(),
                            for (final tool in [
                              heading,
                              tasks,
                              table,
                              divider,
                              mention,
                              channel,
                            ])
                              entry(tool),
                          ],
                        ),
                      ],
                    );
                  }
                  final wideSeparator = Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: RaftSpace.x1_5,
                    ),
                    child: SizedBox(
                      width: 1,
                      height: RaftSpace.x4,
                      child: ColoredBox(
                        color: _ruleColor(RaftTokens.of(context)),
                      ),
                    ),
                  );
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ...group(text),
                        wideSeparator,
                        ...group([heading, quote, bulleted, numbered, tasks]),
                        wideSeparator,
                        ...group([code, codeBlock, link, table, divider]),
                        wideSeparator,
                        ...group([mention, channel]),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (preview != null) ...[
              const SizedBox(width: RaftSpace.x2),
              RaftComposerToolButton(
                key: const ValueKey('composer-preview-toggle'),
                glyph: preview! ? RaftGlyph.eye : RaftGlyph.eyeOff,
                tooltip: preview! ? 'Hide Preview' : 'Show Preview',
                on: preview!,
                onPressed: onPreview,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Color _ruleColor(RaftTokens t) => t.colors['line-muted']!;

class _Rule extends StatelessWidget {
  const _Rule({super.key, this.vertical = false});
  final bool vertical;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final w = 1.0;
    return vertical
        ? SizedBox(
            width: w,
            child: ColoredBox(color: _ruleColor(t)),
          )
        : SizedBox(
            height: w,
            child: ColoredBox(color: _ruleColor(t)),
          );
  }
}

/// The expanded editor, in whatever form the window has (see
/// [RaftPresentationPolicy.editor]). [RaftSurfaceForm.dialog]: the card of a
/// centered dialog with the editor and a live preview side by side. Any other
/// form (the phone's bottom sheet): a Write / Preview switch above the card and
/// the toolbar under the text, riding above the keyboard.
///
/// It borrows everything from the composer that opened it: [editor] is that
/// composer's own text field (same controller, so the draft, selection and
/// mentions are shared), [footer] its action row, [frameEditor] wraps the field
/// for the @ / # suggestions. The editor keeps its state when the form changes.
class RaftComposerExpandedView extends StatefulWidget {
  const RaftComposerExpandedView({
    super.key,
    this.form = RaftSurfaceForm.dialog,
    required this.title,
    required this.controller,
    required this.editor,
    this.editorFocus,
    required this.footer,
    required this.onCollapse,
    this.attachments,
    this.notice,
    this.previewBuilder,
    this.previewText,
  });
  final RaftSurfaceForm form;
  final String title;
  final TextEditingController controller;

  /// The composer's text field, built for the expanded editor.
  final Widget editor;
  final FocusNode? editorFocus;

  /// Builds the action row (attach, task, send) for the given recipe.
  final Widget Function(RaftComposerRecipe recipe) footer;
  final VoidCallback onCollapse;
  final Widget? attachments;
  final Widget? notice;

  /// Renders the Markdown as it will be sent; defaults to [RaftMessageBody].
  final Widget Function(BuildContext context, String content)? previewBuilder;
  final String? previewText;

  static const dialogMaxWidth = 1040.0, dialogMaxHeight = 760.0;

  @override
  State<RaftComposerExpandedView> createState() =>
      _RaftComposerExpandedViewState();
}

class _RaftComposerExpandedViewState extends State<RaftComposerExpandedView> {
  // Each layout remembers its own preview choice, so a resize across the
  // breakpoint never hides the editor: the dialog shows the preview beside the
  // text by default, the sheet shows Write first.
  bool sidePreview = true, pagePreview = false;

  // Keeps the editor's state (focus, IME connection, caret) when the layout
  // moves it: preview on or off, dialog to sheet.
  final editorKey = GlobalKey(debugLabel: 'expanded editor');

  bool get compact => widget.form != RaftSurfaceForm.dialog;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final phone = compact;
    final recipe = RaftComposerRecipe(t, desktop: !phone, bottomSafeInset: 0);
    const pad = RaftComposerExpandedLayout.pad;
    const gap = RaftComposerExpandedLayout.gap;
    final text = (widget.previewText ?? widget.controller.text).trim();

    final editor = Padding(
      padding: const EdgeInsets.fromLTRB(pad, gap, pad, gap),
      child: KeyedSubtree(key: editorKey, child: widget.editor),
    );
    final previewPane = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(pad, gap, pad, 0),
          child: Text(
            raftText(context, 'Preview · as sent'),
            style: RaftTypography.body(
              t,
              size: 11,
              line: 16,
              weight: FontWeight.w700,
              color: t.colors['foreground-placeholder'],
            ).copyWith(letterSpacing: .6),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            key: const ValueKey('composer-preview'),
            padding: const EdgeInsets.fromLTRB(pad, gap, pad, gap),
            child: text.isEmpty
                ? Text(
                    raftText(context, 'Nothing to preview yet'),
                    style: recipe.placeholder,
                  )
                : (widget.previewBuilder?.call(context, text) ??
                      RaftMessageBody(content: text)),
          ),
        ),
      ],
    );
    final toolbar = RaftComposerFormatToolbar(
      controller: widget.controller,
      editorFocus: widget.editorFocus,
      menuSide: phone ? RaftDropdownSide.top : RaftDropdownSide.bottom,
      preview: phone ? null : sidePreview,
      onPreview: phone
          ? null
          : () => setState(() => sidePreview = !sidePreview),
    );
    final Widget body = phone
        ? (pagePreview ? previewPane : editor)
        : (sidePreview
              ? Row(
                  children: [
                    Expanded(child: editor),
                    const _Rule(vertical: true),
                    Expanded(child: previewPane),
                  ],
                )
              : editor);

    final card = DecoratedBox(
      key: const ValueKey('composer-expanded-card'),
      decoration: recipe.shellDecoration(focused: true),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(recipe.shellRadius),
        // The whole card, padding included, is the field's: on desktop a
        // click outside a field's tap region unfocuses it, and the platform
        // commits a composition before the toolbar button even runs.
        child: TapRegion(
          groupId: EditableText,
          behavior: HitTestBehavior.opaque,
          child: RaftTapSlopHost(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Desktop: toolbar above the text. Phone: between the text and
                // the action row, so it rides directly above the keyboard.
                if (!phone) ...[
                  toolbar,
                  const _Rule(key: ValueKey('composer-toolbar-rule')),
                ],
                Expanded(child: body),
                if (phone && !pagePreview) ...[
                  const _Rule(key: ValueKey('composer-toolbar-rule')),
                  toolbar,
                ],
                if (widget.attachments != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(pad, 0, pad, gap),
                    child: widget.attachments!,
                  ),
                if (widget.notice case final notice?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(pad, 0, pad, gap),
                    child: notice,
                  ),
                widget.footer(recipe),
              ],
            ),
          ),
        ),
      ),
    );

    final grows = RaftScaled.grows(context);
    final title = Text(
      widget.title,
      maxLines: grows ? null : 1,
      overflow: grows ? TextOverflow.clip : TextOverflow.ellipsis,
      style: RaftTypography.heading(t, size: 18, line: 28, color: t.ink),
    );
    final collapse = RaftRecipeButton(
      key: const ValueKey('composer-collapse'),
      variant: RaftButtonRecipeVariant.ghost,
      size: RaftButtonRecipeSize.iconSm,
      glyph: RaftGlyph.minimize2,
      tooltip: raftText(context, 'Collapse Editor'),
      onPressed: widget.onCollapse,
      foreground: t.colors['foreground-muted'],
    );

    if (!phone) {
      return Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: widget.title,
        child: RaftCard(
          dialog: true,
          maxWidth: RaftComposerExpandedView.dialogMaxWidth,
          padding: const EdgeInsets.all(RaftSpace.x6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                spacing: RaftSpace.x4,
                children: [
                  Expanded(child: title),
                  collapse,
                ],
              ),
              const SizedBox(height: RaftSpace.x4),
              Flexible(child: card),
            ],
          ),
        ),
      );
    }
    // Larger text reflows: the Write / Preview switch drops under the title.
    Widget switcher({
      required Widget collapse,
      required Widget title,
      required Widget segmented,
    }) => grows
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x2,
            children: [
              Row(
                spacing: RaftSpace.x2,
                children: [
                  collapse,
                  Expanded(child: title),
                ],
              ),
              segmented,
            ],
          )
        : Row(
            spacing: RaftSpace.x2,
            children: [
              collapse,
              Expanded(child: title),
              segmented,
            ],
          );
    // The sheet supplies the scrim, the handle, the safe areas and the keyboard
    // inset; this is its content: the header, then the card with the editor.
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: widget.title,
      child: RaftSheet.fixed(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(pad, 0, pad, gap),
              child: switcher(
                collapse: collapse,
                title: title,
                segmented: RaftSegmentedControl<bool>(
                  value: pagePreview,
                  items: [
                    RaftSegmentedOption(
                      value: false,
                      label: raftTextZh(context, 'Write', '编辑'),
                    ),
                    const RaftSegmentedOption(
                      value: true,
                      glyph: RaftGlyph.eye,
                      label: 'Preview',
                    ),
                  ],
                  onChanged: (v) => setState(() => pagePreview = v),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(pad, 0, pad, pad),
                child: card,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Layout of the dialog route: centered, capped, with the dialog's inset. The
/// route frame ([RaftDialogFrame]) does the same for the real editor; this is
/// for previews that draw the dialog without a route.
class RaftComposerExpandedDialog extends StatelessWidget {
  const RaftComposerExpandedDialog({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => RaftDialogFrame(
    maxWidth: RaftComposerExpandedView.dialogMaxWidth,
    maxHeight: RaftComposerExpandedView.dialogMaxHeight,
    fillsHeight: true,
    child: child,
  );
}
