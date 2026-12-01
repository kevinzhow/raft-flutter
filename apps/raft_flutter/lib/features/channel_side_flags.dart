import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../data/device_preferences.dart';
import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import 'message_task_actions.dart' show TaskV2ConversationsFlag;

class ChannelSideFlags extends ChangeNotifier {
  ChannelSideFlags._(this.w) : _menus = TaskV2ConversationsFlag.of(w) {
    w.addListener(changed);
    _menus.addListener(_menusChanged);
    _events = w.client.events.listen((event) {
      if (event.name == 'server:updated' || event.name == 'connected') {
        changed(reevaluate: true);
      }
    });
    w.services.disposeWithSession(dispose);
    changed();
  }

  static final _owners = Expando<ChannelSideFlags>();

  static ChannelSideFlags of(WorkspaceController w) =>
      _owners[w] ??= ChannelSideFlags._(w);

  static const taskV2Key = RaftFeatureFlags.taskV2Conversations;
  static const webPreviewKey = RaftFeatureFlags.webPreview;
  static const keys = [taskV2Key, webPreviewKey];

  final WorkspaceController w;
  final TaskV2ConversationsFlag _menus;
  StreamSubscription<RaftEvent>? _events;
  String? _scope;
  int _request = 0;
  bool _ended = false;
  Map<String, bool> _enabled = const {};

  bool get taskV2 => _enabled[taskV2Key] ?? _menus.enabled;

  bool get webPreview => _enabled[webPreviewKey] ?? false;

  String get _authority => jsonEncode([
    w.client.origin,
    w.client.generation,
    w.client.user?.id,
    w.server?.id,
    w.server?.string('role'),
  ]);

  List<Object?> get _memoryScope => [
    w.client.origin,
    w.client.user?.id,
    w.server?.id,
    w.server?.string('role'),
  ];

  Map<String, bool> _remembered() => {
    for (final key in keys)
      if (w.server != null && w.client.user != null)
        key: ?FeatureFlagMemory.read(_memoryScope, key),
  };

  void changed({bool reevaluate = false}) {
    if (_ended || w.services.isDisposed()) {
      _retire();
      return;
    }
    final next = _authority;
    final same = _scope == next;
    if (same && !reevaluate) return;
    _scope = next;
    final ticket = ++_request;
    if (!same) {
      final remembered = _remembered();
      if (!mapEquals(remembered, _enabled)) {
        _enabled = remembered;
        notifyListeners();
      }
    }
    final server = w.server;
    if (server != null && w.client.user != null) {
      unawaited(_load(next, ticket, server.id));
    }
  }

  void reevaluate() => changed(reevaluate: true);

  Future<void> _load(String authority, int ticket, String server) async {
    try {
      final value = await w.client.post(
        '/feature-flags/evaluate',
        data: featureFlagEvaluateBody(keys: keys, serverId: server),
      );
      if (_ended || authority != _authority || ticket != _request) return;
      final rows = value is Map ? value['evaluations'] : null;
      if (rows is! List) return;
      final accepted = <String, bool>{};
      for (final key in keys) {
        final matches = rows
            .whereType<Map>()
            .where((row) => row['key'] == key)
            .toList(growable: false);
        if (matches.length != 1) continue;
        final enabled = matches.single['enabled'];
        if (enabled is bool) accepted[key] = enabled;
      }
      _accept(accepted);
    } catch (error) {
      if (!_ended &&
          authority == _authority &&
          ticket == _request &&
          error is RaftApiException &&
          [401, 403].contains(error.status)) {
        _accept({for (final key in keys) key: false});
      }
    }
  }

  void _accept(Map<String, bool> accepted) {
    if (accepted.isEmpty) return;
    FeatureFlagMemory.write(_memoryScope, accepted);
    final next = {..._enabled, ...accepted};
    if (!mapEquals(next, _enabled)) {
      _enabled = next;
      notifyListeners();
    }
    if (accepted[taskV2Key] == true) _menus.markEnabled();
  }

  void _menusChanged() {
    if (_ended || !_menus.enabled || _enabled[taskV2Key] == true) return;
    _enabled = {..._enabled, taskV2Key: true};
    notifyListeners();
  }

  void _retire() {
    if (_ended) return;
    _ended = true;
    ++_request;
    w.removeListener(changed);
    _menus.removeListener(_menusChanged);
    unawaited(_events?.cancel());
    _events = null;
  }

  @override
  void dispose() {
    _retire();
    super.dispose();
  }
}
