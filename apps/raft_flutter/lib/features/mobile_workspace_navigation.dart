import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/mobile_tabbar_preferences.dart';
import '../data/source_activity_unread_store.dart';
import '../data/workspace_controller.dart';
import 'system_notification_center.dart';

String? mobileWorkspaceRootTab(
  String section, {
  required bool threadOpen,
  required bool settingsDetail,
}) {
  if (threadOpen) return null;
  return switch (section) {
    'home' => 'chat',
    'tasks' => 'tasks',
    _ => null,
  };
}

String mobileWorkspaceBackSection(String section) => switch (section) {
  'computers' ||
  'workspace-settings' ||
  'providers' ||
  'integrations' ||
  'im-bridges' ||
  'administration' ||
  'billing' => 'settings',
  _ => 'home',
};

class WorkspaceMobileTabBar extends StatelessWidget {
  const WorkspaceMobileTabBar({
    super.key,
    required this.controller,
    required this.selectedId,
    required this.onSelected,
    this.onReselected,
    this.bottomInset = 0,
    this.activityUnread,
    this.serverTab,
  });
  final WorkspaceController controller;

  final SourceActivityUnreadStore? activityUnread;

  final Widget? serverTab;
  final String selectedId;
  final ValueChanged<String> onSelected;

  final ValueChanged<String>? onReselected;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final unread = activityUnread;
    return unread == null
        ? bar(context, false)
        : ListenableBuilder(
            listenable: unread,
            builder: (context, _) => bar(context, unread.hasAttention),
          );
  }

  Widget bar(BuildContext context, bool activityAttention) {
    String tr(String s) => raftText(context, s);
    final nativeMobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    RaftMobileNavItem item(String id) => switch (id) {
      MobileTabs.tasks => RaftMobileNavItem(
        id: id,
        label: tr('Tasks'),
        glyph: RaftGlyph.listTodo,
        key: const Key('mobile-tab-tasks'),
      ),
      MobileTabs.search => RaftMobileNavItem(
        id: id,
        label: tr('Search'),
        glyph: RaftGlyph.search,
        key: const Key('mobile-tab-search'),
      ),
      MobileTabs.activity => RaftMobileNavItem(
        id: id,
        label: tr('Activity'),
        glyph: RaftGlyph.activity,
        attention: activityAttention && selectedId != MobileTabs.activity,
        attentionKey: const Key('mobile-tab-activity-unread-dot'),
        attentionLabel: 'Unread activity',
        key: const Key('mobile-tab-activity'),
      ),
      _ => RaftMobileNavItem(
        id: MobileTabs.home,
        label: tr('Home'),
        glyph: RaftGlyph.home,
        key: const Key('mobile-tab-home'),
      ),
    };
    Widget navigation = RaftMobileNav(
      key: const Key('workspace-mobile-navigation'),
      selectedId: selectedId,
      bottomInset: bottomInset,
      onSelected: (id) => id == selectedId && onReselected != null
          ? onReselected!(id)
          : onSelected(id),
      items: [for (final id in MobileTabs.bar) item(id)],
      trailing: serverTab,
    );
    navigation = Semantics(
      container: true,
      explicitChildNodes: true,
      label: tr('Primary'),
      child: navigation,
    );
    if (nativeMobile) {
      navigation = ColoredBox(
        color: RaftTokens.of(context).colors['layer-mobile-nav-system']!,
        child: Padding(
          padding: EdgeInsets.only(bottom: raftSystemBottomInset(context)),
          child: navigation,
        ),
      );
    }
    return navigation;
  }
}

class WorkspaceMobileHomeHeader extends StatelessWidget {
  const WorkspaceMobileHomeHeader({
    super.key,
    required this.controller,
    required this.onServer,
    required this.onBilling,
    this.serverSwitcher,
    this.workingSummary,
  });
  final WorkspaceController controller;
  final VoidCallback onServer;
  final VoidCallback onBilling;
  final Widget? serverSwitcher;

  final Widget? workingSummary;

  @override
  Widget build(BuildContext context) =>
      serverSwitcher ??
      RaftMobileRootHeader(
        leading: RaftMobileServerSelector(
          key: const Key('mobile-server-selector'),
          label: controller.server?.name ?? raftText(context, 'Server'),
          onPressed: onServer,
        ),
        actions: [
          ?workingSummary,
          SystemNotificationBell(
            key: const Key('mobile-home-notifications'),
            controller: controller,
            onBilling: onBilling,
          ),
        ],
      );
}
