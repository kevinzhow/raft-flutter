import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../features/second_factor_step_up.dart';
import 'app_private_network_access.dart';

/// Bind to withSecondFactorStepUp in the editor. The wrapper owns the server
/// challenge and single retry; DELETE deliberately never enters it.
typedef AppPrivateNetworkStepUp = Future<AppPrivateNetworkAccess?> Function(
  Future<AppPrivateNetworkAccess?> Function() request, {
  required StepUpReason reason,
  required bool Function() accepts,
});

enum AppPrivateNetworkOutcome {
  allowed,
  rangesRefused,
  originChanged,
  gone,
  cancelled,
}

/// One editor owns this controller. Call [updateIdentity] whenever the App,
/// server, account or role changes, before reading or rendering its state.
class AppPrivateNetworkAccessController extends ChangeNotifier {
  AppPrivateNetworkAccessController({
    required RaftClient client,
    required this.stepUp,
    // Keep the public constructor parameter independent of the mutable field.
    // ignore: prefer_initializing_formals
  }) : _client = client;

  RaftClient _client;
  final AppPrivateNetworkStepUp stepUp;
  Object? _identity;
  String? _id;
  int _epoch = 0;
  bool _disposed = false;
  bool _busy = false;
  bool _settled = false;
  AppPrivateNetworkAccess? _view;
  String _rangesText = '';
  String? _refusal;
  String? _changedOrigin;
  int? _loadedAuthentication;

  bool get _authenticated =>
      _loadedAuthentication == _client.authenticationGeneration;
  AppPrivateNetworkAccess? get view => _authenticated ? _view : null;
  bool get settled => _authenticated && _settled;
  bool get busy => _busy;
  String get rangesText => _authenticated ? _rangesText : '';
  String? get refusal => _authenticated ? _refusal : null;
  String? get changedOrigin => _authenticated ? _changedOrigin : null;

  void updateIdentity({
    required RaftClient client,
    required String? appId,
    required Object server,
    required Object account,
    required Object role,
  }) {
    if (_disposed) return;
    final identity = (server, account, role);
    if (identical(client, _client) &&
        appId == _id &&
        identity == _identity &&
        _authenticated) {
      return;
    }
    _epoch++;
    _client = client;
    _id = appId;
    _identity = identity;
    _loadedAuthentication = client.authenticationGeneration;
    _view = null;
    _settled = false;
    _busy = false;
    _rangesText = '';
    _refusal = null;
    _changedOrigin = null;
    notifyListeners();
  }

  void setRangesText(String value) {
    if (_disposed || !_authenticated || _busy) return;
    _rangesText = value;
    notifyListeners();
  }

  bool _current(int epoch, int auth) =>
      !_disposed && epoch == _epoch && auth == _client.authenticationGeneration;

  Future<void> load() async {
    if (_disposed || _id == null) return;
    final epoch = ++_epoch;
    final auth = _client.authenticationGeneration;
    _loadedAuthentication = auth;
    _busy = true;
    notifyListeners();
    AppPrivateNetworkAccess? next;
    try {
      next = await AppPrivateNetworkAccessApi(_client).read(_id!);
    } catch (_) {
      /* Web hides every failed read. */
    }
    if (!_current(epoch, auth)) return;
    _view = next;
    _settled = true;
    _busy = false;
    notifyListeners();
  }

  /// Returns a changed origin for a fresh explicit confirmation, never retries
  /// a conflict. Typed text remains owned here through refusals and cancellation.
  Future<AppPrivateNetworkOutcome> allow(
    String origin,
    List<String> ranges,
  ) async {
    if (_disposed || _busy || !_authenticated || _id == null) {
      return AppPrivateNetworkOutcome.gone;
    }
    final epoch = ++_epoch, auth = _client.authenticationGeneration;
    final api = AppPrivateNetworkAccessApi(_client), id = _id!;
    final sentRanges = List<String>.of(ranges);
    _busy = true;
    notifyListeners();
    try {
      final next = await stepUp(
        () {
          if (!_current(epoch, auth)) throw const SecondFactorStepUpCancelled();
          return api.allow(id, origin, sentRanges);
        },
        reason: StepUpReason.privateNetwork,
        accepts: () => _current(epoch, auth),
      );
      if (!_current(epoch, auth)) return AppPrivateNetworkOutcome.gone;
      _view = next;
      _settled = true;
      _refusal = null;
      _changedOrigin = null;
      return AppPrivateNetworkOutcome.allowed;
    } catch (error) {
      if (!_current(epoch, auth)) return AppPrivateNetworkOutcome.gone;
      if (isSecondFactorStepUpCancelled(error)) {
        return AppPrivateNetworkOutcome.cancelled;
      }
      switch (appPrivateNetworkFailure(error)) {
        case AppPrivateNetworkFailure.rangesRefused:
          _refusal = appPrivateNetworkRefusal(error);
          return AppPrivateNetworkOutcome.rangesRefused;
        case AppPrivateNetworkFailure.reload:
          AppPrivateNetworkAccess? next;
          try {
            next = await api.read(id);
          } catch (_) {
            /* hide */
          }
          if (!_current(epoch, auth)) return AppPrivateNetworkOutcome.gone;
          _view = next;
          _settled = true;
          _refusal = null;
          _changedOrigin = appPrivateNetworkChangedOrigin(next, origin);
          return _changedOrigin == null
              ? AppPrivateNetworkOutcome.gone
              : AppPrivateNetworkOutcome.originChanged;
        case AppPrivateNetworkFailure.hidden:
          _view = null;
          _settled = true;
          return AppPrivateNetworkOutcome.gone;
        case AppPrivateNetworkFailure.other:
          rethrow;
      }
    } finally {
      if (_current(epoch, auth)) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> remove() async {
    if (_disposed || _busy || !_authenticated || _id == null) return;
    final epoch = ++_epoch, auth = _client.authenticationGeneration;
    _busy = true;
    notifyListeners();
    try {
      final next = await AppPrivateNetworkAccessApi(_client).remove(_id!);
      if (!_current(epoch, auth)) return;
      _view = next;
      _settled = true;
    } catch (error) {
      if (!_current(epoch, auth)) return;
      if (appPrivateNetworkFailure(error) != AppPrivateNetworkFailure.hidden) {
        rethrow;
      }
      _view = null;
      _settled = true;
    } finally {
      if (_current(epoch, auth)) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    super.dispose();
  }
}
