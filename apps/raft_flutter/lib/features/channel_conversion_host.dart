// Source: botiverse/web packages/web/src/components/channel/useChannelConversionController.ts
// and ChannelConversionStrip.tsx (the `enabled` gate) at v1.33.1-source.1
// (da842d091).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/resource_row_reconcile.dart' show rowDeepEquals;
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import 'channel_conversion_strip.dart';
import 'management_support.dart';

final _observations = Expando<Map<String, ConversionObservation>>();

/// One flag read per server, shared by every conversation.
///
/// Web reads `useServerFeatureFlag(EXTERNAL_CHANNELS_FEATURE_FLAG_KEY)`, whose
/// store evaluates once per server and hands the same answer to every mounted
/// consumer (`store/serverFeatureFlags.ts:1-30`). The strip lives in every
/// conversation now, so a read per host would be one request per channel
/// opened.
final _flagReads = Expando<Map<String, _ServerFlag>>();

/// Web `SERVER_FEATURE_FLAG_STALE_MS` (serverFeatureFlags.ts:298): how old the
/// last attempt — an answer or a final failure — must be before the flag is
/// evaluated again on returning to the app.
const conversionFlagStaleAfter = Duration(minutes: 5);

/// The clock the staleness window is measured on. Tests substitute it to reach
/// the re-read without waiting five real minutes; the repo's own pattern
/// (`RequestMeter.clock`, `raftbench_overview_controller.dart`).
DateTime Function() conversionFlagClock = DateTime.now;

/// Web's per-server row: the read in flight, the answer it resolved to, and
/// when the last attempt landed.
class _ServerFlag {
  Future<(bool, bool)>? inFlight;

  /// Unresolved reads off, as Web's `undeterminedSnapshot` does.
  bool on = false;
  bool resolved = false;
  DateTime? at;
}

String _observationScope(WorkspaceController w, String channelId) =>
    '${w.client.generation}|${w.client.user?.id}|${w.server?.id}|${w.server?.string('role')}|$channelId';

/// Web EditChannelDialog.tsx:176-179 `conversionInProgress`: the durable
/// receipt, or a command this client sent that has no receipt yet. The channel
/// type alone is not the authority, so the settings keep the finished
/// external-channel rows away until this settles.
bool channelConversionInProgress(WorkspaceController w, RaftChannel channel) {
  if (_observations[w.client]?[_observationScope(w, channel.id)] != null) {
    return true;
  }
  try {
    final state = ChannelConversionSnapshot.from(channel.json);
    return state.status == 'pending' ||
        const {'pending', 'running', 'failed'}.contains(state.job['status']);
  } on FormatException {
    // An unreadable receipt is not a finished conversion.
    return true;
  }
}

/// How long a conversion that is running is left between reads.
///
/// The server already pushes `channel:updated` with the conversion state after
/// every phase it commits and when the job ends, and the channel row the strip
/// reads is patched with it, so the poll only covers a missed event (a
/// reconnect, a room joined late). Web `CONVERSION_POLL_MS`.
const conversionPollInterval = Duration(seconds: 10);

/// How long a command still looking for its receipt waits between reads.
const conversionObserveInterval = Duration(seconds: 1);

/// The same, once the outcome has been unknown long enough to say so.
const conversionSettledInterval = Duration(seconds: 5);

/// How long an unconfirmed command stays "reconnecting" before it reads as an
/// unknown outcome. Web `CONVERSION_OBSERVATION_CONFIRM_MS`.
const conversionConfirmWindow = Duration(seconds: 10);

/// The client side of a channel being connected with people outside, once it
/// is under way: the durable receipt, the reads that follow it, Retry and
/// Cancel. Conversion starts on its own now (the external-channel invite
/// flow), so there is no Start here.
///
/// It used to live in the channel details; the conversation's strip owns it
/// now, so it follows the conversion while the channel is open rather than
/// only while the details are.
class ChannelConversionHost extends StatefulWidget {
  const ChannelConversionHost({
    super.key,
    required this.controller,
    required this.channel,
  });

  final WorkspaceController controller;
  final RaftChannel channel;

  /// Web ChatPanel.tsx:1978 and ChannelConversionStrip.tsx:51: a DM, a thread
  /// and a Lounge have no strip, and neither does #all.
  static bool hosts(RaftChannel channel) =>
      const {'channel', 'private', 'joint'}.contains(channel.type) &&
      channel.loungeAgentId == null &&
      channel.name != 'all';

  @override
  State<ChannelConversionHost> createState() => _ChannelConversionHostState();
}

class _ChannelConversionHostState
    extends ManagementState<ChannelConversionHost> {
  @override
  WorkspaceController get w => widget.controller;
  String get channelId => widget.channel.id;
  RaftChannel? get currentChannel =>
      w.channels.where((c) => c.id == channelId).firstOrNull;

  /// Web `enabled`: whoever could follow the conversion in the channel details
  /// before, while external channels are on, on any channel but #all.
  bool get manager =>
      w.can('federateChannels') &&
      currentChannel != null &&
      ChannelConversionHost.hosts(widget.channel);

  @override
  String get authority =>
      '${super.authority}|$authorityRevision|$_channelScope';
  String get _channelScope =>
      '$channelId|$manager|${w.can('federateChannels', resource: currentChannel)}|${currentChannel?.joined}|${currentChannel?.archived}';

  @override
  String get snapshotIdentity => '${pageIdentity(w)}|$_channelScope';
  @override
  String get snapshotKey => 'channel-conversion:$channelId';
  @override
  Map<String, Object?> captureSnapshot() => {
    'enabled': enabled,
    'uncertain': uncertain,
    'settled': settled,
    'snapshot': snapshot,
  };
  @override
  bool restoreSnapshot(Map<String, Object?> fields) {
    enabled = fields['enabled'] as bool;
    snapshot = fields['snapshot'] as ChannelConversionSnapshot;
    uncertain = fields['uncertain'] as bool;
    settled = fields['settled'] as bool? ?? false;
    // Every read comes back through here, so the window is only ever topped
    // up, never restarted: restarting it on each read is what kept an
    // unconfirmed command saying "reconnecting" for ever.
    _syncConfirmWindow();
    return true;
  }

  String get scopeKey => _observationScope(w, channelId);
  Map<String, ConversionObservation> get observations =>
      _observations[w.client] ??= {};
  ConversionObservation? get pending => observations[scopeKey];

  bool enabled = false,
      uncertain = false,
      cancelBusy = false,
      retryBusy = false;
  ChannelConversionSnapshot snapshot = const ChannelConversionSnapshot(
    'idle',
    {},
    {},
  );
  Timer? poll;

  /// Runs while [uncertain] holds, and marks the outcome unknown when it ends.
  Timer? confirmWindow;
  bool settled = false;
  StreamSubscription<RaftEvent>? events;
  int revision = 0, authorityRevision = 0;

  @override
  void initState() {
    super.initState();
    startManagement();
    // First visit to this channel: a flag already evaluated for this server
    // shows nothing and reads the channel row at once.
    final row = currentChannel;
    if (loading &&
        manager &&
        row != null &&
        cachedServerFlag(w, channelConversionFlag) == true) {
      enabled = true;
    }
    events = w.client.events.listen((event) {
      if (!{
        'channel:updated',
        'channel:members-updated',
        'channel:authority-updated',
        'channel:removed',
      }.contains(event.name)) {
        return;
      }
      final data = managementMap(event.payload),
          id = data['channelId'] ?? managementMap(data['channel'])['id'];
      if (id != channelId) return;
      final changed = managementMap(data['channel']);
      final old = currentChannel;
      final changesPolicy =
          old != null &&
          ['joined', 'archivedAt', 'channelCapabilities'].any(
            (key) =>
                changed.containsKey(key) &&
                !rowDeepEquals(changed[key], old.json[key]),
          );
      if (event.name != 'channel:updated' || changesPolicy) {
        revision++;
        authorityRevision++;
        // Web never takes the strip away for one of these: it re-reads and
        // lets the answer decide. A real access change reaches the channel row
        // and so the snapshot identity, which blanks it on its own; until then
        // the conversion stays on screen while it revalidates. A removed
        // channel is the one case with nothing left to show.
        if (event.name == 'channel:removed') {
          refreshAuthority();
        } else {
          revalidateAuthority();
        }
      } else {
        reload();
      }
    });
  }

  @override
  void clearData() {
    enabled = false;
    snapshot = const ChannelConversionSnapshot('idle', {}, {});
    setUncertain(false);
    poll?.cancel();
  }

  /// The observation notice is bounded; the truth of the command is not.
  ///
  /// The window runs from when the command left, not from this mount, so
  /// reopening the channel on a conversion whose answer went missing ten
  /// seconds ago says the outcome is unknown at once instead of starting the
  /// wait again (Web `useConversionObservationNotice(pendingCommand.startedAt)`).
  void setUncertain(bool active) {
    if (!active) {
      uncertain = false;
      settled = false;
      confirmWindow?.cancel();
      confirmWindow = null;
      return;
    }
    uncertain = true;
    _syncConfirmWindow();
  }

  /// Arms the window once and leaves it alone after that. What is left of it
  /// is measured from when the command went out, so coming back to a channel
  /// whose answer went missing long ago says the outcome is unknown at once
  /// instead of waiting all over again.
  void _syncConfirmWindow() {
    if (!uncertain || settled || confirmWindow != null) return;
    final startedAt = pending?.startedAt;
    final left =
        conversionConfirmWindow -
        (startedAt == null
            ? Duration.zero
            : DateTime.now().difference(startedAt));
    if (left <= Duration.zero) {
      settled = true;
      return;
    }
    confirmWindow = Timer(left, () {
      confirmWindow = null;
      if (!mounted || !uncertain) return;
      setState(() => settled = true);
    });
  }

  bool same(String source) => mounted && source == authority && manager;

  /// The flag for this server: the answer already recorded, else one read
  /// shared with every other conversation asking at the same time.
  /// The flag for this server, and whether that is a real answer.
  ///
  /// One read per server: consumers share the one in flight, and an attempt
  /// that already landed stands for [conversionFlagStaleAfter] before another
  /// is made. A read that fails resolves off and fail-closed, as Web's
  /// `undeterminedSnapshot` does, so the strip stays hidden without asking
  /// again on the next channel opened — and it is read again on the next load
  /// once the attempt is stale, which `ManagementState` does on returning to
  /// the app. A failed re-read keeps the answer it had
  /// (serverFeatureFlags.ts:467-480).
  ///
  /// The device's remembered answer seeds the first frame ([initState]) but
  /// never stands in for the read: a stale flag must not decide what the
  /// server currently allows.
  Future<(bool, bool)> evaluate() {
    final row = _flagRead.putIfAbsent(_flagScope, _ServerFlag.new);
    final inFlight = row.inFlight;
    if (inFlight != null) return inFlight;
    final at = row.at;
    if (at != null &&
        conversionFlagClock().difference(at) < conversionFlagStaleAfter) {
      return Future.value((row.on, row.resolved));
    }
    return row.inFlight =
        _read()
            .then((on) {
              row
                ..on = on
                ..resolved = true
                ..at = conversionFlagClock();
              return (on, true);
            })
            .onError((Object error, StackTrace stack) {
              row.at = conversionFlagClock();
              return (row.on, row.resolved);
            })
            .whenComplete(() => row.inFlight = null);
  }

  Map<String, _ServerFlag> get _flagRead => _flagReads[w.client] ??= {};
  String get _flagScope => '${w.server?.id}|${w.client.user?.id}';

  Future<bool> _read() async {
    final result = managementMap(
      await w.client.post(
        '/feature-flags/evaluate',
        data: featureFlagEvaluateBody(
          keys: [channelConversionFlag],
          serverId: w.server?.id,
        ),
      ),
    );
    return managementRows(result['evaluations'])
        .any((f) => f['key'] == channelConversionFlag && f['enabled'] == true);
  }

  @override
  Future<void> loadData(int request, int generation) async {
    if (!manager) {
      clearData();
      return;
    }
    final source = authority, sequence = revision;
    bool allowed;
    final flagScope = pageIdentity(w);
    // Web reads the flag from its own store (`useServerFeatureFlag`), which
    // fetches once per server, not once per mount. The strip lives in every
    // conversation now, so evaluating on each load would be one request per
    // channel opened: take the answer already recorded for this server and
    // only ask when it is unknown.
    // A flag read that failed is not an error to report: Web reads the flag
    // off and shows nothing, and the conversion's own reads are what raise the
    // "status could not be confirmed" notice.
    final bool resolved;
    (allowed, resolved) = await evaluate();
    if (resolved) {
      rememberServerFlag(w, channelConversionFlag, allowed, flagScope);
    }
    if (!accepts(generation, request) ||
        sequence != revision ||
        !same(source)) {
      return;
    }
    if (!allowed) {
      clearData();
      return;
    }
    try {
      final value = managementMap(
        await w.client.get(
          pending == null && snapshot.job.isNotEmpty
              ? '/channels/conversion-jobs/${snapshot.job['id']}'
              : '/channels/$channelId',
        ),
      );
      if (!accepts(generation, request) ||
          sequence != revision ||
          !same(source)) {
        return;
      }
      final fresh = ChannelConversionSnapshot.from(value);
      final observation = pending;
      if (observation != null && observation.settles(fresh)) {
        observations.remove(scopeKey);
      }
      snapshot = fresh;
      enabled = true;
      if (pending == null) setUncertain(false);
      schedule();
    } catch (e) {
      final denied =
          e is RaftApiException && [401, 403, 404].contains(e.status);
      if (same(source)) {
        if (e is FormatException || denied) {
          clearData();
        } else {
          // Anything else — a dropped connection, a 5xx, a timeout — is a
          // failed observation, not a new job state: say so and read again
          // sooner. The client wraps transport failures as RaftApiException
          // too, so the type alone cannot tell them apart.
          setUncertain(true);
          schedule();
        }
      }
      rethrow;
    }
  }

  /// Web's own cadence: a running job can wait for the fallback interval, a
  /// command still looking for its receipt reads sooner, and one whose outcome
  /// is already unknown reads slower than that.
  Duration get interval => pending == null && !uncertain
      ? conversionPollInterval
      : settled
      ? conversionSettledInterval
      : conversionObserveInterval;

  void schedule() {
    poll?.cancel();
    if (!mounted) return;
    if (!enabled || (pending == null && !uncertain && !snapshot.active)) return;
    poll = Timer(interval, () {
      if (!mounted) return;
      if (busy) {
        schedule();
      } else {
        reload();
      }
    });
  }

  /// Web `handleRetry` / `handleCancel` without their Start branch: the
  /// command, its durable observation record, and what its answer means.
  Future<void> command(String kind) async {
    final source = authority, key = scopeKey;
    if (!enabled || !same(source) || pending != null) return;
    final jobId = snapshot.job['id'];
    if (kind == 'retry' && snapshot.job['status'] != 'failed') return;
    if (kind == 'cancel' && !snapshot.canCancel) return;
    // The record is taken before anything is awaited, the way Web's
    // `beginConversionObservation` is synchronous: a second press in the same
    // frame finds the command already in flight and does nothing, instead of
    // sending it twice.
    final observation = ConversionObservation(
      token: conversionCommandIdentity(),
      kind: kind,
      baseline: snapshot,
      previousCommandId: snapshot.command['id'],
    );
    observations[key] = observation;
    revision++;
    poll?.cancel();
    bool allowed;
    try {
      (allowed, _) = await evaluate();
    } catch (e) {
      if (same(source) && observations[key] == observation) {
        observations.remove(key);
        clearData();
        if (mounted) setState(() {});
      }
      return;
    }
    if (!same(source) || !allowed) {
      if (same(source) && observations[key] == observation) {
        observations.remove(key);
        clearData();
        if (mounted) setState(() {});
      }
      return;
    }
    if (mounted) {
      setState(() {
        error = null;
        setUncertain(false);
        if (kind == 'cancel') {
          cancelBusy = true;
        } else {
          retryBusy = true;
        }
      });
    }
    try {
      final result = managementMap(
        await w.client.post(
          '/channels/conversion-jobs/$jobId/$kind',
          data: {'commandId': observation.token},
        ),
      );
      if (!same(source) || observations[key] != observation) return;
      final receipt = ChannelConversionSnapshot.from(result);
      if (receipt.status == 'idle') {
        throw const FormatException('Conversion receipt was incomplete.');
      }
      if (receipt.status != 'pending') observations.remove(key);
      snapshot = receipt;
      setUncertain(false);
      if (kind == 'cancel' && receipt.job['status'] == 'canceled' && mounted) {
        showRaftToast(
          context,
          'Conversion canceled. The original channel was restored.',
          tone: RaftToastRecipeTone.success,
        );
      }
    } catch (e) {
      if (!same(source) || observations[key] != observation) return;
      if (e is RaftApiException && e.details['conversionJob'] is Map) {
        snapshot = ChannelConversionSnapshot.from({
          'conversionJob': e.details['conversionJob'],
        });
        observations.remove(key);
        error = conversionError(e, kind);
      } else if (e is RaftApiException &&
          [400, 403, 404, 409].contains(e.status)) {
        observations.remove(key);
        error = conversionError(e, kind);
        if ([401, 403, 404].contains(e.status)) {
          clearData();
          invalidateDeniedMutation(e);
        }
      } else {
        // The command may still have landed: keep the record and rediscover
        // the authoritative receipt rather than inventing an outcome.
        setUncertain(true);
      }
    } finally {
      if (mounted) {
        setState(() {
          cancelBusy = false;
          retryBusy = false;
        });
      }
      schedule();
    }
    if (enabled && pending == null && error == null) await reload();
  }

  /// What the strip says went wrong. Web reads the error as a truth test, so
  /// an empty string is no failure to report and draws no notice.
  String? get _shownError {
    final job = snapshot.job['error'];
    final shown = error ?? (job is String ? job : null);
    return shown == null || shown.isEmpty ? null : shown;
  }

  /// Web's own fallbacks for a refused command.
  String conversionError(RaftApiException e, String kind) => userErrorText(
    e,
    fallback: kind == 'cancel'
        ? 'Could not cancel channel conversion'
        : 'Failed to convert channel to joint channel',
    where: 'channel conversion',
  );

  /// Web `checkStatus`: read again now.
  void checkStatus() {
    if (!enabled) return;
    poll?.cancel();
    // An explicit "look again" also re-reads the flag, so a read that failed
    // once is not the answer for the rest of the session.
    _flagRead.remove(_flagScope);
    unawaited(reload());
  }

  @override
  Widget build(BuildContext context) {
    if (!manager || !enabled) return const SizedBox.shrink();
    // Web `inProgress`: awaiting a receipt, pending, running or failed.
    final inProgress =
        pending != null ||
        snapshot.active ||
        snapshot.job['status'] == 'failed';
    if (!inProgress) return const SizedBox.shrink();
    final awaitingReceipt = pending != null && pending!.kind != 'cancel';
    final cancelObservation = pending != null && pending!.kind == 'cancel';
    // Web `admissionPending` is the notice hook's `pending`, set for the whole
    // time a start or retry is looking for its receipt. A failed receipt this
    // command has not answered yet is evidence of the attempt before it, never
    // a terminal answer for this one, so it does not show while it is in
    // flight (useChannelConversionController.ts:408).
    final admissionPending = awaitingReceipt;
    return ChannelConversionStrip(
      key: const ValueKey('channel-conversion'),
      channelName: widget.channel.name,
      job: snapshot.job,
      admissionPending: admissionPending,
      connectionWarning: uncertain,
      observationSettled: settled,
      // While the outcome is unconfirmed the notice says so; an old failure is
      // not an answer for the command in flight.
      error: uncertain || admissionPending ? null : _shownError,
      retryBusy: retryBusy,
      cancelBusy: cancelBusy,
      onRetry: cancelObservation || (awaitingReceipt && !retryBusy)
          ? null
          : () => unawaited(command('retry')),
      onCancel: cancelObservation || !snapshot.canCancel
          ? null
          : () => command('cancel'),
      onCheckStatus: uncertain ? checkStatus : null,
    );
  }

  @override
  void dispose() {
    poll?.cancel();
    confirmWindow?.cancel();
    events?.cancel();
    super.dispose();
  }
}
