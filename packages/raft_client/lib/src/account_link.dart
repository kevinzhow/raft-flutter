import 'client.dart';
import 'wire_helpers.dart';

const accountLinkProviders = {'google', 'github', 'apple'};

class AccountLinkContinuation {
  const AccountLinkContinuation({required this.token, required this.provider});
  final String token, provider;
}

class PendingAccountLink {
  const PendingAccountLink({
    required this.token,
    required this.provider,
    required this.email,
    required this.expiresAt,
    required this.passwordSignIn,
    required this.providers,
  });
  final String token, provider, email;
  final DateTime expiresAt;
  final bool passwordSignIn;
  final List<String> providers;

  AccountLinkContinuation get continuation =>
      AccountLinkContinuation(token: token, provider: provider);

  static final _tokenShape = RegExp(r'^[A-Za-z0-9_-]{16,512}$');

  static PendingAccountLink? fromError(Object? error) {
    if (error is! RaftApiException ||
        error.details['code'] != 'account_link_required') {
      return null;
    }
    final d = error.details;
    final token = str(d['pendingLinkToken']);
    final provider = oneOf(d['provider'], accountLinkProviders);
    final email = str(d['email']), expires = isoTime(d['expiresAt']);
    final methods = d['signInMethods'];
    if (token == null ||
        !_tokenShape.hasMatch(token) ||
        provider == null ||
        email == null ||
        expires == null ||
        methods is! Map) {
      return null;
    }
    final password = methods['password'], providers = methods['providers'];
    if (password is! bool ||
        providers is! List ||
        !providers.every(
          (p) => p is String && accountLinkProviders.contains(p),
        )) {
      return null;
    }
    return PendingAccountLink(
      token: token,
      provider: provider,
      email: email,
      expiresAt: expires,
      passwordSignIn: password,
      providers: List<String>.unmodifiable(providers.cast<String>()),
    );
  }
}

RaftApiException? accountLinkNotCompleted(
  Object? result,
  AccountLinkContinuation? link,
) {
  if (link == null ||
      result is Map && result['linkedProvider'] == link.provider) {
    return null;
  }
  return RaftApiException.response(
    'ACCOUNT_LINK_NOT_COMPLETED',
    body: const {
      'error': 'ACCOUNT_LINK_NOT_COMPLETED',
      'code': 'account_link_unconfirmed',
    },
  );
}
