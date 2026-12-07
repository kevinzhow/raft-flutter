import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/app_install_expectation.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import 'app_notifications_catalog.dart';
import 'app_update_review.dart';
import 'connected_app_consent.dart';
import 'management_support.dart';
import 'second_factor_step_up.dart';

/// InstalledAppNotifications for managers: GET
/// /integrations/marketplace/:id/install/app-notifications, the approved /
/// subscribed / active columns, and the approve action (PUT …/grant).
class InstalledAppPermissions extends StatefulWidget {
  const InstalledAppPermissions({
    super.key,
    required this.controller,
    required this.clientId,
    required this.appName,
    required this.service,
    required this.topInset,
    required this.groupLabel,
    required this.onError,
    required this.onUpdated,
    this.reloadToken = 0,
    this.onRead,
  });
  final WorkspaceController controller;
  final String clientId, appName;
  final String? service;
  final double topInset;
  final String Function(String group) groupLabel;
  final ValueChanged<String?> onError;

  /// An update was approved; [actionEndpoint]: it approved the card
  /// buttons' new address too (Web `onApprovalUpdated`).
  final Future<void> Function({required bool actionEndpoint}) onUpdated;

  /// A new value reads the installation again (the card buttons changed).
  final int reloadToken;

  /// The installation as each read lands (Web `onAccessState`): the detail's
  /// privacy card reads what it can see from it.
  final ValueChanged<Map<String, dynamic>>? onRead;
  @override
  State<InstalledAppPermissions> createState() =>
      _InstalledAppPermissionsState();

  /// The installation as last read on this page ([clientId]'s), which a
  /// revisit paints first; null before any read.
  static Map<String, dynamic>? lastRead(
    WorkspaceController controller,
    String clientId,
  ) =>
      readPageSnapshot(controller, _snapshotKeyOf(clientId))?['state']
          as Map<String, dynamic>?;

  static String _snapshotKeyOf(String clientId) =>
      'integrations:installed:$clientId';
}

class _InstalledAppPermissionsState extends State<InstalledAppPermissions> {
  Map<String, dynamic>? state;
  bool textConsent = false;
  bool loading = true, saving = false;

  /// Only the latest read lands (Web `readSeq`): one from before an approval
  /// must not bring its update back.
  int _seq = 0;
  String get path =>
      '/integrations/marketplace/${widget.clientId}/install/app-notifications';
  String get _snapshotKey =>
      InstalledAppPermissions._snapshotKeyOf(widget.clientId);

  @override
  void initState() {
    super.initState();
    // A revisit paints the last accepted columns and revalidates in place.
    state = InstalledAppPermissions.lastRead(
      widget.controller,
      widget.clientId,
    );
    textConsent =
        readPageSnapshot(widget.controller, _snapshotKey)?['textConsent'] ==
        true;
    loading = state == null;
    load();
  }

  @override
  void didUpdateWidget(InstalledAppPermissions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadToken != widget.reloadToken) load();
  }

  Future<void> load() async {
    final identity = pageIdentity(widget.controller), seq = ++_seq;
    bool current() =>
        mounted && seq == _seq && identity == pageIdentity(widget.controller);
    try {
      final data = managementMap(
        await Future.sync(() => widget.controller.client.get(path)),
      );
      final serverId = widget.controller.server?.id;
      final consent =
          serverId != null &&
          managementMap(data['prompt_text'])['current'] is Map &&
          await appPromptTextConsent(widget.controller.client, serverId);
      if (!current()) return;
      setState(() {
        state = data;
        textConsent = consent;
        loading = false;
      });
      widget.onError(null);
      widget.onRead?.call(data);
      writePageSnapshot(widget.controller, _snapshotKey, identity, {
        'state': data,
        'textConsent': consent,
      });
    } catch (e) {
      if (!current()) return;
      setState(() => loading = false);
      widget.onError(
        userErrorText(
          e,
          fallback: 'Failed to load installed App Notifications settings',
          where: 'installed app notifications',
        ),
      );
    }
  }

  Future<void> approve(AppInstallExpectation reviewed) async {
    if (saving) return;
    final identity = pageIdentity(widget.controller);
    setState(() => saving = true);
    widget.onError(null);
    try {
      // Approving the app's update: "Verify it's you" first (Web
      // AppNotificationsControls, reason appAccess).
      await withSecondFactorStepUp(
        context,
        widget.controller.client,
        () => widget.controller.client.request(
          'PUT',
          '$path/grant',
          data: reviewed.body,
        ),
        reason: StepUpReason.appAccess,
      );
      if (!mounted || identity != pageIdentity(widget.controller)) return;
      await load();
      if (mounted && identity == pageIdentity(widget.controller)) {
        await widget.onUpdated(actionEndpoint: reviewed.actionEndpoint != null);
      }
    } on SecondFactorStepUpCancelled {
      // Nothing changed.
    } catch (e) {
      if (mounted && identity == pageIdentity(widget.controller)) {
        if (isAppPermissionsChanged(e)) {
          // Shown if the read fails (Web AppNotificationsControls `save`).
          final endpoint = appActionEndpointChangedCurrent(
            e,
            reviewed.actionEndpoint,
          );
          if (endpoint != null) {
            setState(() => state = {...?state, 'action_endpoint': endpoint});
          }
          await load();
        }
        if (!mounted || identity != pageIdentity(widget.controller)) return;
        widget.onError(
          appInstallRefusal(
                e,
                sentTextRevisionId: reviewed.textRevisionId,
                sentActionEndpoint: reviewed.actionEndpoint,
                permissionsChanged: "This app's permissions just changed. Review the current permissions, then confirm again.",
              ) ??
              userErrorText(
                e,
                fallback:
                    'Failed to update installed App Notifications settings',
                where: 'installed app notifications update',
              ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    String tr(String s) => raftText(context, s);
    final inset = EdgeInsets.only(top: widget.topInset);
    if (loading) {
      return Padding(
        padding: inset,
        child: RaftAppPermissionsSummary(
          columns: const [],
          loading: tr('Loading App Notifications...'),
        ),
      );
    }
    final s = state;
    if (s == null) return const SizedBox.shrink();
    List<String> events(Object? raw) => [
      for (final e in managementStrings(raw))
        tr(appNotificationEventLabels[e] ?? e),
    ];
    final approved = managementStrings(s['approved_groups']);
    final review = AppUpdateReview.read(
      s,
      textConsent: textConsent,
      service: widget.service,
    );
    final confirmed = textConsent
        ? ConnectedAppPromptText.read(
            managementMap(s['prompt_text'])['confirmed'],
            service: widget.service,
          )
        : null;
    final permissions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftAppPermissionsSummary(
          badge: managementStrings(s['effective_groups']).isNotEmpty
              ? RaftConnectedAppBadge.success(tr('Enabled'))
              : RaftConnectedAppBadge.muted(tr('Disabled')),
          reviewBadge: s['app_review_pending'] == true
              ? RaftConnectedAppBadge.warning(tr('App Review pending'))
              : null,
          columns: [
            (
              tr('Approved data'),
              [for (final g in approved) widget.groupLabel(g)],
              tr('No data access'),
            ),
            (
              tr('Developer subscriptions'),
              events(s['subscribed_events']),
              tr('No subscriptions'),
            ),
            (
              tr('Active events'),
              events(s['effective_events']),
              tr('No active events'),
            ),
          ],
        ),
        if (review != null) ...[
          const SizedBox(height: RaftSpace.x3),
          RaftBanner(
            live: false,
            size: RaftBannerRecipeSize.sm,
            title: tr('Update waiting for approval.'),
            descriptionBuilder: (style) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: RaftSpace.x4,
              children: [
                Text(
                  appUpdateChangeSentence(context, review, widget.appName),
                  style: style,
                ),
                AppUpdateReviewSections(
                  review: review,
                  appName: widget.appName,
                  groupLabel: widget.groupLabel,
                  style: style,
                ),
              ],
            ),
            action: RaftButton(
              key: const ValueKey('app-update-review-approve'),
              label: tr(saving ? 'Approving...' : 'Approve update'),
              tone: RaftButtonRecipeVariant.outline,
              size: RaftButtonRecipeSize.md,
              onPressed: saving ? null : () => approve(review.approval),
            ),
          ),
        ] else if (confirmed != null) ...[
          const SizedBox(height: RaftSpace.x3),
          ConnectedAppPromptTextBlock(
            title: 'Text added to agent prompts',
            text: confirmed,
          ),
        ],
      ],
    );
    return Padding(padding: inset, child: permissions);
  }
}
