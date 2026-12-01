import 'account_link.dart';
import 'client.dart';
import 'wire_helpers.dart';

enum SecondFactorMethod {
  totp('totp'),
  passkey('passkey'),
  backupCode('backup_code');

  const SecondFactorMethod(this.wire);
  final String wire;
  static SecondFactorMethod? parse(Object? value) =>
      byWire(values, (m) => m.wire, value);
}

List<SecondFactorMethod> parseSecondFactorMethods(Object? value) =>
    parseList(value, SecondFactorMethod.parse);

({List<SecondFactorMethod> methods, bool passkeyUnsupported})
usableSecondFactorMethods(List<SecondFactorMethod> listed) => (
  methods: [
    for (final m in const [
      SecondFactorMethod.totp,
      SecondFactorMethod.backupCode,
    ])
      if (listed.contains(m)) m,
  ],
  passkeyUnsupported: listed.contains(SecondFactorMethod.passkey),
);

class SecondFactorChallenge {
  const SecondFactorChallenge({
    required this.challenge,
    required this.expiresAt,
    required this.methods,
    required this.recoveryReady,
    required this.maskedEmail,
  });
  final String challenge, maskedEmail;
  final DateTime expiresAt;
  final List<SecondFactorMethod> methods;
  final bool recoveryReady;

  static final _token = RegExp(r'^[A-Za-z0-9_-]{43}$');

  static SecondFactorChallenge? parse(Object? data) {
    if (data is! Map || data['secondFactorRequired'] != true) return null;
    final challenge = str(data['challenge']), masked = str(data['maskedEmail']);
    final expiresAt = isoTime(data['expiresAt']);
    if (challenge == null ||
        !_token.hasMatch(challenge) ||
        expiresAt == null ||
        masked == null) {
      return null;
    }
    final methods = data['methods'];
    return SecondFactorChallenge(
      challenge: challenge,
      expiresAt: expiresAt,
      methods: parseSecondFactorMethods(methods),
      recoveryReady: methods is List && methods.contains('recovery'),
      maskedEmail: masked,
    );
  }

  static SecondFactorChallenge? read(Object? data) {
    final challenge = parse(data);
    if (challenge == null &&
        data is Map &&
        data['secondFactorRequired'] == true) {
      throw const RaftApiException('Sign-in failed');
    }
    return challenge;
  }

  @override
  String toString() => 'SecondFactorChallenge(redacted)';
}

class SecondFactorRequired implements Exception {
  const SecondFactorRequired(
    this.challenge, {
    this.email,
    this.codeVerifier,
    this.link,
  });
  final SecondFactorChallenge challenge;
  final String? email, codeVerifier;
  final AccountLinkContinuation? link;
  @override
  String toString() => 'Two-step verification required';
}

class SecondFactorFailure {
  const SecondFactorFailure({
    this.status,
    this.code,
    this.lockedUntil,
    this.methods = const [],
  });
  final int? status;
  final String? code;
  final DateTime? lockedUntil;
  final List<SecondFactorMethod> methods;

  static SecondFactorFailure of(Object? error) {
    if (error is! RaftApiException) return const SecondFactorFailure();
    return SecondFactorFailure(
      status: error.status,
      code: str(error.details['code']),
      lockedUntil: isoTime(error.details['lockedUntil']),
      methods: parseSecondFactorMethods(error.details['methods']),
    );
  }
}

List<SecondFactorMethod>? stepUpRequiredMethods(Object? error) {
  final failure = SecondFactorFailure.of(error);
  return failure.status == 403 &&
          failure.code == 'second_factor_step_up_required'
      ? failure.methods
      : null;
}

String normalizeSecondFactorCode(String value) =>
    value.replaceAll(RegExp(r'\s+'), '');
