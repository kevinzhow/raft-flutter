import '../features/settings_sub_pages.dart' show settingsSubPageFor;
import 'message_link_landing.dart';
import 'navigation_registry.dart';
import 'phone_stack.dart';
import 'raft_location.dart';
import 'raft_navigation_history.dart';

/// What [WorkspaceNavigation.translateForLayout] rewrote.
class LayoutTranslation {
  const LayoutTranslation(this.from, this.to);
  final RaftLocation from, to;
}

/// One accepted location for the workspace presentation. Message windows,
/// drafts and authorized entity records remain independent data projections.
class WorkspaceNavigation {
  WorkspaceNavigation({RaftLocation? initial})
    : _location =
          initial ?? RaftLocation.at(serverSlug: '_', route: RaftRoute.home);

  RaftLocation _location;
  String? _authority;
  final List<RaftLocation> _entries = [];
  int _index = -1;
  int _revision = 0;
  int _taskRevision = 0;

  /// Receiver-local presentation for a denied external message entry.
  MessageLinkLanding? messageLinkFailure;

  /// First history entry made under the live phone layout; see
  /// [phoneReturnSource].
  int _phoneFloor = 0;
  int get phoneFloor => _phoneFloor;
  RaftLocation get location => _location;
  int get revision => _revision;
  int get taskRevision => _taskRevision;
  List<RaftLocation> get entries => List.unmodifiable(_entries);
  int get index => _index;

  /// The location was reached by Back or Forward ([visit]), not by a
  /// navigation: its entry already says what it showed.
  bool get traversed => _traversed;
  bool _traversed = false;

  /// A route reads its own location while sharing the accepted history owner.
  /// Updating presentation never creates a navigation intent.
  void projectHistory(WorkspaceNavigation source, RaftLocation location) {
    _authority = source._authority;
    _location = location;
    _entries
      ..clear()
      ..addAll(source._entries);
    _index = source.location.uri == location.uri
        ? source.index
        : _entries
              .take(source.index + 1)
              .toList()
              .lastIndexWhere((entry) => entry.uri == location.uri);
    _revision = source._revision;
    _taskRevision = source._taskRevision;
    _phoneFloor = source._phoneFloor;
  }

  /// A new principal/server epoch cannot inherit another epoch's history.
  bool bind(String authority, RaftLocation initial) {
    if (_authority == authority) return false;
    _authority = authority;
    _location = initial;
    _entries
      ..clear()
      ..add(initial);
    _index = 0;
    _traversed = false;
    _phoneFloor = 0;
    ++_revision;
    ++_taskRevision;
    return true;
  }

  int reserve() => ++_revision;

  bool Function(RaftLocation next)? _shows;
  void Function(RaftLocation next)? _showInMain;
  void Function()? _closeWindow;

  /// Makes this workspace a window that shows one object
  /// (desktop_object_windows.dart): it shows the places [shows] accepts, and
  /// every other place it was about to show goes to the main window
  /// ([showInMain]) while this workspace stays where it is. [close] closes
  /// the window ([closeObjectWindow]). Bound once.
  void bindObjectWindow({
    required bool Function(RaftLocation next) shows,
    required void Function(RaftLocation next) showInMain,
    void Function()? close,
  }) {
    if (_shows != null) return;
    _shows = shows;
    _showInMain = showInMain;
    _closeWindow = close;
  }

  /// The whole workspace again, after a [bindObjectWindow] that was not for
  /// good: an Android bubble borrows the main workspace.
  void unbindObjectWindow() {
    _shows = null;
    _showInMain = null;
    _closeWindow = null;
  }

  /// Closes this object window ([bindObjectWindow]); false, doing nothing,
  /// in the main window.
  bool closeObjectWindow() {
    final close = _closeWindow;
    close?.call();
    return close != null;
  }

  /// [next] is a place this workspace shows: any place in the main window,
  /// only its object's in an object window.
  bool showsHere(RaftLocation next) => _shows?.call(next) ?? true;

  /// True when [next] went to the main window instead ([bindObjectWindow]).
  bool redirects(RaftLocation next) {
    if (showsHere(next)) return false;
    _showInMain?.call(next);
    return true;
  }

  /// This workspace is an object window's ([bindObjectWindow]): it keeps
  /// nothing of the main window's beside its object (no beside memory, no
  /// web page, no side cards or column layout of the device or server).
  bool get objectWindow => _shows != null;

  /// [redirects] for opening the conversation [channelId] (at [messageId],
  /// or its [thread] focused on [messageId]), asked before anything of it is
  /// selected.
  bool redirectsConversation(
    String channelId, {
    bool dm = false,
    String? messageId,
    String? thread,
  }) =>
      objectWindow &&
      redirects(switch (locationForSection(
        location.serverSlug,
        'chat',
        channelId: channelId,
        dm: dm,
      )) {
        final at when messageId == null && thread == null => at,
        final at => at.withQuery({'thread': thread, 'msg': messageId}),
      });

  static bool taskOnlyTransition(RaftLocation from, RaftLocation to) =>
      from.uri != to.uri &&
      from.withQuery(_taskQuery).uri == to.withQuery(_taskQuery).uri;

  static const _taskQuery = <String, String?>{
    'task': null,
    'legacyTask': null,
    'taskMsg': null,
    'taskConversation': null,
  };

  /// The profile side panel owns its own slot (`profile=` and its agent tab):
  /// opening, retargeting or closing it never retires an independently
  /// pending window.
  static bool profileOnlyTransition(RaftLocation from, RaftLocation to) =>
      from.uri != to.uri &&
      from.withQuery(_profileQuery).uri == to.withQuery(_profileQuery).uri;

  static const _profileQuery = <String, String?>{
    'profile': null,
    'agentTab': null,
    'profileChannel': null,
  };

  /// The shell column's Artifact address (`artifact=`, `version=`,
  /// `review=`) names what stands beside the page, not a new destination:
  /// opening, retargeting or closing it keeps the conversation it was opened
  /// from current. On a list with no `open=` the same address is the list
  /// slot's own content ([RaftContentKind.artifact]), a new destination.
  static bool artifactOnlyTransition(RaftLocation from, RaftLocation to) =>
      from.uri != to.uri &&
      from.content?.kind != RaftContentKind.artifact &&
      to.content?.kind != RaftContentKind.artifact &&
      from.withQuery(artifactSlotRemoval).uri ==
          to.withQuery(artifactSlotRemoval).uri;

  /// Navigate the profile slot without bumping the window revision.
  void navigateProfile(RaftLocation next, {RaftNavigationKind? kind}) {
    final keep = profileOnlyTransition(location, next);
    final before = _revision;
    navigate(next, kind: kind ?? location.panelNavigationKindTo(next));
    if (keep) _revision = before;
  }

  /// Source rightPanelUrlSync331–389/475–535: task slots own history without
  /// retiring an independently pending main window or ordinary side thread.
  void navigateTask(
    RaftLocation next, {
    RaftNavigationKind kind = RaftNavigationKind.push,
  }) {
    final previous = location;
    if (!taskOnlyTransition(previous, next)) {
      navigate(next, kind: kind);
      return;
    }
    final before = _revision;
    navigate(next, kind: kind);
    _revision = before;
  }

  void navigate(
    RaftLocation next, {
    RaftNavigationKind kind = RaftNavigationKind.push,
  }) {
    final previous = _location;
    if (next.uri.hasQuery && next.uri.query.isEmpty) {
      next = RaftLocation.parse(next.toString().replaceFirst('?', ''));
    }
    if (next.serverSlug != location.serverSlug) {
      throw ArgumentError('Workspace navigation must stay in the bound server');
    }
    if (kind == RaftNavigationKind.pop) {
      throw ArgumentError('Use back/forward for observed history');
    }
    if (redirects(next)) return;
    _traversed = false;
    if (kind == RaftNavigationKind.replace && _index >= 0) {
      _entries[_index] = next;
    } else {
      if (_index + 1 < _entries.length) {
        _entries.removeRange(_index + 1, _entries.length);
      }
      _entries.add(next);
      _index = _entries.length - 1;
    }
    _location = next;
    if (!artifactOnlyTransition(previous, next)) ++_revision;
    if (previous.query('task') != next.query('task') ||
        previous.taskFocusedMessageId != next.taskFocusedMessageId ||
        previous.taskFocusedConversationId != next.taskFocusedConversationId ||
        previous.query('legacyTask') != next.query('legacyTask') ||
        (next.query('task') == '1' &&
            previous.query('thread') != next.query('thread'))) {
      ++_taskRevision;
    }
  }

  /// Replace Source Search's committed q without changing its content intent.
  /// Typing preserves pending content metadata, open slots and the same history
  /// entry (MessageSearchPage1069–1078); actual Back/retarget still retires them.
  bool replaceSearchQuery(String committed) {
    if (location.route != RaftRoute.search) return false;
    final value = committed.trim();
    final next = location.withQuery({'q': value.isEmpty ? null : value});
    if (next.uri == location.uri) return false;
    _location = next;
    if (_index >= 0) _entries[_index] = next;
    return true;
  }

  /// Consume only the mounted Activity thread slot's URI focus.
  /// Source MainLayout899–910 supplies Activity's consumption callback, while
  /// Search756–784 and canonical side threads clear only the visual highlight.
  /// Replacing Activity `msg` is not a new navigation intent: independently held
  /// metadata retains its revision, while Back/new-route still retires requests.
  bool consumeThreadFocus({
    required String threadChannelId,
    required String parentChannelId,
    required String parentMessageId,
    required String expectedMessageId,
    required int expectedRevision,
  }) {
    final content = location.content;
    final thread = location.thread;
    if (expectedRevision != revision ||
        expectedMessageId.isEmpty ||
        location.route != RaftRoute.activity ||
        content?.kind != RaftContentKind.thread ||
        content?.id != threadChannelId ||
        thread?.channelId != parentChannelId ||
        thread?.itemId != parentMessageId ||
        location.messageId != expectedMessageId) {
      return false;
    }
    final next = location.withQuery({'msg': null});
    _location = next;
    if (_index >= 0) _entries[_index] = next;
    return true;
  }

  /// Translate the accepted location across the layout breakpoint. The
  /// location is the only navigation state; identities that exist in one
  /// layout only are rewritten to their equivalent in the other, so Back and
  /// the visible page stay coherent without a second history. Returns null
  /// when nothing needed translating. A layout projection keeps the same
  /// conversation visit: its already loaded thread and pending replies must
  /// remain current. Location and task revision still reconcile the page stack;
  /// actual navigation continues to retire the message-request revision.
  ///
  /// * phone: a master/detail content slot (`activity|search ?open=`) becomes
  ///   the conversation page above its list (the list is the Back entry).
  /// * wide: `channelPage=` is dropped (the caller opens the matching dialog);
  ///   if the page was pushed in this session its history entry is removed.
  LayoutTranslation? translateForLayout({
    required bool compact,
    bool directoryProfiles = true,
  }) {
    final from = _location;
    if (_index < 0) return null;
    if (compact) {
      if (!hasContentSlot(from)) return null;
      final to = locationForPhone(from);
      if (to.uri == from.uri) return null;
      _entries[_index] = contentList(from);
      _entries.removeRange(_index + 1, _entries.length);
      _entries.add(to);
      _index = _entries.length - 1;
      _location = to;
      ++_taskRevision;
      return LayoutTranslation(from, to);
    }
    final to = locationForWide(from);
    final directory = directoryProfiles ? directoryProfileLocation(to) : to;
    if (directory.uri != to.uri) {
      _entries[_index] = _location = directory;
      ++_taskRevision;
      return LayoutTranslation(from, directory);
    }
    if (!hasPhoneOnlyIdentity(from)) return null;
    if (_index > 0 && _entries[_index - 1].uri == to.uri) {
      _entries.removeRange(_index, _entries.length);
      _index--;
      if (_phoneFloor > _index) _phoneFloor = _index;
    } else {
      _entries[_index] = to;
    }
    _location = _entries[_index];
    ++_taskRevision;
    return LayoutTranslation(from, to);
  }

  /// The layout just changed: whatever history exists was made by the other
  /// layout. A phone only treats entries made from here on as its own journey
  /// ([translated] keeps the list a content slot was opened from).
  void markLayoutCrossing({bool translated = false}) {
    _phoneFloor = translated && _index > 0 ? _index - 1 : _index;
  }

  /// Panel close replaces its entry, so a session of opening and closing side
  /// panels leaves runs of identical entries behind. They carry no
  /// destination of their own; drop them around the current entry.
  bool collapseRepeatedEntries() {
    var changed = false;
    for (var at = _entries.length - 1; at > 0; at--) {
      if (_entries[at].uri != _entries[at - 1].uri) continue;
      _entries.removeAt(at);
      if (_index >= at) _index--;
      if (_phoneFloor >= at) _phoneFloor--;
      changed = true;
    }
    return changed;
  }

  /// Cold details have no observed predecessor. Close their URL-owned slot or
  /// replace with the route's semantic tab root instead of leaving the server.
  RaftLocation back() {
    if (_index > 0 &&
        canUseRaftHistoryBack(
          _entries[_index - 1].toString(),
          location.toString(),
        )) {
      visit(_index - 1);
    } else {
      // A task modal, profile and thread own independent slots. Closing one
      // must not erase the others (rightPanelUrlSyncContract 385–511).
      final fallback = location.channelPage != null
          ? location.withQuery({'channelPage': null})
          : location.task != null
          ? location.withQuery({'task': null, ...taskSlotRemoval(location)})
          : location.legacyTask != null
          ? location.withQuery({'legacyTask': null})
          : location.profile != null
          ? location.withoutProfile()
          : location.content != null
          ? location.withQuery({
              'open': null,
              'msg': null,
              ...artifactSlotRemoval,
              if (location.content!.kind == RaftContentKind.thread)
                'thread': null,
            })
          : location.thread != null
          ? location.withQuery({'thread': null})
          : mobileTabHome(location);
      if (location.channelPage == null &&
          (location.task != null || location.legacyTask != null)) {
        navigateTask(fallback, kind: RaftNavigationKind.replace);
      } else if (location.channelPage == null &&
          location.task == null &&
          location.legacyTask == null &&
          location.profile != null) {
        navigateProfile(fallback, kind: RaftNavigationKind.replace);
      } else {
        navigate(fallback, kind: RaftNavigationKind.replace);
      }
    }
    return location;
  }

  bool forward() => visit(_index + 1);

  /// Back or Forward may move to [index]: an entry other than the current
  /// one, and a place this workspace shows ([showsHere]). An object window's
  /// history keeps what came before its object (the server its start
  /// selected); it never walks back out to it.
  bool canVisit(int index) =>
      index >= 0 &&
      index < _entries.length &&
      index != _index &&
      showsHere(_entries[index]);

  bool visit(int index) {
    if (!canVisit(index)) return false;
    final previous = _location;
    _index = index;
    _location = _entries[index];
    _traversed = true;
    if (!taskOnlyTransition(previous, _location) &&
        !profileOnlyTransition(previous, _location) &&
        !artifactOnlyTransition(previous, _location)) {
      ++_revision;
    }
    ++_taskRevision;
    return true;
  }

  void selectSection(
    String section, {
    String? channelId,
    bool dm = false,
    RaftNavigationKind kind = RaftNavigationKind.push,
  }) {
    navigate(
      locationForSection(
        location.serverSlug,
        section,
        channelId: channelId,
        dm: dm,
      ),
      kind: kind,
    );
  }

  static RaftLocation locationForSection(
    String slug,
    String section, {
    String? channelId,
    bool dm = false,
  }) {
    if (!NavigationRegistry.knowsSection(section)) {
      NavigationRegistry.reportFallback(
        'section',
        section,
        NavigationRegistry.unsupportedSections[section],
      );
      section = 'settings';
    }
    return _locationForSection(slug, section, channelId: channelId, dm: dm);
  }

  static RaftLocation _locationForSection(
    String slug,
    String section, {
    String? channelId,
    bool dm = false,
  }) => RaftLocation.at(
    serverSlug: slug,
    route: switch (section) {
      'chat' when channelId != null => dm ? RaftRoute.dm : RaftRoute.channel,
      'home' || 'chat' => RaftRoute.home,
      'agents' || 'members' => RaftRoute.members,
      'computers' => RaftRoute.computers,
      'artifacts' => RaftRoute.artifacts,
      'apps' => RaftRoute.apps,
      'search' => RaftRoute.search,
      'activity' => RaftRoute.activity,
      'tasks' => RaftRoute.tasks,
      'saved' => RaftRoute.saved,
      'drafts' => RaftRoute.drafts,
      _ => RaftRoute.settings,
    },
    entityId: section == 'chat' ? channelId : null,
    settingsPath: section == 'settings' || !settingsSections.contains(section)
        ? const []
        : [settingsRouteSlug(section)],
  );

  /// Mounted settingsNavigation.ts aliases; path identity is canonical.
  static String settingsRouteSlug(String tab) => switch (tab) {
    'workspace-settings' => 'server',
    'integrations' => 'applications',
    'mcp' => 'mcp-servers',
    _ => tab,
  };
  static String settingsTab(String slug) => switch (slug) {
    'applications' => 'integrations',
    'mcp-servers' || 'mcp' => 'integrations',
    'browser' => 'notifications',
    'moderation' => 'administration',
    'server-labs' => 'labs',
    _ => slug,
  };

  static const settingsSections = {
    'workspace-settings',
    'integrations',
    'im-bridges',
    'administration',
    'billing',
  };
  static String _settingsSectionForSlug(String slug) =>
      switch (settingsTab(slug)) {
        'server' => 'workspace-settings',
        final tab when settingsSections.contains(tab) => tab,
        _ => 'settings',
      };

  static String sectionFor(RaftLocation value) => switch (value.route) {
    RaftRoute.channel || RaftRoute.dm => 'chat',
    RaftRoute.agent || RaftRoute.human || RaftRoute.members => 'members',
    RaftRoute.computer || RaftRoute.computers => 'computers',
    RaftRoute.settings =>
      value.settingsPath.isEmpty
          ? 'settings'
          : _settingsSectionForSlug(value.settingsPath.first),
    RaftRoute.home => 'home',
    RaftRoute.releaseNotes => 'settings',
    RaftRoute.unknown => 'home',
    _ => value.route.name,
  };

  String get section => sectionFor(location);

  /// The tabs besides the always-root Home, Tasks and Activity: Search on the
  /// phone bar (Web v1.24), or with the left rail the destinations it lists
  /// (Members, Computers, Settings). A location of a tab listed here is a tab
  /// root; otherwise it is a pushed page with Back.
  Set<String> mobileTabs = const {};

  /// A Guest's Home on a phone: the one channel it reads, which its server's
  /// root opens, under the tab bar (Web shellRouteLayout `isGuestHomePath`).
  /// Null for a member, and until the Guest's channel is known.
  RaftLocation? guestHome;

  String? get mobileRootTab => mobileRootTabOf(location);

  /// The page a cold detail returns to: its parent page when it has one
  /// (agent -> Members, computer -> Computers, settings page -> Settings),
  /// otherwise Home or the route's usual tab.
  RaftLocation mobileTabHome(RaftLocation location) =>
      tabHomeOf(location, mobileTabs, guestHome: guestHome);

  /// The page one level above [location] in its own family, or null.
  static RaftLocation? parentPageOf(RaftLocation location) {
    RaftLocation page(RaftRoute route) =>
        RaftLocation.at(serverSlug: location.serverSlug, route: route);
    return switch (location.route) {
      RaftRoute.agent || RaftRoute.human => page(RaftRoute.members),
      RaftRoute.computer => page(RaftRoute.computers),
      // A level-2 page (`/settings/account/delete`) returns to its tab, not to
      // the Settings list (SettingsPanel `useMobileBack` fallback).
      RaftRoute.settings
          when location.settingsPath.length == 2 &&
              settingsSubPageFor(
                    location.settingsPath.first,
                    location.settingsPath[1],
                  ) !=
                  null =>
        RaftLocation.at(
          serverSlug: location.serverSlug,
          route: RaftRoute.settings,
          settingsPath: [location.settingsPath.first],
        ),
      RaftRoute.settings when location.settingsPath.isNotEmpty => page(
        RaftRoute.settings,
      ),
      RaftRoute.releaseNotes => page(RaftRoute.settings),
      _ => null,
    };
  }

  /// [guestHome]: a Guest's Home ([WorkspaceNavigation.guestHome]), which
  /// stands in for the server's root.
  static RaftLocation tabHomeOf(
    RaftLocation location,
    Set<String> tabs, {
    RaftLocation? guestHome,
  }) {
    final parent = parentPageOf(location);
    if (parent != null) return parent;
    final home = _tabHomeOf(location);
    return guestHome != null && home.route == RaftRoute.home ? guestHome : home;
  }

  static RaftLocation _tabHomeOf(RaftLocation location) {
    return switch (location.route) {
      // Members, Computers and Settings are pushed pages (Web v1.24 server
      // tab): without a page they were opened from, Back is Home.
      RaftRoute.members ||
      RaftRoute.computers ||
      RaftRoute.drafts ||
      RaftRoute.artifacts ||
      RaftRoute.apps ||
      RaftRoute.settings => RaftLocation.at(
        serverSlug: location.serverSlug,
        route: RaftRoute.home,
      ),
      _ => location.tabHome(),
    };
  }

  String? mobileRootTabOf(RaftLocation location) =>
      rootTabOf(location, mobileTabs, guest: guestHome != null);

  /// [guest]: a Guest reads one channel, so any channel page is its Home
  /// tab's top-level page (Web `isGuestHomePath`: the URL alone decides).
  static String? rootTabOf(
    RaftLocation location,
    Set<String> tabs, {
    bool guest = false,
  }) {
    if (location.hasOverlay ||
        location.route == RaftRoute.search && location.searchDeferred ||
        {RaftRoute.search, RaftRoute.activity}.contains(location.route) &&
            location.content != null) {
      return null;
    }
    return switch (location.route) {
      RaftRoute.home => 'chat',
      RaftRoute.channel when guest => 'chat',
      RaftRoute.tasks => 'tasks',
      RaftRoute.members when tabs.contains('members') => 'members',
      RaftRoute.computers when tabs.contains('computers') => 'computers',
      RaftRoute.activity => 'activity',
      RaftRoute.search when tabs.contains('search') => 'search',
      RaftRoute.settings
          when tabs.contains('settings') && location.settingsPath.isEmpty =>
        'settings',
      _ => null,
    };
  }
}
