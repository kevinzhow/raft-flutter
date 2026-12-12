import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/attachment_direct_upload.dart';
import '../data/channel_conversion_observations.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import 'management_support.dart';
import 'channel_conversion_strip.dart';

const _observationWindow = Duration(seconds: 10);

class ChannelConversionSection extends StatefulWidget {
  const ChannelConversionSection({
    super.key,
    required this.controller,
    required this.channelId,
    this.uploadsOnly = false,
    this.onReturnToChannel,
  });
  final WorkspaceController controller;
  final String channelId;
  final bool uploadsOnly;
  final Future<void> Function()? onReturnToChannel;

  // EditChannelDialog lists the viewer's own sessions. The server checks
  // access and posting rights independently of conversion management.
  static bool offersUploads(WorkspaceController w, RaftChannel row) =>
      row.joined &&
      !row.archived &&
      !w.sessionScope.revokedChannels.contains(row.id) &&
      (row.type == 'joint' ||
          channelConversionUnsettled(w.client, w.server?.id, row));

  @override
  State<ChannelConversionSection> createState() => _ConversionSectionState();
}

class _ConversionSectionState
    extends ManagementState<ChannelConversionSection> {
  @override
  WorkspaceController get w => widget.controller;
  RaftChannel? get currentChannel =>
      w.channels.where((c) => c.id == widget.channelId).firstOrNull ??
      (w.channel?.id == widget.channelId ? w.channel : null);
  bool get eligible => widget.uploadsOnly
      ? currentChannel != null &&
            ChannelConversionSection.offersUploads(w, currentChannel!)
      : manager;
  bool get manager =>
      w.can('federateChannels') &&
      currentChannel != null &&
      currentChannel!.name != 'all';
  @override
  String get authority =>
      '${super.authority}|$authorityRevision|$_channelScope';
  String get _channelScope =>
      '${widget.channelId}|$eligible|${w.can('federateChannels', resource: currentChannel)}|${currentChannel?.joined}|${currentChannel?.archived}';

  /// The mount-local [authorityRevision] retires requests and dialogs; the
  /// snapshot is bound to the stable channel scope only.
  @override
  String get snapshotIdentity => '${pageIdentity(w)}|$_channelScope';
  @override
  String get snapshotKey =>
      'channel-conversion:${widget.channelId}:${widget.uploadsOnly}';
  @override
  Map<String, Object?> captureSnapshot() => {
    'warningDeadline': warningDeadline,
    'uploads': uploads,
    'snapshot': snapshot,
  };
  @override
  bool restoreSnapshot(Map<String, Object?> fields) {
    final restoredDeadline = fields['warningDeadline'] as DateTime?;
    if (warningDeadline != restoredDeadline) {
      warningDeadline = restoredDeadline;
      scheduleWarning();
    }
    uploads = fields['uploads'] as List<Map<String, dynamic>>;
    snapshot = fields['snapshot'] as ChannelConversionSnapshot;
    return true;
  }

  ChannelConversionObservations get observations =>
      w.channelConversionObservations(widget.channelId);
  ConversionObservation? get pending => observations.pending;
  DateTime? warningDeadline;
  bool get uncertain => warningDeadline != null;
  DateTime get now => WidgetsBinding.instance.samplingClock.now();
  bool visible = true, foreground = true;
  bool refreshChannelRequested = false;
  List<Map<String, dynamic>> uploads = [];
  final canceledUploads = <String>{};
  ChannelConversionSnapshot snapshot = const ChannelConversionSnapshot(
    'idle',
    {},
    {},
  );
  Timer? poll, warningTimer;
  StreamSubscription<RaftEvent>? events;
  StreamSubscription<UploadSessionChange>? uploadEvents;
  int revision = 0, authorityRevision = 0;
  BuildContext? modal;
  @override
  void initState() {
    super.initState();
    startManagement();
    if (widget.uploadsOnly) {
      uploadEvents = UploadSessionEvents.changes.listen((change) {
        if (!mounted ||
            change.client != w.client ||
            change.channelId != widget.channelId ||
            !eligible) {
          return;
        }
        // Deletion can be visible in the composer before the next GET.
        if (change.canceled) {
          canceledUploads.add(change.uploadId);
          setState(
            () => uploads.removeWhere((u) => u['uploadId'] == change.uploadId),
          );
          saveSnapshot();
        }
        unawaited(reload());
      });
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
      final data = managementMap(event.payload);
      final changed = data['channel'] is Map
          ? managementMap(data['channel'])
          : data;
      final id = data['channelId'] ?? changed['id'];
      if (id != widget.channelId) return;
      final serverId = changed['serverId'];
      if (serverId != null && serverId != w.server?.id) return;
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
        final routeContext = modal;
        if (routeContext != null && routeContext.mounted) {
          final route = ModalRoute.of(routeContext);
          if (route != null && route.isActive) {
            Navigator.of(routeContext).removeRoute(route);
          }
        }
        // A roster change keeps the section while it revalidates; a real
        // access change reaches the channel row and the authority itself.
        if (event.name == 'channel:members-updated') {
          revalidateAuthority();
        } else {
          refreshAuthority();
        }
      } else {
        refreshChannelRequested = true;
        reload();
      }
    });
  }

  @override
  Future<V?> scopedDialog<V>(
    Widget Function(BuildContext) builder, {
    bool form = false,
  }) async {
    try {
      return await super.scopedDialog<V>(form: form, (context) {
        modal = context;
        return builder(context);
      });
    } finally {
      modal = null;
    }
  }

  @override
  void clearData() {
    uploads = [];
    canceledUploads.clear();
    snapshot = const ChannelConversionSnapshot('idle', {}, {});
    clearWarning();
    refreshChannelRequested = false;
    poll?.cancel();
  }

  bool same(String source) => mounted && source == authority && eligible;

  void showWarning() {
    if (warningDeadline != null) return;
    warningDeadline = now.add(_observationWindow);
    scheduleWarning();
  }

  void clearWarning() {
    warningDeadline = null;
    warningTimer?.cancel();
  }

  void scheduleWarning() {
    warningTimer?.cancel();
    final remaining = warningDeadline?.difference(now);
    if (!visible ||
        !foreground ||
        remaining == null ||
        remaining <= Duration.zero) {
      return;
    }
    warningTimer = Timer(remaining, () => setState(() {}));
  }

  /// Web `responseData.error || formatMessage('channel.edit.failedConvertJoint')`.
  String conversionError(RaftApiException e) => userErrorText(
    e,
    fallback: 'Failed to convert channel to joint channel',
    where: 'channel conversion',
  );

  @override
  Future<void> loadData(int request, int generation) async {
    if (!eligible) {
      clearData();
      return;
    }
    final source = authority, sequence = revision;
    try {
      final row = currentChannel!;
      final current = ChannelConversionSnapshot.from(row.json);
      final refreshChannel = refreshChannelRequested;
      refreshChannelRequested = false;
      final observing =
          refreshChannel ||
          pending != null ||
          snapshot.status != 'idle' ||
          current.status != 'idle';
      if (!observing && !widget.uploadsOnly) return;

      final observedJob =
          refreshChannel || snapshot.status == 'pending' || pending != null
          ? null
          : snapshot.job['id'];
      if (!widget.uploadsOnly && snapshot.status == 'idle') snapshot = current;
      final value = widget.uploadsOnly
          ? row.json
          : managementMap(
              await w.client.get(
                observedJob == null
                    ? '/channels/${widget.channelId}'
                    : '/channels/conversion-jobs/$observedJob',
              ),
            );
      if (!accepts(generation, request) ||
          sequence != revision ||
          !same(source)) {
        return;
      }
      final fresh = ChannelConversionSnapshot.from(value);
      final active = widget.uploadsOnly
          ? managementRows(
              managementMap(
                await w.client.get(
                  '/attachments/upload-sessions/${widget.channelId}/active',
                ),
              )['uploads'],
            )
          : <Map<String, dynamic>>[];
      if (!accepts(generation, request) ||
          sequence != revision ||
          !same(source)) {
        return;
      }
      if (active.length > 100 ||
          active.any(
            (u) =>
                u['uploadId'] is! String ||
                u['filename'] is! String ||
                !{'pending', 'verifying'}.contains(u['state']),
          )) {
        throw const FormatException('Unsupported active upload receipt.');
      }
      final activeIds = active.map((u) => u['uploadId']).toSet();
      canceledUploads.removeWhere((id) => !activeIds.contains(id));
      uploads = active
          .where((u) => !canceledUploads.contains(u['uploadId']))
          .toList();
      final store = observations;
      final observation = widget.uploadsOnly ? null : store.pending;
      if (observation != null && observation.settles(fresh)) {
        final acceptedRow = currentChannel!;
        w.putSharedChannelRow(
          RaftChannel({...acceptedRow.json, 'conversionState': fresh.toJson()}),
        );
        await store.finish(observation);
        if (!accepts(generation, request) ||
            sequence != revision ||
            !same(source)) {
          return;
        }
      }
      snapshot = fresh;
      clearWarning();
      schedule();
    } catch (e) {
      if (same(source) &&
          sequence == revision &&
          accepts(generation, request)) {
        if (e is FormatException ||
            e is RaftApiException && [401, 403, 404].contains(e.status)) {
          clearData();
          saveSnapshot();
        } else if (!widget.uploadsOnly) {
          showWarning();
          schedule();
          if (e is! RaftApiException || !e.structured) {
            logUserError(e, where: 'channel conversion observation');
          }
          // Save the warning with the last known receipt on a revisit.
          return;
        }
      }
      rethrow;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    if (active == visible) return;
    visible = active;
    schedule();
    scheduleWarning();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    scheduleWarning();
    if (foreground) {
      if (uncertain) setState(() {});
      super.didChangeAppLifecycleState(state);
    } else {
      poll?.cancel();
    }
  }

  void schedule() {
    poll?.cancel();
    if (widget.uploadsOnly ||
        !visible ||
        !foreground ||
        (pending == null && !snapshot.active)) {
      return;
    }
    poll = Timer(Duration(seconds: pending != null || uncertain ? 1 : 10), () {
      if (!mounted) return;
      if (busy) {
        schedule();
      } else {
        reload();
      }
    });
  }

  Future<void> confirmCancel() async {
    final source = authority;
    final name = currentChannel!.name;
    await scopedDialog<bool>(
      (context) => RaftConfirmDialog(
        title: raftText(context, 'Cancel connecting?'),
        message: raftFormat(
          context,
          '#{name} goes back to how it was before.',
          {'name': name},
        ),
        confirmLabel: raftText(context, 'Cancel connecting'),
        cancelLabel: raftText(context, 'Keep connecting'),
        loadingLabel: raftText(context, 'Rolling back…'),
        confirmVariant: RaftButtonRecipeVariant.warning,
        confirmKey: const ValueKey('channel-conversion-cancel-confirm'),
        initialFocusCancel: true,
        onConfirm: () async {
          if (!same(source)) return;
          await command('cancel');
        },
      ),
    );
  }

  Future<void> command(String kind) async {
    final source = authority, store = observations;
    if (!same(source) || pending != null) return;
    final jobId = snapshot.job['id'];
    if (kind == 'retry' && snapshot.job['status'] != 'failed') return;
    if (kind == 'cancel' && !snapshot.canCancel) return;

    final observation = ConversionObservation(
      token: conversionCommandIdentity(),
      kind: kind,
      baselineJobId: jobId as String,
      baselineJobStatus: snapshot.job['status'] as String,
      previousCommandId: snapshot.command['id'],
    );
    if (!await store.begin(observation)) {
      if (same(source)) {
        setState(() {
          error = raftText(
            context,
            'Failed to convert channel to joint channel',
          );
        });
      }
      return;
    }
    if (!same(source)) {
      await store.finish(observation);
      return;
    }
    revision++;
    poll?.cancel();
    final path = '/channels/conversion-jobs/$jobId/$kind';
    try {
      final result = managementMap(
        await w.client.post(path, data: {'commandId': observation.token}),
      );
      if (!same(source) || store.pending?.token != observation.token) return;
      final receipt = ChannelConversionSnapshot.from(result);
      if (receipt.status == 'idle') {
        throw const FormatException('Conversion receipt was incomplete.');
      }
      revision++;
      if (observation.settles(receipt)) {
        final row = currentChannel!;
        w.putSharedChannelRow(
          RaftChannel({...row.json, 'conversionState': receipt.toJson()}),
        );
        await store.finish(observation);
        if (!same(source)) return;
      }
      snapshot = receipt;
      clearWarning();
    } catch (e) {
      if (!same(source) || store.pending?.token != observation.token) return;
      if (e is RaftApiException && e.details['conversionJob'] is Map) {
        final receipt = ChannelConversionSnapshot.from({
          'conversionJob': e.details['conversionJob'],
        });
        if (receipt.job['id'] != jobId) {
          showWarning();
        } else {
          final row = currentChannel!;
          revision++;
          w.putSharedChannelRow(
            RaftChannel({...row.json, 'conversionState': receipt.toJson()}),
          );
          await store.finish(observation);
          if (!same(source)) return;
          snapshot = receipt;
          error = conversionError(e);
        }
      } else if (e is RaftApiException &&
          [400, 401, 403, 404, 409].contains(e.status)) {
        await store.finish(observation);
        if (!same(source)) return;
        error = conversionError(e);
        if ([401, 403, 404].contains(e.status)) {
          clearData();
          invalidateDeniedMutation(e);
        }
      } else {
        showWarning();
      }
    }
    if (!same(source)) return;
    setState(() {});
    schedule();
  }

  Future<void> cancelUpload(Map<String, dynamic> upload) async {
    final source = authority;
    await confirm(
      'Cancel Upload',
      'Cancel ${upload['filename']} from this channel. The unfinished attachment will not be sent.',
      () async {
        if (!same(source)) {
          throw StateError('Channel access changed.');
        }
        revision++;
        await w.client.delete(
          '/attachments/upload-sessions/${upload['uploadId']}',
        );
        if (!same(source)) return;
        UploadSessionEvents.notify(
          w.client,
          widget.channelId,
          upload['uploadId'] as String,
          canceled: true,
        );
      },
      submit: 'Cancel Upload',
      cancel: 'Keep Uploading',
      destructive: true,
    );
  }

  VoidCallback guard(Future<void> Function() action) {
    final source = authority;
    return () {
      if (same(source)) run(action, refresh: false);
    };
  }

  @override
  Widget build(BuildContext context) {
    final row = currentChannel;
    if (!eligible || row == null) return const SizedBox.shrink();
    if (widget.uploadsOnly) {
      if (uploads.isEmpty) return const SizedBox.shrink();
      return RaftPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(raftText(context, 'Uploads still in progress')),
            for (final upload in uploads)
              RaftListRow(
                interactive: false,
                children: [
                  RaftListRowBody(
                    children: [
                      RaftListRowTitle('${upload['filename']}'),
                      RaftListRowDescription(
                        '${raftText(context, upload['state'] == 'verifying' ? 'Verifying upload' : 'Upload pending')} · ${upload['sizeBytes']} B',
                      ),
                    ],
                  ),
                  action('Cancel Upload', guard(() => cancelUpload(upload))),
                ],
              ),
            if (error != null) RaftErrorBanner(error!, small: true),
            if (widget.onReturnToChannel case final close?)
              action('Return to Channel', guard(close)),
          ],
        ),
      );
    }
    final awaiting = pending != null || snapshot.status == 'pending';
    final failed = snapshot.status == 'failed';
    final failure = snapshot.job['error'] ?? snapshot.command['error'];
    if (!awaiting && !snapshot.active && !failed) {
      return const SizedBox.shrink();
    }

    // Keep the last receipt for observation, but hide an obsolete failure
    // while the outcome is unknown. Known running progress can stay visible.
    var status = snapshot.status;
    if (!uncertain && awaiting) status = 'pending';
    if (uncertain && status != 'running') status = 'idle';
    final showsJob = status == 'running' || status == 'failed';
    return ChannelConversionStrip(
      status: status,
      job: showsJob ? snapshot.job : const {},
      connectionWarning: uncertain,
      observationSettled: switch (warningDeadline) {
        final DateTime deadline => !now.isBefore(deadline),
        null => false,
      },
      busy: busy,
      error: uncertain ? null : error ?? (failure is String ? failure : null),
      onCheckStatus: uncertain ? guard(reload) : null,
      onRetry: status == 'failed' && snapshot.job['status'] == 'failed'
          ? guard(() => command('retry'))
          : null,
      onCancel: showsJob && !awaiting && snapshot.canCancel
          ? confirmCancel
          : null,
    );
  }

  @override
  void dispose() {
    poll?.cancel();
    warningTimer?.cancel();
    events?.cancel();
    uploadEvents?.cancel();
    super.dispose();
  }
}
