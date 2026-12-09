import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/account_device_sessions.dart';
import '../data/source_time_formatter.dart' show sourceTimeNow;
import '../data/raft_location.dart';
import '../data/workspace_controller.dart';
import 'account_device_sign_out_dialog.dart';
import 'account_security_answer.dart';
import 'account_security_dialogs.dart';
import 'device_login_approval_dialog.dart';
import 'icu_message.dart';
import 'resource_cards.dart';
import 'settings_anchor.dart';

/// Account-owned sign-ins. The current one always signs out through Session.
class AccountSignedInDevices extends StatefulWidget {
  const AccountSignedInDevices({super.key, required this.controller});

  final WorkspaceController controller;

  @override
  State<AccountSignedInDevices> createState() => _AccountSignedInDevicesState();
}

class _AccountSignedInDevicesState extends State<AccountSignedInDevices> {
  static final _computersLink = RegExp(r'</?link>');

  AccountDeviceSessions? devices;
  bool loadFailed = false;
  bool deviceDialogOpen = false;
  int loadRevision = 0;

  RaftClient get client => widget.controller.client;
  (RaftClient, String, int, String?) get authority =>
      (client, client.origin, client.authenticationGeneration, client.user?.id);

  @override
  void initState() {
    super.initState();
    unawaited(load());
  }

  Future<void> load() async {
    final account = authority;
    final revision = ++loadRevision;
    if (account.$4 == null) return;
    try {
      final result = await readAccountDeviceSessions(account.$1);
      if (!mounted || authority != account || revision != loadRevision) return;
      setState(() {
        devices = result;
        loadFailed = false;
      });
    } catch (error) {
      if (!mounted || authority != account || revision != loadRevision) return;
      final unavailable = SecondFactorFailure.of(error).status == 404;
      setState(() {
        if (unavailable) devices = null;
        loadFailed = !unavailable;
      });
    }
  }

  Future<bool?> passwordConfigured(RaftClient source) async {
    try {
      final answer = await source.getForAccount('/auth/identities');
      return switch (answer) {
        {'passwordConfigured': final bool configured} => configured,
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }

  Future<bool> reauthenticate(
    BuildContext dialogContext,
    RaftClient source,
    bool? hasPassword,
    bool Function() accepts,
  ) async {
    if (!dialogContext.mounted || !accepts()) return false;
    final verified = await showRaftForm<bool>(
      dialogContext,
      label: raftText(dialogContext, "Verify it's you"),
      policy: RaftPresentationPolicy.confirm,
      dialogMaxWidth: 400,
      dismissible: false,
      dragDismissible: false,
      guardUnsaved: false,
      builder: (context) {
        if (hasPassword == false) {
          return SecondFactorStepDialog(
            title: "Verify it's you",
            actions: [secondFactorDone(context)],
            children: [
              RaftDialogDescription(
                raftText(
                  context,
                  'Your account signs in without a password. Sign out and sign in again, then sign out the device within 10 minutes.',
                ),
              ),
            ],
          );
        }
        return SecondFactorAnswerStep<bool>(
          client: source,
          title: "Verify it's you",
          description: raftText(
            context,
            "Enter your password to sign out a device. You won't be asked again for 10 minutes.",
          ),
          kinds: const [SecondFactorAnswerKind.password],
          commitLabel: 'Verify',
          run: (_, password) async {
            if (!accepts()) return false;
            await source.reauthenticateWithPassword(password);
            return accepts();
          },
        );
      },
    );
    return hasPassword != false && verified == true && accepts();
  }

  Future<void> showSignOut(
    DeviceSignOutTarget target,
    LostDeviceReach reach, {
    bool leftovers = false,
  }) async {
    final account = authority;
    if (deviceDialogOpen || account.$4 == null) return;
    bool accepts() => mounted && authority == account;

    final session = target.session;
    final source = account.$1;
    deviceDialogOpen = true;
    final AccountDeviceSignOutOutcome? result;
    try {
      result = await showAccountDeviceSignOut(
        context,
        client: source,
        target: target,
        reach: reach,
        leftovers: leftovers,
        accepts: accepts,
        accountChanges: widget.controller,
        passwordConfigured: () => passwordConfigured(source),
        onReauthenticate: (context, hasPassword) =>
            reauthenticate(context, source, hasPassword, accepts),
      );
    } finally {
      deviceDialogOpen = false;
    }
    if (!mounted || result == null || !accepts()) return;
    final (revocation, didSignOut) = result;
    if (didSignOut) {
      final message = signOutNotice(context, session, revocation, leftovers);
      showRaftToast(
        context,
        message,
        description: revocation.cascade == DeviceSignOutCascade.pending
            ? raftText(context, 'Disconnecting the rest shortly.')
            : null,
        tone: revocation.cascade == DeviceSignOutCascade.pending
            ? RaftToastRecipeTone.info
            : RaftToastRecipeTone.success,
      );
    }
    await load();
  }

  Future<void> showApproveDeviceLogin() async {
    final account = authority;
    if (deviceDialogOpen || account.$4 == null) return;
    bool accepts() => mounted && authority == account;
    deviceDialogOpen = true;
    try {
      final approved = await showDeviceLoginApproval(
        context,
        client: account.$1,
        accepts: accepts,
        accountChanges: widget.controller,
      );
      if (approved == true && accepts()) await load();
    } finally {
      deviceDialogOpen = false;
    }
  }

  void openComputers() {
    final workspace = widget.controller;
    workspace.navigation.navigate(
      RaftLocation.at(
        serverSlug: workspace.location.serverSlug,
        route: RaftRoute.computers,
      ),
    );
    workspace.closeThread(navigate: false);
    // perf-allow: opening a new workspace surface changes the navigation tree.
    workspace.notifyListeners();
  }

  Widget footer(
    BuildContext context,
    AccountDeviceSessions list,
    Widget approvalButton,
  ) {
    final others = list.sessions.any((device) => !device.current);
    final leftovers = !others && list.othersLostDeviceReach.hasEffects;
    final tokens = RaftTokens.of(context);
    final bodyStyle = tokens.scale(RaftTypeScale.footnote, color: tokens.muted);
    final copy = raftText(
      context,
      'Computers and the raft CLI are managed on the <link>Computers</link> page.',
    );
    final words = copy.split(_computersLink);
    final note = Text.rich(
      TextSpan(
        children: words.length == 3
            ? [
                TextSpan(text: words[0]),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: RaftTextLink(
                    label: words[1],
                    variant: RaftTextLinkVariant.strong,
                    textStyle: bodyStyle,
                    onPressed: openComputers,
                  ),
                ),
                TextSpan(text: words[2]),
              ]
            : [TextSpan(text: copy)],
      ),
      style: bodyStyle,
    );
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: RaftSpace.x3,
      runSpacing: RaftSpace.x3,
      children: [
        note,
        Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: RaftSpace.x2,
          runSpacing: RaftSpace.x2,
          children: [
            approvalButton,
            if (others || leftovers)
              RaftButton(
                key: const ValueKey('signed-in-devices-sign-out-others'),
                label: raftText(
                  context,
                  leftovers
                      ? 'Disconnect what signed-out devices approved'
                      : 'Sign out of all other devices',
                ),
                tone: RaftButtonRecipeVariant.outline,
                size: RaftButtonRecipeSize.md,
                onPressed: () => showSignOut(
                  const DeviceSignOutTarget.others(),
                  list.othersLostDeviceReach,
                  leftovers: leftovers,
                ),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = devices;
    if (list == null && !loadFailed || list?.sessions.isEmpty == true) {
      return const SizedBox.shrink();
    }
    final approvalButton = RaftButton(
      key: const ValueKey('signed-in-devices-approve'),
      label: raftText(context, deviceApprovalTitle),
      tone: RaftButtonRecipeVariant.outline,
      size: RaftButtonRecipeSize.md,
      onPressed: showApproveDeviceLogin,
    );
    return RaftSettingsAnchor(
      id: 'signed-in-devices',
      child: Padding(
        key: const ValueKey('signed-in-devices-section'),
        padding: const EdgeInsets.only(bottom: RaftSpace.x6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const RaftSettingsSectionHeader(
              label: 'Signed-in devices',
              glyph: RaftGlyph.monitorSmartphone,
            ),
            if (list == null) ...[
              RaftBanner(
                size: RaftBannerRecipeSize.sm,
                description: raftText(
                  context,
                  "Couldn't load your signed-in devices.",
                ),
                action: RaftButton(
                  label: raftText(context, 'Retry'),
                  tone: RaftButtonRecipeVariant.outline,
                  size: RaftButtonRecipeSize.md,
                  onPressed: load,
                ),
              ),
              const SizedBox(height: RaftSpace.x3),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: approvalButton,
              ),
            ] else ...[
              RaftListRowGroup(
                key: const ValueKey('signed-in-devices-rows'),
                children: [
                  for (final device in list.sessions)
                    deviceRow(context, device),
                ],
              ),
              const SizedBox(height: RaftSpace.x3),
              footer(context, list, approvalButton),
            ],
          ],
        ),
      ),
    );
  }

  RaftListRow deviceRow(BuildContext context, AccountDeviceSession device) {
    final name = signedInDeviceLabel(context, device);
    final date = DateTime.tryParse(device.createdAt);
    final active = resourceRelativeTime(
      device.lastActiveAt,
      now: sourceTimeNow(),
      locale: Localizations.localeOf(context).toLanguageTag(),
    );
    final facts = [
      if (device.version case final String version)
        raftFormat(context, 'Version {version}', {'version': version}),
      if (date != null)
        raftFormat(context, 'Signed in {date}', {
          'date': secondFactorCompactDate(context, client, date),
        }),
      if (device.current)
        raftText(context, 'Active now')
      else if (active.isNotEmpty)
        raftFormat(context, 'Active {time}', {'time': active}),
    ];
    return RaftListRow(
      key: ValueKey('signed-in-device-${device.id}'),
      variant: RaftListRowVariant.plain,
      semanticLabel: name,
      interactive: false,
      children: [
        RaftIconTile(
          glyph: switch (device.platform) {
            'desktop_app' => RaftGlyph.monitor,
            'ios' || 'android' || 'harmonyos' => RaftGlyph.smartphone,
            'browser' || 'pwa' => RaftGlyph.globe,
            _ => RaftGlyph.circleHelp,
          },
        ),
        RaftListRowBody(
          children: [
            RaftListRowTop(
              children: [
                Flexible(child: RaftListRowTitle(name, localize: false)),
                if (device.current)
                  RaftBadge(
                    label: 'This device',
                    appearance: RaftBadgeRecipeAppearance.soft,
                  ),
              ],
            ),
            if (facts.isNotEmpty)
              RaftListRowSubtitle(facts.join(' · '), localize: false),
          ],
        ),
        if (!device.current)
          RaftButton(
            key: ValueKey('signed-in-device-sign-out-${device.id}'),
            label: raftText(context, 'Sign out'),
            tone: RaftButtonRecipeVariant.outline,
            size: RaftButtonRecipeSize.md,
            onPressed: () => showSignOut(
              DeviceSignOutTarget.one(device),
              device.lostDeviceReach,
            ),
          ),
      ],
    );
  }
}

String signOutNotice(
  BuildContext context,
  AccountDeviceSession? session,
  DeviceSignOutResult result,
  bool leftovers,
) {
  if (leftovers) {
    return raftText(context, 'Disconnected what signed-out devices approved');
  }
  final disconnected = result.cascade == DeviceSignOutCascade.done;
  if (session != null) {
    return raftFormat(
      context,
      disconnected
          ? 'Signed out of {device} and disconnected what it approved'
          : 'Signed out of {device}',
      {'device': signedInDeviceLabel(context, session)},
    );
  }
  if (disconnected) {
    return raftText(
      context,
      'Signed out of your other devices and disconnected what they approved',
    );
  }
  return icuText(
    context,
    '{count, plural, =0 {No other devices were signed in} one {Signed out of # other device} other {Signed out of # other devices}}',
    {'count': result.revoked ?? 0},
  );
}
