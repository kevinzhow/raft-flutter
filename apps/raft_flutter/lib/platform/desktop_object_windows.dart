// Object windows (Web 1.45 features/objectWindows/objectWindowStore.ts,
// objectWindowFocusWiring.ts): a Chat or a Thread in a desktop window of its
// own. Each is a child engine of the primary's DesktopSessionBroker, like a
// server window: same session authority, sign-out, exit and close
// reconciliation. Unlike a server window it is bound to one object of one
// server, opens at that object's location and never switches servers.
import 'package:flutter/widgets.dart';

/// Web MAX_OBJECT_WINDOWS (objectWindowStore.ts:32). Server windows are not
/// counted and keep their own one-window-per-server rule.
const maxObjectWindows = 8;

enum ObjectWindowKind { chat, thread }

/// Why [DesktopObjectWindowHost.openObject] stopped: a new window, the
/// object's live window raised, [maxObjectWindows] reached, no object windows
/// in this state (signed out, exiting, no draft database), or the request or
/// its window creation failed.
enum ObjectWindowOpenResult { opened, raised, limit, disabled, failed }

/// A local workspace path `/s/<slug>/...` naming something on that server:
/// no scheme, authority or fragment, no empty or dot segments.
bool isServerLocation(Uri location, {String? slug, int minSegments = 2}) {
  final parts = location.pathSegments;
  return !location.hasScheme &&
      !location.hasAuthority &&
      !location.hasFragment &&
      location.path.startsWith('/') &&
      parts.length >= minSegments &&
      parts.first == 's' &&
      (slug == null || parts[1] == slug) &&
      !parts.any((part) => part.isEmpty || part == '.' || part == '..');
}

/// What an object window shows. Its route carries no credentials: the
/// session arrives only over the window's paired broker channel.
@immutable
class ObjectWindowRoute {
  const ObjectWindowRoute({
    required this.kind,
    required this.key,
    required this.location,
  });

  final ObjectWindowKind kind;

  /// The object's identity within [kind] (a channel id, or a thread's
  /// `parentChannelId:parentMessageId`).
  final String key;

  /// Where the window opens, always inside its own server.
  final Uri location;

  /// The location is an object inside the server [slug].
  bool within(String slug) =>
      key.isNotEmpty && isServerLocation(location, slug: slug, minSegments: 3);

  Map<String, String> toJson() => {
    'kind': kind.name,
    'key': key,
    'location': '$location',
  };

  /// Exactly `{kind, key, location}` with the location inside [slug].
  static ObjectWindowRoute parse(Object? value, String slug) {
    if (value is! Map ||
        value.length != 3 ||
        value['key'] is! String ||
        value['location'] is! String) {
      throw const FormatException();
    }
    final kind = ObjectWindowKind.values
        .where((kind) => kind.name == value['kind'])
        .singleOrNull;
    final location = Uri.tryParse(value['location']);
    if (kind == null || location == null) throw const FormatException();
    final route = ObjectWindowRoute(
      kind: kind,
      key: value['key'],
      location: location,
    );
    if (!route.within(slug)) throw const FormatException();
    return route;
  }
}

/// A child engine's start arguments: v1 `{v, binding, server, slug}` for a
/// server window, v2 adds `object` for an object window. Nothing else.
typedef DesktopWindowRoute = ({
  String binding,
  String server,
  String slug,
  ObjectWindowRoute? object,
});

Map<String, Object> desktopWindowArguments(
  String binding,
  String server,
  String slug, [
  ObjectWindowRoute? object,
]) => {
  'v': object == null ? 1 : 2,
  'binding': binding,
  'server': server,
  'slug': slug,
  'object': ?object?.toJson(),
};

/// Parses [desktopWindowArguments]; anything else is a [FormatException].
DesktopWindowRoute parseDesktopWindowRoute(Object? value) {
  if (value is! Map ||
      value['binding'] is! String ||
      value['server'] is! String ||
      value['slug'] is! String ||
      value.length != (value['v'] == 2 ? 5 : 4) ||
      (value['v'] != 1 && value['v'] != 2)) {
    throw const FormatException();
  }
  final String slug = value['slug'];
  return (
    binding: value['binding'],
    server: value['server'],
    slug: slug,
    object: value['v'] == 2
        ? ObjectWindowRoute.parse(value['object'], slug)
        : null,
  );
}

/// An open request from the primary window. [opener] is where focus goes
/// back when the window closes; it is held weakly.
class ObjectWindowRequest {
  const ObjectWindowRequest({
    required this.serverId,
    required this.slug,
    required this.kind,
    required this.key,
    required this.location,
    this.opener,
  });

  final String serverId, slug, key;
  final ObjectWindowKind kind;
  final Uri location;
  final FocusNode? opener;

  ObjectWindowRoute get route =>
      ObjectWindowRoute(kind: kind, key: key, location: location);

  /// One window per object (Web keyed opens, scoped by kind).
  (String, ObjectWindowKind, String) get identity => (serverId, kind, key);
}

/// The primary engine's object windows (DesktopSessionBroker).
abstract interface class DesktopObjectWindowHost {
  /// Raises the object's live window (even at the limit), joins an open in
  /// flight for it, refuses past [maxObjectWindows], or opens a new window.
  Future<ObjectWindowOpenResult> openObject(ObjectWindowRequest request);

  /// Shows a location in the main window for an object window's
  /// "Open in main window" and its own-app links (AppServicesHost.onNavigate).
  /// The returned unbind clears this binding only while it is still current.
  void Function() bindNavigation(
    Future<void> Function(Uri location)? onNavigate,
  );
}

/// An object window's own engine.
abstract interface class DesktopObjectWindow {
  ObjectWindowRoute get object;

  /// Shows [location] in the main window and raises it; this window stays.
  Future<void> navigateMain(Uri location);

  /// Saves this window, shows [location] in the main window, raises it and
  /// closes this window. False when this window's save was refused.
  Future<bool> openInMain(Uri location);

  /// Closes this window by itself, as the main window closes it (no save,
  /// nothing shown in the main window): its server is no longer this
  /// account's.
  Future<void> close();
}

/// Web restoreOpenerFocus (objectWindowFocusWiring.ts): the person (or the
/// system) closed an object window, so its opener gets focus back if it is
/// still in the tree and focus in this (the primary) window was lost. The
/// window is never raised: the system decides which window comes forward,
/// and the focus waits there. Dispose, sign-out, exit and Open in main
/// window close windows without it.
///
/// While this engine is inactive (Linux and Windows while another window has
/// focus; macOS only while another app is active) Flutter parks its focus
/// and restores it on resume, so the opener only takes what is left then.
/// One return waits at a time: the window closed last decides.
class ObjectWindowFocusReturn {
  AppLifecycleListener? _waiting;

  void closed(WeakReference<FocusNode>? opener) {
    cancel();
    if (opener?.target == null) return;
    final binding = WidgetsBinding.instance;
    final state = binding.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) {
      _focusIfLost(opener!.target);
      return;
    }
    _waiting = AppLifecycleListener(
      binding: binding,
      onResume: () {
        cancel();
        _focusIfLost(opener!.target);
      },
    );
  }

  void cancel() {
    _waiting?.dispose();
    _waiting = null;
  }
}

void _focusIfLost(FocusNode? opener) {
  // A resume or another request may still be pending (FocusManager applies
  // them in a microtask): what it restores is not lost focus.
  FocusManager.instance.applyFocusChangesIfNeeded();
  if (opener == null ||
      opener.context?.mounted != true ||
      opener.parent == null ||
      !opener.canRequestFocus) {
    return;
  }
  final focused = FocusManager.instance.primaryFocus;
  // Lost: nothing focused, or only a scope around the opener (Web: the
  // document body). A modal's own scope is not around the opener.
  if (focused != null &&
      (focused is! FocusScopeNode || !opener.ancestors.contains(focused))) {
    return;
  }
  opener.requestFocus();
}
