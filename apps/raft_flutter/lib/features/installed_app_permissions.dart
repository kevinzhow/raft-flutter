import 'dart:async';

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
    required this.developer,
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

  /// Who the update is from, for the review's head; empty when the app names
  /// nobody (Web `AppUpdateReviewApp.developer`).
  final String developer;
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
  bool loading = true;

  /// Everything the open review draws, published as one value: the update
  /// that waits for an admin and the approval state it shows, null when
  /// nothing waits. The review is a route of its own, so this page's
  /// setState does not reach it; it listens here instead and stops when it
  /// unmounts, so a review on its way out leaves nothing of itself behind.
  final _review = ValueNotifier<AppUpdateReviewContent?>(null);

  /// What waits for an admin in [state], read again with every read of the
  /// installation; null when nothing does.
  AppUpdateReview? get review => _review.value?.review;

  /// Where Approve update is. It belongs to the attempt that started it, not
  /// to whatever review is on screen, and so outlives the review's route: a
  /// read that takes the review away mid-flight must not let a second
  /// approval out (#820).
  AppUpdateApproval approval = const AppUpdateIdle();

  /// How many times the review has been opened, and which of those opens
  /// started [approval]. A read can take the review away and a later read
  /// bring it back while an approval is still out, so the two are told apart
  /// by the open they belong to.
  int _reviewOpens = 0, _approvalOpen = 0;

  /// [approval] was started by the review on screen now, so its answer shows
  /// there and a true answer takes it away.
  bool get _approvalOwnsReview => _approvalOpen == _reviewOpens;

  /// What the open review shows: its own attempt's answer, and an approval
  /// still in flight wherever it started, because Approve update stays shut
  /// until it returns (#820). A refusal belongs to the open that asked for it
  /// (Web takes it away with the dialog, `onDismissError`), so one left
  /// behind by an open that has closed says nothing in the next.
  AppUpdateApproval get _shownApproval =>
      _approvalOwnsReview || approval is AppUpdateApproving
      ? approval
      : const AppUpdateIdle();

  /// The open review's route, null while it is closed.
  RaftPresentedRoute<void>? _reviewRoute;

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
    _showReview(_readReview());
    load();
  }

  @override
  void didUpdateWidget(InstalledAppPermissions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadToken != widget.reloadToken) load();
  }

  @override
  void dispose() {
    // This page is going away: its review goes with it and never writes.
    _closeReview(deferred: true);
    _review.dispose();
    super.dispose();
  }

  /// The page still shows what [identity] was read under, so an answer may
  /// land and a write may go out.
  bool _samePage(String identity) =>
      mounted && identity == pageIdentity(widget.controller);

  AppUpdateReview? _readReview() {
    final s = state;
    return s == null
        ? null
        : AppUpdateReview.read(
            s,
            textConsent: textConsent,
            service: widget.service,
          );
  }

  /// Publishes what the review draws, for an open one and for the next. The
  /// only writer of [_review]: called for every change the review shows, the
  /// update itself, the approval, and which open owns it.
  void _showReview(AppUpdateReview? waiting) => _review.value = waiting == null
      ? null
      : AppUpdateReviewContent(review: waiting, approval: _shownApproval);

  /// Reads [state] again into [review]: an open review shows what the last
  /// read said, and closes when nothing waits for an admin any more (Web
  /// unmounts the dialog with the banner that owns it).
  void _acceptReview() {
    _showReview(_readReview());
    if (review == null) _closeReview();
  }

  void _setApproval(AppUpdateApproval next) {
    if (!mounted) return;
    setState(() {
      approval = next;
      _showReview(review);
    });
  }

  /// Takes the review away. [deferred] only while this page is being torn
  /// down: a post-frame removal never runs if nothing else schedules a frame,
  /// so every other caller removes the route at once (as
  /// `agent_runtime_editor`'s authority listener does).
  void _closeReview({bool deferred = false}) {
    final route = _reviewRoute;
    _reviewRoute = null;
    if (route == null) return;
    void remove() {
      if (route.isActive) route.navigator?.removeRoute(route);
    }

    // The navigator cannot change while the tree is being torn down.
    deferred
        ? WidgetsBinding.instance.addPostFrameCallback((_) => remove())
        : remove();
  }

  /// Opens the review (Web AppUpdatePending's Review update). The route is
  /// kept so a server change, a read that settles the update and this page
  /// going away all take it with them.
  Future<void> _openReview() async {
    if (_reviewRoute != null || review == null) return;
    final identity = pageIdentity(widget.controller);
    _reviewOpens++;
    // A refusal belongs to the open that asked for it, so this open starts
    // with what it owns and nothing an earlier one left.
    _showReview(review);
    final route = appUpdateReviewRoute(
      context,
      // A route of its own: this page's setState does not reach it, so it
      // reads what the page publishes for as long as it is mounted.
      builder: (_) => ValueListenableBuilder<AppUpdateReviewContent?>(
        valueListenable: _review,
        builder: (_, content, _) => content == null
            ? const SizedBox.shrink()
            : AppUpdateReviewDialog(
                content: content,
                appName: widget.appName,
                developer: widget.developer,
                groupLabel: widget.groupLabel,
                onApprove: () => unawaited(_approve()),
                onClose: _closeReview,
              ),
      ),
    );
    _reviewRoute = route;
    void moved() {
      if (!_samePage(identity)) _closeReview();
    }

    widget.controller.addListener(moved);
    try {
      await Navigator.of(context, rootNavigator: true).push(route);
    } finally {
      widget.controller.removeListener(moved);
      if (_reviewRoute == route) _reviewRoute = null;
    }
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
        _acceptReview();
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

  /// Approves exactly what the open review shows. A refusal stays in the
  /// review, which stays open (Web AppNotificationsControls `save`). The
  /// attempt belongs to the open it was started from: a reply that lands
  /// after a read took that review away answers nobody (#820).
  Future<void> _approve() async {
    final reviewed = review?.approval;
    if (reviewed == null || approval is AppUpdateApproving) return;
    final identity = pageIdentity(widget.controller);
    _approvalOpen = _reviewOpens;
    _setApproval(const AppUpdateApproving());
    try {
      // Approving the app's update: "Verify it's you" first (Web
      // AppNotificationsControls, reason appAccess). The second step can take
      // a while, so the write is checked again right before it goes out.
      await withSecondFactorStepUp(context, widget.controller.client, () {
        if (!_samePage(identity)) throw const _PageMoved();
        return widget.controller.client.request(
          'PUT',
          '$path/grant',
          data: reviewed.body,
        );
      }, reason: StepUpReason.appAccess);
      if (!_samePage(identity)) return;
      await load();
      if (!_samePage(identity)) return;
      await widget.onUpdated(actionEndpoint: reviewed.actionEndpoint != null);
      if (!_samePage(identity)) return;
      // Approved: the review goes, as Web closes the dialog on a true answer.
      // Only this attempt's own review: a read may have put another in its
      // place, showing an update nobody has approved yet.
      if (_approvalOwnsReview) _closeReview();
    } on _PageMoved {
      // The page moved while "Verify it's you" was open: nothing was sent.
      return;
    } on SecondFactorStepUpCancelled {
      // Nothing changed.
    } catch (e) {
      if (!_samePage(identity)) return;
      if (isAppPermissionsChanged(e)) {
        // Shown if the read fails (Web AppNotificationsControls `save`).
        final endpoint = appActionEndpointChangedCurrent(
          e,
          reviewed.actionEndpoint,
        );
        if (endpoint != null) {
          setState(() {
            state = {...?state, 'action_endpoint': endpoint};
            _acceptReview();
          });
        }
        await load();
      }
      if (!_samePage(identity)) return;
      _setApproval(
        AppUpdateRefused(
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
        ),
      );
      return;
    } finally {
      // This attempt is over, however it ended: the next Approve update may
      // go out. A refusal it just set stays where it is.
      if (approval is AppUpdateApproving) _setApproval(const AppUpdateIdle());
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
    final review = this.review;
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
            descriptionBuilder: (style) => Text(
              appUpdateChangeSentence(context, review, widget.appName),
              style: style,
            ),
            action: RaftButton(
              key: const ValueKey('app-update-pending-review'),
              label: tr('Review update'),
              tone: RaftButtonRecipeVariant.outline,
              size: RaftButtonRecipeSize.sm,
              onPressed: () => unawaited(_openReview()),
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

/// The page moved to another server while "Verify it's you" was open, so the
/// approval never went out.
class _PageMoved implements Exception {
  const _PageMoved();
}
