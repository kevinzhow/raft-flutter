import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/personal_presentation.dart';
import '../data/raft_location.dart';
import '../data/raft_navigation_history.dart';
import '../data/rail_side_preference.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_navigation.dart';
import '../platform/app_services.dart';
import '../platform/native_notifications.dart';
import 'settings_link.dart';
import 'workspace_settings.dart';

export 'settings_link.dart' show clearWorkspaceSettingsCache;

class MobileSettingsSelection extends ChangeNotifier {
  MobileSettingsSelection(this.controller) : _value = read(controller) {
    controller.addListener(_changed);
  }
  final WorkspaceController controller;
  Object? _value;
  bool _disposed = false;

  static Object read(WorkspaceController controller) => (
    controller.client.generation,
    controller.client.user?.id,
    _json(controller.client.user?.json),
    controller.server?.id,
    controller.server?.string('role'),
    _json(controller.server?.json),
    controller.location.serverSlug,
    controller.location.settingsPath.join('\u0000'),
    SettingsLink.of(controller),
  );

  static String _json(Object? value) {
    try {
      return jsonEncode(value);
    } catch (_) {
      return '';
    }
  }

  void _changed() {
    if (_disposed) return;
    final next = read(controller);
    if (next == _value) return;
    _value = next;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    controller.removeListener(_changed);
    super.dispose();
  }
}

class MobileSettingsDirectPage extends StatefulWidget {
  const MobileSettingsDirectPage({
    super.key,
    required this.controller,
    required this.presentation,
    required this.buildPage,
    required this.active,
  });
  final WorkspaceController controller;
  final Listenable presentation;
  final Widget Function() buildPage;

  final bool Function() active;
  static int builds = 0;

  @override
  State<MobileSettingsDirectPage> createState() =>
      _MobileSettingsDirectPageState();
}

class _MobileSettingsDirectPageState extends State<MobileSettingsDirectPage> {
  late final MobileSettingsSelection selection = MobileSettingsSelection(
    widget.controller,
  );
  Widget? _leaf;

  @override
  void dispose() {
    selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([selection, widget.presentation]),
      builder: (context, _) {
        if (!widget.active()) return _leaf ?? const SizedBox.shrink();
        final next = widget.buildPage();
        if (!identical(next, _leaf)) {
          _leaf = next;
          MobileSettingsDirectPage.builds++;
        }
        return _leaf!;
      },
    );
  }
}

Widget workspaceSettingsSurface({
  required Object cacheKey,
  required WorkspaceController controller,
  required String? authority,
  required String scope,
  required int revision,
  required int hostRevision,
  required RaftAppearance appearance,
  required Future<void> Function(RaftAppearance) onAppearance,
  required PersonalPresentationStore presentation,
  required NativeNotificationService? notifications,
  required Future<void> Function() onLogout,
  required RailSideStore railSide,
  required bool providerEnabled,
  required bool bridgeEnabled,
  required bool labsEnabled,
  required bool wide,
  required bool Function() allowed,
  required void Function() dismiss,
}) {
  final tab = WorkspaceNavigation.settingsTab(
    controller.location.settingsPath.firstOrNull ?? 'account',
  );
  final inputs = (
    SettingsLink.of(controller),
    authority,
    scope,
    jsonEncode(controller.client.user?.json),
    jsonEncode(controller.server?.json),
    tab,
    controller.location.settingsPath.isEmpty,
    revision,
    appearance.mode,
    onAppearance,
    notifications,
    onLogout,
    presentation,
    railSide.side,
    providerEnabled,
    bridgeEnabled,
    labsEnabled,
    wide,
  );
  final cache = accountSettingsCacheOf(cacheKey);
  final Widget page;
  if (tab == 'account' && inputs == cache.inputs && cache.widget != null) {
    page = cache.widget!;
  } else {
    page = KeyedSubtree(
      key: const Key('workspace-account-settings'),
      child: Builder(
        builder: (serviceContext) => WorkspaceSettings(
          key: ValueKey(
            'workspace-account-settings-${controller.client.generation}-${controller.client.user?.id}-${controller.server?.id}-${controller.server?.string('role')}',
          ),
          controller: controller,
          initialTab: tab,
          appUpdate: AppServicesScope.of(serviceContext).appUpdate,
          appearance: appearance,
          onAppearance: (next) => onAppearance(next),
          presentation: presentation,
          notifications: notifications,
          onLogout: onLogout,
          mobileRoot: controller.location.settingsPath.isEmpty,
          link: SettingsLink.of(controller),
          openLocation: settingsLocationOpener(controller, allowed: allowed()),
          mobileResetRevision: revision + hostRevision,
          railSide: railSide,
          onMobileLocationChanged: (next) => _openSettingsTab(
            controller: controller,
            allowed: allowed(),
            dismiss: dismiss,
            tab: next,
          ),
          providerEnabled: providerEnabled,
          bridgeEnabled: bridgeEnabled,
          labsEnabled: labsEnabled,
        ),
      ),
    );
    cache.inputs = tab == 'account' ? inputs : null;
    cache.widget = tab == 'account' ? page : null;
  }
  return page;
}

void _openSettingsTab({
  required WorkspaceController controller,
  required bool allowed,
  required void Function() dismiss,
  required String? tab,
}) {
  if (!allowed) return;
  if (tab == null) {
    dismiss();
    return;
  }
  final current = controller.location;
  controller.navigation.navigate(
    RaftLocation.at(
      serverSlug: current.serverSlug,
      route: RaftRoute.settings,
      settingsPath: [WorkspaceNavigation.settingsRouteSlug(tab)],
    ),
    kind: RaftNavigationKind.push,
  );
  controller.notifyListeners();
}
