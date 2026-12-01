import 'client.dart';
import 'wire_helpers.dart';

class SecondFactorStatus {
  const SecondFactorStatus({
    required this.enabled,
    required this.totp,
    required this.passkeys,
    required this.backupCodesRemaining,
    this.sessionVerified,
  });
  final bool enabled, totp;
  final int passkeys, backupCodesRemaining;
  final bool? sessionVerified;

  static SecondFactorStatus parse(Object? data) {
    final body = data is Map ? data : const {};
    final methods = body['methods'] is Map ? body['methods'] as Map : const {};
    return SecondFactorStatus(
      enabled: body['enabled'] == true,
      totp: methods['totp'] == true,
      passkeys: countOf(methods['passkeys']),
      backupCodesRemaining: countOf(methods['backupCodesRemaining']),
      sessionVerified: flagOf(body['sessionVerified']),
    );
  }
}

const backupCodeSetSize = 10;
const lowBackupCodes = 3;

class StepUpAnswer {
  const StepUpAnswer.code(String this.code) : backupCode = null;
  const StepUpAnswer.backupCode(String this.backupCode) : code = null;
  final String? code, backupCode;
  Map<String, String> get body => {
    if (code != null) 'code': code!,
    if (backupCode != null) 'backupCode': backupCode!,
  };
}

class TotpSetup {
  const TotpSetup(this.secret, this.otpauthUri);
  final String secret, otpauthUri;
  @override
  String toString() => 'TotpSetup(redacted)';
}

class PasskeySummary {
  const PasskeySummary({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.lastUsedAt,
    required this.synced,
  });
  final String id, name;
  final DateTime createdAt;
  final DateTime? lastUsedAt;
  final bool synced;

  static PasskeySummary? parse(Object? value) {
    if (value is! Map) return null;
    final id = str(value['id']), name = str(value['name']);
    final createdAt = isoTime(value['createdAt']);
    if (id == null || name == null || createdAt == null) return null;
    return PasskeySummary(
      id: id,
      name: name,
      createdAt: createdAt,
      lastUsedAt: isoTime(value['lastUsedAt']),
      synced: value['synced'] == true,
    );
  }
}

class SecondFactorRecovery {
  const SecondFactorRecovery({
    required this.ready,
    required this.requestedAt,
    required this.eligibleAt,
    required this.expiresAt,
    required this.setPasswordFirst,
  });
  final bool ready, setPasswordFirst;
  final DateTime requestedAt, eligibleAt, expiresAt;

  static SecondFactorRecovery? parse(Object? value) {
    if (value is! Map) return null;
    final status = value['status'];
    if (status != 'waiting' && status != 'ready') return null;
    final requested = isoTime(value['requestedAt']);
    final eligible = isoTime(value['eligibleAt']);
    final expires = isoTime(value['expiresAt']);
    if (requested == null || eligible == null || expires == null) return null;
    return SecondFactorRecovery(
      ready: status == 'ready',
      requestedAt: requested,
      eligibleAt: eligible,
      expiresAt: expires,
      setPasswordFirst: value['firstFactorRequired'] == 'set_password',
    );
  }
}

const _base = '/auth/second-factor';

extension SecondFactorManagement on RaftClient {
  Future<SecondFactorStatus> secondFactorStatus() async =>
      SecondFactorStatus.parse(await get('$_base/status'));

  Future<TotpSetup> startTotpSetup() async {
    final data = await post('$_base/totp/setup', data: const {});
    final body = data is Map ? data : const {};
    final secret = str(body['secret']), uri = str(body['otpauthUri']);
    if (secret == null || uri == null) {
      throw const RaftApiException('Something went wrong');
    }
    return TotpSetup(secret, uri);
  }

  Future<List<String>> enableSecondFactor(String code) async =>
      _codes(await post('$_base/enable', data: {'code': code}));

  Future<void> disableSecondFactor(StepUpAnswer answer) =>
      post('$_base/disable', data: answer.body);

  Future<List<String>> regenerateBackupCodes(String code) async => _codes(
    await post('$_base/backup-codes/regenerate', data: {'code': code}),
  );

  Future<void> reauthenticateWithPassword(String password) =>
      post('$_base/reauth/password', data: {'password': password});

  Future<List<PasskeySummary>> listPasskeys() async {
    final data = await get('$_base/passkeys');
    return parseList(
      data is Map ? data['passkeys'] : null,
      PasskeySummary.parse,
    );
  }

  Future<PasskeySummary?> renamePasskey(String id, String name) async {
    final data = await patch(
      '$_base/passkeys/${Uri.encodeComponent(id)}',
      data: {'name': name},
    );
    return PasskeySummary.parse(data is Map ? data['passkey'] : null);
  }

  Future<void> removePasskey(String id, {StepUpAnswer? answer}) => delete(
    '$_base/passkeys/${Uri.encodeComponent(id)}',
    data: answer?.body ?? const <String, String>{},
  );

  Future<void> requestSecondFactorRecovery(String email) => request(
    'POST',
    '$_base/recovery',
    data: {'email': email.trim()},
    authorized: false,
  );

  Future<SecondFactorRecovery?> secondFactorRecovery() async {
    final data = await get('$_base/recovery');
    return SecondFactorRecovery.parse(data is Map ? data['recovery'] : null);
  }

  Future<void> cancelSecondFactorRecovery() => delete('$_base/recovery');
}

List<String> _codes(Object? data) {
  final codes = data is Map ? data['backupCodes'] : null;
  if (codes is! List || codes.any((c) => c is! String)) {
    throw const RaftApiException('Something went wrong');
  }
  return codes.cast<String>();
}
