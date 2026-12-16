import 'workspace_panes.dart';

/// Web pageIdentity.ts. Only usable registrations from the current authority
/// may populate this map; a caller's clientId never authenticates a URL.
class PageObjects {
  PageObjects({bool desktop = false, bool Function()? desktopAvailable})
    : _desktop = desktopAvailable ?? (() => desktop);
  final bool Function() _desktop;
  bool get desktop => _desktop();
  final apps = <String, ({String clientId, String startUrl})>{};
  final shownInMain = <String>{};

  static String? normalize(String? href) {
    final uri = href == null ? null : Uri.tryParse(href);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri
        .replace(path: uri.path.isEmpty ? '/' : uri.path, fragment: '')
        .toString()
        .split('#')
        .first;
  }

  String? key(ObjectRef ref) {
    final raw = ref.fields['url'];
    if (raw != null && raw is! String) return null;
    final href = raw as String?;
    final url = normalize(href);
    if (desktop) {
      if (url != null) {
        final app = apps[Uri.parse(url).origin];
        if (app != null && app.clientId.isNotEmpty) {
          return 'app:${app.clientId.toLowerCase()}';
        }
      } else if (href == null || href.isEmpty) {
        final app = ref.fields['app'];
        if (app is Map &&
            app['clientId'] is String &&
            (app['clientId'] as String).isNotEmpty) {
          return 'app:${(app['clientId'] as String).toLowerCase()}';
        }
      }
    }
    return url == null ? null : 'url:$url';
  }

  TabPlacement placement(ObjectRef ref, String source, bool openInBrowser) {
    if (!desktop || openInBrowser) return TabPlacement.elsewhere;
    final identity = key(ref);
    if (identity != null &&
        identity.startsWith('app:') &&
        (source == 'rail' || shownInMain.contains(identity.substring(4)))) {
      return TabPlacement.main;
    }
    return TabPlacement.tab;
  }
}
