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
  int _identityEpoch = 0;
  int _loadEpoch = 0;
  bool _disposed = false;
  bool _loading = false;
  bool _mutating = false;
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
  bool get loading => _authenticated && _loading;
  bool get busy => _authenticated && _mutating;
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
    _identityEpoch++;
    _loadEpoch++;
    _client = client;
    _id = appId;
    _identity = identity;
    _loadedAuthentication = client.authenticationGeneration;
    _view = null;
    _settled = false;
    _loading = false;
    _mutating = false;
    _rangesText = '';
    _refusal = null;
    _changedOrigin = null;
    notifyListeners();
  }

  void setRangesText(String value) {
    if (_disposed || !_authenticated || _mutating) return;
    _rangesText = value;
    notifyListeners();
  }

  bool _identityCurrent(int identityEpoch, int auth) =>
      !_disposed &&
      identityEpoch == _identityEpoch &&
      auth == _client.authenticationGeneration;

  bool _readCurrent(int identityEpoch, int loadEpoch, int auth) =>
      _identityCurrent(identityEpoch, auth) && loadEpoch == _loadEpoch;

  Future<void> load() async {
    if (_disposed || !_authenticated || _id == null) return;
    final identityEpoch = _identityEpoch;
    final loadEpoch = ++_loadEpoch;
    final auth = _client.authenticationGeneration;
    final api = AppPrivateNetworkAccessApi(_client);
    final id = _id!;
    _loading = true;
    notifyListeners();
    AppPrivateNetworkAccess? next;
    try {
      next = await api.read(id);
    } catch (_) {
      /* Web hides every failed read. */
    }
    if (!_readCurrent(identityEpoch, loadEpoch, auth)) return;
    _view = next;
    _settled = true;
    _loading = false;
    notifyListeners();
  }

  /// Returns a changed origin for a fresh explicit confirmation, never retries
  /// a conflict. Typed text remains owned here through refusals and cancellation.
  Future<AppPrivateNetworkOutcome> allow(
    String origin,
    List<String> ranges,
  ) async {
    if (_disposed || _mutating || !_authenticated || _id == null) {
      return AppPrivateNetworkOutcome.gone;
    }
    final identityEpoch = _identityEpoch;
    final auth = _client.authenticationGeneration;
    final api = AppPrivateNetworkAccessApi(_client);
    final id = _id!;
    final sentRanges = List<String>.of(ranges);
    _mutating = true;
    _refusal = null;
    notifyListeners();
    try {
      final next = await stepUp(
        () {
          if (!_identityCurrent(identityEpoch, auth)) {
            throw const SecondFactorStepUpCancelled();
          }
          return api.allow(id, origin, sentRanges);
        },
        reason: StepUpReason.privateNetwork,
        accepts: () => _identityCurrent(identityEpoch, auth),
      );
      if (!_identityCurrent(identityEpoch, auth)) {
        return AppPrivateNetworkOutcome.gone;
      }
      _loadEpoch++;
      _loading = false;
      _view = next;
      _settled = true;
      _refusal = null;
      _changedOrigin = null;
      return AppPrivateNetworkOutcome.allowed;
    } catch (error) {
      if (!_identityCurrent(identityEpoch, auth)) {
        return AppPrivateNetworkOutcome.gone;
      }
      if (isSecondFactorStepUpCancelled(error)) {
        return AppPrivateNetworkOutcome.cancelled;
      }
      switch (appPrivateNetworkFailure(error)) {
        case AppPrivateNetworkFailure.rangesRefused:
          _refusal = appPrivateNetworkRefusal(error);
          _changedOrigin = null;
          return AppPrivateNetworkOutcome.rangesRefused;
        case AppPrivateNetworkFailure.reload:
          AppPrivateNetworkAccess? next;
          try {
            next = await api.read(id);
          } catch (_) {
            /* hide */
          }
          if (!_identityCurrent(identityEpoch, auth)) {
            return AppPrivateNetworkOutcome.gone;
          }
          _loadEpoch++;
          _loading = false;
          _view = next;
          _settled = true;
          _refusal = null;
          _changedOrigin = appPrivateNetworkChangedOrigin(next, origin);
          return _changedOrigin == null
              ? AppPrivateNetworkOutcome.gone
              : AppPrivateNetworkOutcome.originChanged;
        case AppPrivateNetworkFailure.hidden:
        case AppPrivateNetworkFailure.other:
          rethrow;
      }
    } finally {
      if (_identityCurrent(identityEpoch, auth)) {
        _mutating = false;
        notifyListeners();
      }
    }
  }

  Future<void> remove() async {
    if (_disposed || _mutating || !_authenticated || _id == null) return;
    final identityEpoch = _identityEpoch;
    final auth = _client.authenticationGeneration;
    final api = AppPrivateNetworkAccessApi(_client);
    final id = _id!;
    _mutating = true;
    notifyListeners();
    try {
      final next = await api.remove(id);
      if (!_identityCurrent(identityEpoch, auth)) return;
      _loadEpoch++;
      _loading = false;
      _view = next;
      _settled = true;
      _refusal = null;
      _changedOrigin = null;
    } catch (_) {
      if (!_identityCurrent(identityEpoch, auth)) return;
      rethrow;
    } finally {
      if (_identityCurrent(identityEpoch, auth)) {
        _mutating = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _identityEpoch++;
    _loadEpoch++;
    super.dispose();
  }
}
