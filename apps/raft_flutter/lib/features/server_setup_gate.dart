import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/freshness.dart';
import '../data/user_error.dart';
import '../data/onboarding_display_style.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'management_support.dart';
import 'create_agent_dialog.dart';
import 'computer_runtime_detection.dart';
import 'computer_runtime_sign_in_dialog.dart';
import 'computer_runtime_sign_in_notice.dart';
import 'computer_runtime_sign_in_parts.dart' show computerNameOf;
import 'computers_rack/computers_rack_model.dart' show rackRuntimeDisplayName;
import 'agent_metadata_projection.dart' show agentRowName;
import 'first_agent_start_failure.dart';
import 'computer_setup_commands.dart';
import 'delete_server_confirm.dart';
import 'resource_cards.dart';
import 'runtime_usage_chip.dart' show runtimeInstallCommands;
import 'server_setup_runtimes.dart';
import 'pro_offer.dart';
import 'workspace_web_billing.dart';
import '../data/raft_location.dart' show RaftProfileKind;
import '../data/runtime_auth.dart';

/// Settings and the setup surface of one workspace share an invalidation
/// signal, never a verdict. It belongs to the controller (account / server
/// session) it was raised on, so another controller's gate does not reload.
final _setupSignals = Expando<_SetupSignal>('serverSetupSignal');

/// A named type so the test leak ignore list can name it: it is held by an
/// Expando on the controller and released by GC, never disposed.
class _SetupSignal extends ValueNotifier<int> {
  _SetupSignal() : super(0);
}

ValueNotifier<int> _setupSignal(WorkspaceController w) =>
    _setupSignals[w] ??= _SetupSignal();
void refreshServerSetup(WorkspaceController w) => _setupSignal(w).value++;

const setupSurveyRoles = {
  'software_engineer': 'Software engineer',
  'engineering_leader': 'Tech lead',
  'founder': 'Founder',
  'product': 'Product manager',
  'design': 'Designer',
  'data_ml': 'Data / ML',
  'devops_it': 'DevOps / IT',
  'student': 'Student or learner',
  'other': 'Other',
};
const setupSurveySources = {
  'twitter_x': 'Twitter / X',
  'linkedin': 'LinkedIn',
  'friend_colleague': 'A friend or colleague',
  'search': 'Search',
  'hn_reddit': 'Hacker News / Reddit',
  'podcast_blog_newsletter': 'Podcast / blog / newsletter',
  'other': 'Other',
};

/// Replaces conversation content while the server says setup is owed.
/// Management navigation remains usable without declaring setup complete.
class ServerSetupGate extends StatefulWidget {
  const ServerSetupGate({
    super.key,
    required this.controller,
    required this.child,
    this.onSwitchServer,
    this.now,
    this.appearance,
    this.onAppearance,
  });
  final WorkspaceController controller;
  final Widget child;
  final VoidCallback? onSwitchServer;

  /// The display style step's picker: the device appearance and its setter.
  final RaftAppearance? appearance;
  final ValueChanged<RaftAppearance>? onAppearance;

  /// Clock of the relative "last seen" times (fixture captures freeze it).
  final DateTime Function()? now;
  @override
  State<ServerSetupGate> createState() => _ServerSetupGateState();
}

class _ServerSetupGateState extends ManagementState<ServerSetupGate> {
  @override
  WorkspaceController get w => widget.controller;

  /// SetupSessionFooter "Delete this server": owners only.
  bool get ownerDeletes => setupShowsDeleteServer(w);
  VoidCallback? get deleteServer =>
      setupDeleteServerAction(context, w, busy: busy);
  Map<String, dynamic>? projection;
  // ignore: raft_lints/avoid_imperative_notice_state -- createdAgentId clears on setup reset and server/account switch (clearData); notice is written by reset() but never rendered and clears on server/account switch (clearData).
  String? createdAgentId, notice;
  List<Map<String, dynamic>>? setupMachines;

  /// The failed machine-list read. It describes a list the current step has
  /// to show, so it ends with that need (the step moved on) or the next read.
  final _machinesFailure = CauseNotice();
  String? get setupMachinesError => _machinesFailure.message;
  bool get _needsMachines =>
      (projection?['surface'] == 'create_agent' && createdAgentId == null) ||
      projection?['surface'] == 'computer_runtime';
  StreamSubscription<RaftEvent>? events;
  Timer? debounce;
  RaftForegroundPeriodic? poll;
  final resumeReload = Freshness(const Duration(seconds: 20));
  String get base => '/servers/${w.server!.id}';
  bool get blocked =>
      projection?['phase'] != null &&
      (projection?['blocksChat'] == true ||
          (projection?['surface'] == 'complete' &&
              (managementMap(projection?['postSetup'])['surveyPending'] ==
                      true ||
                  managementMap(projection?['postSetup'])['handoffPending'] ==
                      true)));
  @override
  void initState() {
    super.initState();
    startManagement();
    _signal = _setupSignal(w)..addListener(reload);
    OnboardingDisplayStyle.changes.addListener(_displayStyleChanged);
    listenEvents();
    // Stops while hidden/paused; resume reloads (didChangeAppLifecycleState).
    poll = RaftForegroundPeriodic(const Duration(seconds: 10), () {
      if (blocked && !busy) reload();
    });
  }

  void listenEvents() {
    // Setup state is server-owned; only account and server-level changes can
    // move it. Membership churn of other users and agent/machine heartbeats
    // never re-read it (see [directoryChanged]).
    events = w.client.events.listen((e) {
      if ((e.name.startsWith('server:') &&
              !e.name.startsWith('server:member')) ||
          e.name == 'account:updated') {
        scheduleReload();
      }
    });
    _directory = w.services.entityDirectory..addListener(directoryChanged);
    _seenRevisions = directoryRevisions();
    _signature = setupSignature();
  }

  void scheduleReload() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 200), reload);
  }

  WorkspaceEntityDirectory? _directory;
  bool _handoffShown = false;
  ValueNotifier<int>? _signal;
  String? _signature;
  (int, int)? _seenRevisions;

  /// The directory's scoped counters for what setup reads: computers and
  /// agents. Members, presence and activity never move them.
  (int, int) directoryRevisions() => (
    w.services.entityDirectory.computerRevision,
    w.services.entityDirectory.agentRevision,
  );

  /// Source ServerSetupProjectionGate re-reads the projection when the
  /// machines' id/status/runtimes change. Agent creation moves the
  /// create-agent step, so the agent id set is part of the signature too.
  /// Activity, presence and session patches leave it unchanged.
  String setupSignature() {
    final directory = w.services.entityDirectory;
    // The detection report too: a Check again is answered by one.
    final machines = [
      for (final m in directory.rows(WorkspaceEntityKind.computers))
        '${m['id']}:${m['status']}:${runtimeDetectionAnswerKey(m)}',
    ]..sort();
    final agents = [
      for (final a in directory.rows(WorkspaceEntityKind.agents)) '${a['id']}',
    ]..sort();
    return '${machines.join('|')}#${agents.join('|')}';
  }

  void directoryChanged() {
    // The handoff watches her start: an activity patch moves no revision.
    if (mounted && _handoffShown) {
      final next = handoffSignature();
      if (next != _handoffSignature) {
        _handoffSignature = next;
        setState(() {});
      }
    }
    // Cheap fence first: the signature is only recomputed when a computer or
    // agent list actually moved.
    final revisions = directoryRevisions();
    if (revisions == _seenRevisions) return;
    _seenRevisions = revisions;
    final next = setupSignature();
    if (next == _signature) return;
    _signature = next;
    if (mounted && (projection == null || blocked)) scheduleReload();
  }

  @override
  void didUpdateWidget(ServerSetupGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      events?.cancel();
      debounce?.cancel();
      _directory?.removeListener(directoryChanged);
      _signal?.removeListener(reload);
      if (_announcementServer != null) {
        oldWidget.controller.services.announcementGate.detach(
          _announcementServer!,
        );
        _announcementServer = null;
      }
      rebindManagementController();
      _signal = _setupSignal(w)..addListener(reload);
      listenEvents();
    }
  }

  /// The server whose setup this gate reads, registered with the
  /// announcement gate (Web: the gate is mounted for the current server).
  String? _announcementServer;
  void _attachAnnouncementGate() {
    final id = w.server?.id;
    if (id == _announcementServer) return;
    final gate = w.services.announcementGate;
    if (_announcementServer != null) gate.detach(_announcementServer!);
    _announcementServer = id;
    if (id != null) gate.attach(id);
  }

  /// Every resolved read sets the Web `announcementGateState`; a failed
  /// first read (no projection) reads as blocked.
  void _reportAnnouncementGate(String serverId) {
    if (w.server?.id != serverId) return;
    w.services.announcementGate.report(serverId, projection);
  }

  void _displayStyleChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    if (_announcementServer != null) {
      w.services.announcementGate.detach(_announcementServer!);
    }
    _signal?.removeListener(reload);
    OnboardingDisplayStyle.changes.removeListener(_displayStyleChanged);
    events?.cancel();
    _directory?.removeListener(directoryChanged);
    poll?.dispose();
    debounce?.cancel();
    _runtimeAuth.dispose();
    _recheck.dispose();
    surveyOther.dispose();
    _proRead?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && resumeReload.due()) reload();
  }

  @override
  String get snapshotKey => 'server-setup';
  @override
  Map<String, Object?> captureSnapshot() => {
    'projection': projection,
    'setupMachines': setupMachines,
  };
  @override
  bool restoreSnapshot(Map<String, Object?> fields) {
    projection = fields['projection'] as Map<String, dynamic>?;
    setupMachines = fields['setupMachines'] as List<Map<String, dynamic>>?;
    return true;
  }

  @override
  void clearData() {
    projection = null;
    setupMachines = null;
    _machinesFailure.clear();
    _surveyFailure.clear();
    createdAgentId = null;
    notice = null;
    proFacts = null;
    proStatus = RaftSetupProStatus.idle;
    _proRead?.cancel();
    _proRead = null;
    _surveyPrefilled = false;
    // What the steps watched belongs to the server or account just left.
    _recheck.reset();
    _stopStepWatches();
  }

  /// Off the computer step and the handoff: nothing reads their Computer or
  /// re-renders for her start any more.
  void _stopStepWatches() {
    _watchRuntimeAuth(null, null);
    _handoffShown = false;
    _handoffSignature = null;
  }

  @override
  Future<void> loadData(int request, int generation) async {
    _attachAnnouncementGate();
    if (w.server == null) return;
    final serverId = w.server!.id;
    final Object? result;
    try {
      result = await w.client.get('$base/setup-projection');
    } catch (_) {
      if (accepts(generation, request)) _reportAnnouncementGate(serverId);
      rethrow;
    }
    if (!accepts(generation, request)) return;
    projection = managementMap(result);
    _reportAnnouncementGate(serverId);
    if (_needsMachines) {
      try {
        final catalog = await w.client.get('$base/machines');
        if (!accepts(generation, request)) return;
        setupMachines = managementRows(
          catalog is List ? catalog : managementMap(catalog)['machines'],
        );
        _machinesFailure.clear();
      } catch (e) {
        if (!accepts(generation, request)) return;
        _machinesFailure.raise(
          userErrorText(
            e,
            fallback: 'Server setup could not be updated. Try again.',
            where: 'setup machines',
          ),
          whileTrue: () => _needsMachines,
        );
        if (e is RaftApiException && [401, 403].contains(e.status)) {
          setupMachines = null;
        }
      }
    }
    // A failed refetch preserves the last authoritative projection.
  }

  /// The owner deferred setup: the conversation stays usable and a bar offers
  /// to resume (Web `projection.phase === 'deferred'` and `!blocksChat`).
  bool get deferred =>
      projection?['phase'] == 'deferred' && projection?['blocksChat'] != true;

  /// ServerSetupProjectionGate.handleResume: start the setup again; the
  /// projection it answers decides what shows next. A failure is kept in
  /// [error] (the bar shows none, like Web) for the step that follows.
  Future<void> resume() async {
    if (busy) return;
    final generation = w.client.generation, scope = authority;
    await run(() async {
      final result = await w.client.post(
        '$base/setup-transition',
        data: {'action': 'start'},
      );
      if (!accepts(generation) || scope != authority) return;
      projection = managementMap(result);
      _reportAnnouncementGate(w.server!.id);
    }, refresh: false);
  }

  Future<void> transition(String action) async {
    final effects = managementMap(projection?['sideEffectState']);
    if (effects[action == 'complete' ? 'completion' : 'transitions'] !=
        'enabled') {
      return;
    }
    final generation = w.client.generation, scope = authority;
    await run(() async {
      final result = await w.client.post(
        '$base/setup-transition',
        data: {'action': action},
      );
      if (!accepts(generation) || scope != authority) return;
      projection = managementMap(result);
      _reportAnnouncementGate(w.server!.id);
      if (action == 'complete' && projection?['surface'] != 'complete') {
        throw StateError(
          'Setup is not complete. Refresh and finish the remaining step.',
        );
      }
    }, refresh: false);
  }

  // The Source gate renders CreateAgentDialog(onboardingShell="step")
  // directly. Computer/runtime admission belongs to that shared form; no
  // separate picker can silently choose a runtime before its catalog arrives.
  Future<void> completeCindy() async {
    if (createdAgentId == null || !w.can('createAgents') || busy) return;
    await transition('complete');
  }

  Widget cindyStep() {
    final generation = w.client.generation, scope = authority;
    final machines = setupMachines;
    if (createdAgentId != null || machines == null) {
      return RaftCindySetupScreen(
        fields: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null || setupMachinesError != null)
              RaftAgentBanner(
                status: RaftAgentBannerStatus.warning,
                description: (error ?? setupMachinesError)!,
                action: createdAgentId == null ? 'Try again' : null,
                onAction: createdAgentId == null ? reload : null,
              )
            else if (createdAgentId == null)
              const Center(child: RaftSpinner())
            else
              label('Cindy is ready to help you get started.'),
          ],
        ),
        busy: busy,
        onCreate:
            createdAgentId == null ||
                managementMap(projection?['sideEffectState'])['completion'] !=
                    'enabled'
            ? null
            : completeCindy,
        sessionActions: setupSessionActions(
          context,
          w,
          onSwitchServer: widget.onSwitchServer,
          busy: busy,
        ),
      );
    }
    return CreateAgentDialog(
      key: ValueKey('cindy-step-$scope'),
      controller: w,
      machines: machines,
      onboarding: true,
      closeOnCreated: false,
      onSwitchServer: widget.onSwitchServer,
      onCreated: (agent) {
        if (!accepts(generation) || scope != authority) return;
        final id = agent['id'];
        if (id is! String || id.isEmpty) return;
        setState(() => createdAgentId = id);
        // Remember a valid create ACK before completion. A failed completion
        // retries only that transition; it must never create a second Cindy.
        unawaited(completeCindy());
      },
    );
  }

  String? surveyRole, surveySource;

  /// The failed survey save; it ends with the survey (answered, or another
  /// server's setup took over: [clearData]) or the next submit.
  final _surveyFailure = CauseNotice();
  String? get surveyError => _surveyFailure.message;
  bool get _surveyPending =>
      managementMap(projection?['postSetup'])['surveyPending'] == true;
  final surveyOther = TextEditingController();

  /// An answer already on the account (the referral prompt, or an earlier
  /// survey) starts chosen, once per server's survey.
  bool _surveyPrefilled = false;
  void _prefillSurvey() {
    if (_surveyPrefilled) return;
    _surveyPrefilled = true;
    final user = w.client.user?.json ?? const {};
    final source = user['referralSource'];
    if (surveySource == null && setupSurveySources.containsKey(source)) {
      surveySource = source as String;
    }
    final other = user['referralSourceOther'];
    if (surveyOther.text.isEmpty && other is String) surveyOther.text = other;
  }

  /// ServerSetupSurveyStep.handleSubmit: one PATCH /auth/me carrying the role
  /// and the referral source (the role is what closes the survey gate).
  Future<void> submitSurvey() async {
    final role = surveyRole, source = surveySource;
    if (role == null || source == null || busy) return;
    setState(_surveyFailure.clear);
    await run(() async {
      try {
        await w.client.request(
          'PATCH',
          '/auth/me',
          data: {
            'signupRole': role,
            'referralSource': source,
            if (source == 'other')
              'referralSourceOther': surveyOther.text.trim(),
          },
        );
        await w.client.reloadUser();
      } on RaftApiException {
        if (mounted) {
          setState(
            () => _surveyFailure.raise(
              "Couldn't save your answers. Try again.",
              whileTrue: () => _surveyPending,
            ),
          );
        }
        return;
      }
      await reload();
    }, refresh: false);
  }

  /// ServerSetupProjectionGate `StepContainer`: `flex min-h-full w-full
  /// overflow-y-auto p-4` around a `m-auto` step.
  Widget stepPage(Widget step) => LayoutBuilder(
    builder: (context, box) {
      final padding = raftScrollPadding(context, const EdgeInsets.all(16));
      return RaftKeyboardScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (box.maxHeight - padding.vertical).clamp(
              0,
              double.infinity,
            ),
          ),
          child: Center(child: step),
        ),
      );
    },
  );

  Future<void> reset() async {
    if (!managementStrings(projection?['allowedExits']).contains('reset')) {
      return;
    }
    await confirm(
      'Start Over',
      'Every computer connected to this unfinished server will be revoked. Its old credentials will stop working; the installed Raft Computer is not removed.',
      () async {
        final generation = w.client.generation, scope = authority;
        final result = managementMap(await w.client.post('$base/setup-reset'));
        if (!accepts(generation) || scope != authority) return;
        projection = result;
        createdAgentId = null;
        notice =
            '${result['revokedComputers'] ?? 0} computer connections revoked.';
      },
      submit: 'Start Over',
      cancel: 'Keep Setup',
      destructive: true,
    );
    if (mounted) setState(() {});
    saveSnapshot();
  }

  bool windowsCommands = false;
  Widget label(String text) => Text(raftText(context, text));
  @override
  Widget build(BuildContext context) {
    if (!blocked) {
      _stopStepWatches();
      // An invited member (or an owner whose setup is behind them) picks the
      // style here, where the gate shows nothing else, so it never stacks on
      // a setup step. A deferred setup keeps its resume bar.
      if (!loading && !deferred && displayStyleOwed) {
        return stepPage(displayStyleStep(setup: false));
      }
      // The child keeps its place in the tree whether or not the bar shows.
      return Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          if (deferred)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: RaftSetupResumeBar(onResume: resume, loading: busy),
            ),
        ],
      );
    }
    final current = projection!;
    if (current['surface'] == 'create_agent') {
      _stopStepWatches();
      return PopScope(
        canPop: false,
        child: Center(
          child: SingleChildScrollView(
            padding: raftScrollPadding(context),
            child: cindyStep(),
          ),
        ),
      );
    }
    final post = managementMap(current['postSetup']);
    final completed = current['surface'] == 'complete';
    if (completed && post['surveyPending'] == true) {
      _stopStepWatches();
      _prefillSurvey();
      return stepPage(
        RaftSetupSurveyCard(
          key: const ValueKey('setup-survey'),
          roles: setupSurveyRoles,
          sources: setupSurveySources,
          role: surveyRole,
          source: surveySource,
          error: surveyError,
          saving: busy,
          onRole: (id) => setState(() => surveyRole = id),
          onSource: (id) => setState(() => surveySource = id),
          otherController: surveyOther,
          onContinue: submitSurvey,
          onSwitchServer: busy ? null : widget.onSwitchServer,
          onDeleteServer: deleteServer,
          showDeleteServer: ownerDeletes,
        ),
      );
    }
    if (completed && upgradeOwed) {
      _stopStepWatches();
      return stepPage(proStep());
    }
    // After the survey and the Pro step, before the handoff, so Cindy's
    // first message arrives in the style the owner picked.
    if (completed && post['handoffPending'] == true && displayStyleOwed) {
      _stopStepWatches();
      return stepPage(displayStyleStep(setup: true));
    }
    _handoffShown = completed && post['handoffPending'] == true;
    if (completed && post['handoffPending'] == true) {
      return stepPage(
        RaftSetupHandoffCard(
          key: const ValueKey('setup-handoff'),
          starting: busy,
          onSwitchServer: busy ? null : widget.onSwitchServer,
          onDeleteServer: deleteServer,
          showDeleteServer: ownerDeletes,
          onDone: handoffDone,
          startFailure: firstAgentStartFailureView(),
        ),
      );
    }
    return stepPage(computerStep(current));
  }

  /// Account setup on this device left the display style to pick (Web
  /// task #247), and there is an appearance to pick it with.
  bool get displayStyleOwed =>
      widget.onAppearance != null && OnboardingDisplayStyle.pending;

  Widget displayStyleStep({required bool setup}) => RaftSetupDisplayStyleCard(
    key: const ValueKey('setup-display-style'),
    setup: setup,
    picker: RaftAppearanceModeCards(
      appearance: widget.appearance ?? const RaftAppearance(),
      onChanged: widget.onAppearance!,
    ),
    onContinue: OnboardingDisplayStyle.complete,
    onSwitchServer: widget.onSwitchServer,
    onDeleteServer: deleteServer,
    showDeleteServer: ownerDeletes,
  );

  /// The Pro step (Web ServerSetupUpgradeStep), owed on Free servers between
  /// the survey and the handoff. The in-app setup on a phone never shows it:
  /// Web's dedicated native surface skips it so setup does not point at
  /// outside payment, and the handoff after it retires it there.
  bool get upgradeOwed =>
      managementMap(projection?['postSetup'])['upgradePending'] == true &&
      !const {
        TargetPlatform.iOS,
        TargetPlatform.android,
      }.contains(defaultTargetPlatform);

  RaftSetupProStatus proStatus = RaftSetupProStatus.idle;

  /// The price and seats the step quotes, read once per server.
  ProOfferFacts? proFacts;
  ProOfferRead? _proRead;

  Widget proStep() {
    if (_proRead == null) {
      final read = _proRead = ProOfferRead(w);
      unawaited(
        read.load().then((facts) {
          if (mounted && facts != null && identical(_proRead, read)) {
            setState(() => proFacts = facts);
          }
        }),
      );
    }
    final pricing = proFacts?.pricing, billing = proFacts?.billing;
    return RaftSetupProCard(
      key: const ValueKey('setup-upgrade'),
      offer: RaftProOfferPanel(
        price: proSeatPrice(context, pricing),
        highlights: proHighlights(context),
      ),
      details: pricing == null || billing == null
          ? null
          : ProOfferSeats(pricing: pricing, billing: billing),
      status: proStatus,
      onNotNow: () => answerUpgrade(checkout: false),
      onUpgrade: () => answerUpgrade(checkout: true),
      onSwitchServer: widget.onSwitchServer,
      onDeleteServer: deleteServer,
      showDeleteServer: ownerDeletes,
    );
  }

  /// Either answer retires the step (POST setup-upgrade-prompt, which answers
  /// the fresh projection). Upgrade opens the Web's checkout first, with no
  /// request before the browser (every paid action opens the Web). A failed
  /// answer lets the owner through: the step comes back on the next read.
  Future<void> answerUpgrade({required bool checkout}) async {
    if (proStatus != RaftSetupProStatus.idle) return;
    final generation = w.client.generation, scope = authority;
    bool current() => mounted && accepts(generation) && scope == authority;
    setState(
      () => proStatus = checkout
          ? RaftSetupProStatus.checkout
          : RaftSetupProStatus.notNow,
    );
    // Web answers the step only once checkout started: a browser that does
    // not open keeps the step for another try (no request before it opens).
    if (checkout) {
      final opened = await w.openWebBilling(gate: WebBillingGate.general);
      if (!opened && mounted) {
        showRaftToast(context, 'Could not open this address.');
      }
      if (!opened || !current()) {
        if (current()) setState(() => proStatus = RaftSetupProStatus.idle);
        return;
      }
    }
    try {
      final result = await w.client.post('$base/setup-upgrade-prompt');
      if (current()) {
        projection = managementMap(result);
        _reportAnnouncementGate(w.server!.id);
      }
    } catch (_) {
      if (current()) await reload();
    }
    // Another server's step (clearData reset it) is not this answer's to end.
    if (current()) setState(() => proStatus = RaftSetupProStatus.idle);
  }

  /// The handoff's "Let's go" / "Skip for now": the server stamps the owner's
  /// acknowledgment and the step goes away.
  Future<void> handoffDone() => run(() async {
    final generation = w.client.generation, scope = authority;
    final result = await w.client.post('$base/setup-handoff');
    if (accepts(generation) && scope == authority) {
      projection = managementMap(result);
    }
  });

  /// The server's official onboarding agent (CreateAgentDialog records it),
  /// or the one this session created.
  Map<String, dynamic>? get onboardingAgent {
    final id = w.server?.json['officialOnboardingAgentId'] ?? createdAgentId;
    if (id is! String || id.isEmpty) return null;
    return w.services.entityDirectory
        .rows(WorkspaceEntityKind.agents)
        .where((a) => a['id'] == id && a['deletedAt'] == null)
        .firstOrNull;
  }

  /// What the handoff watches of her: a change re-renders it.
  String? _handoffSignature;
  String handoffSignature() {
    final agent = onboardingAgent;
    return [
      for (final key in const [
        'id',
        'name',
        'displayName',
        'runtime',
        'machineId',
        'status',
        'activity',
        'activityKind',
        'activityDetailKind',
        'detailKind',
        'activityErrorCode',
        'lastRuntimeError',
        'spawnFailure',
      ])
        '${agent?[key]}',
      '${computerNameOf(w, '${agent?['machineId']}')}',
    ].join('\u0000');
  }

  /// ServerSetupHandoffStep + useFirstAgentStartFailure: whether the first
  /// agent could not start, and its next step (Sign in where the error or
  /// the Computer says signed out, else another runtime on her profile).
  RaftFirstAgentStartFailure? firstAgentStartFailureView() {
    final agent = onboardingAgent;
    final failure = firstAgentStartFailure(agent);
    final runtime = '${agent?['runtime'] ?? ''}';
    final authRuntime = runtime.isEmpty ? null : signInRuntimeFor(runtime);
    final machineId = agent?['machineId'] is String
        ? agent!['machineId'] as String
        : '';
    final serverId = w.server?.id;
    _watchRuntimeAuth(
      serverId,
      failure != null && authRuntime != null && machineId.isNotEmpty
          ? machineId
          : null,
    );
    if (agent == null || failure == null) return null;
    final view = _runtimeAuth.view;
    final signInNext =
        authRuntime != null &&
        (failure.signIn ||
            runtimeSignInState(view, runtime) == RuntimeSignInState.signedOut);
    final canSignIn =
        signInNext &&
        view != null &&
        view.canActNow &&
        machineId.isNotEmpty &&
        serverId != null;
    final agentId = '${agent['id']}';
    return RaftFirstAgentStartFailure(
      agentName: agentRowName(agent),
      runtimeName:
          setupRuntimeInfo(runtime)?.displayName ??
          rackRuntimeDisplayName(runtime),
      computerName: machineId.isEmpty ? null : computerNameOf(w, machineId),
      signInNext: signInNext,
      onSignIn: canSignIn
          ? () => unawaited(
              signInFirstAgent(
                serverId,
                machineId,
                agentId,
                runtime,
                authRuntime,
              ),
            )
          : null,
      // Her runtime is changed on her profile: finish setup there.
      onSwitchRuntime: () async {
        if (busy) return;
        final generation = w.client.generation, scope = authority;
        await handoffDone();
        // Not on a server the owner moved to meanwhile.
        if (error == null && accepts(generation) && scope == authority) {
          w.openProfile(RaftProfileKind.agent, agentId);
        }
      },
    );
  }

  /// Sign in opens the runtime picker's sign-in dialog; once the Computer
  /// then reports the runtime signed in, start her again (a manual start
  /// also lifts the server's automatic-restart pause).
  Future<void> signInFirstAgent(
    String serverId,
    String machineId,
    String agentId,
    String runtime,
    String authRuntime,
  ) async {
    final generation = w.client.generation, scope = authority;
    bool current() => accepts(generation) && scope == authority;
    final client = runtimeAuthClientOf(w);
    await showComputerRuntimeSignInDialog(
      context,
      controller: w,
      client: client,
      serverId: serverId,
      machineId: machineId,
      runtimeId: runtime,
      runtime: authRuntime,
    );
    // Closed after the owner left this server (or the step): not hers now.
    if (!current()) return;
    client.invalidate(serverId, machineId);
    try {
      final latest = await client.read(serverId, machineId);
      if (!current() ||
          runtimeSignInState(latest, runtime) != RuntimeSignInState.signedIn) {
        return;
      }
      await w.command('POST', '/agents/$agentId/start', data: {});
    } catch (_) {
      // Web: a failed read or start leaves the step as it is.
    }
  }

  /// The connected Computer's runtime sign-in state (the rows and Sign in),
  /// read while it is online (Web useRuntimeAuthView).
  late final _runtimeAuth = RuntimeAuthViewWatch(onChange: _rebuild);
  (RuntimeAuthClient, String, String)? _runtimeAuthTarget;

  /// Check again's wait for the Computer's answer (useRuntimeRescan).
  late final _recheck = RuntimeRecheck(onChange: _rebuild);

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _watchRuntimeAuth(String? serverId, String? machineId) {
    final target = serverId == null || machineId == null
        ? null
        : (runtimeAuthClientOf(w), serverId, machineId);
    if (target == _runtimeAuthTarget) return;
    _runtimeAuthTarget = target;
    if (target == null) {
      _runtimeAuth.start(runtimeAuthClientOf(w), '', '', enabled: false);
    } else {
      _runtimeAuth.start(target.$1, target.$2, target.$3);
    }
  }

  /// ServerSetupComputerRuntimeStep fed by the server's projection (the
  /// verdicts) and the machine list (the computer being connected).
  Widget computerStep(Map<String, dynamic> current) {
    final status = '${current['runtimeStatus'] ?? 'unknown'}';
    final ready = status == 'ready_recommended' || status == 'ready_other';
    final answered = status == 'not_ready' || status == 'error';
    final machines = setupMachines ?? const <Map<String, dynamic>>[];
    final computers = [
      for (final m in machines)
        if (m['isComputer'] != false) m,
    ];
    final computer =
        computers.where((m) => m['status'] == 'online').firstOrNull ??
        computers.firstOrNull;
    final online = computer != null
        ? computer['status'] == 'online'
        : current['computerStatus'] == 'online';
    final serverId = w.server?.id;
    final computerId = computer == null ? null : '${computer['id']}';
    _watchRuntimeAuth(serverId, online ? computerId : null);
    RuntimeSignInState signInOf(String id) =>
        runtimeSignInState(_runtimeAuth.view, id);
    final named = namedSetupRuntimes(managementRows(current['runtimeOptions']));
    RaftSetupRuntime entry(SetupRuntimeEntry e) => RaftSetupRuntime(
      id: e.info.id,
      displayName: e.info.displayName,
      abbreviation: e.info.abbreviation,
      detected: e.detected,
      recommended: e.recommended,
      signedOut: signInOf(e.info.id) == RuntimeSignInState.signedOut,
      limited: e.limited,
      capabilityHint: e.capabilityHint,
      installCommand: runtimeInstallCommands[e.info.id],
    );
    final recommended = [
      for (final id in recommendedRuntimeIds)
        for (final e in named)
          if (e.info.id == id) entry(e),
    ];
    final supported =
        [
          for (final e in named)
            if (!e.recommended) entry(e),
        ]..sort(
          (a, b) => a.displayName.toLowerCase().compareTo(
            b.displayName.toLowerCase(),
          ),
        );
    // Everything the Computer found, signed-out ones named as such.
    final detected = [
      for (final e in named)
        if (e.detected && e.info.id != 'builtin') e.info,
    ];
    // The runtime the step leads with: of the selectable rows, the first
    // known signed in, else the first not known signed out.
    final selectable = [
      for (final e in named)
        if (e.option['canSelectInThisContext'] == true) e.info.id,
    ];
    final preferred = pickSignedInRuntime(selectable, signInOf);
    final signInNeeded = ready && preferred == null && selectable.isNotEmpty;
    // The Computer's own detection state, and Check again's wait for it.
    final detection = computer?['runtimeDetection'];
    final detectionStatus = detection is Map ? detection['status'] : null;
    // Whose answer: a press on another server or Computer says nothing here.
    final answerKey =
        '$serverId/$computerId/${runtimeDetectionAnswerKey(computer)}';
    final recheck = _recheck.statusFor(answerKey);
    final detecting =
        online &&
        !ready &&
        (detectionStatus == 'pending' ||
            recheck == RuntimeRecheckStatus.running);
    final hintReason = !online || ready || detecting
        ? null
        : detectionStatus == 'incomplete'
        ? RaftSetupRuntimesHintReason.incomplete
        : !answered
        ? RaftSetupRuntimesHintReason.quiet
        : null;
    final canReset = managementStrings(current['allowedExits'])
        .contains('reset');
    final offline = managementRows(current['offlineComputers']);
    final recovering = !online && current['hasConnectedComputer'] == true;
    final rows = offline.isNotEmpty
        ? offline
        : [
            if (computer != null)
              {
                'name': computer['name'],
                'lastHeartbeat': null,
                'isComputer': computer['isComputer'],
              },
          ];
    final commands = ComputerSetupCommands.build(
      slug: w.server?.string('slug') ?? '',
      serverUrl: w.client.origin,
      windows: windowsCommands,
    );
    return RaftSetupComputerCard(
      key: const ValueKey('setup-computer'),
      computerName: computer == null ? null : '${computer['name']}',
      computerOnline: online,
      waiting: computer != null && !online,
      runtimeReady: ready,
      runtimeNames: [for (final r in detected) r.displayName],
      signedOutRuntimeNames: {
        for (final r in detected)
          if (signInOf(r.id) == RuntimeSignInState.signedOut) r.displayName,
      },
      runtimeAnswered: answered,
      detectingRuntimes: detecting,
      signInNeeded: signInNeeded,
      expandedRuntimeDefault: preferred ?? selectable.firstOrNull,
      recommendedRuntimes: recommended,
      supportedRuntimes: supported,
      runtimesHint: hintReason == null
          ? null
          : RaftSetupRuntimesHint(
              reason: hintReason,
              waitKey: computerId,
              immediate: recheck == RuntimeRecheckStatus.failed,
              canCheckAgain:
                  computer != null &&
                  canRescanComputerRuntimes(w, computer) &&
                  !_recheck.forbiddenFor(answerKey),
              // No machine list (a failed read): nothing to ask, and nobody
              // to send the owner to.
              onCheckAgain: computerId == null
                  ? null
                  : () => _recheck.start(
                      answerKey,
                      () => rescanComputerRuntimes(w, computerId),
                      forbidden: (e) =>
                          e is RaftRuntimeRescanFailure && e.forbidden,
                    ),
              onStartOver: canReset ? reset : null,
            ),
      signInNotice: serverId == null || computerId == null
          ? null
          : (runtime) => RuntimeSignInNotice(
              controller: w,
              serverId: serverId,
              machineId: computerId,
              machineName: '${computer!['name']}',
              runtimeId: runtime.id,
              enabled: true,
            ),
      offlineComputers: [
        for (final m in rows)
          RaftSetupOfflineComputer(
            '${m['name']}',
            lastSeen: m['lastHeartbeat'] == null
                ? null
                : resourceRelativeTime(
                    '${m['lastHeartbeat']}',
                    now: widget.now?.call(),
                    locale: Localizations.localeOf(context).toLanguageTag(),
                  ),
          ),
      ],
      recovering: recovering,
      legacyDaemon: rows.any((m) => m['isComputer'] == false),
      guidePlatform: windowsCommands ? 'windows' : 'mac-linux',
      onGuidePlatform: (v) => setState(() => windowsCommands = v == 'windows'),
      guideCommands: commands == null
          ? null
          : (commands.install, commands.setup),
      guideInstallAndSetup: commands?.installAndSetup,
      serverSlug: w.server?.string('slug'),
      canReset: canReset,
      loading: busy,
      error: error ?? setupMachinesError,
      onStartOver: reset,
      onNext: () {
        if (current['phase'] == 'not_started' &&
            managementMap(current['sideEffectState'])['transitions'] ==
                'enabled') {
          transition('start');
        } else {
          run(() async {});
        }
      },
      onSwitchServer: busy ? null : widget.onSwitchServer,
      onDeleteServer: deleteServer,
      showDeleteServer: ownerDeletes,
      onCopyInstallCommand: (id, command) =>
          Clipboard.setData(ClipboardData(text: command)),
    );
  }
}
