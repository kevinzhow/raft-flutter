import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import 'computer_setup_commands.dart';

const _path = '/computer-pairings';

/// The current request shown for this window. A newer status may renew its
/// approval ticket while the person reads the same request.
class ComputerPairingReview {
  const ComputerPairingReview._({
    required this.code,
    required this.computer,
    required this.platform,
    required this.migrates,
    required this.requestedAt,
    required this.source,
    required this.clientName,
    required this.pairingRef,
    required this.ticket,
  });

  final String code, platform, pairingRef, ticket;
  final String? computer, source, clientName;
  final DateTime requestedAt;
  final bool migrates;

  static ComputerPairingReview? parse(Object? body, String ref) {
    if (body
        case {
          'userCode': final String code,
          'approvalTicket': final String ticket,
          'requestedAt': final String time,
          'grant': final Map grant,
          'requester': final Map requester,
          'clientName': final Object? clientName,
        }
        when _userCode.hasMatch(code) && ticket.isNotEmpty) {
      final requestedAt = DateTime.tryParse(time);
      final kind = grant['kind'];
      final computer = _name(grant['machineName']);
      final hostname = _name(grant['hostname']);
      if (requestedAt != null &&
          (kind == 'computer_attach' || kind == 'computer_migrate')) {
        return ComputerPairingReview._(
          code: code,
          computer: _name(
            [
              ?computer,
              if (hostname != null && hostname != computer) hostname,
            ].join(' · '),
          ),
          platform: _name(grant['os']) ?? '',
          migrates: kind == 'computer_migrate',
          requestedAt: requestedAt,
          source: _name(
            [
              _name(requester['location']),
              _name(requester['ip']),
            ].nonNulls.join(' · '),
          ),
          clientName: _name(clientName),
          pairingRef: ref,
          ticket: ticket,
        );
      }
    }
    return null;
  }

  static final _userCode = RegExp(r'^[A-Z0-9]{4}-[A-Z0-9]{4}$');
  static String? _name(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  bool sameRequest(ComputerPairingReview other) =>
      pairingRef == other.pairingRef &&
      code == other.code &&
      requestedAt == other.requestedAt;
}

typedef _Pairing = ({String id, String ref});

/// One Add Computer window's server-issued pairing. The raw id is used
/// in request bodies and the command only. All acceptance is fenced to the
/// window and the original authenticated account.
class ComputerPairing extends ChangeNotifier {
  ComputerPairing(this.client, this.serverId, {required this.accepts})
    : _authentication = client.authenticationGeneration,
      _user = client.user?.id;

  final RaftClient client;
  final String serverId;
  final bool Function() accepts;
  final int _authentication;
  final String? _user;
  _Pairing? _pairing;
  ComputerPairingReview? _review;
  // ignore: raft_lints/avoid_imperative_notice_state -- One code for the pairing's already-attached status; cleared when a new pairing starts.
  ({String? id, String? name})? _alreadyAttached;
  RaftForegroundPeriodic? _poll, _renew;
  StreamSubscription<RaftEvent>? _events;
  bool _closed = false, _reading = false, _readAgain = false, _conflict = false;
  bool? _approvedMigration;

  bool get _ownsAccount =>
      _user != null &&
      client.user?.id == _user &&
      client.authenticationGeneration == _authentication;
  bool get _available => !_closed && accepts() && _ownsAccount;
  bool get conflict => _conflict;
  bool? get approvedMigration => _approvedMigration;
  String? get commandId => _available ? _pairing?.id : null;
  ComputerPairingReview? get review => _available ? _review : null;

  /// Web `alreadyAttached` (#171): the command ran on a Computer already
  /// attached to this server; `id` is that Computer, its name may be gone
  /// with it. Kept after the flow closes so the dialog can say so.
  ({String? id, String? name})? get alreadyAttached => _alreadyAttached;

  Future<dynamic> _post(String path, Map<String, Object?> data) =>
      client.requestForAccount('POST', path, data: data, waitOut429: false);

  Future<void> start() async {
    if (!_available) return;
    final dynamic body;
    try {
      body = await _post('/servers/${Uri.encodeComponent(serverId)}$_path', {
        'channel': 'main',
      });
    } catch (_) {
      // Older coordinators, disabled device login, or an install channel that
      // lacks --pair all keep the usual command and terminal login.
      return;
    }
    if (body
        case {
          'pairingId': final String id,
          'pairingRef': final String ref,
          'serverId': final String owner,
          'expiresAt': final String expiry,
        }
        when isComputerPairingId(id) &&
            ref.isNotEmpty &&
            owner == serverId.toLowerCase() &&
            DateTime.tryParse(expiry) != null) {
      if (!_available) {
        unawaited(_cancel(id));
        return;
      }
      _pairing = (id: id, ref: ref);
      _alreadyAttached = null;
      _events ??= client.events.listen(_onEvent);
      _poll ??= RaftForegroundPeriodic(const Duration(seconds: 10), readStatus);
      _renew ??= RaftForegroundPeriodic(
        const Duration(minutes: 5),
        () => unawaited(_renewPairing()),
      );
      notifyListeners();
      readStatus();
    }
  }

  void _onEvent(RaftEvent event) {
    final active = _pairing;
    if (!_available || active == null) return;
    if (event.name == 'connected') {
      readStatus();
      return;
    }
    final data = event.payload;
    if (data is! Map || data['pairingRef'] != active.ref) return;
    if (event.name == 'computer_pairing:voided' &&
        data['reason'] == 'conflict') {
      _replace(active, conflict: true);
    } else if (event.name == 'computer_pairing:requested' ||
        event.name == 'computer_pairing:already_attached' ||
        event.name == 'computer_pairing:voided') {
      readStatus();
    }
  }

  void readStatus() {
    final active = _pairing;
    if (!_available || active == null) return;
    if (_reading) {
      _readAgain = true;
      return;
    }
    unawaited(_readStatus(active));
  }

  Future<void> _readStatus(_Pairing active) async {
    _reading = true;
    try {
      final body = await _post('$_path/status', {'pairingId': active.id});
      if (!_current(active) ||
          body is! Map ||
          body['pairingRef'] != active.ref ||
          body['serverId'] != serverId.toLowerCase()) {
        return;
      }
      switch (body['state']) {
        case 'requested':
          final next = ComputerPairingReview.parse(body['request'], active.ref);
          if (next == null && _review == null) return;
          if (next != null) _conflict = false;
          _review = next;
          notifyListeners();
        case 'waiting' when _review != null:
          _review = null;
          notifyListeners();
        case 'conflict':
          _replace(active, conflict: true);
        case 'already_attached':
          final machine = body['machine'];
          _alreadyAttached = switch (machine) {
            {'id': final String id} => (
              id: id,
              name: switch (machine['name']) {
                final String name when name.trim().isNotEmpty => name.trim(),
                _ => null,
              },
            ),
            _ => (id: null, name: null),
          };
          close(cancel: false);
        case 'approved':
          _approvedMigration = _review?.migrates ?? false;
          close(cancel: false);
        case 'voided' || 'denied' || 'expired':
          _replace(active);
      }
    } catch (error) {
      _recover(active, error);
    } finally {
      _reading = false;
      if (_readAgain) {
        _readAgain = false;
        readStatus();
      }
    }
  }

  Future<void> _renewPairing() async {
    final active = _pairing;
    if (!_available || active == null) return;
    try {
      await _post('$_path/renew', {'pairingId': active.id});
    } catch (error) {
      _recover(active, error);
    }
  }

  void _recover(_Pairing active, Object error) {
    if (!_current(active)) return;
    final code = error is RaftApiException ? error.code : null;
    switch (code) {
      case 'computer_pairing_conflict':
        _replace(active, conflict: true);
      case 'computer_pairing_ended' ||
          'computer_pairing_not_found' ||
          'computer_pairing_unavailable':
        _replace(active);
      case 'device_login_disabled':
        close(cancel: false);
      case null when error is RaftApiException && error.status == 404:
        close(cancel: false);
    }
  }

  bool _current(_Pairing active) => _available && _pairing == active;

  void _replace(_Pairing active, {bool conflict = false}) {
    if (!_current(active)) return;
    _pairing = null;
    _review = null;
    _alreadyAttached = null;
    _conflict = _conflict || conflict;
    notifyListeners();
    unawaited(start());
  }

  Future<void> answer(
    ComputerPairingReview shown, {
    required bool approve,
  }) async {
    final active = _pairing;
    final latest = review;
    if (active == null || latest == null || !shown.sameRequest(latest)) {
      return;
    }
    try {
      final result = await _post('$_path/approve', {
        'pairingId': active.id,
        'approve': approve,
        if (approve) 'approvalTicket': latest.ticket,
      });
      if (!_current(active)) return;
      if (result is! Map ||
          result['ok'] != true ||
          result['action'] != (approve ? 'approved' : 'denied')) {
        throw const RaftApiException('Could not update computer setup.');
      }
      if (approve) {
        _approvedMigration = latest.migrates;
        close(cancel: false);
      } else {
        _replace(active);
      }
    } catch (error) {
      _recover(active, error);
      if (_current(active)) rethrow;
    }
  }

  Future<void> _cancel(String pairingId) async {
    if (!_ownsAccount || !client.signedIn) return;
    try {
      await _post('$_path/cancel', {'pairingId': pairingId});
    } catch (_) {
      // The coordinator also ends these on sign-out or expiry.
    }
  }

  void close({bool cancel = true}) {
    if (_closed) return;
    _release(cancel: cancel);
    notifyListeners();
  }

  void _release({bool cancel = true}) {
    _closed = true;
    final active = _pairing;
    _pairing = null;
    _review = null;
    _poll?.dispose();
    _renew?.dispose();
    unawaited(_events?.cancel());
    if (cancel && active != null) unawaited(_cancel(active.id));
  }

  @override
  void dispose() {
    if (!_closed) _release();
    super.dispose();
  }
}
