part of 'dialog.dart';

/// A footer's commit action when the footer is one of the shared action rows:
/// the last button (Cancel first, commit last), on a phone sheet's head.
Widget? _dialogSheetCommit(Widget? widget) {
  switch (widget) {
    case null:
      return null;
    case RaftAgentDialogFooter(:final children):
    case RaftButtonWrap(:final children):
    case RaftDialogFooter(:final children):
    case RaftDialogActions(:final children):
    case RaftActionRow(:final children):
    case Wrap(:final children):
      if (children.isEmpty) return null;
      final last = children.last;
      return _isSheetCommitAction(last) ? last : _dialogSheetCommit(last);
    case Padding(:final child):
      return _dialogSheetCommit(child);
    case Align(:final child):
      return _dialogSheetCommit(child);
    case KeyedSubtree(:final child):
      return _dialogSheetCommit(child);
    case ListenableBuilder():
      return null;
    default:
      return null;
  }
}

bool _isSheetCommitAction(Widget widget) =>
    widget is RaftButton || widget is RaftAgentDialogButton;

class _CardDialogParts extends StatefulWidget {
  const _CardDialogParts({required this.dialog});
  final RaftDialog dialog;
  @override
  State<_CardDialogParts> createState() => _CardDialogPartsState();
}

class _CardDialogPartsState extends State<_CardDialogParts> {
  final _body = GlobalKey(debugLabel: 'dialog body');
  final _footer = GlobalKey(debugLabel: 'dialog footer');
  final _actions = GlobalKey(debugLabel: 'dialog actions');

  @override
  Widget build(BuildContext context) {
    final d = widget.dialog;
    final t = RaftTokens.of(context), tokens = t.recipeTokens;
    final states = t.recipeStates(responsive: true);
    final hasDescription = d.description != null;
    final product = RaftWebDialogCardRecipe.resolve(
      description: hasDescription,
      states: states,
      tokens: tokens,
    );
    // The gap above a footer is the header's `mb-4`, with or without text.
    final footerMargin = hasDescription
        ? RaftWebDialogCardRecipe.resolve(
            states: states,
            tokens: tokens,
          ).header.margin.bottom
        : product.header.margin.bottom;
    final root = product.root;
    final contentInset = product.body.padding;
    final header = product.header;
    final title = product.title;
    final body = KeyedSubtree(key: _body, child: d.child!);
    final footer = d.footer == null
        ? null
        : KeyedSubtree(key: _footer, child: d.footer!);
    final actions = d.cardActions == null
        ? null
        : KeyedSubtree(key: _actions, child: d.cardActions!);
    if (RaftFormFrame.sheetOf(context)) {
      final commit = d.keepSheetFooter
          ? null
          : (d.sheetCommit ??
                _dialogSheetCommit(d.footer) ??
                _dialogSheetCommit(d.cardActions));
      if (commit != null) {
        final title = raftText(context, d.title! as String);
        return Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          role: SemanticsRole.dialog,
          label: title,
          child: RaftFormSheet(
            key: d.contentKey,
            title: title,
            onClose: d.closeEnabled ? d.onClose : null,
            titleGlyph: d.titleGlyph,
            closeButton: d.showClose
                ? RaftPanelAction(
                    glyph: RaftGlyph.x,
                    tooltip: 'Close',
                    onPressed: d.closeEnabled
                        ? raftGuardedClose(context, d.onClose)
                        : null,
                  )
                : const SizedBox.shrink(),
            body: body,
            commit: commit,
            showHandle: false,
          ),
        );
      }
      return RaftFormSheet(
        key: d.contentKey,
        title: raftText(context, d.title! as String),
        onClose: d.closeEnabled ? d.onClose : null,
        closeButton: d.showClose
            ? RaftDialogClose._product(
                onPressed: raftGuardedClose(context, d.onClose),
                enabled: d.closeEnabled,
              )
            : const SizedBox.shrink(),
        titleGlyph: d.titleGlyph,
        body: body,
        footer: footer ?? actions,
      );
    }
    final base = RaftDialogSurfaceRecipe.resolve(
      states: states,
      tokens: tokens,
    ).root;
    final combined = base.copyWith(
      properties: {...base.properties, ...root.properties},
    );
    final media = MediaQuery.of(context);
    final scrollPlatform = ScrollConfiguration.of(context).getPlatform(context);
    final desktopScrollbar = switch (scrollPlatform) {
      TargetPlatform.linux ||
      TargetPlatform.macOS ||
      TargetPlatform.windows => true,
      _ => false,
    };
    final scrollbarTheme = ScrollbarTheme.of(context);
    final thickness = scrollbarTheme.thickness;
    final scrollbarInset = Directionality.of(context) == TextDirection.ltr
        ? media.padding.right
        : media.padding.left;
    final scrollbarGutter =
        [
          thickness?.resolve(<WidgetState>{}),
          thickness?.resolve({WidgetState.hovered}),
          thickness?.resolve({WidgetState.dragged}),
          thickness?.resolve({WidgetState.hovered, WidgetState.dragged}),
        ].whereType<double>().fold(12.0, math.max) +
        2 * math.max(0.0, scrollbarTheme.crossAxisMargin ?? 2) +
        scrollbarInset;
    Widget titleContent = Text(
      raftText(context, d.title! as String),
      // A route without a Material ancestor hands down Flutter's fallback
      // style (double yellow underline): the title never inherits a decoration.
      style: title.text(
        tokens,
        base: DefaultTextStyle.of(context).style
            .copyWith(decoration: TextDecoration.none),
      ),
    );
    if (d.titleGlyph case final glyph?) {
      titleContent = Row(
        spacing: header.columnGap ?? 0,
        children: [
          RaftIcon(glyph, size: product.glyph.width!),
          Expanded(child: titleContent),
        ],
      );
    }
    final closeButton = d.showClose
        ? RaftDialogClose._product(
            onPressed: raftGuardedClose(context, d.onClose),
            enabled: d.closeEnabled,
          )
        : null;
    // [beside] puts the close button on the title's row. A pinned heading
    // drops it: the button is pinned on its own row instead, so the title is
    // free to scroll (a title wraps to hundreds of pixels at large text).
    Widget headerRowOf({required bool beside}) => Padding(
      padding: EdgeInsets.only(bottom: header.margin.bottom),
      child: Row(
        spacing: header.columnGap ?? 0,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Semantics(header: true, child: titleContent)),
          if (beside && closeButton != null) closeButton,
        ],
      ),
    );
    Widget headingOf({required bool beside}) => d.description == null
        ? headerRowOf(beside: beside)
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              headerRowOf(beside: beside),
              Padding(
                padding: product.description.margin,
                child: Text(
                  raftText(context, d.description!),
                  style: product.description.text(
                    tokens,
                    base: DefaultTextStyle.of(context).style,
                  ),
                ),
              ),
            ],
          );
    final heading = headingOf(beside: true);
    // A scaled card with no action row of its own pins the close button and
    // scrolls the title with the body; a card with one already scrolls its
    // whole heading under the pinned actions.
    final pinsClose = actions == null && closeButton != null;
    Widget scrollingContent({
      required bool includeHeading,
      required bool includeFooter,
      bool closeBeside = true,
    }) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (includeHeading) headingOf(beside: closeBeside),
        body,
        if (includeFooter && footer != null) ...[
          SizedBox(height: d.footerGap ?? footerMargin),
          footer,
        ],
      ],
    );
    Widget card({
      required bool scaled,
      required double maxWidth,
      bool capped = false,
    }) => Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      role: SemanticsRole.dialog,
      label: raftText(context, d.title! as String),
      child: Material(
        type: MaterialType.transparency,
        child: RaftTapSlopHost(
          child: SizedBox(
            width: maxWidth,
            child: RaftDialogSurface(
              key: d.contentKey,
              surfaceStyle: combined,
              child: Material(
                type: MaterialType.transparency,
                // Web pads the ScrollArea content, not the surface.
                child: Padding(
                  padding: scaled || capped ? EdgeInsets.zero : contentInset,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (scaled) ...[
                        // Only the close button is pinned above the body: a
                        // pinned title takes the whole card at large text
                        // (hundreds of pixels once it wraps), which leaves the
                        // body nothing and pushes a pinned footer off screen.
                        if (pinsClose)
                          Padding(
                            padding: contentInset.copyWith(bottom: 0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [closeButton],
                            ),
                          ),
                        Flexible(
                          child: SingleChildScrollView(
                            // Desktop scrollbars overlay the content. Leave room
                            // for their track (including safe-area inset) so
                            // scaled actions remain clickable while scrolling.
                            padding:
                                EdgeInsets.fromLTRB(
                                  contentInset.left,
                                  pinsClose ? 0 : contentInset.top,
                                  contentInset.right,
                                  actions == null &&
                                          !(d.pinFooterAtLargeText &&
                                              footer != null)
                                      ? contentInset.bottom
                                      : 0,
                                ).add(
                                  desktopScrollbar
                                      ? EdgeInsetsDirectional.only(
                                          end: scrollbarGutter,
                                        )
                                      : EdgeInsets.zero,
                                ),
                            child: scrollingContent(
                              includeHeading: true,
                              includeFooter: !d.pinFooterAtLargeText,
                              closeBeside: !pinsClose,
                            ),
                          ),
                        ),
                        if (d.pinFooterAtLargeText && footer != null)
                          Padding(
                            padding: contentInset.copyWith(top: 0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(height: d.footerGap ?? footerMargin),
                                footer,
                              ],
                            ),
                          ),
                      ] else if (capped) ...[
                        // The popup is capped at `100dvh - 2rem`; its content
                        // (heading, body, footer) scrolls inside it.
                        Flexible(
                          child: SingleChildScrollView(
                            padding:
                                EdgeInsets.fromLTRB(
                                  contentInset.left,
                                  contentInset.top,
                                  contentInset.right,
                                  actions != null ? 0 : contentInset.bottom,
                                ).add(
                                  desktopScrollbar &&
                                          scrollbarGutter > contentInset.right
                                      ? EdgeInsetsDirectional.only(
                                          end:
                                              scrollbarGutter -
                                              contentInset.right,
                                        )
                                      : EdgeInsets.zero,
                                ),
                            child: scrollingContent(
                              includeHeading: true,
                              includeFooter: true,
                            ),
                          ),
                        ),
                      ] else ...[
                        heading,
                        body,
                        if (footer != null) ...[
                          SizedBox(height: d.footerGap ?? footerMargin),
                          footer,
                        ],
                      ],
                      if (actions != null)
                        Padding(
                          padding: scaled || capped
                              ? contentInset.copyWith(top: 0)
                              : EdgeInsets.zero,
                          child: actions,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // Web Modal scrolls the entire natural-height card. An enclosing Modal or
    // form frame already supplies that scrollport; a bare dialog route needs
    // one here. Above the default text size, cap the surface and scroll its
    // content: an explicit action row stays visible, otherwise the close
    // button does. Forms can also pin their footer for keyboard and submit
    // access. Only bounded controls are ever pinned, so the title can never
    // crowd the body or the footer out of the card.
    return LayoutBuilder(
      builder: (context, box) {
        final hasOuterPadding =
            RaftFormFrame.framedOf(context) ||
            context.findAncestorWidgetOfExactType<RaftModalBackdrop>() != null;
        final horizontalMargin = hasOuterPadding
            ? 0.0
            : RaftSpace.x4 * 2 + media.padding.horizontal;
        final availableWidth = box.hasBoundedWidth
            ? box.maxWidth - horizontalMargin
            : media.size.width - RaftSpace.x4 * 2 - media.padding.horizontal;
        final maxWidth = math.min(
          d.maxWidth ?? product.defaultWidth.maxWidth!,
          math.max(0.0, availableWidth),
        );
        final scaled = RaftScaled.grows(context);
        final keyboard = media.viewInsets.bottom;
        if (!box.hasBoundedHeight) {
          if (!scaled) {
            // Inside a modal backdrop the popup is capped at `100dvh - 2rem`
            // and scrolls its own content (raft-ui Dialog).
            final cap = RaftModalCardCap.of(context);
            return Align(
              widthFactor: 1,
              heightFactor: 1,
              child: cap == null
                  ? card(scaled: false, maxWidth: maxWidth)
                  : ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: cap),
                      child: card(
                        scaled: false,
                        maxWidth: maxWidth,
                        capped: true,
                      ),
                    ),
            );
          }
          final available =
              (media.size.height -
                      RaftSpace.x4 * 2 -
                      media.padding.vertical -
                      keyboard)
                  .clamp(0.0, double.infinity);
          return Padding(
            padding: EdgeInsets.only(bottom: keyboard),
            child: Align(
              widthFactor: 1,
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: available),
                child: card(scaled: true, maxWidth: maxWidth),
              ),
            ),
          );
        }
        // The presented form frame already supplies its outer safe-area and
        // 16px margins. A bare card supplies those margins itself.
        final margin = RaftFormFrame.framedOf(context)
            ? 0.0
            : RaftSpace.x4 * 2 + media.padding.vertical;
        final available = (box.maxHeight - margin - keyboard).clamp(
          0.0,
          double.infinity,
        );
        return Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: available),
              child: scaled
                  ? card(scaled: true, maxWidth: maxWidth)
                  : SingleChildScrollView(
                      child: card(scaled: false, maxWidth: maxWidth),
                    ),
            ),
          ),
        );
      },
    );
  }
}
