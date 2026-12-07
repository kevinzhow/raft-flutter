// An installed App's detail content (Web 1.45 IntegrationsSection's
// installed detail, App detail v6): its head and body, built apart from the
// dialog that hosts them today so another host (a page beside the list) can
// take the same parts.
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'app_card_buttons.dart';
import 'app_link_store.dart';
import 'app_setup.dart';
import 'connected_app_bot.dart';
import 'installed_app_privacy.dart';
import 'integrations_views.dart'
    show
        integrationDomain,
        integrationInitials,
        integrationResourceScopes,
        integrationScopeCopy;
import 'link_preview_consents.dart';
import 'management_support.dart' show managementLaunch, managementMap;
import 'yours_apps.dart';

/// The head: no "Installed app" eyebrow (the head says what it is); the
/// name, the App's one line on when to use it, who makes it, and its
/// homepage. [onEdit]: an App built here, for someone who can change it.
RaftConnectedAppDetailHead installedAppHead(
  BuildContext context,
  InstalledConnectedApp app, {
  VoidCallback? onEdit,
}) {
  final homepage = (app.source['homepageUrl'] as String?)?.trim() ?? '';
  return RaftConnectedAppDetailHead(
    name: app.name,
    initials: integrationInitials(app.name),
    logoUrl: app.logoUrl,
    tagline: app.source['whenToUse'] as String?,
    byline: app.developer,
    link: homepage.isEmpty
        ? null
        : RaftConnectedAppUrlLink(
            url: homepage,
            label: integrationDomain(homepage),
            onOpen: () => managementLaunch(homepage),
          ),
    actions: [
      if (onEdit != null)
        RaftButton(
          key: const ValueKey('connected-app-installed-edit'),
          label: raftText(context, 'Edit'),
          glyph: RaftGlyph.pencil,
          glyphSize: 14,
          uiVariant: RaftButtonVariant.outline,
          uiSize: RaftButtonSize.md,
          onPressed: onEdit,
        ),
    ],
  );
}

/// The body: what waits on an admin first (an update to approve, or the
/// App's bot), its setup, what it may do in Raft, who can use it
/// ([agentAccess]), what it can see and keeps ([access]: the installation as
/// last read, null until then), and for another Server's App the Remove
/// section ([onRemove], App managers; [cardsRespond]: its card buttons answer
/// a press here now, so its cards stop responding too). Its card buttons read
/// again on a new [cardButtonsReloadToken]; [onCardButtonsChanged]: they were
/// allowed or withdrawn; [onCardButtonsRead]: what the row read.
List<Widget> installedAppSections(
  BuildContext context, {
  required WorkspaceController workspace,
  required InstalledConnectedApp app,
  required Widget? permissions,
  required Widget agentAccess,
  required InstalledAppAccess? access,
  required int cardButtonsReloadToken,
  required VoidCallback onCardButtonsChanged,
  required bool cardsRespond,
  ValueChanged<CardButtonsRead?>? onCardButtonsRead,
  required bool awaitingApproval,
  required bool fromBotLink,
  required ValueChanged<Map<String, dynamic>> onBotChanged,
  required VoidCallback onFindAdmin,
  required ValueChanged<String> onViewProfile,
  required String serverName,
  required bool removing,
  VoidCallback? onRemove,
}) {
  String tr(String s) => raftText(context, s);
  final granted = app.grantedScopes;
  final offeredBot = managementMap(app.source['bot']);
  final hasBot =
      offeredBot['offered'] != false &&
      (offeredBot['handle'] as String?)?.isNotEmpty == true;
  return [
    if (awaitingApproval && !hasBot) ?permissions,
    if (hasBot)
      ConnectedAppBot(
        workspace: workspace,
        clientId: app.id,
        appName: app.name,
        logo: RaftAppLogo(
          initials: integrationInitials(app.name),
          logoUrl: app.logoUrl,
          size: RaftAppLogoSize.sm,
        ),
        offer: offeredBot,
        onChanged: onBotChanged,
        fromBotLink: fromBotLink,
        pendingPermissions: awaitingApproval ? permissions : null,
        onFindAdmin: onFindAdmin,
        onViewProfile: onViewProfile,
      ),
    if (hasAppSetup(app.source))
      AppSetupPanel(controller: workspace, clientId: app.id),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftOAuthScopeSummary(
          title: tr('Login with Raft access'),
          description: tr(
            'OAuth scopes currently granted to this server connection.',
          ),
          scopes: granted,
          tooltips: {
            for (final scope in granted)
              scope: tr(
                integrationScopeCopy[scope] ??
                    'Raft has no description for this scope.',
              ),
          },
          resourceScopes: integrationResourceScopes,
          emptyLabel: tr('No active grant scopes'),
        ),
        // Its card buttons (App managers; Web InstalledAppCardButtons).
        if (workspace.can('manageIntegrations'))
          InstalledAppCardButtons(
            key: ValueKey('connected-app-card-buttons-${app.id}'),
            workspace: workspace,
            appId: app.id,
            appName: app.name,
            serverName: serverName,
            reloadToken: cardButtonsReloadToken,
            onChanged: onCardButtonsChanged,
            onRead: onCardButtonsRead,
            padding: const EdgeInsets.only(top: RaftSpace.x4),
          ),
        LinkPreviewAppChoice(
          store: AppLinkStore.of(workspace),
          appId: app.id,
          padding: const EdgeInsets.only(top: RaftSpace.x4),
        ),
        if (!awaitingApproval) ?permissions,
      ],
    ),
    agentAccess,
    InstalledAppPrivacy(
      canManage: workspace.can('manageIntegrations'),
      access: access,
      developer: app.developer,
      dataAccessSummary: app.source['dataAccessSummary'] as String?,
      privacyPolicyUrl: app.source['privacyPolicyUrl'] as String?,
      // The account it posts as reads where it is, while it is added or
      // offered (not declined or removed).
      senderHandle: hasBot && offeredBot['grant'] != 'revoked'
          ? offeredBot['handle'] as String?
          : null,
    ),
    // Another Server's App: Remove from this Server (an App built here is
    // deleted from its editor).
    if (onRemove != null)
      RaftConnectedAppDetailSection(
        key: const ValueKey('app-remove-section'),
        title: raftFormat(context, 'Remove from {server}', {
          'server': serverName,
        }),
        child: RaftConnectedAppDangerRow(
          description: cardsRespond
              ? tr(
                  'Agents can’t use it anymore, and its cards stop '
                  'responding. You can add it again later.',
                )
              : tr('Agents can’t use it anymore. You can add it again later.'),
          action: RaftConnectedAppButton(
            key: const ValueKey('connected-app-installed-uninstall'),
            label: removing
                ? tr('Removing…')
                : raftFormat(context, 'Remove {app}', {'app': app.name}),
            variant: RaftButtonRecipeVariant.danger,
            onPressed: removing ? null : onRemove,
          ),
        ),
      ),
  ];
}
