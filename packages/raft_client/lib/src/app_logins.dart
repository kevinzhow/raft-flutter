import 'client.dart';
import 'wire_helpers.dart';

class AppLogin {
  const AppLogin({
    required this.id,
    required this.clientId,
    required this.name,
    required this.logoUrl,
    required this.scopes,
    required this.grantedAt,
  });
  final String id, clientId, name;
  final String? logoUrl;
  final List<String> scopes;
  final DateTime? grantedAt;

  static AppLogin? parse(Object? value) {
    if (value is! Map) return null;
    final clientId = nonEmpty(value['clientId']);
    if (clientId == null) return null;
    return AppLogin(
      id: str(value['id']) ?? clientId,
      clientId: clientId,
      name: textOf(value['name']),
      logoUrl: nonEmpty(value['logoUrl']),
      scopes: strList(value['scopes']),
      grantedAt: isoTime(value['grantedAt'])?.toLocal(),
    );
  }
}

extension RaftAppLogins on RaftClient {
  Future<List<AppLogin>> listAppLogins() async =>
      parseList(await get('/me/app-logins'), AppLogin.parse);

  Future<void> revokeAppLogin(String clientId) =>
      delete('/me/app-logins/${Uri.encodeComponent(clientId)}');
}
