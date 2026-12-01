import 'client.dart';
import 'wire_helpers.dart';

class LegalVersions {
  const LegalVersions({
    required this.termsVersion,
    required this.privacyVersion,
  });
  static const current = LegalVersions(
    termsVersion: '2026-05-12',
    privacyVersion: '2026-10-14',
  );
  final String termsVersion, privacyVersion;

  static LegalVersions? fromError(Object? error) {
    final legal = error is RaftApiException
        ? asMap(error.details['legal'])
        : null;
    final terms = nonEmpty(legal?['termsVersion']);
    final privacy = nonEmpty(legal?['privacyVersion']);
    return terms != null && privacy != null
        ? LegalVersions(termsVersion: terms, privacyVersion: privacy)
        : null;
  }
}

bool isLegalAcceptanceRejection(Object? error) =>
    error is RaftApiException &&
    (error.message == 'LEGAL_ACCEPTANCE_REQUIRED' ||
        error.message == 'TERMS_CHANGED');
