import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'route_transition_gate.dart';

class SavedCountStore extends ChangeNotifier {
  SavedCountStore._(this.w);
  static final _stores = Expando<SavedCountStore>('saved count');
  static SavedCountStore of(WorkspaceController w) {
    final source = w.presentationSource ?? w;
    return _stores[source] ??= SavedCountStore._(source);
  }

  final WorkspaceController w;
  int? count;
  int _request = 0, _acceptedRevision = -1;
  String? _scope, _channels;
  Object? _identity;
  final _ids = <String>{};
  final _tickets = <String, int>{};
  int _ticket = 0;

  String get authority => jsonEncode([
    identityHashCode(w),
    w.client.origin,
    w.client.generation,
    w.client.user?.id,
    w.client.serverId,
    w.server?.id,
    w.server?.string('role'),
  ]);
  String get _channelAuthority => jsonEncode([
    for (final c in w.channels) [c.id, c.joined, c.json['channelCapabilities']],
  ]);

  void _adopt() {
    final next = (
      w.client.origin,
      w.client.generation,
      w.client.user?.id,
      w.client.serverId,
      w.server?.id,
      w.server?.string('role'),
    );
    if (_identity == next) return;
    _identity = next;
    _scope = authority;
    count = null;
    ++_request;
    _acceptedRevision = -1;
    _channels = null;
    _ids.clear();
    _tickets.clear();
  }

  bool isSaved(String messageId) {
    _adopt();
    return _ids.contains(messageId);
  }

  Set<String> get savedIds => Set<String>.of(_ids);

  void know(Iterable<String> messageIds) {
    _adopt();
    final before = _ids.length;
    _ids.addAll(messageIds);
    if (_ids.length != before) notifyListeners();
  }

  Future<void> check(Iterable<String> messageIds) async {
    _adopt();
    final scope = _scope;
    final wanted = {
      for (final id in messageIds)
        if (id.isNotEmpty) id,
    }.toList();
    for (var at = 0; at < wanted.length; at += 200) {
      final chunk = wanted.sublist(at, (at + 200).clamp(0, wanted.length));
      try {
        final value = await w.command(
          'POST',
          '/channels/saved/check',
          data: {'messageIds': chunk},
        );
        if (_scope != authority || _scope != scope) return;
        final ids = value is Map ? value['savedIds'] : null;
        if (ids is! List) continue;
        final fresh = [
          for (final id in ids)
            if (id is String && !_tickets.containsKey(id) && !_ids.contains(id))
              id,
        ];
        if (fresh.isEmpty) continue;
        know(fresh);
        w.notifyListeners();
      } catch (_) {}
    }
  }

  Future<void> checkActivityRows(Iterable<Map<String, dynamic>> rows) => check([
    for (final row in rows)
      switch (row['kind']) {
        'thread' => '${row['latestActivityMessageId'] ?? ''}',
        'mention_action' => '${row['messageId'] ?? ''}',
        _ => '${row['lastMessageId'] ?? ''}',
      },
  ]);

  Future<void> setSaved(String messageId, bool saved) async {
    _adopt();
    final scope = _scope, was = _ids.contains(messageId);
    final delta = was == saved ? 0 : (saved ? 1 : -1);
    final ticket = _tickets[messageId] = ++_ticket;
    saved ? _ids.add(messageId) : _ids.remove(messageId);
    _move(delta);
    notifyListeners();
    w.notifyListeners();
    try {
      await w.command(
        saved ? 'POST' : 'DELETE',
        saved ? '/channels/saved' : '/channels/saved/$messageId',
        data: saved ? {'messageId': messageId} : null,
      );
    } catch (_) {
      if (_scope == authority) {
        if (_tickets[messageId] == ticket) {
          was ? _ids.add(messageId) : _ids.remove(messageId);
        }
        _move(-delta);
        notifyListeners();
        w.notifyListeners();
        if (count == null) unawaited(_load());
      }
      rethrow;
    } finally {
      if (_scope == scope && _tickets[messageId] == ticket) {
        _tickets.remove(messageId);
      }
    }
  }

  void _move(int delta) {
    if (delta == 0) return;
    ++_request;
    if (count != null) count = (count! + delta).clamp(0, 9007199254740991);
  }

  void sync() {
    _adopt();
    var reload = false;
    if (_acceptedRevision != w.savedRevision) {
      _acceptedRevision = w.savedRevision;
      reload = true;
    }
    final channels = _channelAuthority;
    if (_channels != channels) {
      reload |= _channels != null;
      _channels = channels;
    }
    if (reload) unawaited(_load());
  }

  Future<void> _load() async {
    final captured = authority, ticket = ++_request;
    if (w.client.user == null || w.server == null) return;
    try {
      final value = await w.query(
        '/channels/saved',
        query: {'limit': 20, 'offset': 0, 'sort': 'desc'},
      );
      if (ticket != _request || captured != authority) return;
      final rows = value is Map ? value['saved'] : null;
      var known = false;
      if (rows is List) {
        for (final row in rows) {
          final id = row is Map ? row['messageId'] : null;
          if (id is String && !_tickets.containsKey(id) && _ids.add(id)) {
            known = true;
          }
        }
      }
      if (known) {
        notifyListeners();
        w.notifyListeners();
      }
      final total = value is Map
          ? value['globalTotal'] ?? value['total']
          : null;
      if (total is int && total >= 0 && total <= 9007199254740991) {
        count = total;
        notifyListeners();
      }
    } catch (_) {}
  }
}

class SavedSidebarEntry extends StatefulWidget {
  const SavedSidebarEntry({
    super.key,
    required this.controller,
    required this.onTap,
    this.precededByEntry = false,
  });
  final WorkspaceController controller;
  final VoidCallback onTap;
  final bool precededByEntry;
  @override
  State<SavedSidebarEntry> createState() => _SavedSidebarEntryState();
}

class _SavedSidebarEntryState extends State<SavedSidebarEntry> {
  WorkspaceController get w => widget.controller;
  late SavedCountStore saved;

  @override
  void initState() {
    super.initState();
    bind();
  }

  void bind() {
    saved = SavedCountStore.of(w)..addListener(rebuild);
    w.addListener(changed);
    saved.sync();
  }

  void unbind(WorkspaceController controller) {
    controller.removeListener(changed);
    saved.removeListener(rebuild);
  }

  @override
  void didUpdateWidget(SavedSidebarEntry old) {
    super.didUpdateWidget(old);
    if (old.controller != w) {
      unbind(old.controller);
      bind();
    }
  }

  void rebuild() {
    if (mounted) setState(() {});
  }

  Route<dynamic>? route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    route = ModalRoute.of(context);
  }

  void changed() {
    if (!mounted) return;
    saved.sync();
    if (!RouteTransitionGate.defer(route, changed)) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    unbind(w);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RaftNavItem(
    label: raftText(context, 'Saved'),
    glyph: RaftGlyph.bookmark,
    role: RaftNavItemRole.saved,
    precededByEntry: widget.precededByEntry,
    viewportHeight: MediaQuery.sizeOf(context).height,
    count: saved.count,
    selected: w.section == 'saved',
    onTap: widget.onTap,
  );
}
