import 'raft/segmented_control.dart'
    show RaftSegmentedControl, RaftSegmentedOption;
import 'raft/button.dart';
import 'raft/fit_toolbar.dart';
import 'banner.dart';
import 'card.dart' show RaftCard;

import 'package:flutter/material.dart';

import 'raft_underline.dart';
import 'system_inset.dart';
import 'design_primitives.dart'
    show
        RaftDropdownAlign,
        RaftDropdownMenu,
        RaftInheritedFontScope,
        RaftInteractive,
        RaftMenuEntry,
        RaftTypography;
import 'empty_state.dart';
import 'error_presentation.dart';
import 'icons.dart';
import 'idle_work.dart';
import 'indicators.dart' show RaftSkeleton, RaftSkeletonVariant;
import 'interaction.dart';
import 'list_items.dart' show RaftSectionEyebrow;
import 'localization.dart';
import 'overlays/dialog.dart';
import 'panel_layout.dart' show RaftCssText;
import 'pull_to_refresh.dart';
import 'recipe_min_height.dart' show RaftMinHeightBox;
import 'recipe_surface.dart';
import 'raft/avatar.dart';
import 'raft/badge.dart';
import 'raft/list_row.dart' show RaftListRowSkeleton;
import 'raft/status.dart' show RaftStatus, RaftStatusSize, RaftStatusVariant;
import 'token_geometry.dart';
import 'recipes/badge.g.dart';
import 'recipes/button_variants.g.dart'
    show RaftButtonRecipeSize, RaftButtonRecipeVariant;
import 'recipes/sans.g.dart';
import 'separator.dart';
import 'settings_controls.dart';
import 'settings_layout.dart';
import 'select_field.dart';
import 'surface_background_scope.dart';
import 'raft/ui_tokens.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftDesktopMetrics, RaftRadius, RaftTypeScale;
import 'tooltip.dart';
import 'viewport_breakpoints.dart';
import 'sized_image.dart';

enum RaftConnectedAppsTab { marketplace, installed, myApps }

enum RaftConnectedAppsLayout { grid, list }

@immutable
class RaftConnectedAppBadge {
  const RaftConnectedAppBadge(this.label, {this.variant, this.appearance});

  const RaftConnectedAppBadge.success(String label)
    : this(
        label,
        variant: RaftBadgeRecipeVariant.success,
        appearance: RaftBadgeRecipeAppearance.soft,
      );
  const RaftConnectedAppBadge.warning(String label)
    : this(
        label,
        variant: RaftBadgeRecipeVariant.warning,
        appearance: RaftBadgeRecipeAppearance.soft,
      );
  const RaftConnectedAppBadge.outline(String label)
    : this(label, appearance: RaftBadgeRecipeAppearance.outline);
  const RaftConnectedAppBadge.muted(String label)
    : this(
        label,
        variant: RaftBadgeRecipeVariant.muted,
        appearance: RaftBadgeRecipeAppearance.soft,
      );
  final String label;
  final RaftBadgeRecipeVariant? variant;
  final RaftBadgeRecipeAppearance? appearance;
}

enum RaftMarketplaceAppState { installed, install, available }

enum RaftAppLogoSize {
  xs(27, 11, 13),

  sm(32, 12, 16),

  md(48, 18, 28),

  lg(56, 20, 28);

  const RaftAppLogoSize(this.box, this.fontSize, this.lineHeight);
  final double box, fontSize, lineHeight;
}

@immutable
class RaftMarketplaceAppTile {
  const RaftMarketplaceAppTile({
    required this.id,
    required this.name,
    required this.initials,
    required this.byline,
    required this.state,
    required this.stateLabel,
    this.description,
    this.logoUrl,
    this.badge,
    this.botAction,
    this.onOpen,
  });
  final String id, name, initials, byline, stateLabel;
  final String? description, logoUrl;
  final RaftConnectedAppBadge? badge;
  final RaftMarketplaceAppState state;
  final Widget? botAction;
  final VoidCallback? onOpen;
}

@immutable
class RaftConnectedAppRow {
  const RaftConnectedAppRow({
    required this.id,
    required this.name,
    required this.initials,
    required this.meta,
    this.logoUrl,
    this.badges = const [],
    this.description,
    this.homepageUrl,
    this.homepageLabel,
    this.onOpenHomepage,
    this.statusHint,
    this.needsAdminReview = false,
    this.onOpenName,
    this.onReviewPermissions,
    this.actionLabel,
    this.actionGlyph,
    this.onAction,
  });
  final String id, name, initials;

  final String meta;
  final String? logoUrl, description, homepageUrl, homepageLabel, statusHint;
  final VoidCallback? onOpenHomepage;
  final List<RaftConnectedAppBadge> badges;
  final bool needsAdminReview;

  final VoidCallback? onOpenName;
  final VoidCallback? onReviewPermissions;

  final String? actionLabel;
  final RaftGlyph? actionGlyph;
  final VoidCallback? onAction;
}

class RaftConnectedAppsSection extends StatelessWidget {
  const RaftConnectedAppsSection({
    super.key,
    required this.tab,
    required this.counts,
    required this.onTab,
    required this.searchController,
    required this.category,
    required this.categories,
    required this.onCategory,
    required this.layout,
    required this.onLayout,
    this.adminNote,
    this.loading = false,
    this.scrollable = false,
    this.onRegister,
    this.onSearch,
    this.error,
    this.marketplace = const [],
    this.rows = const [],
    this.emptyMessage,
    this.myAppsIntro,
    this.reviewNote,
    this.secretReveal,
    this.marketplaceFooter,
    this.installedWarning,
    this.installedFooter,
    this.notice,
    this.standalone = false,
    this.typeFilter,
    this.sortFilter,
    this.onClearFilters,
    this.onBrowseMarketplace,
    this.onRetry,
    this.announceRetry = false,
    this.onRefresh,
    this.recommendation,
    this.emptyDetail,
    this.marketplaceLoading = false,
  });

  final Widget? secretReveal;
  final String? adminNote;
  final bool loading;

  final bool scrollable;

  final VoidCallback? onRegister;
  final RaftConnectedAppsTab tab;

  final ({int? marketplace, int installed, int myApps}) counts;
  final ValueChanged<RaftConnectedAppsTab> onTab;
  final TextEditingController searchController;
  final ValueChanged<String>? onSearch;
  final String category;

  final List<(String, String)> categories;
  final ValueChanged<String> onCategory;
  final RaftConnectedAppsLayout layout;
  final ValueChanged<RaftConnectedAppsLayout> onLayout;
  final String? error;
  final List<RaftMarketplaceAppTile> marketplace;
  final List<RaftConnectedAppRow> rows;

  final String? emptyMessage;
  final String? emptyDetail;
  final String? myAppsIntro, reviewNote;
  final Widget? marketplaceFooter;
  final Widget? installedWarning;
  final Widget? installedFooter;
  final Widget? notice;
  final bool standalone;
  final RaftFitSelect<String>? typeFilter, sortFilter;
  final VoidCallback? onClearFilters, onBrowseMarketplace, onRetry;
  final bool announceRetry;
  final RefreshCallback? onRefresh;
  final RaftMarketplaceAppTile? recommendation;
  final bool marketplaceLoading;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final text = RaftSettingsText(t);
    final pageInset = !t.desktop && raftBreakpointWidth(context) >= 768
        ? RaftSpace.x5
        : RaftSpace.x4;
    final toolbar = _toolbar(context);
    final placeholders = _AppsLoading(
      key: ValueKey(tab),
      tab: tab,
      layout: layout,
      canManage: onRegister != null,
    );
    final pending =
        error == null &&
        (tab == RaftConnectedAppsTab.marketplace
            ? marketplaceLoading
            : loading);
    final empty = switch ((emptyMessage, emptyDetail)) {
      (final String title, final String detail) => RaftEmptyState(
        title: title,
        detail: detail,
        glyph: RaftGlyph.blocks,
        blockPadding: 40,
        action: onBrowseMarketplace == null
            ? null
            : RaftButton(
                label: raftText(context, 'Browse marketplace'),
                onPressed: onBrowseMarketplace,
                uiVariant: RaftButtonVariant.standard,
                uiSize: RaftButtonSize.md,
              ),
      ),
      (final String title, null) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
        child: Center(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: t.scale(RaftTypeScale.callout, color: t.ui.foregroundHint),
          ),
        ),
      ),
      _ => null,
    };
    final review = switch (reviewNote) {
      final copy? => Center(
        child: RaftCssText(
          copy,
          textAlign: TextAlign.center,
          style: t.scale(RaftTypeScale.footnote, color: t.muted),
        ),
      ),
      null => null,
    };
    final intro = switch (myAppsIntro) {
      final copy? => Text(
        copy,
        style: t.scale(RaftTypeScale.footnote, color: text.muted),
      ),
      null => null,
    };
    final cards = <Widget>[
      if (tab == RaftConnectedAppsTab.marketplace)
        for (final app in marketplace)
          _MarketplaceCard(app: app, layout: layout)
      else
        for (final row in rows) _AppRowCard(row: row, layout: layout),
    ];
    final addLabel = raftTextZh(context, 'Add app', '添加应用');
    final headerItems = <Widget>[
      if (!standalone) ...[
        RaftSettingsSectionHeader(
          label: 'Apps',
          glyph: RaftGlyph.appWindow,
          bottom: 0,
          action: onRegister == null
              ? null
              : RaftDropdownMenu(
                  key: const ValueKey('connected-apps-register'),
                  surfaceKey: const ValueKey('settings-apps-add-menu'),
                  label: addLabel,
                  align: RaftDropdownAlign.end,
                  entries: _registerOptions(context),
                  triggerBuilder: (context, focus, press) => RaftButton(
                    label: addLabel,
                    glyph: RaftGlyph.plus,
                    trailingGlyph: RaftGlyph.chevronDown,
                    glyphSize: 14,
                    gap: RaftSpace.x1_5,
                    uiVariant: RaftButtonVariant.accent,
                    uiSize: RaftButtonSize.md,
                    focusNode: focus,
                    onPressed: press,
                  ),
                ),
        ),
        toolbar,
      ],
      if (adminNote case final note?)
        Text(note, style: t.scale(RaftTypeScale.footnote, color: t.muted)),
      ?notice,
      if (error case final message? when message.isNotEmpty)
        onRetry == null
            ? RaftConnectedAppsError(message)
            : Semantics(
                liveRegion: announceRetry,
                child: RaftBanner(
                  description: message,
                  size: RaftBannerRecipeSize.sm,
                  live: false,
                  action: RaftButton(
                    glyph: RaftGlyph.refreshCw,
                    label: raftText(context, 'Retry'),
                    uiVariant: RaftButtonVariant.outline,
                    onPressed: onRetry,
                  ),
                ),
              ),
      ?secretReveal,
    ];
    if (scrollable) {
      final refresh = onRefresh;
      final pullable = refresh != null && RaftInteraction.of(context).touch;
      Widget box(Widget child) => SliverToBoxAdapter(child: child);
      Widget gap(double height) => box(SizedBox(height: height));
      Widget heading(String title) => box(
        Semantics(
          header: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: RaftSpace.x6),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: RaftCssText(
                title,
                style: RaftSansRecipe.resolve(
                  size: RaftSansRecipeSize.group,
                  states: t.recipeStates(),
                  tokens: t.recipeTokens,
                ).base.text(t.recipeTokens),
              ),
            ),
          ),
        ),
      );
      final scroller = RaftInheritedFont(
        child: CustomScrollView(
          primary: false,
          physics: pullable ? const AlwaysScrollableScrollPhysics() : null,
          slivers: [
            SliverPadding(
              padding: raftScrollPadding(
                context,
                standalone
                    ? EdgeInsets.symmetric(horizontal: pageInset, vertical: 16)
                    : RaftSettingsPanelFrame.contentInset.add(
                        const EdgeInsets.only(bottom: 24),
                      ),
              ),
              sliver: SliverMainAxisGroup(
                slivers: [
                  for (final (i, child) in headerItems.indexed)
                    box(
                      Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : 16),
                        child: child,
                      ),
                    ),
                  if (headerItems.isNotEmpty &&
                      (!standalone ||
                          tab != RaftConnectedAppsTab.installed ||
                          pending ||
                          cards.isNotEmpty ||
                          empty != null ||
                          recommendation != null))
                    gap(16),
                  if (recommendation case final app?) ...[
                    heading(raftTextZh(context, 'Recommended for you', '为你推荐')),
                    gap(8),
                    _sliverCollection(context, layout, [
                      _MarketplaceCard(app: app, layout: layout),
                    ]),
                    gap(16),
                    heading(raftText(context, 'Installed')),
                    gap(8),
                  ],
                  if (tab == RaftConnectedAppsTab.myApps) ...[
                    if (intro != null) box(intro),
                    gap(12),
                  ],
                  if (pending)
                    box(placeholders)
                  else
                    _sliverCollection(context, layout, cards),
                  if (empty != null) ...[
                    if (emptyDetail == null &&
                        tab != RaftConnectedAppsTab.myApps)
                      gap(tab == RaftConnectedAppsTab.marketplace ? 12 : 8),
                    box(empty),
                  ],
                  if (tab == RaftConnectedAppsTab.marketplace &&
                      marketplaceFooter != null) ...[
                    if (marketplace.isNotEmpty) gap(RaftSpace.x3),
                    box(marketplaceFooter!),
                  ],
                  if (tab == RaftConnectedAppsTab.installed) ...[
                    if (installedWarning != null) ...[
                      gap(RaftSpace.x2),
                      box(installedWarning!),
                    ],
                    if (installedFooter != null) ...[
                      gap(standalone ? RaftSpace.x6 : RaftSpace.x4),
                      box(installedFooter!),
                    ],
                  ],
                  if (tab == RaftConnectedAppsTab.marketplace &&
                      review != null) ...[
                    gap(12),
                    box(review),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
      if (!standalone) return scroller;
      return ColoredBox(
        color: t.canvas,
        child: RaftSurfaceBackgroundScope(
          color: t.canvas,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _pageToolbar(t, toolbar, pageInset),
              Expanded(
                child: refresh == null
                    ? scroller
                    : RaftPullToRefresh(
                        enabled: pullable,
                        onRefresh: refresh,
                        child: scroller,
                      ),
              ),
            ],
          ),
        ),
      );
    }
    final tabBody = switch (tab) {
      RaftConnectedAppsTab.marketplace => Column(
        key: const ValueKey('connected-apps-marketplace-tab'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _collection(context, layout: layout, children: cards),
          if (empty != null) const SizedBox(height: 12),
          ?empty,
          if (marketplace.isNotEmpty && marketplaceFooter != null)
            const SizedBox(height: RaftSpace.x3),
          ?marketplaceFooter,
          if (review != null) ...[const SizedBox(height: 12), review],
        ],
      ),
      RaftConnectedAppsTab.installed => Column(
        key: const ValueKey('connected-apps-installed-tab'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _collection(context, layout: layout, children: cards),
          if (empty != null) const SizedBox(height: 8),
          ?empty,
          if (installedWarning != null) ...[
            const SizedBox(height: RaftSpace.x2),
            installedWarning!,
          ],
          ?installedFooter,
        ],
      ),
      RaftConnectedAppsTab.myApps => Column(
        key: const ValueKey('connected-apps-my-apps-tab'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?intro,
          const SizedBox(height: 12),
          if (rows.isEmpty && empty != null)
            empty
          else
            _collection(context, layout: layout, children: cards),
        ],
      ),
    };
    return RaftInheritedFont(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          key: const ValueKey('connected-apps-section'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [...headerItems, pending ? placeholders : tabBody],
        ),
      ),
    );
  }

  Widget _pageToolbar(RaftTokens t, Widget toolbar, double inset) {
    final air = t.desktop ? RaftDesktopMetrics.headerAir : 8.0;
    return Container(
      padding: EdgeInsets.fromLTRB(
        inset,
        air,
        inset,
        t.desktop ? air - 1 : air,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.ui.lineSeam)),
      ),
      child: toolbar,
    );
  }

  Widget _toolbar(BuildContext context) {
    String tr(String value) => raftText(context, value);
    final filters = [
      ?typeFilter,
      RaftFitSelect<String>(
        key: const ValueKey('connected-apps-category-filter'),
        label:
            categories.where((entry) => entry.$1 == category).firstOrNull?.$2 ??
            tr('All categories'),
        glyph: RaftGlyph.layoutList,
        applied: category != 'all',
        labelOrder: 20,
        selection: category,
        onChanged: onCategory,
        items: [
          for (final (value, label) in categories)
            RaftSelectItem(value: value, label: label),
        ],
      ),
    ];
    return RaftFitToolbar(
      wrap: true,
      semanticLabel: tr('Apps'),
      children: [
        RaftFitGroup(
          firstLine: true,
          items: [_AppsScope(tab: tab, counts: counts, onTab: onTab)],
        ),
        RaftFitSearch(
          semanticLabel: tr('Search connected apps'),
          hintText: tr('Search apps…'),
          clearLabel: tr('Clear search'),
          controller: searchController,
          fieldKey: const ValueKey('connected-apps-search'),
          collapseOrder: 70,
          onChanged: onSearch,
        ),
        RaftFitGroup(
          scroll: true,
          wrapOrder: 30,
          end: onClearFilters == null
              ? null
              : RaftButton(
                  uiVariant: RaftButtonVariant.ghost,
                  uiSize: RaftButtonSize.md,
                  label: raftTextZh(context, 'Clear all', '清除筛选'),
                  onPressed: onClearFilters,
                ),
          items: [
            ...filters.where((picker) => picker.applied),
            ...filters.where((picker) => !picker.applied),
          ],
        ),
        RaftFitGroup(
          firstLine: true,
          moreOrder: 60,
          moreItem: [
            if (sortFilter?.menuChoices case final choices?) ...[
              ...choices,
              const RaftMenuEntry.separator(),
            ],
            for (final (value, label) in [
              (RaftConnectedAppsLayout.grid, 'Grid view'),
              (RaftConnectedAppsLayout.list, 'List view'),
            ])
              RaftMenuEntry(
                label: tr(label),
                checked: value == layout,
                onPressed: () => onLayout(value),
              ),
          ],
          items: [
            ?sortFilter,
            _LayoutToggle(value: layout, onChanged: onLayout),
          ],
        ),
        RaftFitGroup(
          firstLine: true,
          items: [
            const RaftFitMore(key: ValueKey('apps-toolbar-more')),
            if (standalone && onRegister != null)
              RaftFitButton(
                key: const ValueKey('register-app-menu-trigger'),
                label: raftTextZh(context, 'Add app', '添加应用'),
                glyph: RaftGlyph.plus,
                variant: RaftButtonVariant.primary,
                plusOrder: 40,
                menuEntries: _registerOptions(context),
              ),
          ],
        ),
      ],
    );
  }

  List<RaftMenuEntry> _registerOptions(BuildContext context) => [
    RaftMenuEntry(
      label: raftTextZh(context, 'Create a Raft app', '创建 Raft 应用'),
      glyph: RaftGlyph.globe,
      onPressed: onRegister,
    ),
  ];
}

class _AppsScope extends RaftFitItem {
  const _AppsScope({
    required this.tab,
    required this.counts,
    required this.onTab,
  }) : super(labelOrder: 50);

  final RaftConnectedAppsTab tab;
  final ({int? marketplace, int installed, int myApps}) counts;
  final ValueChanged<RaftConnectedAppsTab> onTab;

  @override
  bool get hasLabelForm => true;

  @override
  Widget buildForm(
    BuildContext context,
    RaftFitForm form, {
    required bool probe,
    List<RaftMenuEntry> moreEntries = const [],
  }) {
    const installed = RaftConnectedAppsTab.installed;
    const market = RaftConnectedAppsTab.marketplace;
    const developer = RaftConnectedAppsTab.myApps;
    final tabs = [
      (installed, 'Installed', counts.installed, 'installed'),
      (market, 'Marketplace', counts.marketplace, 'marketplace'),
      (developer, 'Developer', counts.myApps, 'my-apps'),
    ];
    String tr(String value) => raftText(context, value);
    final line = _toolbarControlHeight(RaftTokens.of(context));
    if (form == RaftFitForm.full) {
      return _toolbarSegmentedWrap(
        line,
        RaftSegmentedControl<RaftConnectedAppsTab>(
          label: tr('Apps'),
          value: tab,
          onChanged: onTab,
          visualHeight: line,
          minimumTargetSize: line,
          items: [
            for (final (value, label, count, id) in tabs)
              RaftSegmentedOption(
                value: value,
                label: tr(label),
                count: count?.toString(),
                itemKey: probe ? null : ValueKey('connected-apps-tab-$id'),
              ),
          ],
        ),
      );
    }
    final active = tabs.firstWhere(
      (entry) => entry.$1 == tab,
      orElse: () => tabs.first,
    );
    final tokens = RaftTokens.of(context);
    return RaftSelectField<RaftConnectedAppsTab>(
      key: probe ? null : const ValueKey('connected-apps-scope-select'),
      label: '${tr('Apps')}, ${tr(active.$2)}',
      toolbarPicker: true,
      popupMinWidth: 160,
      value: tab,
      onChanged: (value) {
        if (value != null) onTab(value);
      },
      items: [
        for (final (value, label, count, id) in tabs)
          RaftSelectItem(
            value: value,
            label: tr(label),
            labelKey: probe ? null : ValueKey('connected-apps-tab-$id'),
            listTrailing: count == null
                ? null
                : Text(
                    '$count',
                    style: tokens.scale(
                      RaftTypeScale.monoMeta,
                      mono: true,
                      color: tokens.ui.foregroundHint,
                    ),
                  ),
          ),
      ],
    );
  }
}

double _toolbarControlHeight(RaftTokens t) =>
    t.desktop ? RaftDesktopMetrics.controlHeight : 32.0;

Widget _toolbarSegmentedWrap(double line, Widget child) =>
    Align(widthFactor: 1, heightFactor: line / (line + 6), child: child);

TextStyle _mutedFootnote(RaftTokens t) =>
    t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted);

Widget _scopeChip(RaftTokens t, String label, {bool highlighted = false}) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: highlighted
            ? Color.alphaBlend(
                t.colors['accent-soft']!.withValues(alpha: .3),
                t.panel,
              )
            : t.panel,
        border: Border.all(color: t.colors['line-strong']!),
      ),
      child: Text(
        label,
        style: RaftTypography.body(
          t,
          size: 11,
          line: 11 * 1.5,
          weight: FontWeight.w700,
          color: t.muted,
        ),
      ),
    );

Widget _truncatedCopy(
  String text, {
  required TextStyle style,
  bool trim = true,
}) {
  final value = trim ? text.trim() : text;
  if (trim && value.isEmpty) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(top: 4),
    child: RaftTooltip(
      message: value,
      onlyWhenTruncated: true,
      child: Text(
        value,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    ),
  );
}

class RaftConnectedAppsError extends StatelessWidget {
  const RaftConnectedAppsError(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => RaftErrorBanner(message, small: true);
}

class _AppsLoading extends StatefulWidget {
  const _AppsLoading({
    super.key,
    required this.tab,
    required this.layout,
    required this.canManage,
  });

  final RaftConnectedAppsTab tab;
  final RaftConnectedAppsLayout layout;
  final bool canManage;

  @override
  State<_AppsLoading> createState() => _AppsLoadingState();
}

class _AppsLoadingState extends State<_AppsLoading> {
  final delay = RaftIdleTimer(yieldToAnimation: false);
  var shown = false;

  @override
  void initState() {
    super.initState();
    delay.start(const Duration(seconds: 1), () => setState(() => shown = true));
  }

  @override
  void dispose() {
    delay.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!shown) return const SizedBox.shrink();
    final installed = widget.tab == RaftConnectedAppsTab.installed;
    final marketplace = widget.tab == RaftConnectedAppsTab.marketplace;
    final grid = widget.layout == RaftConnectedAppsLayout.grid;
    final collection = installed || (marketplace && grid);
    final count = marketplace ? 6 : 4;
    final keyName = switch (widget.tab) {
      RaftConnectedAppsTab.installed => 'apps-installed-loading-collection',
      RaftConnectedAppsTab.marketplace => 'apps-marketplace-loading-collection',
      RaftConnectedAppsTab.myApps => 'apps-developer-loading-collection',
    };
    return _collection(
      context,
      key: ValueKey(keyName),
      layout: collection ? widget.layout : RaftConnectedAppsLayout.list,
      children: [
        for (var index = 0; index < count; index++)
          collection
              ? _buildCardSkeleton(context, installed: installed, grid: grid)
              : RaftListRowSkeleton(index: index, description: true),
      ],
    );
  }

  Widget _buildCardSkeleton(
    BuildContext context, {
    required bool installed,
    required bool grid,
  }) {
    final t = RaftTokens.of(context);
    Widget block(double width, double height) =>
        RaftSkeleton(fromRecipe: true, width: width, height: height);
    Widget line(double width, String scale) {
      final size = t.typeSlot(scale);
      return RaftMinHeightBox(
        height: size.lineHeight,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: RaftSkeleton(
            fromRecipe: true,
            variant: RaftSkeletonVariant.line,
            width: width,
            height: size.fontSize * .75,
          ),
        ),
      );
    }

    final logo = installed ? 35.0 : 51.0;
    final info = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: RaftSpace.x3,
      children: [
        block(logo, logo),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              line(installed ? 128 : 112, 'body'),
              const SizedBox(height: RaftSpace.half),
              line(installed ? 192 : 160, 'footnote'),
              if (raftBreakpointWidth(context) < 768) line(96, 'footnote'),
              if (installed) ...[
                const SizedBox(height: RaftSpace.x2),
                block(80, 22),
                const SizedBox(height: RaftSpace.x1),
                line(grid ? 112 : 256, 'callout'),
              ],
            ],
          ),
        ),
      ],
    );
    final action = widget.canManage
        ? block(installed ? 96 : 64, _toolbarControlHeight(t))
        : installed
        ? null
        : block(80, 22);
    final body = !grid && raftBreakpointWidth(context) >= 640
        ? Row(
            spacing: RaftSpace.x3,
            children: [
              Expanded(child: info),
              ?action,
            ],
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x3,
            children: [
              info,
              if (action != null)
                Align(alignment: AlignmentDirectional.centerEnd, child: action),
            ],
          );
    return ExcludeSemantics(
      child: installed
          ? RaftCard.item(
              interactive: false,
              child: grid
                  ? ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 184 - 24),
                      child: body,
                    )
                  : body,
            )
          : RaftCard(padding: const EdgeInsets.all(RaftSpace.x3), child: body),
    );
  }
}

(int, double) _collectionMetrics(
  BuildContext context,
  RaftConnectedAppsLayout layout,
) {
  final isGrid = layout == RaftConnectedAppsLayout.grid;
  final columns = isGrid && raftBreakpointWidth(context) >= 768 ? 2 : 1;
  return (columns, isGrid ? 12.0 : 8.0);
}

Widget _collectionRow(
  List<Widget> children,
  int first,
  int columns,
  double gap,
) => columns == 1
    ? children[first]
    : IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: [
            Expanded(child: children[first]),
            Expanded(
              child: first + 1 < children.length
                  ? children[first + 1]
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );

Widget _collection(
  BuildContext context, {
  Key? key,
  required RaftConnectedAppsLayout layout,
  required List<Widget> children,
}) {
  if (children.isEmpty) return SizedBox.shrink(key: key);
  final (columns, gap) = _collectionMetrics(context, layout);
  return Column(
    key: key,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: gap,
    children: [
      for (var i = 0; i < children.length; i += columns)
        _collectionRow(children, i, columns, gap),
    ],
  );
}

Widget _sliverCollection(
  BuildContext context,
  RaftConnectedAppsLayout layout,
  List<Widget> children,
) {
  final (columns, gap) = _collectionMetrics(context, layout);
  return SliverList.builder(
    itemCount: (children.length / columns).ceil(),
    itemBuilder: (context, index) => Padding(
      padding: EdgeInsets.only(top: index == 0 ? 0 : gap),
      child: _collectionRow(children, index * columns, columns, gap),
    ),
  );
}

class _LayoutToggle extends RaftFitItem {
  const _LayoutToggle({required this.value, required this.onChanged})
    : super(labelOrder: 10);
  final RaftConnectedAppsLayout value;
  final ValueChanged<RaftConnectedAppsLayout> onChanged;

  @override
  bool get hasLabelForm => true;

  @override
  Widget buildForm(
    BuildContext context,
    RaftFitForm form, {
    required bool probe,
    List<RaftMenuEntry> moreEntries = const [],
  }) {
    final line = _toolbarControlHeight(RaftTokens.of(context));
    final iconsOnly = form != RaftFitForm.full;
    return _toolbarSegmentedWrap(
      line,
      RaftSegmentedControl<RaftConnectedAppsLayout>(
        label: raftText(context, 'App layout'),
        value: value,
        visualHeight: line,
        minimumTargetSize: line,
        iconsOnly: iconsOnly,
        onChanged: (layout) {
          if (layout != value) onChanged(layout);
        },
        items: [
          for (final (layout, label, glyph) in const [
            (RaftConnectedAppsLayout.grid, 'Grid view', RaftGlyph.layoutGrid),
            (RaftConnectedAppsLayout.list, 'List view', RaftGlyph.list),
          ])
            RaftSegmentedOption(
              value: layout,
              glyph: glyph,
              label: label,
              tooltip: iconsOnly && !probe ? label : null,
              itemKey: probe
                  ? null
                  : ValueKey('connected-apps-view-${layout.name}'),
            ),
        ],
      ),
    );
  }
}

class RaftAppLogo extends StatelessWidget {
  const RaftAppLogo({
    super.key,
    required this.initials,
    this.logoUrl,
    this.size = RaftAppLogoSize.md,
  });
  final String initials;
  final String? logoUrl;
  final RaftAppLogoSize size;
  @override
  Widget build(BuildContext context) {
    final avatarSize = switch (size) {
      RaftAppLogoSize.xs => RaftAvatarSize.sm,
      RaftAppLogoSize.sm => RaftAvatarSize.md,
      RaftAppLogoSize.md || RaftAppLogoSize.lg => RaftAvatarSize.lg,
    };
    final url = logoUrl?.trim();
    final fallback = RaftAvatarInitials(initials, size: avatarSize);
    return RaftStickerAvatar(
      size: avatarSize,
      type: RaftAvatarType.human,
      child: url == null || url.isEmpty
          ? fallback
          : RaftSizedImage.avatar(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.badge);
  final RaftConnectedAppBadge badge;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final appearance = badge.appearance ?? RaftBadgeRecipeAppearance.solid;
    final variant = badge.variant ?? RaftBadgeRecipeVariant.default_;
    Color? fill;
    final surface = RaftSurfaceBackgroundScope.of(context);
    if (appearance == RaftBadgeRecipeAppearance.soft &&
        surface != null &&
        surface.a == 1) {
      final recipe = RaftBadgeRecipe.resolve(
        appearance: appearance,
        variant: variant,
        tokens: t.recipeTokens,
      );
      final wash = recipe.root.backgroundColor?.resolve(t.recipeTokens);
      if (wash case final wash?) fill = raftChromeBlend(wash, surface);
    }
    return RaftBadge(
      label: raftText(context, badge.label),
      variant: variant,
      appearance: appearance,
      fill: fill,
      fontFamily:
          appearance != RaftBadgeRecipeAppearance.outline &&
              RaftInheritedFontScope.active(context)
          ? t.headingFont
          : null,
    );
  }
}

Widget _summaryText(RaftTokens t, String description) => _truncatedCopy(
  description,
  style: RaftTypography.inherited(
    t,
    size: 14,
    line: 14 * 1.375,
    color: t.muted,
  ),
);

class _MarketplaceCard extends StatelessWidget {
  const _MarketplaceCard({required this.app, required this.layout});
  final RaftMarketplaceAppTile app;
  final RaftConnectedAppsLayout layout;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final grid = layout == RaftConnectedAppsLayout.grid;
    final botAction = app.botAction;
    Widget label(Widget child) =>
        botAction == null ? child : IgnorePointer(child: child);
    final info = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        label(RaftAppLogo(initials: app.initials, logoUrl: app.logoUrl)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              label(
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    RaftCssText(
                      app.name,
                      style: t.scale(
                        RaftTypeScale.body,
                        weight: FontWeight.w600,
                      ),
                    ),
                    if (app.badge case final badge?) _Badge(badge),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              label(
                RaftCssText(
                  app.byline,
                  style: t.scale(RaftTypeScale.footnote, color: t.muted),
                ),
              ),
              if (!grid && app.description != null)
                label(_summaryText(t, app.description!)),
              if (!grid && botAction != null)
                Padding(
                  padding: const EdgeInsets.only(top: RaftSpace.x2),
                  child: botAction,
                ),
            ],
          ),
        ),
      ],
    );
    final trailing = label(switch (app.state) {
      RaftMarketplaceAppState.installed => _Badge(
        RaftConnectedAppBadge.success(app.stateLabel),
      ),
      RaftMarketplaceAppState.available => _Badge(
        RaftConnectedAppBadge.muted(app.stateLabel),
      ),
      RaftMarketplaceAppState.install => RaftButton(
        label: app.stateLabel,
        uiVariant: RaftButtonVariant.outline,
        uiSize: RaftButtonSize.md,
        inertWhenDisabled: true,
        button: false,
      ),
    });
    final content = grid
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              info,
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: botAction == null
                    ? Align(alignment: Alignment.centerRight, child: trailing)
                    : Row(
                        spacing: RaftSpace.x2,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: botAction,
                            ),
                          ),
                          trailing,
                        ],
                      ),
              ),
            ],
          )
        : Row(
            spacing: 12,
            children: [
              Expanded(child: info),
              trailing,
            ],
          );
    final key = ValueKey('connected-app-${app.id}');
    if (botAction == null) {
      return RaftCard.item(
        key: key,
        onTap: app.onOpen,
        padding: const EdgeInsets.all(12),
        child: content,
      );
    }
    return Stack(
      key: key,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: RaftCard(
            onTap: app.onOpen,
            semanticLabel: app.name,
            child: const SizedBox.expand(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(RaftSpace.x3 + RaftSpace.hairline),
          child: content,
        ),
      ],
    );
  }
}

class RaftConnectedAppUrlLink extends StatelessWidget {
  const RaftConnectedAppUrlLink({
    super.key,
    required this.url,
    this.label,
    this.onOpen,
  });
  final String url;
  final String? label;
  final VoidCallback? onOpen;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final href = url.trim();
    final visible = label?.trim().isNotEmpty == true ? label!.trim() : href;
    return RaftTooltip(
      message: href,
      child: RaftInteractive(
        onPressed: onOpen,
        semanticLabel: visible,
        builder: (context, st) {
          final color = st.hovered ? t.strong : t.muted;
          return Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              Flexible(
                child: RaftUnderlinedText(
                  visible,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  underlineOffset: 3,
                  underlineThickness: 1.5,
                  style: t.scale(
                    RaftTypeScale.monoMeta,
                    mono: true,
                    weight: DefaultTextStyle.of(context).style.fontWeight,
                    color: color,
                  ),
                ),
              ),
              RaftIcon(
                RaftGlyph.arrowUpRight,
                size: MediaQuery.textScalerOf(context).scale(12) * 0.857,
                color: color,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AppRowCard extends StatelessWidget {
  const _AppRowCard({required this.row, required this.layout});
  final RaftConnectedAppRow row;
  final RaftConnectedAppsLayout layout;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final grid = layout == RaftConnectedAppsLayout.grid;
    final wide = raftBreakpointWidth(context) >= 640;
    final nameStyle = t.scale(RaftTypeScale.body, weight: FontWeight.w600);
    final name = row.onOpenName == null
        ? RaftCssText(row.name, style: nameStyle)
        : RaftInteractive(
            key: ValueKey('connected-app-installed-${row.id}'),
            semanticLabel: row.name,
            onPressed: row.onOpenName,
            builder: (context, st) => RaftUnderlinedText(
              row.name,
              style: nameStyle,
              underline: st.hovered,
            ),
          );
    final info = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            RaftAppLogo(
              initials: row.initials,
              logoUrl: row.logoUrl,
              size: RaftAppLogoSize.sm,
            ),
            if (row.needsAdminReview)
              Positioned(
                top: -RaftStatusSize.sm.px / 2,
                right: -RaftStatusSize.sm.px / 2,
                child: RaftStatus(
                  size: RaftStatusSize.sm,
                  variant: RaftStatusVariant.accent,
                  semanticLabel: raftText(context, 'Needs your review'),
                ),
              ),
          ],
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              name,
              const SizedBox(height: 2),
              RaftCssText(row.meta, style: _mutedFootnote(t)),
              if (row.badges.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final b in row.badges) _Badge(b)],
                ),
              ],
              if (!grid && row.description != null)
                _summaryText(t, row.description!),
              if (grid && row.statusHint != null)
                _truncatedCopy(
                  row.statusHint!,
                  trim: false,
                  style: RaftTypography.inherited(
                    t,
                    size: 12,
                    line: 12 * 1.625,
                    color: t.muted,
                  ),
                ),
              if (grid && row.homepageUrl != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: RaftConnectedAppUrlLink(
                    url: row.homepageUrl!,
                    label: row.homepageLabel,
                    onOpen: row.onOpenHomepage,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    final action = row.actionLabel == null
        ? null
        : RaftSettingsRecipeButton(
            key: ValueKey('connected-app-action-${row.id}'),
            label: row.actionLabel!,
            glyph: row.actionGlyph,
            glyphSize: 14,
            size: RaftButtonRecipeSize.md,
            onPressed: row.onAction,
          );
    final actions = row.onReviewPermissions == null
        ? action
        : Wrap(
            alignment: WrapAlignment.end,
            spacing: RaftSpace.x2,
            runSpacing: RaftSpace.x2,
            children: [
              RaftSettingsRecipeButton(
                key: ValueKey('connected-app-review-permissions-${row.id}'),
                label: 'Review permissions',
                size: RaftButtonRecipeSize.md,
                onPressed: row.onReviewPermissions,
              ),
              ?action,
            ],
          );
    final body = !grid && wide
        ? Row(
            spacing: 12,
            children: [
              Expanded(child: info),
              ?actions,
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: grid
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.start,
            spacing: 12,
            children: [
              info,
              if (actions != null)
                Align(alignment: Alignment.centerRight, child: actions),
            ],
          );
    final card = RaftCard.item(interactive: false, child: body);
    return grid
        ? ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 184),
            child: card,
          )
        : card;
  }
}

class RaftConnectedAppDetailSection extends StatelessWidget {
  const RaftConnectedAppDetailSection({
    super.key,
    required this.title,
    required this.child,
    this.description,
    this.cream = false,
  });
  final String title;
  final String? description;
  final bool cream;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final fill = cream ? t.ui.fillMuted : t.ui.layerCard;
    final border = fill.a == 1 && t.ui.lineHairline.a < 1
        ? raftChromeBlend(t.ui.lineHairline, fill)
        : t.ui.lineHairline;
    return Container(
      padding: const EdgeInsets.all(RaftSpace.x4),
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: border),
        borderRadius: t.corner('radius.container', fallback: 10),
      ),
      child: RaftSurfaceBackgroundScope(
        color: fill,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RaftSectionEyebrow(raftText(context, title)),
            if (description case final copy?) ...[
              const SizedBox(height: 4),
              Text(copy, style: _mutedFootnote(t)),
            ],
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class RaftConnectedAppDetailRow extends StatelessWidget {
  const RaftConnectedAppDetailRow({
    super.key,
    required this.label,
    required this.child,
    this.first = false,
  });
  final String label;
  final Widget child;
  final bool first;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final text = RaftSettingsText(t);
    final wide = raftBreakpointWidth(context) >= 640;
    final labelText = Text(raftText(context, label), style: _mutedFootnote(t));
    final callout = t.typeSlot('callout');
    final value = DefaultTextStyle.merge(
      style: t.scale(
        RaftTypeScale.callout,
        weight: FontWeight.w600,
        color: text.strong,
      ),
      textAlign: wide ? TextAlign.right : TextAlign.left,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight:
              MediaQuery.textScalerOf(context).scale(callout.fontSize) *
              callout.height,
        ),
        child: Align(
          alignment: wide ? Alignment.centerRight : Alignment.centerLeft,
          heightFactor: 1,
          child: child,
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: first
          ? null
          : BoxDecoration(
              border: Border(top: BorderSide(color: t.ui.lineHairline)),
            ),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                labelText,
                Expanded(
                  child: Align(alignment: Alignment.topRight, child: value),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [labelText, value],
            ),
    );
  }
}

class RaftConnectedAppMonoValue extends StatelessWidget {
  const RaftConnectedAppMonoValue(this.value, {super.key});
  final String value;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = t.typeSlot('mono-meta');
    return Text(
      value,
      style: RaftTypography.mono(
        t,
        size: style.fontSize,
        line: style.lineHeight,
        color: RaftSettingsText(t).strong,
      ),
    );
  }
}

class RaftOAuthScopeSummary extends StatefulWidget {
  const RaftOAuthScopeSummary({
    super.key,
    required this.title,
    required this.scopes,
    this.description,
    this.tooltips = const {},
    this.emptyLabel,
    this.resourceScopes = const {},
  });
  final String title;
  final String? description;

  final List<String> scopes;
  final Map<String, String> tooltips;

  final Set<String> resourceScopes;

  final String? emptyLabel;
  @override
  State<RaftOAuthScopeSummary> createState() => _RaftOAuthScopeSummaryState();
}

class _RaftOAuthScopeSummaryState extends State<RaftOAuthScopeSummary> {
  bool open = false;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final text = RaftSettingsText(t);
    final soft = t.ui.lineHairline;
    final summary = t.scale(
      RaftTypeScale.footnote,
      weight: FontWeight.w600,
      color: text.strong,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        RaftSectionEyebrow(widget.title),
        if (widget.description case final copy?)
          Text(copy, style: _mutedFootnote(t)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: t.ui.layerCard,
            border: Border.all(color: soft),
            borderRadius: t.corner('radius.container', fallback: 10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => open = !open),
                child: Semantics(
                  button: true,
                  expanded: open,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 10,
                        height: summary.fontSize!,
                        child: CustomPaint(
                          painter: _DisclosureMarker(open, text.strong),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          raftText(context, 'Declared access'),
                          style: summary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (open)
                if (widget.scopes.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: t.panel,
                      border: Border.all(color: soft, width: 1),
                    ),
                    child: Text(
                      widget.emptyLabel ?? '',
                      style: summary.copyWith(color: text.faint),
                    ),
                  )
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final scope in widget.scopes)
                        RaftTooltip(
                          message: widget.tooltips[scope] ?? scope,
                          child: _scopeChip(
                            t,
                            scope,
                            highlighted: widget.resourceScopes.contains(scope),
                          ),
                        ),
                    ],
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DisclosureMarker extends CustomPainter {
  const _DisclosureMarker(this.open, this.color);
  final bool open;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(open ? 4.0 : 3.0, size.height / 2);
    final path = open
        ? (Path()
            ..moveTo(c.dx - 4, c.dy - 3)
            ..lineTo(c.dx + 4, c.dy - 3)
            ..lineTo(c.dx, c.dy + 3)
            ..close())
        : (Path()
            ..moveTo(c.dx - 3, c.dy - 4)
            ..lineTo(c.dx + 3, c.dy)
            ..lineTo(c.dx - 3, c.dy + 4)
            ..close());
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_DisclosureMarker old) =>
      old.open != open || old.color != color;
}

class RaftAppPermissionsSummary extends StatelessWidget {
  const RaftAppPermissionsSummary({
    super.key,
    required this.columns,
    this.description,
    this.badge,
    this.reviewBadge,
    this.loading,
  });
  final String? description;

  final List<(String, List<String>, String)> columns;
  final RaftConnectedAppBadge? badge, reviewBadge;

  final String? loading;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final footnote = t.scale(
      RaftTypeScale.footnote,
      color: t.ui.foregroundHint,
    );
    if (loading case final message?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: RaftSpace.x3,
        children: [
          const RaftSeparator(),
          Text(message, style: footnote),
        ],
      );
    }
    final wide = raftBreakpointWidth(context) >= 640;
    Widget scopeRow((String, List<String>, String) scope) {
      final label = RaftCssText(
        scope.$1,
        style: footnote.copyWith(fontWeight: FontWeight.w500),
      );
      final values = scope.$2.isEmpty
          ? RaftCssText(
              scope.$3,
              style: footnote.copyWith(
                height: t.typeSlot('callout').lineHeight / footnote.fontSize!,
              ),
            )
          : Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final value in scope.$2)
                  _Badge(
                    RaftConnectedAppBadge(
                      value,
                      appearance: RaftBadgeRecipeAppearance.soft,
                    ),
                  ),
              ],
            );
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RaftSpace.x4,
          vertical: RaftSpace.x3,
        ),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: RaftSpace.x4,
                children: [
                  SizedBox(
                    width: 176,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: RaftSpace.half,
                      ),
                      child: label,
                    ),
                  ),
                  Expanded(child: values),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: RaftSpace.x2,
                children: [label, values],
              ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const RaftSeparator(),
        const SizedBox(height: RaftSpace.x4),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: RaftSpace.x2,
          runSpacing: RaftSpace.x2,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: RaftSpace.x2,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: RaftIcon(
                    RaftGlyph.bell,
                    size: 18,
                    color: t.ui.foregroundMuted,
                  ),
                ),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: RaftSpace.x1,
                    children: [
                      RaftSectionEyebrow(raftText(context, 'App permissions')),
                      if (description case final copy?)
                        Text(
                          copy,
                          style: footnote.copyWith(color: t.ui.foregroundMuted),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (badge case final badge?) _Badge(badge),
          ],
        ),
        if (reviewBadge case final pending?) ...[
          const SizedBox(height: RaftSpace.x3),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _Badge(pending),
          ),
        ],
        const SizedBox(height: RaftSpace.x3),
        RaftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, scope) in columns.indexed) ...[
                if (index > 0) const RaftSeparator(),
                scopeRow(scope),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class RaftConnectedAppDetailCard extends StatelessWidget {
  const RaftConnectedAppDetailCard({
    super.key,
    required this.eyebrow,
    required this.name,
    required this.initials,
    required this.byline,
    required this.onClose,
    required this.closeLabel,
    required this.sections,
    required this.footer,
    this.logoUrl,
    this.badge,
    this.error,
  });
  final String eyebrow, name, initials, byline, closeLabel;
  final String? logoUrl, error;
  final RaftConnectedAppBadge? badge;
  final VoidCallback onClose;
  final List<Widget> sections;

  final List<Widget> footer;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final text = RaftSettingsText(t);
    final footerInset = t.desktop ? RaftSpace.x4 : RaftSpace.x5;
    final identity = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        RaftAppLogo(
          initials: initials,
          logoUrl: logoUrl,
          size: RaftAppLogoSize.lg,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RaftSectionEyebrow(raftText(context, eyebrow)),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      name,
                      style: t.scale(
                        RaftTypeScale.headline,
                        color: text.strong,
                      ),
                    ),
                  ),
                  if (badge case final badge?) _Badge(badge),
                ],
              ),
              const SizedBox(height: 2),
              Text(byline, style: _mutedFootnote(t)),
            ],
          ),
        ),
        RaftDialogClose(onPressed: onClose, semanticLabel: closeLabel),
      ],
    );
    return RaftDialog(
      size: RaftDialogSize.lg,
      semanticLabel: name,
      onClose: onClose,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftDialogHeader(title: identity, showClose: false),
          Flexible(
            child: RaftDialogBody(
              verticalPadding: RaftSpace.x4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: RaftSpace.x4,
                children: [
                  if (error case final message? when message.isNotEmpty)
                    RaftConnectedAppsError(message),
                  ...sections,
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              footerInset,
              0,
              footerInset,
              footerInset,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: RaftSpace.x4,
              children: [
                const RaftSeparator(),
                RaftDialogActions(children: footer),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RaftConnectedAppButton extends StatelessWidget {
  const RaftConnectedAppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = RaftButtonRecipeVariant.default_,
    this.size = RaftButtonRecipeSize.md,
  });
  final String label;
  final VoidCallback? onPressed;
  final RaftButtonRecipeVariant variant;
  final RaftButtonRecipeSize size;
  @override
  Widget build(BuildContext context) => RaftSettingsRecipeButton(
    label: label,
    variant: variant,
    size: size,
    onPressed: onPressed,
  );
}

class RaftConnectedAppDangerRow extends StatelessWidget {
  const RaftConnectedAppDangerRow({
    super.key,
    required this.description,
    required this.action,
  });
  final String description;
  final Widget action;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final copy = Text(description, style: _mutedFootnote(t));
    return raftBreakpointWidth(context) >= 640
        ? Row(
            spacing: 12,
            children: [
              Expanded(child: copy),
              action,
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [copy, action],
          );
  }
}

class RaftConnectedAppParagraph extends StatelessWidget {
  const RaftConnectedAppParagraph(this.text, {super.key, this.small = false});
  final String text;

  final bool small;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Text(
      text,
      style: t.scale(
        small ? RaftTypeScale.footnote : RaftTypeScale.callout,
        color: t.ui.foregroundMuted,
      ),
    );
  }
}

class RaftInlineCodeMessage extends StatelessWidget {
  const RaftInlineCodeMessage({
    super.key,
    required this.prefix,
    required this.code,
    required this.suffix,
  });
  final String prefix, code, suffix;
  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: prefix),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tokens.ui.fillMuted,
                borderRadius: BorderRadius.circular(RaftRadius.sticker),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: RaftSpace.x1),
                child: Text(
                  code,
                  softWrap: false,
                  style: tokens.scale(RaftTypeScale.monoCode, mono: true),
                ),
              ),
            ),
          ),
          TextSpan(text: suffix),
        ],
      ),
    );
  }
}

class RaftAppPermissionsApproval extends StatelessWidget {
  const RaftAppPermissionsApproval({
    super.key,
    required this.notice,
    required this.groups,
    this.action,
  });
  final String notice;
  final List<String> groups;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          notice,
          style: RaftTypography.body(
            t,
            size: 12,
            line: 16,
            weight: FontWeight.w700,
            color: t.muted,
          ),
        ),
        if (groups.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final g in groups) _scopeChip(t, g)],
          ),
      ],
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: t.colors['warning-soft'],
        border: Border(left: BorderSide(color: t.colors['warning']!, width: 4)),
      ),
      child: raftBreakpointWidth(context) >= 640 && action != null
          ? Row(
              spacing: 12,
              children: [
                Expanded(child: copy),
                action!,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [copy, ?action],
            ),
    );
  }
}
