import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/display_language_preferences.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_cache.dart';
import '../platform/app_services.dart';
import '../platform/desktop_object_windows.dart';
import '../platform/app_window.dart';
import 'app_root_router.dart';
import 'app_theme.dart';
import 'chat_object_window.dart' show showObjectWindowLocation;
import 'workspace_host_scope.dart';
import '../platform/desktop_title_bar.dart';
import '../platform/keyboard_inset_guard.dart';
import 'display_language_follower.dart';
import 'composer_send_key_setting.dart';
import '../platform/system_bars.dart';
import 'private_app_invite.dart';
import 'download_notices.dart';
import 'mcp_legacy_write_retired_host.dart';

/// Shared application viewport scopes. Navigation, account and update-service
/// ownership stay above this presentation-only composition in the app root;
/// the one owner here is [AttachmentDownloadsHost] (downloads no workspace
/// holds, which must outlive every page below it).
Widget buildAppViewport({
  required GlobalKey screenshotKey,
  required WorkspaceController? workspace,
  required bool integrated,
  required String coordinator,
  required Future<void> Function(Uri) openLocation,
  required Widget child,
}) => RaftTextScaling(
  child: RepaintBoundary(
    key: screenshotKey,
    child: DesktopTitleBar(
      integrated: integrated,
      workspace: workspace,
      child: RaftTooltipProvider(
        delay: const Duration(milliseconds: 600),
        child: RaftViewportBreakpointScope(
          // Resolves the theme's font combinations once the app is idle.
          child: RaftFontWarmUpScope(
            child: RaftSystemBars(
              child: RaftErrorScope(
                format: raftAppErrorFormatter,
                child: RaftToastHost(
                  child: KeyboardInsetGuard(
                    imeVisible: platformImeVisibility,
                    child: AttachmentDownloadsHost(
                      child: McpLegacyWriteRetiredHost(
                        workspace: workspace,
                        openLocation: openLocation,
                        child: PrivateAppInviteScope(
                          coordinator: coordinator,
                          onOpen: openLocation,
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

/// Application presentation composition. Root retains account, routing and
/// service authority; the existing service host owns its window lifecycle.
/// This function adds no Element or state layer around the prior widget tree.
Widget buildRaftApplication({
  required RaftAppRouter router,
  required RouteInformationProvider routeInformation,
  required RaftAppearance appearance,
  required Locale locale,
  required AppServices services,
  required bool ownsAppUpdate,
  required (RaftClient?, WorkspaceController?) session,
  required Future<void> Function() onLogout,
  required WorkspaceCache? cache,
  required GlobalKey screenshotKey,
  required bool showServerSelector,
  required String coordinator,
  required Future<void> Function(Uri) openLocation,
}) {
  final workspace = session.$2;
  followDisplayLanguage(locale);
  final textLocale = WidgetsBinding.instance.platformDispatcher.locale;
  ThemeData themed({bool dark = false}) => raftAppTheme(
    dark: dark,
    appearance: appearance,
    locale: locale,
    textLocale: textLocale,
  );
  return MaterialApp.router(
    title: 'Rafft',
    routerDelegate: router,
    routeInformationParser: const RaftAppRouteParser(),
    routeInformationProvider: routeInformation,
    locale: locale,
    supportedLocales: supportedDisplayLocales,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, child) => RaftTapSlopHost(
      // Small controls everywhere get their full 48 px touch area.
      enabled: RaftInteraction.of(context).touch,
      child: router.withHoverDismiss(
        RaftHoverScope.forPlatform(
          child: AppWindowCommands(
            navigatorKey: router.navigatorKey,
            openSection: workspace?.setSection,
            child: AppServicesHost(
              services: services,
              ownsAppUpdate: ownsAppUpdate,
              session: session,
              onLogout: onLogout,
              cache: cache,
              navigatorKey: router.navigatorKey,
              // An object window shows its own-app links here
              // (desktop_object_windows.dart, chat_object_window.dart).
              onNavigate: (location) => showObjectWindowLocation(
                location,
                workspace: () => workspace,
                open: openLocation,
              ),
              child: buildAppViewport(
                screenshotKey: screenshotKey,
                workspace: workspace,
                // A chat window has no workspace top bar: the plain title bar
                // stays above its conversation.
                integrated:
                    workspace?.server != null &&
                    !showServerSelector &&
                    services.desktopWindows is! DesktopObjectWindow &&
                    WorkspaceHostScope.showsTopBar(context),
                coordinator: coordinator,
                openLocation: openLocation,
                child: RaftComposerSendKeyScope(
                  sendKey: accountComposerSendKey(session.$1),
                  child: child!,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    debugShowCheckedModeBanner: false,
    theme: themed(),
    darkTheme: themed(dark: true),
    themeMode: appearance.mode,
  );
}
