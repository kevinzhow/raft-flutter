import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart' show RaftClient;
import 'package:raft_ui/raft_ui.dart' show RaftLinkScope;

import '../data/local_error_diagnostics.dart';
import '../data/workspace_cache.dart';
import 'desktop_window_exit.dart';
import '../features/custom_protocol_link.dart';
import '../data/workspace_controller.dart' show WorkspaceController;
import '../features/human_login.dart' show humanLoginFor;
import '../features/human_login_scope.dart';

import 'app_update.dart';
import 'display_folds.dart';
import 'local_network_access.dart';
import 'desktop_object_windows.dart';
import 'desktop_windows.dart';

/// Stable application services. Account and server state have their own owners.
@immutable
class AppServices {
  const AppServices.withUpdates(
    AppUpdateService update, {
    this.localNetwork = const LocalNetworkAccess(),
    this.desktopWindows,
  }) : appUpdate = update;

  /// Explicit opt-out for isolated component tests and previews.
  const AppServices.updatesDisabledForTestOrPreview({
    this.localNetwork = const LocalNetworkAccess(),
    this.desktopWindows,
  }) : appUpdate = null;

  final AppUpdateService? appUpdate;
  final LocalNetworkAccess localNetwork;
  final DesktopWindows? desktopWindows;
  bool get isSecondaryWindow => desktopWindows?.isChild == true;
}

/// Place above Navigator so routes, dialogs and overlays share the same values.
/// Service state is observed by its consumers, not by this inherited widget.
class AppServicesScope extends InheritedWidget {
  const AppServicesScope({
    super.key,
    required this.services,
    required super.child,
  });
  final AppServices services;

  static AppServices? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppServicesScope>()?.services;

  /// Reads stable services in initState and callbacks without subscribing.
  static AppServices? maybeReadOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppServicesScope>()?.services;

  static AppServices of(BuildContext context) {
    final services = maybeOf(context);
    if (services == null) {
      throw FlutterError(
        'AppServicesScope is missing. Install it above Navigator; '
        'tests and previews must explicitly declare disabled updates.',
      );
    }
    return services;
  }

  @override
  bool updateShouldNotify(AppServicesScope oldWidget) =>
      !identical(services.appUpdate, oldWidget.services.appUpdate) ||
      !identical(services.localNetwork, oldWidget.services.localNetwork) ||
      !identical(services.desktopWindows, oldWidget.services.desktopWindows);
}

/// The root may own the update service; borrowed roots and pages never release it.
class AppServicesHost extends StatefulWidget {
  const AppServicesHost({
    super.key,
    required this.services,
    this.ownsAppUpdate = false,
    this.session,
    this.onLogout,
    this.cache,
    this.navigatorKey,
    this.onNavigate,
    required this.child,
  });
  final AppServices services;
  final bool ownsAppUpdate;

  /// The signed-in session (null while signed out): what an artifact link
  /// opened from anywhere below uses for Login with Raft.
  final (RaftClient?, WorkspaceController?)? session;
  final Future<void> Function()? onLogout;
  final WorkspaceCache? cache;
  final GlobalKey<NavigatorState>? navigatorKey;

  /// Shows a location in this (the main) window when an object window asks
  /// (desktop_object_windows.dart). Without it those requests are refused.
  final Future<void> Function(Uri location)? onNavigate;
  final Widget child;

  @override
  State<AppServicesHost> createState() => _AppServicesHostState();
}

class _AppServicesHostState extends State<AppServicesHost>
    with WidgetsBindingObserver {
  final _retired = <AppUpdateService>{};
  bool _closing = false;
  Future<bool>? _preparingClose;
  void Function()? _unbindNavigation;

  @override
  void initState() {
    super.initState();
    _bindWindows();
    LocalErrorDiagnostics.shared
      ..platform = defaultTargetPlatform.name
      ..lifecycle(WidgetsBinding.instance.lifecycleState?.name ?? 'resumed');
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      LocalErrorDiagnostics.shared.lifecycle(state.name);

  @override
  void didUpdateWidget(AppServicesHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(
      oldWidget.services.desktopWindows,
      widget.services.desktopWindows,
    )) {
      _unbindNavigation?.call();
      _unbindNavigation = null;
    }
    _bindWindows();
    final previous = oldWidget.services.appUpdate;
    if (oldWidget.ownsAppUpdate &&
        previous != null &&
        !identical(previous, widget.services.appUpdate)) {
      _retired.add(previous);
      // Descendant consumers release their old listeners during this frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => _releaseRetired());
    }
    _retired.remove(widget.services.appUpdate);
  }

  void _bindWindows() {
    final windows = widget.services.desktopWindows;
    windows?.bind(
      widget.session?.$1,
      widget.session?.$2?.server?.id,
      onLogout: widget.onLogout,
      cache: widget.cache,
      prepareClose: _prepareClose,
      cancelClose: _cancelClose,
    );
    if (windows case final DesktopObjectWindowHost host) {
      _unbindNavigation = host.bindNavigation(widget.onNavigate);
    }
  }

  Future<bool> _prepareClose() {
    final existing = _preparingClose;
    if (existing != null) return existing;
    late final Future<bool> attempt;
    attempt = () async {
      if (widget.services.isSecondaryWindow) {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _closing = true);
      }
      final accepted = await saveDesktopWindow(
        widget.navigatorKey?.currentState?.overlay?.context ?? context,
        widget.session?.$2,
        child: widget.services.isSecondaryWindow,
        onFailure: () {
          if (identical(_preparingClose, attempt)) _cancelClose();
        },
      );
      if (!accepted && identical(_preparingClose, attempt)) {
        _preparingClose = null;
      }
      return accepted;
    }();
    return _preparingClose = attempt;
  }

  void _cancelClose() {
    _preparingClose = null;
    if (mounted) setState(() => _closing = false);
  }

  void _releaseRetired({bool keepCurrent = true}) {
    if (keepCurrent && mounted) _retired.remove(widget.services.appUpdate);
    final retired = _retired.toList();
    _retired.clear();
    for (final service in retired) {
      service.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => AppServicesScope(
    services: widget.services,
    // Every markdown host without a link handler of its own opens links the
    // way a message does (Web `MarkdownLink`).
    child: HumanLoginScope(
      api: humanLoginFor(widget.session?.$1, widget.session?.$2),
      child: IgnorePointer(
        ignoring: _closing,
        child: ExcludeFocus(
          excluding: _closing,
          child: RaftLinkScope(
            open: openMessageLink,
            // Directly above the app's RaftTextScaling: iOS folds until the
            // engine reports them (see display_folds.dart).
            child: RaftNativeDisplayFeatures(child: widget.child),
          ),
        ),
      ),
    ),
  );

  @override
  void dispose() {
    _unbindNavigation?.call();
    WidgetsBinding.instance.removeObserver(this);
    if (widget.ownsAppUpdate && widget.services.appUpdate != null) {
      _retired.add(widget.services.appUpdate!);
    }
    _releaseRetired(keepCurrent: false);
    super.dispose();
  }
}
