import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'agent_avatar_projection.dart';
import 'agent_metadata_projection.dart';
import 'composer_mention_origin.dart';
import 'message_agent_presentation.dart';
import 'private_route_guard.dart';
import 'sender_avatar_projection.dart';
import 'external_mentions.dart';
import 'route_transition_gate.dart';

class _ComposerRoster {
  const _ComposerRoster(this.channel, this.humans, this.agents, this.externals);
  final Map<String, dynamic> channel;
  final List<Map<String, dynamic>> humans, agents, externals;
}

Map<String, dynamic> _channelAuthority(RaftChannel channel) => {
  'type': channel.type,
  'joined': channel.joined,
  'channelCapabilities': channel.json['channelCapabilities'],
};

class _ComposerShared extends ChangeNotifier {
  String? authority;
  int epoch = 0, revision = 0, _ticket = 0;
  final rosters = <String, _ComposerRoster>{};
  final _pending = <String, (int, Future<void>)>{};

  bool sync(String next) {
    if (authority == next) return false;
    authority = next;
    epoch++;
    rosters.clear();
    _pending.clear();
    revision++;
    return true;
  }

  void _changed() {
    revision++;
    notifyListeners();
  }

  bool validate(RaftChannel channel) {
    final roster = rosters[channel.id];
    if (roster == null ||
        !channelAuthorityReduced(roster.channel, _channelAuthority(channel))) {
      return false;
    }
    rosters.remove(channel.id);
    _pending.remove(channel.id);
    revision++;
    return true;
  }

  void drop(String channelId) {
    _pending.remove(channelId);
    if (rosters.remove(channelId) != null) _changed();
  }

  Future<void> loadRoster(WorkspaceController w, RaftChannel channel) {
    final authority = directoryAuthority(w);
    sync(authority);
    final id = channel.id;
    final existing = _pending[id];
    if (existing != null) return existing.$2;
    final epoch = this.epoch, ticket = ++_ticket;
    final readUnder = _channelAuthority(channel);
    bool current() =>
        epoch == this.epoch &&
        directoryAuthority(w) == authority &&
        _pending[id]?.$1 == ticket;
    late final Future<void> pending;
    pending = (() async {
      try {
        final roster = await w.query('/channels/$id/members');
        if (!current()) return;
        final live = [
          ?w.channel,
          ...w.channels,
          ...w.dms,
        ].where((c) => c.id == id).firstOrNull;
        if (live != null &&
            channelAuthorityReduced(readUnder, _channelAuthority(live))) {
          return;
        }
        List<Map<String, dynamic>> rows(dynamic raw) => [
          for (final row in raw is List ? raw : const [])
            if (row is Map) Map<String, dynamic>.from(row),
        ];
        rosters[id] = _ComposerRoster(
          readUnder,
          rows(roster is Map ? roster['humans'] : null),
          rows(roster is Map ? roster['agents'] : null),
          rows(roster is Map ? roster['externalMembers'] : null),
        );
        _changed();
      } catch (error) {
        if (current() &&
            error is RaftApiException &&
            [401, 403, 404].contains(error.status)) {
          rosters.remove(id);
          _changed();
        }
      } finally {
        if (_pending[id]?.$1 == ticket) _pending.remove(id);
      }
    })();
    _pending[id] = (ticket, pending);
    return pending;
  }
}

final _sharedComposerData = Expando<_ComposerShared>('composer directory');

({List<Map<String, dynamic>> humans, List<Map<String, dynamic>> agents})?
cachedChannelRoster(WorkspaceController w, String channelId) {
  final roster =
      _sharedComposerData[w.services.entityDirectory]?.rosters[channelId];
  return roster == null ? null : (humans: roster.humans, agents: roster.agents);
}

List<Map<String, dynamic>> cachedChannelRosterExternals(
  WorkspaceController w,
  String channelId,
) =>
    _sharedComposerData[w.services.entityDirectory]
        ?.rosters[channelId]
        ?.externals ??
    const [];

Listenable channelRosterChanges(WorkspaceController w) =>
    _sharedComposerData[w.services.entityDirectory] ??= _ComposerShared();

List<Map<String, dynamic>> cachedExternalMembers(
  WorkspaceController w,
  String id,
) {
  if (w.server == null || w.server!.string('role') == 'guest') return const [];
  final shared = _sharedComposerData[w.services.entityDirectory];
  if (shared == null || shared.authority != directoryAuthority(w)) {
    return const [];
  }
  final source = w.threadChannelId == id
      ? w.messageDomain.threadSourceChannel?.id
      : id;
  final channel = w.channel?.id == source
      ? w.channel
      : w.channels.where((c) => c.id == source).firstOrNull ??
            w.dms.where((c) => c.id == source).firstOrNull;
  if (channel == null || shared.validate(channel)) return const [];
  return shared.rosters[channel.id]?.externals ?? const [];
}

void rememberChannelRoster(
  WorkspaceController w,
  RaftChannel channel, {
  required List<Map<String, dynamic>> humans,
  required List<Map<String, dynamic>> agents,
  List<Map<String, dynamic>> externalMembers = const [],
}) {
  final shared = _sharedComposerData[w.services.entityDirectory] ??=
      _ComposerShared();
  shared.sync(directoryAuthority(w));
  shared.rosters[channel.id] = _ComposerRoster(
    _channelAuthority(channel),
    humans,
    agents,
    externalMembers,
  );
  shared._changed();
}

class ComposerDirectory extends ChangeNotifier {
  ComposerDirectory(this.w, {this.agentPresentation, this.thread = false})
    : _shared = _sharedComposerData[w.services.entityDirectory] ??=
          _ComposerShared() {
    w.addListener(changed);
    w.services.entityDirectory.addListener(changed);
    _shared.addListener(changed);
    events = w.client.events.listen(event);
    changed();
  }
  final WorkspaceController w;
  final _ComposerShared _shared;
  StreamSubscription<RaftEvent>? events;

  final bool thread;

  RaftChannel? get scopeChannel =>
      thread ? w.messageDomain.threadSourceChannel : w.channel;

  final MessageAgentPresentation? agentPresentation;
  String? scope, channelId;
  Object? stamp, checked;
  bool ended = false;
  List<RaftComposerSuggestion> people = [];
  List<RaftComposerSuggestion> get suggestions => [
    ...people,
    for (final c in w.channels)
      if (['channel', 'private', 'joint'].contains(c.type))
        RaftComposerSuggestion(
          type: 'channel',
          id: c.id,
          name: c.name,
          archived: c.archived,
          detail: c.description.isEmpty ? null : c.description,
        ),
  ];

  void changed() {
    if (ended) return;
    final authority = directoryAuthority(w);
    _shared.sync(authority);
    scope = authority;
    final channel = w.server == null ? null : scopeChannel;
    if (channel != null) _shared.validate(channel);
    if (channel?.id != channelId) {
      channelId = channel?.id;
      if (channel != null) {
        // ignore: raft_lints/avoid_unreviewed_idle_work -- One-shot roster load after the channel changes; the callback starts a request and never re-arms.
        Timer.run(() {
          final current = scopeChannel;
          if (!ended && current?.id == channel.id) {
            unawaited(_shared.loadRoster(w, current!));
          }
        });
      }
    }
    final recency = threadRecency(channel);
    final inputs = (
      authority,
      channel?.id,
      channel?.type,
      w.client.user?.json['name'],
      w.services.entityDirectory.authorRevision,
      w.services.entityDirectory.computerRevision,
      _shared.revision,
      recency,
    );
    if (inputs == checked) return;
    checked = inputs;
    final next = (
      authority,
      channel?.id,
      channel?.type,
      w.client.user?.json['name'],
      w.services.entityDirectory.authorRevision,
      _shared.revision,
      recency,
    );
    if (next == stamp) return;
    stamp = next;
    people = channel == null ? [] : build(authority, channel, recent: _recent);
    notifyListeners();
  }

  Object? threadRecency(RaftChannel? channel) {
    final id = w.threadChannelId;
    if (!thread || channel == null || channel.type == 'dm' || id == null) {
      _recent = const {};
      return null;
    }
    final token = (id, w.messageDomain.ledger.revision);
    if (token == _recencyToken) return token;
    _recencyToken = token;
    final ranks = <String, int>{};
    final rows = w.messageDomain.ledger.messages(id);
    for (var i = rows.length - 1; i >= 0; i--) {
      final sender = rows[i]['senderId'];
      if (sender is String && sender.isNotEmpty && !ranks.containsKey(sender)) {
        ranks[sender] = ranks.length;
      }
    }
    _recent = ranks;
    return token;
  }

  Map<String, int> _recent = const {};
  (String, int)? _recencyToken;

  void event(RaftEvent event) {
    if (ended) return;
    if (!['channel:members-updated', 'channel:removed'].contains(event.name)) {
      return;
    }
    final payload = event.payload;
    final id = payload is Map && payload['channelId'] is String
        ? payload['channelId'] as String
        : scopeChannel?.id;
    if (id == null) return;
    if (event.name == 'channel:removed') return _shared.drop(id);
    final channel = scopeChannel;
    if (channel?.id == id) unawaited(_shared.loadRoster(w, channel!));
  }

  List<RaftComposerSuggestion> build(
    String authority,
    RaftChannel channel, {
    Map<String, int> recent = const {},
  }) {
    final entries = <String, RaftComposerSuggestion>{};
    final memberIds = <String>{};
    void add(
      Iterable<Map<String, dynamic>> raw,
      String type, {
      bool describe = true,
      bool roster = false,
    }) {
      for (final value in raw) {
        final id = type == 'user'
            ? value['userId'] ?? value['id']
            : value['id'];
        final name = value['name'];
        if (id is! String ||
            name is! String ||
            value['deletedAt'] != null ||
            !RegExp(r'^[\p{L}\p{N}_-]+$', unicode: true).hasMatch(name)) {
          continue;
        }
        final key = '$type:$id';
        final previous = entries[key];
        final source = projectSenderAvatar(
          origin: w.client.origin,
          senderId: id,
          senderType: type,
          agents: type == 'agent' ? [value] : const [],
          members: type == 'user'
              ? [
                  {...value, 'userId': id},
                ]
              : const [],
          currentUser: w.client.user?.json,
        );
        final row = Map<String, dynamic>.of(value);
        final origin = composerMentionOrigin(value, w.server?.id);
        entries[key] = RaftComposerSuggestion(
          type: type,
          id: id,
          name: name,
          title: value['displayName'] as String? ?? previous?.title,
          detail:
              (type == 'user' && id == w.client.user?.id) ||
                  (type == 'agent' && origin.external)
              ? null
              : describe
              ? value['description'] as String? ?? previous?.detail
              : previous?.detail,
          originServers: origin.servers,
          guest:
              type == 'user' &&
              !origin.external &&
              (value['effectiveChannelRole'] ?? value['role']) == 'guest',
          serverLabel: mentionServerLabel(
            value,
            currentServerId: w.server?.id,
            roster: roster,
            agent: type == 'agent',
          ),
          inChannel: memberIds.contains(key),
          threadRank: recent[id],
          avatar: _ComposerCandidateAvatar(
            directory: this,
            authority: authority,
            name: name,
            type: type,
            source: source,
            row: row,
          ),
          mutedAvatar: _ComposerCandidateAvatar(
            directory: this,
            authority: authority,
            name: name,
            type: type,
            source: source,
            row: row,
            muted: true,
          ),
        );
      }
    }

    final roster = _shared.rosters[channel.id];
    if (roster != null) {
      for (final row in roster.humans) {
        final id = row['userId'] ?? row['id'];
        if (id is String) memberIds.add('user:$id');
      }
      for (final row in roster.agents) {
        if (row['id'] is String) memberIds.add('agent:${row['id']}');
      }
    }
    if (!['private', 'joint'].contains(channel.type)) {
      final user = w.client.user;
      if (user != null) {
        add(
          [
            {...user.json, 'id': user.id},
          ],
          'user',
          describe: false,
        );
      }
      add(w.services.entityDirectory.authorMembers, 'user', describe: false);
      add(w.services.entityDirectory.authorAgents, 'agent');
    }
    if (roster != null) {
      add(roster.humans, 'user', roster: true);
      add(roster.agents, 'agent', roster: true);
      for (final member in cachedExternalMembers(w, channel.id)) {
        final candidate = externalMentionSuggestion(w.client.origin, member);
        if (candidate != null) entries['external:${candidate.id}'] = candidate;
      }
    }
    return entries.values.toList();
  }

  void request(String prefix) {
    final channel = scopeChannel;
    if (ended || prefix != '@' || channel == null || w.server == null) {
      return;
    }
    if (!_shared.rosters.containsKey(channel.id)) {
      unawaited(_shared.loadRoster(w, channel));
    }
  }

  @override
  void dispose() {
    ended = true;
    people = [];
    events?.cancel();
    w.removeListener(changed);
    w.services.entityDirectory.removeListener(changed);
    _shared.removeListener(changed);
    super.dispose();
  }
}

class _ComposerCandidateAvatar extends StatelessWidget {
  const _ComposerCandidateAvatar({
    required this.directory,
    required this.authority,
    required this.name,
    required this.type,
    required this.source,
    required this.row,
    this.muted = false,
  });
  final ComposerDirectory directory;
  final String authority, name, type;
  final SenderAvatarProjection source;
  final Map<String, dynamic> row;
  final bool muted;

  AgentAmbientDisplay? get display {
    final presentation = directory.agentPresentation;
    if (presentation != null) return presentation.display(row['id'] as String);
    final status = row['status'] is String
        ? row['status'] as String
        : 'offline';
    return resolveAgentAmbientDisplay(
      identity: AgentPresentationIdentity(
        id: row['id'] as String,
        status: status,
        runtime: row['runtime'] as String?,
        external: row['runtime'] == 'external',
        deleted: row['deletedAt'] != null,
        lastSeenAt: DateTime.tryParse('${row['lastSeenAt']}'),
      ),
      now: DateTime.now(),
      current: normalizeAgentSnapshotActivity(
        status: status,
        activity: row['activity'] as String?,
        activityKind: row['activityKind'] as String?,
        detailKind: agentRowDetailKind(row),
        detail: row['activityDetail'] is String
            ? row['activityDetail'] as String
            : '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => QuietListenableBuilder(
    listenable: switch (directory.agentPresentation) {
      final presentation? when type == 'agent' => Listenable.merge([
        presentation,
        presentation.presenceOf(row['id'] as String),
      ]),
      final presentation? => presentation,
      null => directory,
    },
    builder: (context, _) {
      if (directory.ended ||
          directory.scope != authority ||
          directoryAuthority(directory.w) != authority) {
        return const RaftAvatarSpace();
      }
      return _avatar(
        name,
        type,
        source,
        muted: muted,
        presence: type == 'agent' && !muted
            ? agentAvatarPresence(display)
            : null,
      );
    },
  );
}

Widget _avatar(
  String name,
  String type,
  SenderAvatarProjection source, {
  bool muted = false,
  RaftAvatarPresence? presence,
}) {
  final agent = type == 'agent';
  const avatarContext = RaftMountedAvatarContext.compactList;
  return RaftMountedAvatarFrame(
    name: name,
    extent: RaftAvatarSize.xs.extent,
    avatarContext: avatarContext,
    identity: agent
        ? RaftMountedAvatarIdentity.agent
        : RaftMountedAvatarIdentity.human,
    presence: presence,
    muted: muted,
    child: RaftAvatarContent(
      name: name,
      kind: agent ? RaftAvatarContentKind.agent : RaftAvatarContentKind.human,
      uploadedUrl: source.uploadedUrl,
      pixelKey: source.pixelKey,
      fallback: Opacity(
        opacity: muted && !agent ? .5 : 1,
        child: agent
            ? const RaftMountedAvatarFallback(
                avatarContext: avatarContext,
                identity: RaftMountedAvatarIdentity.agent,
              )
            : Center(
                child: RaftIcon(RaftGlyph.user, size: RaftAvatarSize.xs.icon),
              ),
      ),
    ),
  );
}

String? mentionServerLabel(
  Map<String, dynamic> row, {
  required String? currentServerId,
  required bool roster,
  required bool agent,
}) {
  final serverId = row['serverId'];
  final remote =
      currentServerId != null &&
      serverId is String &&
      serverId.isNotEmpty &&
      serverId != currentServerId;
  if (roster ? !remote : !agent) return null;
  for (final key in const ['serverName', 'serverSlug']) {
    final value = row[key];
    if (value is String && value.isNotEmpty) return value;
  }
  return null;
}
