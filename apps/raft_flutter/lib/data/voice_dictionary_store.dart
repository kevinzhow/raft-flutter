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
  int _resetCount = 0;
  Future<void> _queue = Future.value();
  Future<void>? _load;
  List<VoiceDictionaryEntry> entries = const [];
  VoiceDictionarySettings? settings;
  VoiceDictionaryLimits? limits;
  VoiceDictionaryRefusal? error;
  VoiceDictionaryRefusal? loadError;
  bool loading = false, ready = false;

  /// Increments whenever a workspace switch purges this store's state so
  /// mounted cards drop per-row immediate-save and action errors immediately.
  int get resetCount => _resetCount;

  void _bind() {
    _unbind = client.whenWorkspaceEnds(() {
      _epoch++;
      _resetCount++;
      entries = const [];
      settings = null;
      limits = null;
      error = null;
      loadError = null;
      loading = ready = false;
      _load = null;
      _queue = Future.value();
      if (!_disposed) {
        _bind();
        notifyListeners();
      }
    });
  }

  Future<VoiceDictionaryRefusal?> _run(
    Future<void> Function(bool Function()) action,
  ) {
    if (_disposed) return Future.value();
    final epoch = _epoch;
    bool current() => !_disposed && epoch == _epoch;
    final future = _queue.then<VoiceDictionaryRefusal?>((_) async {
      if (!current()) return null;
      error = null;
      VoiceDictionaryRefusal? failure;
      try {
        await action(current);
      } catch (e) {
        if (current() && !(e is RaftApiException && e.staleScope)) {
          failure = e is VoiceDictionaryRefusal
              ? e
              : VoiceDictionaryRefusal.fromError(e);
          error = failure;
        }
      }
      if (current()) notifyListeners();
      return failure;
    });
    _queue = future.then<void>((_) {});
    return future;
  }

  Future<void> load({bool force = false}) {
    if (_disposed) return Future.value();
    if (_load != null) return _load!;
    if (ready && !force) return Future.value();
    loading = !ready;
    loadError = null;
    notifyListeners();
    final epoch = _epoch;
    final task =
        _run((current) async {
          try {
            final value = await client.fetchVoiceDictionary();
            if (!current()) return;
            entries = value.entries;
            settings = value.settings;
            limits = value.limits;
            ready = true;
            loadError = null;
          } catch (e) {
            if (current() && !(e is RaftApiException && e.staleScope)) {
              loadError = e is VoiceDictionaryRefusal
                  ? e
                  : VoiceDictionaryRefusal.fromError(e);
            }
            rethrow;
          } finally {
            if (current()) loading = false;
          }
        }).then<void>((_) {}).whenComplete(() {
          if (_epoch == epoch) _load = null;
        });
    return _load = task;
  }

  static final _whitespace = RegExp(r'\s+', unicode: true);
  static String _key(String term) =>
      unorm.nfc(term).trim().replaceAll(_whitespace, ' ').toLowerCase();

  bool containsTerm(String term) {
    final normalized = _key(term);
    return entries.any((e) => _key(e.term) == normalized);
  }

  void clearError() {
    if (_disposed || error == null) return;
    error = null;
    notifyListeners();
  }

  Future<VoiceDictionaryRefusal?> add(String term) => _run((current) async {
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

  Future<VoiceDictionaryRefusal?> remove(String id) => _run((current) async {
    try {
      await client.deleteVoiceDictionaryTerm(id);
    } on VoiceDictionaryRefusal catch (e) {
      if (e.kind != VoiceDictionaryRefusalKind.notFound) rethrow;
    }
    if (current()) {
      entries = List.unmodifiable(entries.where((e) => e.id != id));
    }
  });

  Future<VoiceDictionaryRefusal?> clear() => _run((current) async {
    await client.clearVoiceDictionary();
    if (current()) entries = const [];
  });

  Future<VoiceDictionaryRefusal?> update({
    bool? enabled,
    bool? autoLearnEnabled,
  }) => _run((current) async {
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
    _resetCount++;
    _unbind?.call();
    _endSession?.call();
    super.dispose();
  }
}
