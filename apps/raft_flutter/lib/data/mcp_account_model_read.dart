// One read of the MCP account model while the Server flag `mcp_account_model`
// is on (Web v1.71.2 components/settings/mcpApps/accountModel/useMcpModelRead.ts).

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart' show RaftClient;

import 'app_install_expectation.dart' show serverFlagOn;
import 'feature_flag_client_facts.dart' show RaftFeatureFlags;
import 'mcp_account_model.dart' show isMcpAccountModelOff;

/// One read of the account model, as a surface decides what to draw from it
/// (Web `McpModelRead`):
/// - [McpModelReadOff]: the Server flag is off (or not known yet), or the
///   route answered 404 `managed_mcp_account_model_off`: draw the older UI.
/// - [McpModelReadLoading], then [McpModelReadReady] with the answer, or
///   [McpModelReadError] (a first read that failed; a failed re-read keeps
///   the answer).
sealed class McpModelRead<T> {
  const McpModelRead();
}

final class McpModelReadOff<T> extends McpModelRead<T> {
  const McpModelReadOff();
}

final class McpModelReadLoading<T> extends McpModelRead<T> {
  const McpModelReadLoading();
}

final class McpModelReadReady<T> extends McpModelRead<T> {
  const McpModelReadReady(this.data);

  final T data;
}

final class McpModelReadError<T> extends McpModelRead<T> {
  const McpModelReadError(this.error);

  final Object error;
}

/// Reads [fetcher] while the Server flag [RaftFeatureFlags.mcpAccountModel] is
/// on for [serverId], for the object [key] names (another App, another
/// Agent), and again on [reload] (Web `useMcpModelRead`).
///
/// Before the flag is evaluated the read is [McpModelReadOff]. An answer for
/// an older key is dropped; a failed re-read keeps the answer on screen; a
/// 404 `managed_mcp_account_model_off` turns the read off.
class McpModelReadController<T> extends ChangeNotifier {
  McpModelReadController({
    required this.client,
    required this._serverId,
    required this._key,
    required this._fetcher,
    Future<bool> Function(RaftClient client, String serverId, String key)?
    flagOn,
  }) : _flagOn = flagOn ?? serverFlagOn;

  final RaftClient client;
  final Future<bool> Function(RaftClient client, String serverId, String key)
  _flagOn;
  Future<T> Function() _fetcher;
  String _serverId;
  String _key;

  bool _flagOnValue = false;
  bool _started = false;
  bool _disposed = false;
  int _generation = 0;

  /// The key the current ready/error answer belongs to, if any.
  String? _answerKey;
  McpModelRead<T> _read = McpModelReadOff<T>();

  McpModelRead<T> get read => _read;

  void _set(McpModelRead<T> next) {
    _read = next;
    if (!_disposed) notifyListeners();
  }

  /// First read: evaluates the flag, then reads while it is on.
  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    await _evaluateAndRead();
  }

  /// Points the controller at another object or server (another App, another
  /// Agent): drops the old answer, re-evaluates the flag and reads again.
  Future<void> update({
    String? serverId,
    String? key,
    Future<T> Function()? fetcher,
  }) async {
    final nextServer = serverId ?? _serverId;
    final nextKey = key ?? _key;
    final nextFetcher = fetcher ?? _fetcher;
    if (nextServer == _serverId &&
        nextKey == _key &&
        identical(nextFetcher, _fetcher)) {
      return;
    }
    _serverId = nextServer;
    _key = nextKey;
    _fetcher = nextFetcher;
    _answerKey = null;
    _generation++;
    if (!_started) return;
    if (_flagOnValue) {
      _set(McpModelReadLoading<T>());
    }
    await _evaluateAndRead();
  }

  Future<void> _evaluateAndRead() async {
    final generation = ++_generation;
    bool on;
    try {
      on = await _flagOn(client, _serverId, RaftFeatureFlags.mcpAccountModel);
    } catch (_) {
      on = false;
    }
    if (_disposed || generation != _generation) return;
    _flagOnValue = on;
    if (!on) {
      _answerKey = null;
      _set(McpModelReadOff<T>());
      return;
    }
    await _run(_key, generation);
  }

  Future<void> _run(String forKey, int generation) async {
    if (_read is! McpModelReadReady<T> || _answerKey != forKey) {
      _set(McpModelReadLoading<T>());
    }
    try {
      final data = await _fetcher();
      if (_disposed || generation != _generation) return;
      _answerKey = forKey;
      _set(McpModelReadReady<T>(data));
    } catch (error) {
      if (_disposed || generation != _generation) return;
      if (isMcpAccountModelOff(error)) {
        _answerKey = null;
        _set(McpModelReadOff<T>());
        return;
      }
      // A failed re-read keeps what is on screen.
      if (_answerKey == forKey && _read is McpModelReadReady<T>) return;
      _answerKey = forKey;
      _set(McpModelReadError<T>(error));
    }
  }

  /// Reads again while the flag is on; resolves once the read it started
  /// settled (Web `reload`).
  Future<void> reload() async {
    if (_disposed || !_started || !_flagOnValue) return;
    final generation = ++_generation;
    await _run(_key, generation);
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
