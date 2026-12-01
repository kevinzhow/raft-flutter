import 'raft_location.dart';
import 'workspace_navigation.dart';

const phonePageLimit = 8;

bool hasContentSlot(RaftLocation location) =>
    {RaftRoute.search, RaftRoute.activity}.contains(location.route) &&
    location.content != null;

Map<String, String?> taskSlotRemoval(RaftLocation location) => {
  if (location.query('taskMsg') != null) 'taskMsg': null,
  if (location.query('taskConversation') != null) 'taskConversation': null,
  if (location.content?.kind == RaftContentKind.task) ...{
    'open': null,
    'msg': null,
  },
};

RaftLocation contentList(RaftLocation location) => _tidy(
  location.withQuery({
    'open': null,
    'msg': null,
    'thread': null,
    if (location.content?.kind == RaftContentKind.task) ...{
      'task': null,
      'taskMsg': null,
      'taskConversation': null,
    },
  }),
);

RaftLocation _tidy(RaftLocation location) =>
    location.uri.hasQuery && location.uri.query.isEmpty
    ? RaftLocation.parse(location.toString().replaceFirst('?', ''))
    : location;

RaftLocation locationForPhone(RaftLocation location) {
  final content = location.content;
  if (!hasContentSlot(location) || content == null) return location;
  final keep = {
    for (final key in const [
      'profile',
      'agentTab',
      'task',
      'taskMsg',
      'taskConversation',
      'legacyTask',
      'channelPageAdd',
    ])
      if (location.query(key) != null) key: location.query(key)!,
  };
  RaftLocation at(RaftRoute route, String id, [Map<String, String>? extra]) =>
      RaftLocation.at(
        serverSlug: location.serverSlug,
        route: route,
        entityId: id,
        query: {...keep, ...?extra},
      );
  final msg = location.messageId;
  switch (content.kind) {
    case RaftContentKind.channel:
      return at(RaftRoute.channel, content.id, {'msg': ?msg});
    case RaftContentKind.dm:
      return at(RaftRoute.dm, content.id, {'msg': ?msg});
    case RaftContentKind.thread:
      final thread = location.thread;
      if (thread == null) return contentList(location);
      return at(RaftRoute.channel, thread.channelId, {
        'thread': thread.toString(),
        'msg': ?msg,
      });
    case RaftContentKind.agent:
      return at(RaftRoute.agent, content.id);
    case RaftContentKind.human:
      return at(RaftRoute.human, content.id);
    case RaftContentKind.machine:
      return at(RaftRoute.computer, content.id);
    case RaftContentKind.task:
      return _tidy(location.withQuery({'open': null, 'msg': null}));
  }
}

bool hasPhoneOnlyIdentity(RaftLocation location) =>
    location.channelPage != null;

RaftLocation locationForWide(RaftLocation location) =>
    hasPhoneOnlyIdentity(location)
    ? _tidy(location.withQuery({'channelPage': null, 'channelPageAdd': null}))
    : location;

RaftLocation? _withoutTopOverlay(RaftLocation location) {
  Map<String, String?>? removal;
  if (location.channelPage != null) {
    removal = {'channelPage': null, 'channelPageAdd': null};
  } else if (location.task != null) {
    removal = {'task': null, ...taskSlotRemoval(location)};
  } else if (location.legacyTask != null) {
    removal = {'legacyTask': null};
  } else if (location.profile != null) {
    removal = {
      'profile': null,
      if (location.route != RaftRoute.agent) 'agentTab': null,
    };
  } else if (location.thread != null && !hasContentSlot(location)) {
    removal = {
      'thread': null,
      if (location.threadFocusedMessageId != null) 'msg': null,
    };
  }
  return removal == null ? null : _tidy(location.withQuery(removal));
}

List<RaftLocation> phoneStackFor(
  RaftLocation location,
  Set<String> tabs, {
  RaftLocation? source,
  RaftLocation? sibling,
  bool direct = false,
}) {
  final list = hasContentSlot(location) ? contentList(location) : null;
  final levels = <RaftLocation>[location];
  for (var up = _withoutTopOverlay(location); up != null;) {
    levels.add(up);
    up = _withoutTopOverlay(up);
  }
  final base = levels.last;
  final stack = <RaftLocation>[];
  final isRoot = WorkspaceNavigation.rootTabOf(base, tabs) != null;
  final candidate = isRoot || (list ?? source)?.uri == base.uri
      ? null
      : list ?? source;
  final from = candidate != null && _standsOn(candidate, base)
      ? null
      : candidate;
  if (isRoot) {
    stack.add(base);
  } else if (from != null) {
    if (WorkspaceNavigation.rootTabOf(from, tabs) == null) {
      stack.addAll(_pagesUnder(from, tabs));
    }
    stack.add(from);
  } else {
    stack.addAll(_pagesUnder(base, tabs));
  }
  final skipBase = direct && from != null && !isRoot && levels.length > 1;
  stack.addAll(levels.reversed.skip(isRoot || skipBase ? 1 : 0));
  if (sibling != null &&
      stack.length >= 2 &&
      sibling.channelPage != null &&
      location.channelPage != null &&
      sibling.uri != location.uri &&
      _withoutTopOverlay(sibling)?.uri == _withoutTopOverlay(location)?.uri) {
    stack.insert(stack.length - 1, sibling);
  }
  return stack.length > phonePageLimit
      ? stack.sublist(stack.length - phonePageLimit)
      : stack;
}

bool _standsOn(RaftLocation page, RaftLocation base) {
  for (
    RaftLocation? up = page;
    up != null;
    up = WorkspaceNavigation.parentPageOf(up)
  ) {
    if (up.uri == base.uri) return true;
  }
  return false;
}

List<RaftLocation> _pagesUnder(RaftLocation page, Set<String> tabs) {
  final parent = WorkspaceNavigation.parentPageOf(page);
  if (parent != null) {
    return [
      if (WorkspaceNavigation.rootTabOf(parent, tabs) == null)
        ..._pagesUnder(parent, tabs),
      parent,
    ];
  }
  return [WorkspaceNavigation.tabHomeOf(page, tabs)];
}

RaftLocation? phoneReturnSource(
  List<RaftLocation> entries,
  int index,
  RaftLocation current,
  Set<String> tabs, {
  int floor = 0,
}) {
  String pageOf(RaftLocation value) {
    final page = _baseOf(locationForPhone(value));
    return page.uri.replace(query: '', fragment: '').toString();
  }

  final here = pageOf(current);
  for (var at = index - 1; at >= 0 && at < entries.length; at--) {
    final entry = entries[at];
    if (entry.serverSlug != current.serverSlug) return null;
    final list = hasContentSlot(entry) ? contentList(entry) : entry;
    if (pageOf(list) == here) continue;
    final base = _baseOf(locationForPhone(list));
    if (at >= floor ||
        WorkspaceNavigation.rootTabOf(base, tabs) != null ||
        const {
          RaftRoute.search,
          RaftRoute.activity,
          RaftRoute.saved,
          RaftRoute.drafts,
          RaftRoute.computers,
        }.contains(base.route)) {
      return base;
    }
    return null;
  }
  return null;
}

RaftLocation _baseOf(RaftLocation location) {
  var base = location;
  for (var up = _withoutTopOverlay(base); up != null;) {
    base = up;
    up = _withoutTopOverlay(up);
  }
  return base;
}

RaftLocation? channelPageSibling(
  List<RaftLocation> entries,
  int index,
  RaftLocation current,
) {
  if (current.channelPage == null || index < 1 || index > entries.length) {
    return null;
  }
  final previous = entries[index - 1];
  return previous.channelPage != null &&
          previous.channelPage!.kind != current.channelPage!.kind &&
          _withoutTopOverlay(previous)?.uri == _withoutTopOverlay(current)?.uri
      ? previous
      : null;
}

bool openedDirectly(
  List<RaftLocation> entries,
  int index,
  RaftLocation current,
) {
  if (!current.hasOverlay || index < 1 || index > entries.length) return false;
  final here = _pageKey(current);
  for (var at = index - 1; at >= 0; at--) {
    final entry = entries[at];
    if (_pageKey(entry) != here) return true;
    if (!entry.hasOverlay && !hasContentSlot(entry)) return false;
  }
  return false;
}

String _pageKey(RaftLocation value) {
  final page = _baseOf(locationForPhone(value));
  return page.uri.replace(query: '', fragment: '').toString();
}
