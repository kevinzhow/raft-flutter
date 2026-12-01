import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/navigation_registry.dart';
import 'pushed_server_page.dart';
import 'settings_anchor.dart';
import 'settings_search.dart';
import 'settings_search_match.dart';
import 'settings_sub_pages.dart';

class RaftSettingsDestination {
  const RaftSettingsDestination(
    this.id,
    this.label,
    this.glyph,
    this.builder, {
    this.group = 'Personal',
    this.scroll = true,
    this.title,
    this.onOpen,
    this.mobileOnly = false,
    this.attention = false,
    this.attentionDanger = false,
    this.attached = true,
    this.ownHeader = false,
    this.contentColor,
    this.headerIcon = false,
    this.semanticLabel,
    this.trailingText,
    this.external = false,
  }) : assert(builder != null || onOpen != null);

  const RaftSettingsDestination.action(
    this.id,
    this.label,
    this.glyph, {
    required VoidCallback this.onOpen,
    this.group = 'Personal',
    this.mobileOnly = false,
    this.attention = false,
    this.external = false,
  }) : builder = null,
       semanticLabel = null,
       trailingText = null,
       attentionDanger = false,
       scroll = false,
       title = null,
       attached = true,
       ownHeader = false,
       headerIcon = false,
       contentColor = null;
  final String id, label, group;

  final String? semanticLabel;

  final String? trailingText;

  final bool external;

  final bool mobileOnly;

  final bool attention;

  final bool attentionDanger;

  final bool attached;

  final bool ownHeader;

  final bool headerIcon;

  final Color Function(RaftTokens)? contentColor;

  final String? title;
  final RaftGlyph glyph;
  final WidgetBuilder? builder;
  final VoidCallback? onOpen;
  final bool scroll;
}

class RaftSettingsPage extends StatefulWidget {
  const RaftSettingsPage({
    super.key,
    required this.destinations,
    this.initialTab = 'account',
    this.onBack,
    this.mobileRoot = false,
    this.mobileResetRevision = 0,
    this.onMobileDetailChanged,
    this.onMobileLocationChanged,
    this.subPage,
    this.subPageBody,
    this.subPageQuery = const {},
    this.onSubPageOpen,
    this.onSubPageBack,
    this.search,
    this.anchor,
    this.anchorRevision = 0,
    this.anchorFromKeyboard = false,
  }) : assert(subPage == null || subPageBody != null);
  final List<RaftSettingsDestination> destinations;
  final String initialTab;

  final SettingsSubPage? subPage;

  final WidgetBuilder? subPageBody;
  final Map<String, String> subPageQuery;

  final void Function(String id, Map<String, String> query)? onSubPageOpen;

  final VoidCallback? onSubPageBack;

  final SettingsSearchHost? search;

  final String? anchor;
  final int anchorRevision;
  final bool anchorFromKeyboard;
  final VoidCallback? onBack;
  final bool mobileRoot;
  final int mobileResetRevision;
  final ValueChanged<bool>? onMobileDetailChanged;
  final ValueChanged<String?>? onMobileLocationChanged;
  @override
  State<RaftSettingsPage> createState() => _RaftSettingsPageState();
}

class _RaftSettingsPageState extends State<RaftSettingsPage> {
  late String selected = widget.initialTab;
  late bool mobileNavigation = widget.mobileRoot;

  final searchController = TextEditingController();
  final searchFocus = FocusNode(debugLabel: 'settings-search');
  final resultsKey = GlobalKey<SettingsSearchResultsState>();
  final anchors = SettingsAnchorRegistry();

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_findShortcut);
    if (widget.anchor != null) {
      anchors.jump(widget.anchor!, fromKeyboard: widget.anchorFromKeyboard);
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_findShortcut);
    searchController.dispose();
    searchFocus.dispose();
    anchors.dispose();
    super.dispose();
  }

  bool _findShortcut(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.keyF ||
        widget.search == null ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true) {
      return false;
    }
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isShiftPressed ||
        keyboard.isAltPressed ||
        !primaryShortcutModifierDown(keyboard)) {
      return false;
    }
    if (searchFocus.hasFocus ||
        searchFocus.context == null ||
        !searchFocus.canRequestFocus) {
      return false;
    }
    searchFocus.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !searchFocus.hasFocus) return;
      searchController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: searchController.text.length,
      );
    });
    return true;
  }

  @override
  void didUpdateWidget(covariant RaftSettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.anchor != null &&
        (widget.anchor != oldWidget.anchor ||
            widget.anchorRevision != oldWidget.anchorRevision ||
            widget.initialTab != oldWidget.initialTab)) {
      anchors.jump(widget.anchor!, fromKeyboard: widget.anchorFromKeyboard);
    }
    if (oldWidget.initialTab != widget.initialTab) selected = widget.initialTab;
    if (widget.onMobileLocationChanged != null ||
        oldWidget.mobileRoot != widget.mobileRoot) {
      mobileNavigation = widget.mobileRoot;
    }
    if (oldWidget.mobileResetRevision != widget.mobileResetRevision &&
        widget.mobileRoot) {
      mobileNavigation = true;
    }
  }

  void showNavigation() {
    if (!mounted) return;
    if (widget.onMobileLocationChanged == null) {
      setState(() => mobileNavigation = true);
    }
    widget.onMobileDetailChanged?.call(false);
    widget.onMobileLocationChanged?.call(null);
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final mobile =
        MediaQuery.sizeOf(context).width < RaftLayoutMetrics.desktopBreakpoint;
    final bottomBar = mobile && !RaftAdaptiveWorkspace.phoneRailOf(context);
    final available = [
      for (final d in widget.destinations)
        if (bottomBar || !d.mobileOnly) d,
    ];
    final pages = available.where((d) => d.builder != null).toList();
    if (pages.isEmpty) return const SizedBox.shrink();
    final subPage = widget.subPage;
    final tabId = subPage?.parentTab ?? selected;
    final shown = pages.where((d) => d.id == tabId).firstOrNull;
    if (shown == null && !NavigationRegistry.knowsSettingsTab(tabId)) {
      NavigationRegistry.reportFallback('settings tab', tabId);
    }
    final active = shown ?? pages.first;
    void open(RaftSettingsDestination destination) {
      if (destination.onOpen != null) {
        destination.onOpen!();
        return;
      }
      if (!mounted) return;
      if (!mobile || widget.onMobileLocationChanged == null) {
        setState(() {
          selected = destination.id;
          mobileNavigation = false;
        });
      }
      if (mobile) widget.onMobileDetailChanged?.call(true);
      widget.onMobileLocationChanged?.call(destination.id);
    }

    final groups = [
      for (final group in available.map((d) => d.group).toSet())
        RaftSettingsNavGroup(group, [
          for (final d in available.where((d) => d.group == group))
            RaftSettingsNavEntry(
              id: d.id,
              label: d.label,
              glyph: d.glyph,
              onTap: () => open(d),
              attention: d.attention,
              attentionDanger: d.attentionDanger,
              semanticLabel: d.semanticLabel,
              trailingText: d.trailingText,
              external: d.external,
            ),
        ]),
    ];
    final searchPages = [
      for (final d in available)
        if (d.builder != null)
          SettingsSearchPage(
            d.id,
            d.title ?? (d.label == 'Providers' ? 'AI Providers' : d.label),
          ),
    ];
    void openResult(SearchableSetting setting, {required bool fromKeyboard}) {
      final host = widget.search;
      if (host == null || !mounted) return;
      if (widget.onMobileLocationChanged == null) {
        setState(() {
          selected = setting.page;
          mobileNavigation = false;
        });
        anchors.jump(setting.id, fromKeyboard: fromKeyboard);
      }
      if (mobile) widget.onMobileDetailChanged?.call(true);
      host.open(setting.page, setting.id, fromKeyboard: fromKeyboard);
    }

    Widget list(String? activeId) => _SettingsNavigationList(
      storageKey: mobile ? 'settings-mobile-list' : 'settings-sidebar',
      padding: raftScrollPadding(context, RaftSettingsSidebarList.inset(t)),
      groups: groups,
      activeId: activeId,
      search: widget.search,
      pages: searchPages,
      controller: searchController,
      focusNode: searchFocus,
      resultsKey: resultsKey,
      isOpen: (setting) =>
          activeId != null &&
          activeId == setting.page &&
          widget.anchor == setting.id,
      onOpen: openResult,
    );
    Widget navigation() => mobile
        ? ColoredBox(
            color: RaftSettingsText(t).panel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RaftMobileRootHeader(
                  title: 'Settings',
                  onBack: widget.onBack,
                  backKey: pushedServerPageBackKey,
                ),
                Expanded(child: list(null)),
              ],
            ),
          )
        : RaftMountedSidebarFrame(
            trailingEdge: true,
            header: RaftChatSidebarHeading(
              label: raftText(context, 'Settings'),
            ),
            body: list(active.id),
          );
    Widget header() => RaftSettingsPanelHeader(
      title: subPage?.title ?? active.title ?? active.label,
      glyph: active.glyph,
      iconTile: active.headerIcon,
      mobile: mobile,
      backKey: const Key('mobile-settings-back'),
      backTooltip: 'Back',
      onMobileBack: subPage == null
          ? showNavigation
          : widget.onSubPageBack ?? showNavigation,
      titleSlot: subPage == null
          ? null
          : RaftSettingsBreadcrumb(
              key: const Key('settings-breadcrumb'),
              tabKey: const Key('settings-breadcrumb-tab'),
              tabLabel: active.title ?? active.label,
              title: subPage.title,
              onTab: () => open(active),
            ),
    );
    final pageId = subPage?.id ?? active.id;
    final pageBuilder = subPage == null ? active.builder! : widget.subPageBody!;
    Widget page() => subPage != null || active.scroll
        ? ListView(
            key: PageStorageKey('settings-page-$pageId'),
            primary: false,
            padding: raftScrollPadding(
              context,
              RaftSettingsPanelFrame.contentInset,
            ),
            children: [
              KeyedSubtree(key: ValueKey(pageId), child: pageBuilder(context)),
            ],
          )
        : KeyedSubtree(key: ValueKey(pageId), child: pageBuilder(context));
    Widget content() => RaftSettingsPanelFrame(
      attached: active.attached,
      contentColor: active.contentColor?.call(t),
      header: active.ownHeader ? null : header(),
      child: active.ownHeader
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header(),
                Expanded(child: page()),
              ],
            )
          : page(),
    );
    Widget surface() {
      if (mobile) return mobileNavigation ? navigation() : content();
      return Row(
        children: [
          SizedBox(
            key: const ValueKey('settings-navigation'),
            width: RaftSettingsLayoutRecipe.navigationWidth,
            child: navigation(),
          ),
          Expanded(
            child: KeyedSubtree(
              key: const ValueKey('settings-panel'),
              child: content(),
            ),
          ),
        ],
      );
    }

    final open0 = widget.onSubPageOpen;
    return SettingsAnchorScope(
      registry: anchors,
      child: open0 == null
          ? surface()
          : SettingsSubPageScope(
              open: open0,
              query: widget.subPageQuery,
              child: surface(),
            ),
    );
  }
}

class _SettingsNavigationList extends StatelessWidget {
  const _SettingsNavigationList({
    required this.storageKey,
    required this.padding,
    required this.groups,
    required this.activeId,
    required this.search,
    required this.pages,
    required this.controller,
    required this.focusNode,
    required this.resultsKey,
    required this.isOpen,
    required this.onOpen,
  });
  final String storageKey;
  final EdgeInsets padding;
  final List<RaftSettingsNavGroup> groups;
  final String? activeId;
  final SettingsSearchHost? search;
  final List<SettingsSearchPage> pages;
  final TextEditingController controller;
  final FocusNode focusNode;
  final GlobalKey<SettingsSearchResultsState> resultsKey;
  final bool Function(SearchableSetting setting) isOpen;
  final void Function(SearchableSetting setting, {required bool fromKeyboard})
  onOpen;

  @override
  Widget build(BuildContext context) {
    final host = search;
    Widget scroll(Widget child) => ListView(
      key: PageStorageKey(storageKey),
      primary: false,
      padding: padding,
      children: [child],
    );
    final pageList = RaftSettingsSidebarList(
      groups: groups,
      activeId: activeId,
    );
    if (host == null) return scroll(pageList);
    List<SettingsSearchResult> found() => searchSettings(
      searchableSettings(context, host, pages),
      controller.text,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSearchField(
          controller: controller,
          focusNode: focusNode,
          onChanged: (_) {},
          onEnter: () {
            final first = found().firstOrNull;
            if (first != null) onOpen(first.setting, fromKeyboard: true);
          },
          onDown: () => resultsKey.currentState?.focusFirst() ?? false,
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => scroll(
              !settingsSearching(controller.text)
                  ? pageList
                  : SettingsSearchResults(
                      key: resultsKey,
                      results: found(),
                      query: controller.text,
                      field: focusNode,
                      isOpen: isOpen,
                      onOpen: onOpen,
                      onSearchEverywhere: () =>
                          host.searchEverywhere(controller.text.trim()),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
