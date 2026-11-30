import 'dart:async';

import 'package:app_badge_plus/app_badge_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../data/workspace_controller.dart';
import 'account_activity_unread.dart';
import 'windows_tray.dart';

class MacOSDockUnread {
  MacOSDockUnread({
    TargetPlatform? platform,
    Future<void> Function(int)? write,
    Duration refreshInterval = const Duration(seconds: 30),
  }) : supported = _has(platform, false),
       _acctOk = _has(platform, true),
       counts = AccountActivityUnread(refreshInterval: refreshInterval),
       _write =
           write ??
           ((platform ?? defaultTargetPlatform) == TargetPlatform.windows
               ? WindowsTray.writeUnread
               : AppBadgePlus.updateBadge) {
    counts.addListener(_pub);
    counts.successfulRefresh.addListener(_pub);
  }

  static bool _has(TargetPlatform? p, bool and) =>
      !kIsWeb &&
      switch (p ?? defaultTargetPlatform) {
        TargetPlatform.macOS ||
        TargetPlatform.iOS ||
        TargetPlatform.windows => true,
        TargetPlatform.android => and,
        _ => false,
      };

  final bool supported, _acctOk;
  final AccountActivityUnread counts;
  final Future<void> Function(int) _write;
  bool _closed = false, _managed = false, _resync = false;
  int? _want, _wrote, _pend;
  int _rev = 0;
  Object? _acct;
  Future<void> _tail = Future.value();

  Future<void> get settled async {
    Future<void> t;
    do {
      await (t = _tail);
    } while (!identical(t, _tail));
  }

  Future<void> resync() async {
    final a = counts.authority;
    if (_closed || !supported || a == null || counts.total == null) return;
    if (!_resync) {
      _resync = true;
      _tail = _tail
          .then((_) {
            if (_closed || a != counts.authority) return;
            _wrote = _pend = null;
            _pub();
          })
          .whenComplete(() => _resync = false);
    }
    await settled;
  }

  void bindAccount(RaftClient? client) {
    _managed = true;
    counts.bindClient(_acctOk ? client : null);
  }

  void bind(WorkspaceController? next) {
    if (_closed || !supported && !_managed) return;
    if (!_managed) counts.bindClient(next?.client, refreshNow: false);
    counts.bindWorkspace(next);
    _pub();
  }

  Future<void> refresh() => counts.refresh();

  void _pub() {
    if (_closed || !supported) return;
    final n = counts.authority;
    if (n == null || _acct != null && n != _acct) _set(0);
    _acct = n;
    if (counts.total case final t?) _set(t);
  }

  void _set(int c) {
    if (_want == c && (_wrote == c || _pend == c)) return;
    _want = _pend = c;
    final t = ++_rev;
    _tail = _tail.then((_) async {
      if (t != _rev) return;
      try {
        await _write(c);
        _wrote = c;
      } catch (_) {
        _wrote = null;
      } finally {
        if (t == _rev) _pend = null;
      }
    });
  }

  Future<void> dispose() async {
    if (_closed) return;
    _closed = true;
    counts.removeListener(_pub);
    counts.successfulRefresh.removeListener(_pub);
    counts.dispose();
    if (supported) _set(0);
    await _tail;
  }
}
