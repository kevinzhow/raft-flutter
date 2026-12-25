// Web v1.71.2 Settings › IM bridges › Feishu (components/settings/
// FeishuBridgeCard.tsx, design "飞书 bridge MVP" 1.1-1.3): build the app in
// Feishu, enter its credentials, add the callback URL, then the connection.
// Owners and admins change it; members read the connection; guests never
// reach the page. Credentials are write-only: the inputs are cleared as soon
// as a form is submitted, and nothing ever reads them back. The pairs and
// deliveries sections arrive in the next change of this slice.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/feishu_bridge_provisioning.dart';
import '../data/feishu_bridge_setup.dart';
import '../data/workspace_controller.dart';
import 'feishu_bridge_card_steps.dart';
import 'feishu_bridge_deliveries.dart';
import 'feishu_bridge_pairs.dart';
import 'icu_message.dart';
import 'feishu_bridge_status.dart';

/// What the card says went wrong. `fromCheck`: a failed manual read, cleared
/// by the next good one.
typedef _CardError = ({String message, int? minutes, bool fromCheck});

bool _sameConnection(
  FeishuBridgeConnectionRef ref,
  FeishuBridgeConnection? connection,
) =>
    connection != null &&
    ref.registrationId == connection.registrationId &&
    ref.connectionEpoch == connection.connectionEpoch;

class FeishuBridgeCard extends StatefulWidget {
  const FeishuBridgeCard({
    super.key,
    required this.controller,
    required this.canManage,
    this.healthReason,
    this.onShownChange,
    this.channels = const [],
  });

  final WorkspaceController controller;
  final bool canManage;

  /// The server's Raft channels a pair can use (public and private).
  final List<FeishuBridgeRaftChannel> channels;

  /// Told whenever the connection the card shows changes (set up,
  /// reconnected, replaced, disconnected), as an opaque key: a page that
  /// shows more of the same connection reads again then.
  final void Function(String key, FeishuBridgeConnectionRef? connection)?
  onShownChange;

  /// What the IM bridges overview says is wrong with this connection
  /// (`permission_missing`, …): the Status block keeps a problem it knows and
  /// tells a member about it.
  final String? healthReason;

  @override
  State<FeishuBridgeCard> createState() => _FeishuBridgeCardState();
}

class _FeishuBridgeCardState extends State<FeishuBridgeCard>
    with WidgetsBindingObserver {
  FeishuBridgeProvisioningApi get _api =>
      FeishuBridgeProvisioningApi(widget.controller.client);

  FeishuBridgeProvisioningResponse? _response;

  /// The scopes the connected app was last seen to lack, and files given up
  /// lately (managers; read after each shown read).
  List<String> _missingScopes = const [];
  int _unsentFiles = 0;

  /// The connection shown, as a key: a change of it is told to
  /// `onShownChange` once, when the answer that changed it is shown.
  String? _shownKey;

  /// The read of the notes failed: the Status block says its details couldn't
  /// be loaded, with Try again.
  bool _notesFailed = false;
  bool _loadFailed = false;

  /// A read was refused for want of access: nothing of the connection is
  /// shown any more.
  bool _accessLost = false;
  _CardError? _error;
  bool _busy = false;
  String _setupStep = 'build';

  /// The connection the Replace form and the Disconnect confirmation were
  /// opened for: each shows only while that is still the connection.
  FeishuBridgeConnectionRef? _replacingFor, _confirmingFor;
  bool _disconnected = false;

  /// No longer an owner or admin, as the server said: managing stops until a
  /// read made after every change says otherwise.
  bool _authorityRefused = false;

  /// "You can no longer manage this Feishu connection" over the member view.
  // ignore: raft_lints/avoid_imperative_notice_state -- One boolean code, cleared by banner Close or the next manager view; no sentence is stored.
  bool _demotedNotice = false;

  /// What the last change said about each pair (an enable's result, a refused
  /// resume), under its row.
  // ignore: raft_lints/avoid_imperative_notice_state -- Notice codes cleared by the next read or change; sentences are looked up when drawn.
  Map<String, String> _pairNotes = const {};

  /// Pairs an enable found in an external group, at the epoch it saw: kept
  /// across later changes and reads until that pair is observed again.
  Map<String, int> _externalAt = const {};

  /// Until when preflight and enable wait after their own 429; credential
  /// forms stay usable.
  ({DateTime until, int minutes})? _pairChecksBlocked;
  Timer? _pairBlockedTimer;

  /// Until when credential forms wait after a 429 (the server's Retry-After).
  DateTime? _blockedUntil;
  Timer? _blockedTimer, _pollTimer;
  bool _checking = false;

  // Reads: bumped when a change starts and again when it ends, so a read sent
  // at any point before a change finished answers for an older state and is
  // dropped.
  int _readGeneration = 0;

  /// Changes: the latest one started; only its answer is shown.
  int _latestChange = 0;

  /// Reads, numbered as they start: an answer older than one already shown is
  /// dropped.
  int _readsStarted = 0, _readShown = 0;

  /// Reads and changes out at the same time: a read that overlapped a change
  /// may have seen the state before the change committed, so only its news of
  /// lost authority is believed, and a fresh read follows the change.
  int _readsOut = 0, _changesOut = 0;
  bool _readOverlappedChange = false;

  // Each read of the notes is numbered: only the latest one's answer is kept.
  int _notesStarted = 0;

  /// Whose details the notes are shown for: one registration and epoch, never
  /// the next connection.
  String? _detailsFor;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load('initial'));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _blockedTimer?.cancel();
    _pairBlockedTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (_waitingForCallback) unawaited(_recheckLoad(false));
  }

  bool get _managing =>
      widget.canManage && _response?.viewer == 'manager' && !_authorityRefused;

  bool get _waitingForCallback {
    final response = _response;
    return response != null &&
        _managing &&
        feishuBridgeStage(response, _setupStep).kind == 'callback';
  }

  /// Starts or stops the callback verification poll for the current state.
  void _syncPolling() {
    final want = mounted && _waitingForCallback;
    if (want && _pollTimer == null) {
      // ignore: raft_lints/avoid_unreviewed_idle_work -- Feishu callback verification poll (Web useStatusRecheck): runs only while the callback step waits, each tick is one settle-timeout read, and _syncPolling stops it when the connection verifies or the card goes away.
      _pollTimer = Timer.periodic(
        feishuBridgeCallbackPoll,
        (_) => unawaited(_recheckLoad(false)),
      );
    } else if (!want && _pollTimer != null) {
      _pollTimer!.cancel();
      _pollTimer = null;
    }
  }

  /// The connection shown. Another connection drops the previous details at
  /// once; until its own arrive the Status block says what the overview knows.
  void _show(FeishuBridgeProvisioningResponse? value) {
    final connection = value?.connection;
    final owner = connection == null
        ? null
        : '${connection.registrationId}:${connection.connectionEpoch}';
    final other = owner != _detailsFor;
    if (other) {
      _detailsFor = owner;
      _notesStarted++;
    }
    final key = connection == null
        ? 'none'
        : '${connection.registrationId}:${connection.connectionEpoch}:${connection.installState}:${connection.callbackVerifiedAt == null ? 'unverified' : 'verified'}';
    final changed = key != _shownKey;
    _shownKey = key;
    setState(() {
      _response = value;
      _pairNotes = const {};
      if (other) {
        _missingScopes = const [];
        _unsentFiles = 0;
        _notesFailed = false;
      }
    });
    if (changed) widget.onShownChange?.call(key, connection?.ref);
  }

  /// The server says this person no longer manages the connection: the
  /// manager parts go at once.
  void _demote({required bool wasManaging}) {
    setState(() {
      if (wasManaging) _demotedNotice = true;
      _authorityRefused = true;
      _replacingFor = null;
      _confirmingFor = null;
    });
  }

  /// The notes for the read numbered `order`: only the newest shown read's
  /// answer is kept. Best effort: a failed read shows no banner on the card;
  /// the Status block says its details couldn't be loaded.
  Future<void> _readNotes(int order) async {
    final mine = ++_notesStarted;
    bool current() => _notesStarted == mine && _readShown == order;
    try {
      final notes = await _api.outboundNotes();
      if (!mounted || !current()) return;
      setState(() {
        _missingScopes = notes.missingScopes;
        _unsentFiles = notes.unsentFileCount;
        _notesFailed = false;
      });
    } catch (_) {
      if (mounted && current()) setState(() => _notesFailed = true);
    }
  }

  Future<void> _load(String kind) async {
    final generation = _readGeneration;
    final order = ++_readsStarted;
    _readsOut++;
    if (_changesOut > 0) _readOverlappedChange = true;
    bool newest() => mounted && order > _readShown;
    bool afterEveryChange() => _readGeneration == generation;
    final wasManaging = _managing;
    try {
      final value = await _api.load(timeout: feishuBridgeReadTimeout);
      if (!newest()) return;
      if (!afterEveryChange()) {
        if (value.viewer != 'manager') _demote(wasManaging: wasManaging);
        return;
      }
      _readShown = order;
      _show(value);
      if (value.viewer == 'manager' && value.connection != null) {
        unawaited(_readNotes(order));
      } else if (mounted) {
        setState(() {
          _missingScopes = const [];
          _unsentFiles = 0;
          _notesFailed = false;
        });
      }
      if (mounted) {
        setState(() {
          _loadFailed = false;
          _accessLost = false;
          if (value.viewer == 'manager') _authorityRefused = false;
          if (_error?.fromCheck ?? false) _error = null;
        });
      }
      if (value.viewer != 'manager') {
        _demote(wasManaging: wasManaging);
      }
      _syncPolling();
    } catch (cause) {
      if (!newest()) return;
      if (isFeishuBridgeAccessRefused(cause)) {
        // Refused outright (believed even from a read that overlapped a
        // change): drop the connection, its forms and any open confirmation.
        _readShown = order;
        _show(null);
        if (mounted) {
          setState(() {
            _replacingFor = null;
            _confirmingFor = null;
            _authorityRefused = true;
            _accessLost = true;
          });
        }
        _syncPolling();
        return;
      }
      if (!afterEveryChange()) return;
      // A passing failure keeps what the card shows; the first read has
      // nothing to keep.
      if (kind == 'initial') {
        setState(() => _loadFailed = true);
      } else if (kind == 'manual') {
        setState(
          () => _error = (
            message: feishuBridgeErrorMessageId(cause),
            minutes: null,
            fromCheck: true,
          ),
        );
      }
    } finally {
      _readsOut--;
    }
  }

  Future<bool> _recheckLoad(bool manual) async {
    if (manual && mounted) setState(() => _checking = true);
    await _load(manual ? 'manual' : 'auto');
    if (mounted) setState(() => _checking = false);
    return true;
  }

  /// Runs one change: the latest one started is the only answer shown; a
  /// stale form or refused authority reads the state again.
  Future<bool> _mutate(
    Future<FeishuBridgeProvisioningResponse> Function() run, {
    bool Function(Object cause)? explain,
  }) async {
    final mine = ++_latestChange;
    _readGeneration += 1;
    _changesOut += 1;
    if (_readsOut > 0) _readOverlappedChange = true;
    setState(() {
      _busy = true;
      _error = null;
      _pairNotes = const {};
    });
    var readAgain = false;
    var done = false;
    try {
      final value = await run();
      if (_latestChange == mine && mounted) _show(value);
      done = true;
    } catch (cause) {
      final retryAfter = feishuBridgeRetryAfterSeconds(cause);
      if (explain?.call(cause) ?? false) {
        // Said where it belongs.
      } else if (retryAfter != null &&
          feishuBridgeRefusalCode(cause) == 'feishu_pair_check_rate_limited') {
        _blockPairChecks(Duration(seconds: retryAfter));
      } else if (retryAfter != null) {
        final minutes = math.max(1, (retryAfter / 60).ceil());
        setState(
          () => _error = (
            message: 'Too many requests. Try again in {minutes, plural, one {# minute} other {# minutes}}.',
            minutes: minutes,
            fromCheck: false,
          ),
        );
        _blockCredentialForms(Duration(seconds: retryAfter));
      } else {
        setState(
          () => _error = (
            message: feishuBridgeErrorMessageId(cause),
            minutes: null,
            fromCheck: false,
          ),
        );
      }
      // No longer an owner or admin: the manager parts go, a notice says so
      // instead of the error, and a read shows what this person may see now.
      if (isFeishuBridgeAuthorityRefused(cause)) {
        _demote(wasManaging: _managing);
        if (mounted) setState(() => _error = null);
      }
      // A form made for a state that is gone, or a refused authority: show
      // the state as it is now.
      readAgain =
          isFeishuBridgeStaleForm(cause) ||
          isFeishuBridgeAuthorityRefused(cause);
    } finally {
      _readGeneration += 1;
      _changesOut -= 1;
      if (mounted && _latestChange == mine) setState(() => _busy = false);
    }
    // A read overlapped this change: read again once nothing is out, so the
    // card ends on the truth.
    if (_changesOut == 0 && _readOverlappedChange) {
      _readOverlappedChange = false;
      readAgain = true;
    }
    if (readAgain) unawaited(_load('auto'));
    _syncPolling();
    return done;
  }

  /// The credential forms wait out a 429 (Retry-After), then open again.
  void _blockCredentialForms(Duration wait) {
    _blockedTimer?.cancel();
    setState(() => _blockedUntil = DateTime.now().add(wait));
    _blockedTimer = Timer(wait, () {
      if (mounted) setState(() => _blockedUntil = null);
    });
  }

  /// Preflight and enable wait out their own 429; the credential forms stay
  /// usable.
  void _blockPairChecks(Duration wait) {
    _pairBlockedTimer?.cancel();
    final minutes = math.max(1, (wait.inSeconds / 60).ceil());
    setState(
      () => _pairChecksBlocked = (
        until: DateTime.now().add(wait),
        minutes: minutes,
      ),
    );
    _pairBlockedTimer = Timer(wait, () {
      if (mounted) setState(() => _pairChecksBlocked = null);
    });
  }

  Future<bool> _pair({
    required String raftChannelId,
    required String feishuChatId,
  }) => _mutate(
    () => _api.pair(raftChannelId: raftChannelId, feishuChatId: feishuChatId),
  );

  Future<bool> _changePair(String change, FeishuBridgePairRef target) =>
      _mutate(
        () => _api.changePair(change, target),
        // A resume refused because the bot isn't in the group (or that
        // couldn't be checked) is said under the pair.
        explain: (cause) {
          final code = feishuBridgeRefusalCode(cause);
          if (change != 'resume' ||
              (code != 'feishu_bot_not_in_chat' &&
                  code != 'feishu_membership_unverified')) {
            return false;
          }
          setState(
            () => _pairNotes = {
              target.bindingId: feishuBridgeErrorMessageId(cause),
            },
          );
          return true;
        },
      );

  Future<bool> _enable(List<FeishuBridgePairRef> targets) async {
    final connection = _response?.connection;
    if (connection == null) return false;
    final asked = {
      for (final target in targets) target.bindingId: target.bindingEpoch,
    };
    return _mutate(() async {
      final answer = await _api.enable(connection.ref, targets);
      if (mounted) {
        setState(() {
          final next = {..._externalAt};
          for (final entry in answer.results) {
            if (entry.result == 'external') {
              final epoch = asked[entry.bindingId];
              if (epoch != null) next[entry.bindingId] = epoch;
            } else {
              next.remove(entry.bindingId);
            }
          }
          _externalAt = next;
          _pairNotes = {
            for (final entry in answer.results)
              entry.bindingId: ?feishuBridgePairResultLabels[entry.result],
          };
        });
      }
      return answer.provisioning;
    });
  }

  /// The deliveries list or a decision was refused for want of authority:
  /// managing stops and a read says what now.
  void _deliveriesRefused() {
    _demote(wasManaging: _managing);
    unawaited(_load('auto'));
  }

  Future<bool> _connect({
    required String appId,
    required String appSecret,
    required String encryptKey,
    required String verificationToken,
  }) async {
    final done = await _mutate(
      () => _api.connect(
        appId: appId,
        appSecret: appSecret,
        encryptKey: encryptKey,
        verificationToken: verificationToken,
      ),
    );
    // A new connection: the last one's disconnect notice no longer applies.
    if (done && mounted) setState(() => _disconnected = false);
    return done;
  }

  Future<bool> _replace({
    required String appSecret,
    required String encryptKey,
    required String verificationToken,
  }) async {
    // The connection the form was opened for, never a newer one.
    final target = _replacingFor;
    if (target == null) return false;
    final done = await _mutate(
      () => _api.replaceCredentials(
        target,
        FeishuBridgeCredentialReplacement(
          appSecret: appSecret,
          encryptKey: encryptKey,
          verificationToken: verificationToken,
        ),
      ),
    );
    if (done && mounted) setState(() => _replacingFor = null);
    return done;
  }

  Future<void> _disconnect(FeishuBridgeConnectionRef target) async {
    setState(() => _confirmingFor = null);
    final done = await _mutate(() => _api.disconnect(target));
    if (done && mounted) {
      setState(() {
        _setupStep = 'build';
        _disconnected = true;
      });
    }
  }

  Future<void> _openDisconnect() async {
    final connection = _response?.connection;
    if (connection == null) return;
    final target = connection.ref;
    setState(() {
      _error = null;
      _confirmingFor = target;
    });
    await showRaftDialog<bool>(
      context: context,
      builder: (_) => RaftConfirmDialog(
        title: raftText(context, 'Disconnect Feishu?'),
        message: raftText(
          context,
          "Messages stop syncing between Feishu and every paired channel, and the app's credentials are deleted from Raft. Messages already synced stay in their channels.",
        ),
        confirmLabel: raftText(context, 'Disconnect Feishu'),
        confirmVariant: RaftButtonRecipeVariant.danger,
        confirmKey: const ValueKey('feishu-bridge-disconnect-confirm'),
        onConfirm: () => _disconnect(target),
      ),
    );
    if (mounted && _confirmingFor == target) {
      setState(() => _confirmingFor = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_accessLost) {
      return RaftBanner(
        key: const ValueKey('feishu-bridge-access-lost'),
        status: RaftBannerRecipeStatus.warning,
        size: RaftBannerRecipeSize.lg,
        glyph: RaftGlyph.alertTriangle,
        title: raftText(context, 'Raft for Feishu'),
        description: raftText(
          context,
          "You no longer have access to this server's Feishu connection.",
        ),
      );
    }
    final response = _response;
    if (response == null) {
      if (_loadFailed) {
        return RaftBanner(
          key: const ValueKey('feishu-bridge-load-failed'),
          status: RaftBannerRecipeStatus.warning,
          size: RaftBannerRecipeSize.lg,
          glyph: RaftGlyph.alertTriangle,
          title: raftText(context, 'Raft for Feishu'),
          description: raftText(
            context,
            "Couldn't load the Feishu connection. Refresh to try again.",
          ),
        );
      }
      final t = RaftTokens.of(context);
      return RaftCard(
        key: const ValueKey('feishu-bridge-loading'),
        padding: const EdgeInsets.all(RaftSpace.x4),
        child: Row(
          spacing: RaftSpace.x2,
          children: [
            const RaftSpinner(size: 16),
            Expanded(
              child: Text(
                raftText(context, 'Loading Feishu setup…'),
                style: t.scale(RaftTypeScale.callout, color: t.strong),
              ),
            ),
          ],
        ),
      );
    }
    final t = RaftTokens.of(context);
    final connection = response.connection;
    final stage = feishuBridgeStage(response, _setupStep);
    final managing = _managing;
    final railStep = feishuBridgeStepNumber(stage, response.pairs);
    final showRail = managing && railStep != null;
    final replacing =
        _replacingFor != null && _sameConnection(_replacingFor!, connection);
    final confirming =
        _confirmingFor != null && _sameConnection(_confirmingFor!, connection);
    // A form or confirmation whose connection changed under it closes and
    // says so.
    final changedUnderForm =
        (_replacingFor != null && !replacing) ||
        (_confirmingFor != null && !confirming);
    final blocked = _blockedUntil != null;
    final error = _error;

    Widget closeBanner({
      required Key key,
      required String description,
      required VoidCallback onClose,
      RaftBannerRecipeStatus status = RaftBannerRecipeStatus.warning,
    }) => RaftBanner(
      key: key,
      status: status,
      size: RaftBannerRecipeSize.sm,
      glyph: RaftGlyph.alertTriangle,
      description: description,
      onClose: onClose,
      closeLabel: raftText(context, 'Close'),
    );

    return RaftCard(
      key: const ValueKey('feishu-bridge-card'),
      padding: const EdgeInsets.all(RaftSpace.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x4,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.start,
            spacing: RaftSpace.x3,
            runSpacing: RaftSpace.x1,
            children: [
              Text(
                raftText(context, 'Raft for Feishu'),
                key: const ValueKey('feishu-bridge-title'),
                style: t.scale(RaftTypeScale.headline, color: t.strong),
              ),
              if (!managing)
                RaftBadge(
                  label: raftText(context, 'View only'),
                  variant: RaftBadgeRecipeVariant.muted,
                ),
            ],
          ),
          if (showRail)
            RaftSteps(
              key: const ValueKey('feishu-bridge-steps'),
              current: railStep - 1,
              semanticLabel: raftText(context, 'Feishu setup progress'),
              steps: [
                for (final step in feishuBridgeSteps)
                  RaftStep(
                    title: raftText(
                      context,
                      feishuBridgeStepLabels[step] ?? step,
                    ),
                  ),
              ],
            ),
          if (connection != null)
            FeishuBridgeStatus(
              manager: managing,
              // The installation's state, never the form's.
              reauthRequired: connection.installState == 'reauth_required',
              canReplace: !replacing,
              missingScopes: managing ? _missingScopes : const [],
              unsentFiles: managing ? _unsentFiles : 0,
              notesFailed: managing && _notesFailed,
              permissionMissing: widget.healthReason == 'permission_missing',
              busy: _busy,
              onReplaceCredentials: () => setState(() {
                _error = null;
                _replacingFor = connection.ref;
              }),
              onReadAgain: () => unawaited(_readNotes(_readShown)),
            ),
          if (_disconnected)
            RaftBanner(
              key: const ValueKey('feishu-bridge-disconnected'),
              status: RaftBannerRecipeStatus.info,
              size: RaftBannerRecipeSize.sm,
              glyph: RaftGlyph.alertTriangle,
              title: raftText(context, 'Feishu is disconnected'),
              description: raftText(
                context,
                'In the Feishu developer console, reset the App Secret, Encrypt Key and Verification Token, or turn off the app.',
              ),
              onClose: () => setState(() => _disconnected = false),
              closeLabel: raftText(context, 'Close'),
            ),
          if (changedUnderForm)
            closeBanner(
              key: const ValueKey('feishu-bridge-connection-changed'),
              description: raftText(
                context,
                'The Feishu connection just changed. Check it before you disconnect.',
              ),
              onClose: () => setState(() {
                _replacingFor = null;
                _confirmingFor = null;
              }),
            ),
          if (_demotedNotice && !managing)
            closeBanner(
              key: const ValueKey('feishu-bridge-demoted'),
              description: raftText(
                context,
                'You can no longer manage this Feishu connection.',
              ),
              onClose: () => setState(() => _demotedNotice = false),
            ),
          if (error != null)
            RaftBanner(
              key: const ValueKey('feishu-bridge-error'),
              status: RaftBannerRecipeStatus.warning,
              size: RaftBannerRecipeSize.sm,
              glyph: RaftGlyph.alertTriangle,
              description: error.minutes == null
                  ? raftText(context, error.message)
                  : icuText(context, error.message, {'minutes': error.minutes}),
              onClose: () => setState(() => _error = null),
              closeLabel: raftText(context, 'Close'),
            ),
          if (connection == null && !managing)
            Text(
              raftText(
                context,
                "This server isn't connected to Feishu yet. A server owner or admin can connect it.",
              ),
              style: t.scale(RaftTypeScale.callout, color: t.muted),
            ),
          if (managing && stage.kind == 'setup' && stage.step == 'build')
            FeishuBridgeBuildAppStep(
              onContinue: () => setState(() {
                _error = null;
                _setupStep = 'credentials';
              }),
            ),
          if (managing && stage.kind == 'setup' && stage.step == 'credentials')
            FeishuBridgeConnectStep(
              busy: _busy,
              blocked: blocked,
              onBack: () => setState(() {
                _error = null;
                _setupStep = 'build';
              }),
              onConnect: _connect,
            ),
          if (managing && connection != null && stage.kind == 'callback')
            FeishuBridgeCallbackStep(
              connection: connection,
              checking: _checking,
              onRecheck: () => unawaited(_recheckLoad(true)),
            ),
          if (connection != null &&
              (stage.kind == 'connected' || stage.kind == 'callback'))
            FeishuBridgeConnectionDetails(
              connection: connection,
              managing: managing,
            ),
          if (connection != null &&
              (stage.kind == 'connected' ||
                  (stage.kind == 'callback' && response.pairs.isNotEmpty)))
            FeishuBridgePairs(
              key: ValueKey(
                '${connection.registrationId}:${connection.connectionEpoch}',
              ),
              api: _api,
              pairs: response.pairs,
              managing: managing,
              busy: _busy,
              outboundReady: response.outboundReady,
              channels: widget.channels,
              notes: _pairNotes,
              externalAt: _externalAt,
              // While Feishu re-verifies the callback (new keys): existing
              // pairs keep their controls; pairing more and enabling wait.
              canAddPairs: stage.kind == 'connected',
              enableBlockedMinutes: _pairChecksBlocked?.minutes,
              onPair: _pair,
              onChangePair: _changePair,
              onEnable: _enable,
            ),
          if (managing &&
              connection != null &&
              (stage.kind == 'connected' ||
                  (stage.kind == 'callback' && response.pairs.isNotEmpty)))
            FeishuBridgeDeliveriesSection(
              key: ValueKey(
                'deliveries:${connection.registrationId}:${connection.connectionEpoch}',
              ),
              client: _api,
              channelNames: {
                for (final channel in widget.channels) channel.id: channel.name,
              },
              revision: _response,
              onAuthorityLost: _deliveriesRefused,
            ),
          if (managing && connection != null && replacing)
            FeishuBridgeReplaceCredentials(
              busy: _busy,
              blocked: blocked,
              onCancel: () => setState(() => _replacingFor = null),
              onReplace: _replace,
            ),
          if (managing && connection != null && !replacing)
            Wrap(
              key: const ValueKey('feishu-bridge-connection-actions'),
              alignment: WrapAlignment.end,
              spacing: RaftSpace.x2,
              runSpacing: RaftSpace.x2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (connection.installState != 'reauth_required')
                  RaftButton(
                    key: const ValueKey('feishu-bridge-replace'),
                    label: raftText(context, 'Replace credentials'),
                    uiVariant: RaftButtonVariant.outline,
                    uiSize: RaftButtonSize.md,
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _error = null;
                            _replacingFor = connection.ref;
                          }),
                  ),
                FeishuBridgeDisconnectButton(
                  busy: _busy,
                  onOpen: () => unawaited(_openDisconnect()),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
