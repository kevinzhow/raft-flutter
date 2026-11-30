part of 'dialog.dart';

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
    final footerGap =
        d.footerGap ??
        (hasDescription
            ? RaftWebDialogCardRecipe.resolve(
                states: states,
                tokens: tokens,
              ).header.margin.bottom
            : product.header.margin.bottom);
    final contentInset = product.body.padding;
    final header = product.header;
    final body = KeyedSubtree(key: _body, child: d.child!);
    final footer = d.footer == null
        ? null
        : KeyedSubtree(key: _footer, child: d.footer!);
    final actions = d.cardActions == null
        ? null
        : KeyedSubtree(key: _actions, child: d.cardActions!);
    final titleText = raftText(context, d.title! as String);
    if (RaftFormFrame.sheetOf(context)) {
      final commit = d.sheetCommit;
      final closeBtn = !d.showClose
          ? const SizedBox.shrink()
          : commit != null
          ? RaftPanelAction(
              glyph: RaftGlyph.x,
              tooltip: 'Close',
              onPressed: d.closeEnabled
                  ? raftGuardedClose(context, d.onClose)
                  : null,
            )
          : RaftDialogClose._product(
              onPressed: raftGuardedClose(context, d.onClose),
              enabled: d.closeEnabled,
            );
      final sheet = RaftFormSheet(
        title: titleText,
        onClose: d.closeEnabled ? d.onClose : null,
        titleGlyph: d.titleGlyph,
        closeButton: closeBtn,
        body: body,
        commit: commit,
        footer: commit == null ? footer ?? actions : null,
        showHandle: commit == null,
      );
      return commit == null
          ? sheet
          : Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              role: SemanticsRole.dialog,
              label: titleText,
              child: sheet,
            );
    }
    final base = RaftDialogSurfaceRecipe.resolve(
      states: states,
      tokens: tokens,
    ).root;
    final combined = base.copyWith(
      properties: {...base.properties, ...product.root.properties},
    );
    final media = MediaQuery.of(context);
    final scrollPlatform = ScrollConfiguration.of(context).getPlatform(context);
    final desktopScrollbar =
        scrollPlatform == TargetPlatform.linux ||
        scrollPlatform == TargetPlatform.macOS ||
        scrollPlatform == TargetPlatform.windows;
    final scrollbarTheme = ScrollbarTheme.of(context);
    final thickness = scrollbarTheme.thickness;
    final scrollbarGutter =
        [
          thickness?.resolve(<WidgetState>{}),
          thickness?.resolve({WidgetState.hovered}),
          thickness?.resolve({WidgetState.dragged}),
          thickness?.resolve({WidgetState.hovered, WidgetState.dragged}),
        ].whereType<double>().fold(12.0, math.max) +
        2 * math.max(0.0, scrollbarTheme.crossAxisMargin ?? 2) +
        (Directionality.of(context) == TextDirection.ltr
            ? media.padding.right
            : media.padding.left);
    Widget titleContent = Text(
      titleText,
      // Never inherit fallback underline decoration on routes without Material.
      style: product.title.text(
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
    final headerRow = Padding(
      padding: EdgeInsets.only(bottom: header.margin.bottom),
      child: Row(
        spacing: header.columnGap ?? 0,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Semantics(header: true, child: titleContent)),
          if (d.showClose)
            RaftDialogClose._product(
              onPressed: raftGuardedClose(context, d.onClose),
              enabled: d.closeEnabled,
            ),
        ],
      ),
    );
    final heading = d.description == null
        ? headerRow
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              headerRow,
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
    Widget scrollingContent({
      required bool includeHeading,
      required bool includeFooter,
    }) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (includeHeading) heading,
        body,
        if (includeFooter && footer != null) ...[
          SizedBox(height: footerGap),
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
      label: titleText,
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
                child: Padding(
                  padding: scaled ? EdgeInsets.zero : contentInset,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (scaled) ...[
                        if (actions == null)
                          Padding(
                            padding: contentInset.copyWith(bottom: 0),
                            child: heading,
                          ),
                        Flexible(
                          child: SingleChildScrollView(
                            // Leave room for overlaying desktop scrollbars.
                            padding:
                                EdgeInsets.fromLTRB(
                                  contentInset.left,
                                  actions != null ? contentInset.top : 0,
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
                              includeHeading: actions != null,
                              includeFooter: !d.pinFooterAtLargeText,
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
                                SizedBox(height: footerGap),
                                footer,
                              ],
                            ),
                          ),
                      ] else if (capped)
                        Flexible(
                          child: SingleChildScrollView(
                            child: scrollingContent(
                              includeHeading: true,
                              includeFooter: true,
                            ),
                          ),
                        )
                      else ...[
                        heading,
                        body,
                        if (footer != null) ...[
                          SizedBox(height: footerGap),
                          footer,
                        ],
                      ],
                      if (actions != null)
                        Padding(
                          padding: scaled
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
    return LayoutBuilder(
      builder: (context, box) {
        final framed = RaftFormFrame.framedOf(context);
        final hasOuterPadding =
            framed ||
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
        if (!box.hasBoundedHeight && !scaled) {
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
        final vMargin = !box.hasBoundedHeight || !framed
            ? RaftSpace.x4 * 2 + media.padding.vertical
            : 0.0;
        final baseHeight = box.hasBoundedHeight
            ? box.maxHeight
            : media.size.height;
        final available = (baseHeight - vMargin - keyboard).clamp(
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
