import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/workspace_controller.dart';
import '../platform/content_links.dart';
import 'channel_side_web_preview.dart';
import 'private_route_guard.dart' show channelSearchPageAuthority;

/// The App installed on this Server a link is to (Web `installedAppFor`):
/// the origin it is on, and the App's registered icon, or null.
typedef InstalledApp = ({String origin, String? iconUrl});

const _loopbackHosts = {'localhost', '127.0.0.1', '::1'};

/// One read of GET /integrations/app-origins (Web `installedApps.ts`): the
/// origins of the Apps installed on this Server the viewer can use, and the
/// icon of each that has one.
@immutable
class InstalledAppOrigins {
  const InstalledAppOrigins._(this._origins, this._icons, this._loopback);

  static const none = InstalledAppOrigins._({}, {}, false);

  /// The server's answer, as Web reads it: the origins that are strings, and
  /// for each the icon that is a non-empty string, resolved against [raft],
  /// the origin Raft is served from. http is an App's only on loopback, and
  /// only while [raft] is on loopback too (a local stack).
  factory InstalledAppOrigins.parse(Object? data, {required Uri raft}) {
    if (data is! Map) return none;
    final origins = switch (data['origins']) {
      final List<Object?> list => list.whereType<String>().toSet(),
      _ => <String>{},
    };
    final icons = data['icons'];
    return InstalledAppOrigins._(origins, {
      if (icons is Map)
        for (final origin in origins)
          if (_iconUrl(raft, icons[origin]) case final String icon)
            origin: icon,
    }, _loopbackHosts.contains(raft.host));
  }

  static String? _iconUrl(Uri raft, Object? icon) {
    final url = icon is String && icon.isNotEmpty ? Uri.tryParse(icon) : null;
    if (url == null) return null;
    final resolved = raft.resolveUri(url);
    return resolved.isScheme('https') || resolved.isScheme('http')
        ? resolved.toString()
        : null;
  }

  final Set<String> _origins;
  final Map<String, String> _icons;
  final bool _loopback;

  /// The App [href] is a link to: its origin is exactly one of the App
  /// origins (no subdomain, no path prefix), https (http on loopback only as
  /// [InstalledAppOrigins.parse] says), and it carries no credentials.
  InstalledApp? appFor(String href) {
    if (_origins.isEmpty) return null;
    final url = Uri.tryParse(href);
    if (url == null || url.host.isEmpty || url.userInfo.isNotEmpty) {
      return null;
    }
    final scheme =
        url.scheme == 'https' ||
        url.scheme == 'http' && _loopback && _loopbackHosts.contains(url.host);
    if (!scheme || !_origins.contains(url.origin)) return null;
    return (origin: url.origin, iconUrl: _icons[url.origin]);
  }
}

/// The installed Apps of the Server on screen, whose links open as their
/// App's tab in the desktop browser (Web `useInstalledAppsStore`,
/// `loadInstalledApps`). Read only where the desktop browser is, again on a
/// Server switch, and when the app comes back after [refreshAfter]. A failed
/// read keeps what was there (none, for a new Server).
class InstalledApps extends ValueNotifier<InstalledAppOrigins> {
  InstalledApps._(this._workspace)
    : _authority = channelSearchPageAuthority(_workspace),
      super(InstalledAppOrigins.none) {
    _workspace.addListener(_changed);
    _availability = WebPreviewStore.of(_workspace).availabilityChanges
      ..addListener(_changed);
    _workspace.resumes.addListener(_resumed);
    _changed();
  }

  static final _owners = Expando<InstalledApps>();

  static InstalledApps of(WorkspaceController w) {
    final existing = _owners[w];
    if (existing != null) return existing;
    final created = _owners[w] = InstalledApps._(w);
    w.services.disposeWithSession(created.dispose);
    return created;
  }

  static const refreshAfter = Duration(minutes: 1);

  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  final WorkspaceController _workspace;
  late final Listenable _availability;

  /// Everything that can change which App [InstalledAppOrigins.appFor]
  /// answers: this read, and what decides whether it happens at all (the side
  /// flags and VoiceOver). A widget that draws by an App link subscribes to
  /// this one object, so a flag or an origin that lands after it was drawn
  /// still reaches it (#805 B3, Web `useInstalledAppFor`). Merged once, as
  /// [WebPreviewStore.availabilityChanges] is: a fresh `Listenable.merge` per
  /// build detaches and reattaches every listener on each rebuild.
  late final Listenable appForChanges = Listenable.merge([_availability, this]);

  String _authority;
  String? _asked;
  DateTime? _readAt;
  int _ticket = 0;

  void _changed() {
    final authority = channelSearchPageAuthority(_workspace);
    if (authority != _authority) {
      _authority = authority;
      _asked = null;
      _readAt = null;
      _ticket++;
      value = InstalledAppOrigins.none;
    }
    if (_asked != authority) _read();
  }

  void _resumed() {
    final at = _readAt;
    if (at == null || now().difference(at) >= refreshAfter) _read();
  }

  void _read() {
    if (!desktopBrowserAvailable(_workspace) || _workspace.server == null) {
      return;
    }
    final authority = _authority, ticket = ++_ticket, at = now();
    _asked = authority;
    _readAt = at;
    unawaited(() async {
      try {
        final data = await _workspace.client.get('/integrations/app-origins');
        if (ticket != _ticket) return;
        value = InstalledAppOrigins.parse(
          data,
          raft: ContentLinks.originFor(_workspace.client.origin),
        );
      } catch (_) {
        // The next resume asks again.
        if (identical(_readAt, at)) _readAt = null;
      }
    }());
  }

  @override
  void dispose() {
    _ticket++;
    _workspace.removeListener(_changed);
    _availability.removeListener(_changed);
    _workspace.resumes.removeListener(_resumed);
    super.dispose();
  }
}
