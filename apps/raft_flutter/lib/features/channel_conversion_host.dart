// Source: botiverse/web packages/web/src/components/channel/useChannelConversionController.ts
// and ChannelConversionStrip.tsx (the `enabled` gate) at v1.33.1-source.1
// (da842d091).
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import 'channel_conversion_strip.dart';
import 'management_support.dart';

final _observations = Expando<Map<String, ConversionObservation>>();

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
    'snapshot': snapshot,
  };
  @override
  bool restoreSnapshot(Map<String, Object?> fields) {
    enabled = fields['enabled'] as bool;
    uncertain = fields['uncertain'] as bool;
    snapshot = fields['snapshot'] as ChannelConversionSnapshot;
    return true;
  }

  String get scopeKey => _observationScope(w, channelId);
  Map<String, ConversionObservation> get observations =>
      _observations[w.client] ??= {};
  ConversionObservation? get pending => observations[scopeKey];

  bool enabled = false, uncertain = false, cancelBusy = false, retryBusy = false;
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
                jsonEncode(changed[key]) != jsonEncode(old.json[key]),
          );
      if (event.name != 'channel:updated' || changesPolicy) {
        revision++;
        authorityRevision++;
        // A roster change keeps the strip while it revalidates; a real access
        // change reaches the channel row and the authority itself.
        if (event.name == 'channel:members-updated') {
          revalidateAuthority();
        } else {
          refreshAuthority();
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
  void setUncertain(bool active) {
    if (active == uncertain) return;
    uncertain = active;
    confirmWindow?.cancel();
    confirmWindow = null;
    if (!active) {
      settled = false;
      return;
    }
    settled = false;
    confirmWindow = Timer(conversionConfirmWindow, () {
      if (!mounted || !uncertain) return;
      setState(() => settled = true);
    });
  }

  bool same(String source) => mounted && source == authority && manager;

  Future<bool> evaluate() async {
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
    try {
      allowed = await evaluate();
      rememberServerFlag(w, channelConversionFlag, allowed, flagScope);
    } catch (e) {
      if (same(source) && sequence == revision) clearData();
      rethrow;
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
      if (same(source) && e is FormatException) clearData();
      if (same(source) &&
          e is RaftApiException &&
          [401, 403, 404].contains(e.status)) {
        clearData();
      }
      // Connectivity is an observation failure, not a new job state.
      if (same(source) && e is! FormatException && e is! RaftApiException) {
        setUncertain(true);
        schedule();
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
    bool allowed;
    try {
      allowed = await evaluate();
    } catch (e) {
      if (same(source)) {
        clearData();
        if (mounted) setState(() {});
      }
      return;
    }
    if (!same(source) || !allowed) {
      if (same(source)) {
        clearData();
        if (mounted) setState(() {});
      }
      return;
    }
    final observation = ConversionObservation(
      token: conversionCommandIdentity(),
      kind: kind,
      baseline: snapshot,
      previousCommandId: snapshot.command['id'],
    );
    observations[key] = observation;
    revision++;
    poll?.cancel();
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
    final admissionPending = awaitingReceipt && snapshot.job.isEmpty;
    return ChannelConversionStrip(
      key: const ValueKey('channel-conversion'),
      channelName: widget.channel.name,
      job: snapshot.job,
      admissionPending: admissionPending,
      connectionWarning: uncertain,
      observationSettled: settled,
      // While the outcome is unconfirmed the notice says so; an old failure is
      // not an answer for the command in flight.
      error: uncertain || admissionPending
          ? null
          : error ??
                (snapshot.job['error'] is String
                    ? snapshot.job['error'] as String
                    : null),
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
