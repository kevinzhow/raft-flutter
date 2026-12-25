// The Apps page from the Web client (Web 1.45 IntegrationsSection,
// AppsToolbar, YoursAppsList, DiscoverAppsList, AppsRecommendedSection): the
// toolbar, the Yours and Discover scopes as [RaftAppCard]s, and the App
// detail parts. The app supplies the cards and callbacks.
import 'tap_slop.dart' show RaftTapTarget;
import 'raft/segmented_control.dart'
    show RaftSegmentedControl, RaftSegmentedOption;
import 'raft/button.dart';
import 'raft/fit_toolbar.dart';
import 'banner.dart';
import 'app_detail_panel.dart';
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
        RaftMenuEntry;
import 'empty_state.dart';
import 'error_presentation.dart';
import 'icons.dart';
import 'idle_work.dart';
import 'interaction.dart';
import 'list_items.dart' show RaftSectionEyebrow;
import 'localization.dart';
import 'overlays/dialog.dart';
import 'panel_layout.dart' show RaftCssText;
import 'pull_to_refresh.dart';
import 'recipe_surface.dart';
import 'raft/avatar.dart';
import 'raft/badge.dart';
import 'token_geometry.dart';
import 'recipes/badge.g.dart';
import 'recipes/button_variants.g.dart'
    show RaftButtonRecipeSize, RaftButtonRecipeVariant;
import 'recipes/sans.g.dart';
import 'separator.dart';
import 'app_card.dart' show RaftAppCardSkeleton;
import 'settings_controls.dart';
import 'settings_layout.dart';
import 'select_field.dart';
import 'surface_background_scope.dart';
import 'text_scaling.dart' show RaftScaled;
import 'raft/ui_tokens.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftDesktopMetrics, RaftRadius, RaftTypeScale;
import 'tooltip.dart';
import 'viewport_breakpoints.dart';
import 'sized_image.dart';

/// The Apps page's two scopes (Web 1.45 `ConnectedAppsTab`): every App this
/// Server has, and the Marketplace's listings to add. A member's page has
/// Yours alone.
enum RaftConnectedAppsTab { yours, discover }

/// A raft-ui `Badge` on an app detail.
@immutable
class RaftConnectedAppBadge {
  const RaftConnectedAppBadge(this.label, {this.variant, this.appearance});

  /// ConnectedAppDistributionBadge / origin badges.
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

/// ConnectedAppLogo: AvatarSlot `type="app"` (initials placeholder or logo).
enum RaftAppLogoSize {
  xs(27, 11, 13),

  /// `surface-list`: `!size-8 !border-2`, `text-xs`.
  sm(32, 12, 16),

  /// `mention-card`: `!size-12 !border-2`, `text-lg`.
  md(48, 18, 28),

  /// `account-tile`: `!size-14 !border-2`, `text-xl`.
  lg(56, 20, 28);

  const RaftAppLogoSize(this.box, this.fontSize, this.lineHeight);
  final double box, fontSize, lineHeight;
}

/// The empty or no-match state under a scope (Raft DS › EmptyState): its
/// title, the line under it, and its one button.
@immutable
class RaftConnectedAppsEmpty {
  const RaftConnectedAppsEmpty({
    required this.title,
    this.detail,
    this.actionLabel,
    this.onAction,
    this.actionKey,
  });
  final String title;
  final String? detail, actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;
}

/// IntegrationsSection page body: the toolbar, then the shown scope's cards
/// (Web 1.45 YoursAppsList / DiscoverAppsList, each card a [RaftAppCard]).
class RaftConnectedAppsSection extends StatelessWidget {
  const RaftConnectedAppsSection({
    super.key,
    required this.tab,
    required this.counts,
    required this.onTab,
    required this.searchController,
    this.scopes = RaftConnectedAppsTab.values,
    this.filter,
    this.adminNote,
    this.loading = false,
    this.scrollable = false,
    this.onRegister,
    this.onRegisterMcp,
    this.onSearch,
    this.error,
    this.cards = const [],
    this.empty,
    this.reviewNote,
    this.secretReveal,
    this.discoverFooter,
    this.yoursWarning,
    this.yoursFooter,
    this.notice,
    this.standalone = false,
    this.onClearFilters,
    this.onRetry,
    this.announceRetry = false,
    this.onRefresh,
    this.recommendations = const [],
    this.recommendationServerName,
    this.canManage = false,
  });

  /// `renderClientSecretReveal` under the filters while the editor is closed.
  final Widget? secretReveal;
  final String? adminNote;

  /// The shown scope's list is loading: its card skeletons.
  final bool loading;

  /// Own a bounded settings viewport and mount only visible app cards.
  final bool scrollable;

  /// Register app (managers).
  final VoidCallback? onRegister;
  final VoidCallback? onRegisterMcp;
  final RaftConnectedAppsTab tab;

  /// The scopes this viewer has: both for App managers, Yours alone for a
  /// member (no scope switch is drawn).
  final List<RaftConnectedAppsTab> scopes;

  /// Yours: its App count. Discover: the listings' total, on the Apps page
  /// once it arrives.
  final ({int yours, int? discover}) counts;
  final ValueChanged<RaftConnectedAppsTab> onTab;
  final TextEditingController searchController;
  final ValueChanged<String>? onSearch;

  /// The scope's one filter: Yours' Source, Discover's Category.
  final RaftFitSelect<String>? filter;
  final String? error;

  /// The shown scope's cards, in order.
  final List<Widget> cards;
  final RaftConnectedAppsEmpty? empty;
  final String? reviewNote;
  final Widget? discoverFooter;
  final Widget? yoursWarning;
  final Widget? yoursFooter;
  final Widget? notice;
  final bool standalone;
  final VoidCallback? onClearFilters, onRetry;
  final bool announceRetry;
  final RefreshCallback? onRefresh;

  /// "Recommended for {server}" at the top of Discover, then "All apps".
  final List<Widget> recommendations;
  final String? recommendationServerName;

  /// The loading cards keep Discover's Add box for a viewer who adds Apps.
  final bool canManage;

  bool get _discover => tab == RaftConnectedAppsTab.discover;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final pageInset = !t.desktop && raftBreakpointWidth(context) >= 768
        ? RaftSpace.x5
        : RaftSpace.x4;
    final toolbar = _toolbar(context);
    final placeholders = _AppsLoading(
      key: ValueKey(tab),
      discover: _discover,
      button: _discover && canManage,
    );
    final pending = error == null && loading;
    final empty = switch (this.empty) {
      final state? => RaftEmptyState(
        key: ValueKey(
          _discover ? 'apps-marketplace-empty' : 'apps-yours-empty',
        ),
        title: state.title,
        detail: state.detail,
        glyph: RaftGlyph.blocks,
        blockPadding: 40,
        action: state.actionLabel == null || state.onAction == null
            ? null
            : RaftButton(
                key: state.actionKey,
                label: state.actionLabel!,
                onPressed: state.onAction,
                uiVariant: RaftButtonVariant.standard,
                uiSize: RaftButtonSize.md,
              ),
      ),
      null => null,
    };
    final review = switch (reviewNote) {
      final copy? when _discover => Center(
        child: RaftCssText(
          copy,
          textAlign: TextAlign.center,
          style: t.scale(RaftTypeScale.footnote, color: t.muted),
        ),
      ),
      _ => null,
    };
    final recommended = _discover && !pending && recommendations.isNotEmpty;
    final recommendedHeading = switch (recommendationServerName) {
      final String name => raftFormat(context, 'Recommended for {server}', {
        'server': name,
      }),
      null => raftTextZh(context, 'Recommended for you', '为你推荐'),
    };
    final allHeading = raftText(context, 'All apps');
    final footer = _discover ? discoverFooter : yoursFooter;
    final children = <Widget>[
      if (!standalone)
        RaftSettingsSectionHeader(
          label: 'Apps',
          glyph: RaftGlyph.appWindow,
          bottom: 0,
          action: onRegister == null
              ? null
              : RaftDropdownMenu(
                  key: const ValueKey('connected-apps-register'),
                  surfaceKey: const ValueKey('settings-apps-add-menu'),
                  label: raftTextZh(context, 'Add app', '添加应用'),
                  align: RaftDropdownAlign.end,
                  entries: _registerOptions(context),
                  triggerBuilder: (context, focus, press) => RaftButton(
                    label: raftTextZh(context, 'Add app', '添加应用'),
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
      if (!standalone) toolbar,
      if (adminNote != null)
        Text(
          adminNote!,
          style: t.scale(RaftTypeScale.footnote, color: t.muted),
        ),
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
      if (pending)
        placeholders
      else
        Column(
          key: ValueKey(
            _discover
                ? 'connected-apps-marketplace-tab'
                : 'connected-apps-yours-tab',
          ),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (recommended) ...[
              _AppsHeading(recommendedHeading),
              const SizedBox(height: RaftSpace.x2),
              _Collection(children: recommendations),
              const SizedBox(height: RaftSpace.x4),
              _AppsHeading(allHeading),
              const SizedBox(height: RaftSpace.x2),
            ],
            _Collection(key: _collectionKey, children: cards),
            if (empty != null) ...[
              if (cards.isNotEmpty) const SizedBox(height: RaftSpace.x3),
              empty,
            ],
            if (!_discover && yoursWarning != null) ...[
              const SizedBox(height: RaftSpace.x2),
              yoursWarning!,
            ],
            if (footer != null) ...[
              const SizedBox(height: RaftSpace.x3),
              footer,
            ],
            if (review != null) ...[
              const SizedBox(height: RaftSpace.x3),
              review,
            ],
          ],
        ),
    ];
    if (scrollable) {
      final refresh = onRefresh;
      final pullable = refresh != null && RaftInteraction.of(context).touch;
      Widget gap(double height) =>
          SliverToBoxAdapter(child: SizedBox(height: height));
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
                  for (final (i, child)
                      in children.take(children.length - 1).indexed)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : 16),
                        child: child,
                      ),
                    ),
                  // A failed Yours read with nothing under it: its footer
                  // keeps its own gap.
                  if (children.length > 1 &&
                      (!standalone ||
                          _discover ||
                          pending ||
                          cards.isNotEmpty ||
                          empty != null ||
                          recommended))
                    gap(16),
                  if (recommended) ...[
                    SliverToBoxAdapter(
                      child: _AppsHeading(
                        recommendedHeading,
                        key: const ValueKey('apps-recommended'),
                      ),
                    ),
                    gap(RaftSpace.x2),
                    _SliverCollection(children: recommendations),
                    gap(RaftSpace.x4),
                    SliverToBoxAdapter(child: _AppsHeading(allHeading)),
                    gap(RaftSpace.x2),
                  ],
                  if (pending)
                    SliverToBoxAdapter(child: placeholders)
                  else
                    _SliverCollection(key: _collectionKey, children: cards),
                  if (empty != null) ...[
                    if (cards.isNotEmpty || recommended) gap(RaftSpace.x3),
                    SliverToBoxAdapter(child: empty),
                  ],
                  if (!_discover && yoursWarning != null) ...[
                    gap(RaftSpace.x2),
                    SliverToBoxAdapter(child: yoursWarning),
                  ],
                  if (footer != null) ...[
                    gap(
                      _discover
                          ? RaftSpace.x3
                          : standalone
                          ? RaftSpace.x6
                          : RaftSpace.x4,
                    ),
                    SliverToBoxAdapter(child: footer),
                  ],
                  if (review != null) ...[
                    gap(RaftSpace.x3),
                    SliverToBoxAdapter(child: review),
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
    return RaftInheritedFont(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          key: const ValueKey('connected-apps-section'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) const SizedBox(height: 16),
              child,
            ],
          ],
        ),
      ),
    );
  }

  Key get _collectionKey => ValueKey(
    _discover
        ? 'connected-apps-marketplace-collection'
        : 'connected-apps-yours-collection',
  );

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
    return RaftFitToolbar(
      wrap: true,
      semanticLabel: tr('Apps'),
      children: [
        // A member's page has Yours alone: no scope to switch.
        if (scopes.length > 1)
          RaftFitGroup(
            firstLine: true,
            items: [
              _AppsScope(
                tab: tab,
                scopes: scopes,
                counts: counts,
                onTab: onTab,
              ),
            ],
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
                  key: const ValueKey('apps-filter-clear-all'),
                  uiVariant: RaftButtonVariant.ghost,
                  uiSize: RaftButtonSize.md,
                  label: raftTextZh(context, 'Clear all', '清除筛选'),
                  onPressed: onClearFilters,
                ),
          items: [?filter],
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
    if (onRegisterMcp != null)
      RaftMenuEntry(
        label: raftText(context, 'Add a custom MCP app'),
        glyph: RaftGlyph.blocks,
        onPressed: onRegisterMcp,
      ),
  ];
}

/// AppsSectionHeading: Raft DS › Text `group`, the heading of a group of
/// cards ("Recommended for {server}", "All apps").
class _AppsHeading extends StatelessWidget {
  const _AppsHeading(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Semantics(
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
    );
  }
}

class _AppsScope extends RaftFitItem {
  const _AppsScope({
    required this.tab,
    required this.scopes,
    required this.counts,
    required this.onTab,
  }) : super(labelOrder: 50);

  final RaftConnectedAppsTab tab;
  final List<RaftConnectedAppsTab> scopes;
  final ({int yours, int? discover}) counts;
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
    String tr(String value) => raftText(context, value);
    final tabs = [
      for (final scope in scopes)
        switch (scope) {
          RaftConnectedAppsTab.yours => (
            scope,
            tr('Yours'),
            counts.yours as int?,
            'yours',
          ),
          RaftConnectedAppsTab.discover => (
            scope,
            tr('Discover'),
            counts.discover,
            'discover',
          ),
        },
    ];
    final line = RaftTokens.of(context).desktop
        ? RaftDesktopMetrics.controlHeight
        : 32.0;
    if (form == RaftFitForm.full) {
      return Align(
        widthFactor: 1,
        heightFactor: line / (line + 6),
        child: RaftSegmentedControl<RaftConnectedAppsTab>(
          label: tr('Apps'),
          value: tab,
          onChanged: onTab,
          visualHeight: line,
          minimumTargetSize: line,
          items: [
            for (final (value, label, count, id) in tabs)
              RaftSegmentedOption(
                value: value,
                label: label,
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
      label: '${tr('Apps')}, ${active.$2}',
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
            label: label,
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

/// ConnectedAppsErrorBanner: `Banner intent="warning" density="sm"`.
class RaftConnectedAppsError extends StatelessWidget {
  const RaftConnectedAppsError(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => RaftErrorBanner(message, small: true);
}

/// The scope's card skeletons after the 1s wait (raft-design Feedback):
/// Discover's six with Add's box for a viewer who adds Apps, Yours' four.
class _AppsLoading extends StatefulWidget {
  const _AppsLoading({super.key, required this.discover, required this.button});

  final bool discover, button;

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
    return _Collection(
      key: ValueKey(
        widget.discover
            ? 'apps-marketplace-loading-collection'
            : 'apps-yours-loading-collection',
      ),
      children: [
        for (var index = 0; index < (widget.discover ? 6 : 4); index++)
          RaftAppCardSkeleton(button: widget.button),
      ],
    );
  }
}

/// `grid gap-3 md:grid-cols-2`: rows stretch to the taller card.
class _Collection extends StatelessWidget {
  const _Collection({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final columns = raftBreakpointWidth(context) >= 768 ? 2 : 1;
    const gap = RaftSpace.x3;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      if (i > 0) rows.add(const SizedBox(height: gap));
      rows.add(
        columns == 1
            ? children[i]
            : IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: children[i]),
                    const SizedBox(width: gap),
                    Expanded(
                      child: i + 1 < children.length
                          ? children[i + 1]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

/// [_Collection] in a scroll view: only visible pairs perform the intrinsic
/// measurement.
class _SliverCollection extends StatelessWidget {
  const _SliverCollection({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final columns = raftBreakpointWidth(context) >= 768 ? 2 : 1;
    const gap = RaftSpace.x3;
    return SliverList.builder(
      itemCount: (children.length / columns).ceil(),
      itemBuilder: (context, index) {
        final first = index * columns;
        return Padding(
          padding: EdgeInsets.only(top: index == 0 ? 0 : gap),
          child: columns == 1
              ? children[first]
              : IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: children[first]),
                      const SizedBox(width: gap),
                      Expanded(
                        child: first + 1 < children.length
                            ? children[first + 1]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
        );
      },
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
      if (wash != null) fill = raftChromeBlend(wash, surface);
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

/// ConnectedAppUrlLink inherits the surrounding weight and uses `font-mono
/// text-mono-meta` with the external link icon.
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
          final color = st.hovered ? (t.strong) : (t.muted);
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: RaftUnderlinedText(
                  visible,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  // `decoration-[1.5px] underline-offset-[3px]`: the line
                  // stops before the arrow.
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
              // raft-ui `TextLinkExternalIcon`: ArrowUpRight, 0.857em, 2px
              // after the text.
              const SizedBox(width: 2),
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

// ── Detail modals ──

/// ConnectedAppDetailSection: `border … p-3 shadow-raft-sm` on
/// `bg-layer-panel` (white) or `bg-layer-canvas-muted
/// theme-brutal:bg-brutal-cream` (cream), SectionEyebrow title, optional
/// `mt-1 text-xs leading-relaxed` description, `mt-3` content.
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
            if (description != null) ...[
              const SizedBox(height: 4),
              Text(
                description!,
                style: t.scale(
                  RaftTypeScale.footnote,
                  color: t.ui.foregroundMuted,
                ),
              ),
            ],
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

/// ConnectedAppDetailRow: `flex-col gap-1 py-2 sm:flex-row sm:items-start
/// sm:justify-between sm:gap-3`, muted label, bold right-aligned value.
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
    final labelStyle = t.scale(
      RaftTypeScale.footnote,
      color: t.ui.foregroundMuted,
    );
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
              children: [
                Text(raftText(context, label), style: labelStyle),
                const SizedBox(width: 12),
                Expanded(
                  child: Align(alignment: Alignment.topRight, child: value),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(raftText(context, label), style: labelStyle),
                const SizedBox(height: 4),
                value,
              ],
            ),
    );
  }
}

/// The `font-mono text-mono-meta` value inherits its detail row's weight.
class RaftConnectedAppMonoValue extends StatelessWidget {
  const RaftConnectedAppMonoValue(this.value, {super.key});
  final String value;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Text(
      value,
      style: t.scale(
        RaftTypeScale.monoMeta,
        mono: true,
        weight: DefaultTextStyle.of(context).style.fontWeight,
        color: RaftSettingsText(t).strong,
      ),
    );
  }
}

/// OAuthScopeSummaryPanel: SectionEyebrow title, optional description, and
/// the `<details>` box (`border … bg-layer-canvas-muted
/// theme-brutal:bg-brutal-cream p-2`) whose `Declared access` summary
/// discloses the compact scope chips.
class RaftOAuthScopeSummary extends StatefulWidget {
  const RaftOAuthScopeSummary({
    super.key,
    required this.title,
    required this.scopes,
    this.description,
    this.tooltips = const {},
    this.emptyLabel,
    this.resourceScopes = const {},
    this.initialOpen = false,
  });
  final String title;
  final String? description;

  /// Visible scopes (already normalised by the caller).
  final List<String> scopes;
  final Map<String, String> tooltips;

  /// `requiresResource` scopes (`bg-accent-soft/30` chips).
  final Set<String> resourceScopes;

  /// `No active grant scopes…` when [scopes] is empty.
  final String? emptyLabel;

  /// Whether the disclosure starts expanded.
  final bool initialOpen;
  @override
  State<RaftOAuthScopeSummary> createState() => _RaftOAuthScopeSummaryState();
}

class _RaftOAuthScopeSummaryState extends State<RaftOAuthScopeSummary> {
  late bool open = widget.initialOpen;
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
    Widget chip(String scope) => RaftTooltip(
      message: widget.tooltips[scope] ?? scope,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: widget.resourceScopes.contains(scope)
              ? (t.colors['info-soft'] ?? t.ui.fillMuted)
              : t.ui.fillMuted,
          borderRadius: t.corner('radius.chip', fallback: RaftRadius.chip),
        ),
        child: Text(
          scope,
          style: t.scale(
            RaftTypeScale.monoMeta,
            mono: true,
            color: t.ui.foreground,
          ),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftSectionEyebrow(widget.title),
        if (widget.description != null) ...[
          // `space-y-2` bottom margin collapses with the description's `mt-2`.
          const SizedBox(height: 8),
          Text(
            widget.description!,
            style: t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted),
          ),
        ],
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: t.ui.layerCard,
            border: Border.all(color: soft),
            borderRadius: t.corner(
              'radius.container',
              fallback: RaftRadius.container,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RaftTapTarget(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => open = !open),
                  child: Semantics(
                    button: true,
                    expanded: open,
                    child: Row(
                      children: [
                        // The `<summary>` disclosure marker.
                        SizedBox(
                          width: 14,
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
              ),
              if (open) ...[
                const SizedBox(height: 8),
                if (widget.scopes.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: t.ui.layerCard,
                      borderRadius: t.corner(
                        'radius.control',
                        fallback: RaftRadius.control,
                      ),
                      border: Border.all(color: soft),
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
                    children: [for (final s in widget.scopes) chip(s)],
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Blink's painted `<summary>` marker: a solid triangle (6 x 8 closed,
/// 8 x 6 open) centred in the 13px marker box.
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

/// The requested or installed App permissions with an inset scope group.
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

  /// (label, values, empty copy) per column.
  final List<(String, List<String>, String)> columns;
  final RaftConnectedAppBadge? badge, reviewBadge;

  /// The loading line replaces the section while the state reads.
  final String? loading;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    if (loading != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: RaftSpace.x3,
        children: [
          const RaftSeparator(),
          Text(
            loading!,
            style: t.scale(RaftTypeScale.footnote, color: t.ui.foregroundHint),
          ),
        ],
      );
    }
    final wide = raftBreakpointWidth(context) >= 640;
    final footnote = t.scale(
      RaftTypeScale.footnote,
      color: t.ui.foregroundHint,
    );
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
            if (badge != null) _Badge(badge!),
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

/// The head of an App's detail (Web 1.45 ConnectedAppDetail `identity`):
/// the logo, an optional eyebrow, the name with its badge, the App's one
/// line on when to use it, who makes it, and its homepage; [actions] sit at
/// the top right where there is room for them beside the identity, and
/// under it otherwise (Web's narrow panel). Separate from
/// [RaftConnectedAppDetailCard] so a page can host the same head.
class RaftConnectedAppDetailHead extends StatelessWidget {
  const RaftConnectedAppDetailHead({
    super.key,
    required this.name,
    required this.initials,
    this.logoUrl,
    this.eyebrow,
    this.badge,
    this.tagline,
    this.byline,
    this.link,
    this.actions = const [],
  });
  final String name, initials;
  final String? logoUrl, eyebrow, tagline, byline;
  final RaftConnectedAppBadge? badge;

  /// The homepage link under the byline.
  final Widget? link;
  final List<Widget> actions;

  /// The narrowest head that still has the actions beside the identity, at
  /// the default text size: the logo, about 200 px for the name, and a
  /// button. A desktop dialog's head is wider; a phone's is not.
  static const double _besideWidth = 360;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final text = RaftSettingsText(t);
    const gap = 12.0;
    final logo = RaftAppLogo(
      initials: initials,
      logoUrl: logoUrl,
      size: RaftAppLogoSize.lg,
    );
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          RaftSectionEyebrow(raftText(context, eyebrow!)),
          const SizedBox(height: 4),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text(
                name,
                style: t.scale(RaftTypeScale.headline, color: text.strong),
              ),
            ),
            if (badge != null) _Badge(badge!),
          ],
        ),
        if (tagline case final line? when line.trim().isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            line,
            key: const ValueKey('connected-app-detail-tagline'),
            style: t.scale(RaftTypeScale.callout, color: text.strong),
          ),
        ],
        if (byline case final line? when line.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            line,
            style: t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted),
          ),
        ],
        if (link != null) ...[const SizedBox(height: 4), link!],
      ],
    );
    Widget withLogo(List<Widget> after) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: gap,
      children: [
        logo,
        Expanded(child: identity),
        ...after,
      ],
    );
    if (actions.isEmpty) return withLogo(const []);
    final buttons = Wrap(
      spacing: RaftSpace.x2,
      runSpacing: RaftSpace.x2,
      children: actions,
    );
    final grows = RaftScaled.grows(context);
    return LayoutBuilder(
      builder: (context, box) {
        if (!grows && box.maxWidth >= _besideWidth) return withLogo([buttons]);
        // Under the identity, lined up with the name while the text is at
        // its default size; with larger text they take the whole width.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x3,
          children: [
            withLogo(const []),
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: grows ? 0 : RaftAppLogoSize.lg.box + gap,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: buttons,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// An App's details (Web 1.45 ConnectedAppDetail): under a page's
/// [RaftAppDetailHost], its panel beside or over the list; elsewhere the
/// `Card` (`w-full max-w-2xl space-y-4 p-5`) in the Web `Modal` layer: its
/// [head] and close button, then [sections] and the `border-t-2 pt-4` footer
/// when it has one.
class RaftConnectedAppDetailCard extends StatelessWidget {
  const RaftConnectedAppDetailCard({
    super.key,
    required this.head,
    required this.onClose,
    required this.closeLabel,
    required this.sections,
    this.footer = const [],
    this.dismiss,
    this.error,
  });
  final RaftConnectedAppDetailHead head;
  final String closeLabel;
  final String? error;
  final VoidCallback onClose;
  final List<Widget> sections;

  /// Footer buttons (`flex items-center justify-end gap-2`).
  final List<Widget> footer;

  /// The dialog's Close (or Cancel), first in its footer; the panel has its
  /// own Close or Back in its head instead.
  final Widget? dismiss;
  @override
  Widget build(BuildContext context) {
    final placement = RaftAppDetailHost.placementOf(context);
    if (placement != null && placement != RaftAppDetailPlacement.dialog) {
      return RaftAppDetailPanel(
        placement: placement,
        head: head,
        onClose: onClose,
        closeLabel: closeLabel,
        footer: this.footer,
        children: [
          if (error != null && error!.isNotEmpty)
            RaftConnectedAppsError(error!),
          ...sections,
        ],
      );
    }
    final footer = [?dismiss, ...this.footer];
    final t = RaftTokens.of(context);
    final footerInset = t.desktop ? RaftSpace.x4 : RaftSpace.x5;
    // With larger text the head alone can outgrow a phone's height: it then
    // scrolls with the sections (RaftDialog's own `scrollHeader`), and only
    // the footer stays put.
    final grows = RaftScaled.grows(context);
    final header = RaftDialogHeader(
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Expanded(child: head),
          RaftDialogClose(onPressed: onClose, semanticLabel: closeLabel),
        ],
      ),
      showClose: false,
    );
    final body = RaftDialogBody(
      verticalPadding: RaftSpace.x4,
      scrollable: !grows,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x4,
        children: [
          if (error != null && error!.isNotEmpty)
            RaftConnectedAppsError(error!),
          ...sections,
        ],
      ),
    );
    return RaftDialog(
      size: RaftDialogSize.lg,
      semanticLabel: head.name,
      onClose: onClose,
      child: LayoutBuilder(
        builder: (context, box) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Pinned at the default text size, as long as it leaves the
            // sections half the dialog: past that (a short window) the head
            // scrolls in its own place.
            if (!grows)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: box.hasBoundedHeight
                      ? box.maxHeight / 2
                      : double.infinity,
                ),
                child: SingleChildScrollView(child: header),
              ),
            Flexible(
              child: grows
                  ? SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [header, body],
                      ),
                    )
                  : body,
            ),
            if (footer.isNotEmpty)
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
              )
            else
              SizedBox(height: footerInset),
          ],
        ),
      ),
    );
  }
}

/// A modal footer / danger-zone `Button` (`size="md"`).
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

/// Danger zone body: `flex-col gap-3 sm:flex-row sm:items-center
/// sm:justify-between`, `text-footnote` copy and the action.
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
    final copy = Text(
      description,
      style: t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted),
    );
    return raftBreakpointWidth(context) >= 640
        ? Row(
            children: [
              Expanded(child: copy),
              const SizedBox(width: 12),
              action,
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [copy, const SizedBox(height: 12), action],
          );
  }
}

/// `text-sm leading-relaxed` paragraph inside a detail section
/// (`mb-2 … text-foreground-muted theme-brutal:text-black/70`).
class RaftConnectedAppParagraph extends StatelessWidget {
  const RaftConnectedAppParagraph(this.text, {super.key, this.small = false});
  final String text;

  /// `text-xs` (Distribution note).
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

/// ConfirmDialog message with an inline code value between the catalog
/// prefix and suffix.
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

/// InstalledAppNotifications `approval_required` strip: `border-l-4
/// border-warning bg-warning-soft px-3 py-2` with the notice, the newly
/// requested groups and the approve action.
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
  Widget build(BuildContext context) => RaftBanner(
    status: RaftBannerRecipeStatus.warning,
    size: RaftBannerRecipeSize.sm,
    live: false,
    centerAction: true,
    action: action,
    descriptionBuilder: (style) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(notice, style: style),
        if (groups.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final g in groups)
                RaftBadge(label: g, appearance: RaftBadgeRecipeAppearance.soft),
            ],
          ),
        ],
      ],
    ),
  );
}
