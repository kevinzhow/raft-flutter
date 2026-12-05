import 'package:raft_client/raft_client.dart';

/// A display projection of the server's sidebar preferences. Activity values
/// come from the channel row's own `lastMessageAt` and from live messages
/// (Web's `channelActivity` slice), never from held history or local time.
class SidebarEntry {
  const SidebarEntry({
    required this.key,
    required this.label,
    this.channel,
    this.agent,
    this.loungeUnread = 0,
    this.loungeMentioned = false,
  });
  final String key, label;
  final RaftChannel? channel;
  final Map<String, dynamic>? agent;
  final int loungeUnread;
  final bool loungeMentioned;

  bool get isLounge => channel?.loungeAgentId != null;
}

class SidebarGroup {
  const SidebarGroup(this.id, this.label, this.entries, {this.custom = false});
  final String id, label;
  final List<SidebarEntry> entries;
  final bool custom;
}

List<SidebarGroup> projectSidebar({
  required List<RaftChannel> channels,
  required List<RaftChannel> dms,
  required Map<String, dynamic> preferences,
  List<Map<String, dynamic>> agents = const [],
  Map<String, DateTime> activity = const {},
  Map<String, int> unread = const {},
  Set<String> mentions = const {},
  bool externalEnabled = false,
  bool loungesEnabled = false,
  String Function(RaftChannel channel)? loungeLabel,
}) {
  final activeChannels = channels.where((c) => !c.archived);
  final visibleChannels = activeChannels.where((c) => c.loungeAgentId == null);
  final byAgent = {for (final a in agents) '${a['id']}': a};
  final agentDms = {
    for (final c in dms)
      if (c.string('peerType') == 'agent') c.string('peerId'): c,
  };
  final humanDms = {
    for (final c in dms)
      if (c.string('peerType') != 'agent') c.string('peerId'): c,
  };
  final loungesByAgent = {
    for (final c in channels)
      if (c.loungeAgentId case final String id) id: c,
  };
  final lounges = <String, SidebarEntry>{};
  final listedLounges = <String>{};
  if (loungesEnabled) {
    for (final agentId in {...loungesByAgent.keys, ...agentDms.keys}) {
      final dm = agentDms[agentId], held = loungesByAgent[agentId];
      final id = held?.id ?? dm?.lounge?.channelId;
      if (id == null || held?.archived == true) continue;
      final summary = dm?.lounge?.channelId == id ? dm?.lounge : null;
      final mentioned =
          mentions.contains(id) ||
          (!unread.containsKey(id) && (summary?.mentionCount ?? 0) > 0);
      final row =
          held ??
          RaftChannel({
            'id': id,
            'loungeAgentId': agentId,
            'name': dm!.string('peerName', dm.peerLabel),
            'joined': summary?.joined == true,
          });
      lounges[id] = SidebarEntry(
        key: 'channel:$id',
        label: loungeLabel?.call(row) ?? row.name,
        channel: row,
        loungeUnread: summary?.unreadCount ?? 0,
        loungeMentioned: mentioned,
      );
      if (row.joined || summary?.joined == true || mentioned) {
        listedLounges.add(id);
      }
    }
  }
  final byChannel = {
    for (final c in [...visibleChannels, ...dms]) c.id: c,
  };
  final claimedChannels = <String>{}, claimedAgents = <String>{};
  SidebarEntry channel(RaftChannel c) => SidebarEntry(
    key: 'channel:${c.id}',
    label: c.type == 'dm'
        ? c.string('peerDisplayName', c.string('peerName', c.name))
        : c.name,
    channel: c,
  );
  SidebarEntry? agent(String id) {
    final a = byAgent[id], dm = agentDms[id];
    if (a == null) return dm == null ? null : channel(dm);
    return SidebarEntry(
      key: 'agent:$id',
      label: '${a['displayName'] ?? a['name'] ?? id}',
      channel: dm,
      agent: a,
    );
  }

  void claim(SidebarEntry entry) {
    if (entry.channel != null) claimedChannels.add(entry.channel!.id);
    if (entry.agent != null) claimedAgents.add('${entry.agent!['id']}');
  }

  List<Map<String, dynamic>> rows(String key) =>
      (preferences[key] as List? ?? [])
          .whereType<Map>()
          .map((r) => Map<String, dynamic>.from(r))
          .toList();
  void sort(List<SidebarEntry> entries, dynamic mode) {
    if (mode == 'az') {
      entries.sort(
        (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
      );
    } else if (mode == 'recent') {
      // Web holds one `channelActivity` entry per channel, so its last writer
      // wins; here the server's own stamp stays on the row, so the later of
      // the two stands in for that. The two differ only when the server lowers
      // `lastMessageAt` (its last message was deleted): Web's row falls, ours
      // keeps the live stamp until the next identity change.
      DateTime? time(SidebarEntry entry) {
        final c = entry.channel;
        if (c == null) return null;
        final projected = DateTime.tryParse(c.string('lastMessageAt'));
        final retained = activity[c.id];
        if (projected == null) return retained;
        return retained != null && retained.isAfter(projected)
            ? retained
            : projected;
      }

      // Retain manual order for unavailable/equal activity projections.
      final manual = {
        for (var i = 0; i < entries.length; i++) entries[i].key: i,
      };
      entries.sort((a, b) {
        final at = time(a), bt = time(b);
        if (at == null && bt == null) {
          return manual[a.key]!.compareTo(manual[b.key]!);
        }
        if (at == null) return 1;
        if (bt == null) return -1;
        final compared = bt.compareTo(at);
        return compared == 0
            ? manual[a.key]!.compareTo(manual[b.key]!)
            : compared;
      });
    }
  }

  final pinned = <SidebarEntry>[];
  for (final ref in rows('pinned')) {
    final id = '${ref['id']}';
    final entry = switch (ref['kind']) {
      'channel' =>
        lounges[id] ?? (byChannel[id] == null ? null : channel(byChannel[id]!)),
      'human' => humanDms[id] == null ? null : channel(humanDms[id]!),
      'agent' => agent(id),
      _ => null,
    };
    if (entry == null || pinned.any((e) => e.key == entry.key)) continue;
    pinned.add(entry);
    claim(entry);
  }
  sort(pinned, preferences['pinnedSortMode']);
  final groups = <String, SidebarGroup>{
    'system:pinned': SidebarGroup('system:pinned', 'Pinned', pinned),
  };
  final placements = rows('sectionPlacements')
    ..sort(
      (a, b) => ((a['position'] as num?) ?? 0).compareTo(
        (b['position'] as num?) ?? 0,
      ),
    );
  for (final section in rows('customSections')) {
    final id = '${section['id']}', entries = <SidebarEntry>[];
    for (final placement in placements.where((p) => p['sectionId'] == id)) {
      if (placement['kind'] != 'channel' && placement['kind'] != 'agent') {
        continue;
      }
      final itemId = '${placement['id']}';
      final entry = placement['kind'] == 'agent'
          ? agent(itemId)
          : byChannel[itemId] == null
          ? null
          : channel(byChannel[itemId]!);
      if (entry == null ||
          claimedChannels.contains(entry.channel?.id) ||
          claimedAgents.contains(entry.agent?['id'])) {
        continue;
      }
      entries.add(entry);
      claim(entry);
    }
    sort(entries, section['sortMode']);
    final emoji = '${section['emoji'] ?? ''}'.trim();
    groups[id] = SidebarGroup(
      id,
      '${emoji.isEmpty ? '' : '$emoji '}${section['name'] ?? ''}',
      entries,
      custom: true,
    );
  }
  List<SidebarEntry> ordered(Iterable<SidebarEntry> values, String key) {
    final order = (preferences[key] as List? ?? [])
        .whereType<String>()
        .toList();
    final rest = {for (final entry in values) entry.channel!.id: entry};
    return [
      for (final id in order)
        if (rest.containsKey(id)) rest.remove(id)!,
      ...rest.values,
    ];
  }

  final regular = visibleChannels.where((c) => !claimedChannels.contains(c.id));
  final joint = ordered(
    regular.where(sidebarExternalSectionChannel).map(channel),
    'channelOrder',
  );
  final normal = ordered(
    regular.where((c) => !sidebarExternalSectionChannel(c)).map(channel),
    'channelOrder',
  );
  // Sidebar.tsx `closedDmUnreadSet`: a closed DM with unread messages stays
  // listed (it reappears on a new message) without leaving the closed set.
  final hidden = (preferences['hiddenDmIds'] as List? ?? []).toSet();
  bool closed(RaftChannel c) =>
      hidden.contains(c.id) && (unread[c.id] ?? 0) <= 0;
  final direct = ordered([
    ...dms
        .where((c) => !closed(c) && !claimedChannels.contains(c.id))
        .map(channel),
    for (final id in listedLounges)
      if (!claimedChannels.contains(id) &&
          (!hidden.contains(id) ||
              (unread[id] ?? lounges[id]!.loungeUnread) > 0 ||
              lounges[id]!.loungeMentioned))
        lounges[id]!,
  ], 'dmOrder');
  sort(joint, preferences['jointChannelSortMode']);
  sort(normal, preferences['channelSortMode']);
  sort(direct, preferences['dmSortMode']);
  groups['system:joint'] = SidebarGroup(
    'system:joint',
    externalEnabled || visibleChannels.any(sidebarExternalOnlyChannel)
        ? 'External'
        : 'Joint channels',
    joint,
  );
  groups['system:channels'] = SidebarGroup(
    'system:channels',
    'Channels',
    normal,
  );
  groups['system:dms'] = SidebarGroup('system:dms', 'Direct messages', direct);
  final order = [
    ...(preferences['sectionOrder'] as List? ?? []).whereType<String>(),
    'system:pinned',
    'system:joint',
    'system:channels',
    'system:dms',
    ...rows('customSections').map((s) => '${s['id']}'),
  ];
  final seen = <String>{};
  return [
    for (final id in order)
      if (seen.add(id) && groups.containsKey(id)) groups[id]!,
  ];
}

bool sidebarExternalOnlyChannel(RaftChannel channel) =>
    channel.hasExternalRelation == true &&
    const {'channel', 'private'}.contains(channel.type);

bool sidebarExternalSectionChannel(RaftChannel channel) =>
    sidebarExternalOnlyChannel(channel) ||
    channel.type == 'joint' &&
        switch (channel.json['conversionJob']) {
          {'status': 'pending' || 'running' || 'failed'} => false,
          _ => true,
        };
