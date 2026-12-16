import 'dart:async';

import 'package:unorm_dart/unorm_dart.dart' as unorm;

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

/// One server/account authority. Server changes synchronously purge this store.
/// Mutations and refreshes share a queue: a late GET cannot undo a write.
class VoiceDictionaryStore extends ChangeNotifier {
  VoiceDictionaryStore(this.client) {
    _bind();
    _endSession = client.whenSessionEnds(dispose);
  }
  static final _stores = Expando<VoiceDictionaryStore>();
  static VoiceDictionaryStore of(RaftClient client) {
    final previous = _stores[client];
    if (previous != null && !previous._disposed) return previous;
    return _stores[client] = VoiceDictionaryStore(client);
  }

  final RaftClient client;
  void Function()? _endSession;
  void Function()? _unbind;
  bool _disposed = false;
  int _epoch = 0;
  Future<void> _queue = Future.value();
  Future<void>? _load;
  List<VoiceDictionaryEntry> entries = const [];
  VoiceDictionarySettings? settings;
  VoiceDictionaryLimits? limits;
  VoiceDictionaryRefusal? error;
  bool loading = false, ready = false;
  void _bind() {
    _unbind = client.whenWorkspaceEnds(() {
      _epoch++;
      entries = const [];
      settings = null;
      limits = null;
      error = null;
      loading = ready = false;
      _load = null;
      _queue = Future.value();
      if (!_disposed) {
        _bind();
        notifyListeners();
      }
    });
  }

  Future<void> _run(Future<void> Function(bool Function()) action) {
    if (_disposed) return Future.value();
    final epoch = _epoch;
    bool current() => !_disposed && epoch == _epoch;
    final future = _queue.then((_) async {
      if (!current()) return;
      error = null;
      try {
        await action(current);
      } catch (e) {
        if (current() && !(e is RaftApiException && e.staleScope)) {
          error = e is VoiceDictionaryRefusal
              ? e
              : VoiceDictionaryRefusal.fromError(e);
        }
      }
      if (current()) notifyListeners();
    });
    _queue = future;
    return future;
  }

  Future<void> load({bool force = false}) {
    if (_disposed) return Future.value();
    if (_load != null) return _load!;
    if (ready && !force) return Future.value();
    loading = !ready;
    notifyListeners();
    final epoch = _epoch;
    return _load =
        _run((current) async {
          try {
            final value = await client.fetchVoiceDictionary();
            if (!current()) return;
            entries = value.entries;
            settings = value.settings;
            limits = value.limits;
            ready = true;
          } finally {
            if (current()) loading = false;
          }
        }).whenComplete(() {
          if (_epoch == epoch) _load = null;
        });
  }

  static final _whitespace = RegExp(r'\s+', unicode: true);
  static String _key(String term) =>
      unorm.nfc(term).trim().replaceAll(_whitespace, ' ').toLowerCase();

  void clearError() {
    if (_disposed || error == null) return;
    error = null;
    notifyListeners();
  }

  Future<void> add(String term) => _run((current) async {
    final result = await client.addVoiceDictionaryTerm(term);
    if (!current()) return;
    entries = List.unmodifiable([
      result.entry,
      ...entries.where(
        (e) =>
            e.id != result.entry.id && _key(e.term) != _key(result.entry.term),
      ),
    ]);
  });
  Future<void> remove(String id) => _run((current) async {
    try {
      await client.deleteVoiceDictionaryTerm(id);
    } on VoiceDictionaryRefusal catch (e) {
      if (e.kind != VoiceDictionaryRefusalKind.notFound) rethrow;
    }
    if (current()) {
      entries = List.unmodifiable(entries.where((e) => e.id != id));
    }
  });
  Future<void> clear() => _run((current) async {
    await client.clearVoiceDictionary();
    if (current()) entries = const [];
  });
  Future<void> update({bool? enabled, bool? autoLearnEnabled}) =>
      _run((current) async {
        final value = await client.patchVoiceDictionarySettings(
          enabled: enabled,
          autoLearnEnabled: autoLearnEnabled,
        );
        if (current()) settings = value;
      });
  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _epoch++;
    _unbind?.call();
    _endSession?.call();
    super.dispose();
  }
}
