import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'private_route_guard.dart';
import 'resource_search.dart';
import 'search_sections.dart' show searchEntityPreviewCount;

/// Core's own groups of global search (`GET /search?app=channels|people`,
/// Web useCoreSearchGroups): the server decides which channels and people a
/// query finds, in which order and with which status. Each group is its own
/// request after the app groups' debounce; a new query drops the old answers.
enum CoreSearchGroup { channels, people }

/// Web WEB_SEARCH_MAX_LIMIT: a next page's `limit`.
const coreSearchPageLimit = 50;

/// One core group's answer for `q`, or why there is none (Web CoreGroupState).
sealed class CoreGroupState {
  const CoreGroupState();
}

final class CoreGroupIdle extends CoreGroupState {
  const CoreGroupIdle();
}

final class CoreGroupLoading extends CoreGroupState {
  const CoreGroupLoading(this.q, {this.retry = false});
  final String q;

  /// Asked again after a failure (the incomplete note's Retry).
  final bool retry;
}

final class CoreGroupFailed extends CoreGroupState {
  const CoreGroupFailed(this.q, {this.offline = false});
  final String q;

  /// No answer reached the server (the request never got a response).
  final bool offline;
}

final class CoreGroupOk extends CoreGroupState {
  const CoreGroupOk(
    this.q,
    this.items, {
    required this.total,
    this.nextCursor,
    this.paging = false,
    this.pageFailed = false,
  });
  final String q;
  final List<SearchEntity> items;

  /// Every match the group has for [q], not just the loaded rows.
  final int total;
  final String? nextCursor;
  final bool paging;

  /// The last next page failed: the loaded rows stay, Retry takes Load more's
  /// place.
  final bool pageFailed;

  CoreGroupOk copyWith({
    List<SearchEntity>? items,
    int? total,
    String? Function()? nextCursor,
    bool? paging,
    bool? pageFailed,
  }) => CoreGroupOk(
    q,
    items ?? this.items,
    total: total ?? this.total,
    nextCursor: nextCursor == null ? this.nextCursor : nextCursor(),
    paging: paging ?? this.paging,
    pageFailed: pageFailed ?? this.pageFailed,
  );
}

/// The groups the words ask for: a leading `#` is channels only, `@` people
/// only.
List<CoreSearchGroup> coreGroupsForQuery(String q) => q.startsWith('#')
    ? const [CoreSearchGroup.channels]
    : q.startsWith('@')
    ? const [CoreSearchGroup.people]
    : CoreSearchGroup.values;

final _leadingPrefix = RegExp(r'^[#@]');

bool _searchable(String q) =>
    q.replaceFirst(_leadingPrefix, '').trim().isNotEmpty &&
    q.runes.length <= 200;

/// A channel of the server's `channels` group, as a destination row.
SearchEntity? channelHitToEntity(Map<dynamic, dynamic> hit) {
  final id = hit['id'], name = hit['name'];
  if (id is! String || name is! String) return null;
  final description = hit['description'];
  final action = hit['requiredAction'];
  return SearchEntity(
    'channel',
    id,
    name,
    'Channel',
    {
      'id': id,
      'name': name,
      'type': hit['type'] is String ? hit['type'] : 'channel',
      'description': description is String ? description : null,
      'joined': hit['joined'] == true,
    },
    status: SearchEntityStatus(
      archived: hit['archived'] == true,
      joined: hit['joined'] == true,
      external: hit['external'] == true,
      guest: hit['guest'] == true,
      canPost: hit['canPost'] == true,
      requiredAction: action is String ? action : null,
    ),
  );
}

/// A person or agent of the server's `people` group, as a destination row
/// (the same key as the local row).
SearchEntity? personHitToEntity(Map<dynamic, dynamic> hit, String? principal) {
  final id = hit['id'], name = hit['name'];
  if (id is! String || name is! String) return null;
  final agent = hit['kind'] == 'agent';
  final display = hit['displayName'] is String
      ? hit['displayName'] as String
      : '';
  final dm = hit['dmChannelId'];
  final avatar = hit['avatarUrl'];
  final action = hit['requiredAction'];
  return SearchEntity(
    agent ? 'agent' : 'user',
    id,
    display.isEmpty ? name : display,
    !agent && id == principal
        ? 'Notes to yourself'
        : agent
        ? (display.isEmpty ? 'Agent' : '@$name')
        : (display.isEmpty ? '' : name),
    {
      'id': id,
      if (!agent) 'userId': id,
      'name': name,
      'displayName': display,
      'avatarUrl': avatar is String ? avatar : null,
      'dmChannelId': dm is String ? dm : null,
    },
    avatarUrl: avatar is String ? avatar : null,
    status: SearchEntityStatus(
      joined: dm is String,
      guest: hit['guest'] == true,
      canPost: hit['canPost'] == true,
      requiredAction: action is String ? action : null,
    ),
  );
}

/// The group's page in an answer; null: no usable page (a group error, or
/// not this group).
({List<SearchEntity> items, String? nextCursor, int total})? readCorePage(
  Object? data,
  CoreSearchGroup group, {
  String? principal,
}) {
  final groups = data is Map ? data['groups'] : null;
  if (groups is! List) return null;
  final page = groups
      .whereType<Map<dynamic, dynamic>>()
      .where((entry) => entry['app'] == group.name)
      .firstOrNull;
  final items = page?['items'];
  if (page == null || items is! List) return null;
  final rows = [
    for (final item in items.whereType<Map<dynamic, dynamic>>())
      ?switch (group) {
        CoreSearchGroup.channels => channelHitToEntity(item),
        CoreSearchGroup.people => personHitToEntity(item, principal),
      },
  ];
  final cursor = page['nextCursor'], total = page['total'];
  return (
    items: rows,
    nextCursor: cursor is String && cursor.isNotEmpty ? cursor : null,
    total: total is int ? total : rows.length,
  );
}

/// The core groups of one search surface (the Search page or the overlay),
/// following its field and its workspace's server.
class SearchCoreGroups extends ChangeNotifier {
  SearchCoreGroups(this.workspace, this.field) {
    field.addListener(_update);
    workspace.addListener(_update);
    _update();
  }

  final WorkspaceController workspace;
  final TextEditingController field;
  CoreGroupState channels = const CoreGroupIdle();
  CoreGroupState people = const CoreGroupIdle();
  Timer? _debounce;
  int _generation = 0;
  String? _authority, _words;
  bool _disposed = false;

  CoreGroupState of(CoreSearchGroup group) => switch (group) {
    CoreSearchGroup.channels => channels,
    CoreSearchGroup.people => people,
  };

  void _set(CoreSearchGroup group, CoreGroupState state) {
    switch (group) {
      case CoreSearchGroup.channels:
        channels = state;
      case CoreSearchGroup.people:
        people = state;
    }
    notifyListeners();
  }

  bool _current(int ticket) =>
      !_disposed &&
      ticket == _generation &&
      _authority == directoryAuthority(workspace);

  void _update() {
    final authority = directoryAuthority(workspace);
    final value = field.value;
    // An open IME composition changes nothing.
    if (value.isComposingRangeValid && authority == _authority) return;
    final words = value.isComposingRangeValid ? '' : value.text.trim();
    if (authority == _authority && words == _words) return;
    _authority = authority;
    _words = words;
    _debounce?.cancel();
    final ticket = ++_generation;
    final groups = _searchable(words)
        ? coreGroupsForQuery(words)
        : const <CoreSearchGroup>[];
    for (final group in CoreSearchGroup.values) {
      final state = groups.contains(group)
          ? CoreGroupLoading(words)
          : const CoreGroupIdle();
      switch (group) {
        case CoreSearchGroup.channels:
          channels = state;
        case CoreSearchGroup.people:
          people = state;
      }
    }
    notifyListeners();
    if (groups.isEmpty) return;
    _debounce = Timer(const Duration(milliseconds: 200), () {
      for (final group in groups) {
        unawaited(_fetch(ticket, words, group));
      }
    });
  }

  Future<Object?> _request(
    String q,
    CoreSearchGroup group, {
    String? cursor,
  }) => workspace.query(
    '/search',
    query: {
      'q': q,
      'app': group.name,
      if (cursor != null) ...{'cursor': cursor, 'limit': coreSearchPageLimit},
    },
  );

  Future<void> _fetch(int ticket, String q, CoreSearchGroup group) async {
    if (!_current(ticket)) return;
    final principal = workspace.client.user?.id;
    try {
      final data = await _request(q, group);
      if (!_current(ticket)) return;
      final page = readCorePage(data, group, principal: principal);
      _set(
        group,
        page == null
            ? CoreGroupFailed(q)
            : CoreGroupOk(
                q,
                page.items,
                total: page.total,
                nextCursor: page.nextCursor,
              ),
      );
    } catch (error) {
      if (!_current(ticket)) return;
      _set(
        group,
        CoreGroupFailed(
          q,
          offline: error is RaftApiException && error.status == null,
        ),
      );
    }
  }

  /// Asks again for the groups whose request failed; the others keep their
  /// answer.
  void retry() {
    final ticket = _generation;
    for (final group in CoreSearchGroup.values) {
      if (of(group) case CoreGroupFailed(:final q)) {
        _set(group, CoreGroupLoading(q, retry: true));
        unawaited(_fetch(ticket, q, group));
      }
    }
  }

  /// A group's next page; false when it failed (the rows on screen stay and
  /// the group's `pageFailed` is set).
  Future<bool> loadMore(CoreSearchGroup group) async {
    final ticket = _generation;
    final current = of(group);
    if (current is! CoreGroupOk ||
        current.paging ||
        current.nextCursor == null ||
        !_current(ticket)) {
      return true;
    }
    final principal = workspace.client.user?.id;
    _set(group, current.copyWith(paging: true, pageFailed: false));
    Object? data;
    try {
      data = await _request(current.q, group, cursor: current.nextCursor);
    } catch (_) {
      data = null;
    }
    if (!_current(ticket)) return true;
    final now = of(group);
    if (now is! CoreGroupOk) return true;
    final page = readCorePage(data, group, principal: principal);
    if (page == null) {
      _set(group, now.copyWith(paging: false, pageFailed: true));
      return false;
    }
    // A row already shown (the server's order moved meanwhile) isn't shown
    // twice.
    final seen = {for (final item in now.items) item.key};
    _set(
      group,
      now.copyWith(
        items: [...now.items, ...page.items.where((e) => seen.add(e.key))],
        total: page.total,
        nextCursor: () => page.nextCursor,
        paging: false,
        pageFailed: false,
      ),
    );
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _debounce?.cancel();
    field.removeListener(_update);
    workspace.removeListener(_update);
    super.dispose();
  }
}

/// The section a destination is drawn in.
enum SearchEntityGroupId {
  channels('Channels'),
  people('People'),
  computers('Computers');

  const SearchEntityGroupId(this.label);
  final String label;

  CoreSearchGroup? get core => switch (this) {
    channels => CoreSearchGroup.channels,
    people => CoreSearchGroup.people,
    computers => null,
  };

  static SearchEntityGroupId of(SearchEntity entity) => switch (entity.kind) {
    'channel' => channels,
    'computer' => computers,
    _ => people,
  };
}

/// One destinations section: the server's rows (and how many it has in all),
/// or the local first paint (Web SearchEntityGroupView).
class SearchEntityGroupView {
  const SearchEntityGroupView(
    this.id,
    this.results, {
    required this.total,
    this.server = false,
    this.hasMore = false,
    this.paging = false,
    this.pageFailed = false,
    this.pending = false,
  });
  final SearchEntityGroupId id;
  final List<SearchEntity> results;

  /// Every match: the server's `total`, else the local rows' count.
  final int total;

  /// The group's answer for these words replaced the local rows.
  final bool server;
  final bool hasMore, paging, pageFailed;

  /// The group's answer for these words hasn't arrived yet.
  final bool pending;
}

/// What the destinations sections show for one query (Web
/// composeSearchEntityGroups' result).
class SearchEntityGroups {
  const SearchEntityGroups(
    this.groups, {
    this.incomplete = false,
    this.offline = false,
    this.retrying = false,
    this.pending = false,
  });

  static const empty = SearchEntityGroups([]);

  final List<SearchEntityGroupView> groups;

  /// Some group shows its local rows because its request failed.
  final bool incomplete;

  /// Every failed request never reached the server.
  final bool offline;

  /// A failed group is being asked again.
  final bool retrying;

  /// Some group is still being asked for these words.
  final bool pending;

  /// Every destination row, in the sections' order.
  List<SearchEntity> get results => [
    for (final group in groups) ...group.results,
  ];
}

/// Web composeSearchEntityGroups: each core group's server answer for these
/// exact words replaces the local rows of that group, in the server's order
/// and with its status; until it arrives (and when it can't) the local rows
/// stay. Computers have no server group yet: always local.
SearchEntityGroups composeSearchEntityGroups({
  required String query,
  required List<SearchEntity> local,
  required CoreGroupState channels,
  required CoreGroupState people,
}) {
  final words = query.trim();
  var incomplete = false, retrying = false, anyPending = false;
  var offline = true;
  final groups = <SearchEntityGroupView>[];
  for (final id in SearchEntityGroupId.values) {
    final answer = switch (id.core) {
      CoreSearchGroup.channels => channels,
      CoreSearchGroup.people => people,
      null => null,
    };
    if (answer case CoreGroupOk(:final q, :final items) when q == words) {
      if (items.isNotEmpty) {
        groups.add(
          SearchEntityGroupView(
            id,
            items,
            total: answer.total < items.length ? items.length : answer.total,
            server: true,
            hasMore: answer.nextCursor != null,
            paging: answer.paging,
            pageFailed: answer.pageFailed,
          ),
        );
      }
      continue;
    }
    if (answer case CoreGroupFailed(:final q) when q == words) {
      incomplete = true;
      offline = offline && answer.offline;
    }
    final pending =
        words.isNotEmpty &&
        switch (answer) {
          CoreGroupLoading() => true,
          CoreGroupOk(:final q) || CoreGroupFailed(:final q) => q != words,
          _ => false,
        };
    if (pending) anyPending = true;
    if (pending && answer is CoreGroupLoading && answer.retry) retrying = true;
    final rows = [
      for (final entity in local)
        if (SearchEntityGroupId.of(entity) == id) entity,
    ];
    if (rows.isNotEmpty) {
      groups.add(
        SearchEntityGroupView(id, rows, total: rows.length, pending: pending),
      );
    }
  }
  return SearchEntityGroups(
    groups,
    incomplete: incomplete,
    offline: incomplete && offline,
    retrying: retrying,
    pending: anyPending,
  );
}

/// Web SearchEntityResultsIncompleteNote: some destinations are the local
/// list only because core's search couldn't be asked. Offline says so; a
/// failed request offers Retry, and says Searching… in its place while it
/// asks again.
class SearchEntityIncompleteNote extends StatelessWidget {
  const SearchEntityIncompleteNote({
    super.key,
    required this.groups,
    required this.onRetry,
    this.padding = EdgeInsets.zero,
  });

  final SearchEntityGroups groups;
  final VoidCallback onRetry;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (!groups.incomplete && !groups.retrying) return const SizedBox.shrink();
    final style = RaftSearchRecipe(
      RaftTokens.of(context),
      mobile: false,
    ).flatEntityDescription;
    return Padding(
      key: const Key('search-entity-incomplete'),
      padding: padding,
      child: Semantics(
        liveRegion: true,
        child: groups.offline
            ? RaftCssText(
                raftText(
                  context,
                  "You're offline, so only channels and people already loaded are shown.",
                ),
                style: style,
              )
            : Wrap(
                spacing: RaftSpace.x1,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  RaftCssText(
                    raftText(
                      context,
                      "Couldn't search all channels and people, so only those already loaded are shown.",
                    ),
                    style: style,
                  ),
                  if (groups.retrying)
                    RaftCssText(raftText(context, 'Searching…'), style: style)
                  else
                    RaftTextLink(
                      key: const Key('search-entity-incomplete-retry'),
                      label: raftText(context, 'Retry'),
                      variant: RaftTextLinkVariant.strong,
                      typeStyle: style,
                      onPressed: onRetry,
                    ),
                ],
              ),
      ),
    );
  }
}

/// One destinations section as drawn (Web visibleEntityGroups): its rows less
/// the hoisted exact destination, the first [searchEntityPreviewCount] until
/// Show all, and how many it has in all.
class SearchEntitySection {
  const SearchEntitySection(
    this.group,
    this.rows, {
    required this.total,
    required this.expanded,
  });
  final SearchEntityGroupView group;
  final List<SearchEntity> rows;
  final int total;
  final bool expanded;

  SearchEntityGroupId get id => group.id;

  /// Null while the server's total hasn't arrived: no count, no Show all.
  int? get count => group.pending ? null : total;

  /// Show all / Show fewer: more than the preview, or already expanded.
  bool get canToggle => expanded || (count ?? 0) > searchEntityPreviewCount;

  /// Load more (or Retry after a failed page) at the list's end.
  bool get canLoadMore => expanded && group.hasMore;
}

List<SearchEntitySection> searchEntitySections(
  SearchEntityGroups groups, {
  required bool Function(SearchEntityGroupId id) expanded,
  SearchEntity? exact,
}) => [
  for (final group in groups.groups)
    if (group.results.where((e) => e.key != exact?.key).toList() case final rows
        when rows.isNotEmpty)
      SearchEntitySection(
        group,
        expanded(group.id)
            ? rows
            : rows.take(searchEntityPreviewCount).toList(growable: false),
        total: math.max(
          group.total - (rows.length != group.results.length ? 1 : 0),
          rows.length,
        ),
        expanded: expanded(group.id),
      ),
];

/// Web SearchEntityResultsSection's list end: Load more pages the group on;
/// a failed page says so in its place, with Retry.
class SearchEntityLoadMore extends StatelessWidget {
  const SearchEntityLoadMore({
    super.key,
    required this.section,
    required this.onLoadMore,
  });

  final SearchEntitySection section;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final group = section.group;
    if (group.pageFailed && !group.paging) {
      return RaftBanner(
        key: const Key('search-entity-load-more-failed'),
        status: RaftBannerRecipeStatus.warning,
        size: RaftBannerRecipeSize.sm,
        glyph: RaftGlyph.triangleAlert,
        live: false,
        description: raftText(context, 'Could not load more results.'),
        action: RaftButton(
          key: const Key('search-entity-load-more-retry'),
          label: raftText(context, 'Retry'),
          uiVariant: RaftButtonVariant.outline,
          onPressed: onLoadMore,
        ),
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: RaftButton(
        key: const Key('search-entity-load-more'),
        label: raftText(context, 'Load more'),
        uiVariant: RaftButtonVariant.ghost,
        loading: group.paging,
        loadingLabel: raftText(context, 'Loading…'),
        onPressed: group.paging ? null : onLoadMore,
      ),
    );
  }
}
