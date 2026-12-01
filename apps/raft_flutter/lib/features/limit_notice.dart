import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/attachment_limit_decision.dart';
import '../data/billing_plans.dart';
import '../data/limit_notice_queue.dart';
import '../data/workspace_controller.dart';
import 'limit_notice_history_copy.dart';
import 'workspace_web_billing.dart';

export '../data/attachment_limit_decision.dart'
    show UploadLimitContext, MonthlyUploadQuota;
export 'limit_notice_history_copy.dart' show HistoryLimitScope;

typedef LimitNoticeCopy = ({String title, String hint});

class HistoryLimitNotice {
  const HistoryLimitNotice.counted({
    required this.scope,
    required int this.count,
    this.capped = false,
    this.channel = '',
  }) : date = null;

  const HistoryLimitNotice.target({required String this.date})
    : scope = null,
      count = null,
      capped = false,
      channel = '';

  final HistoryLimitScope? scope;
  final int? count;
  final bool capped;

  final String channel;
  final String? date;
}

class ExternalLimitNotice {
  const ExternalLimitNotice.slot({this.channel, this.openInvite = false})
    : connect = false;

  const ExternalLimitNotice.connect({required String this.channel})
    : connect = true,
      openInvite = false;

  final String? channel;
  final bool openInvite, connect;
}

({String single, String proSingle, String monthly, int days}) _gateValues() => (
  single: '${freeSingleFileUploadLimitBytes ~/ (1024 * 1024)} MB',
  proSingle: '${proSingleFileUploadLimitBytes ~/ (1024 * 1024)} MB',
  monthly:
      '${RaftBillingPlans.freeMonthlyFileUploadLimitBytes ~/ (1024 * 1024)} MB',
  days: RaftBillingPlans.freeMessageHistoryDays,
);

String formatUploadSize(BuildContext context, int bytes) {
  const mib = 1024 * 1024;
  if (bytes <= 0) return raftText(context, '0 B');
  if (bytes < 1024) {
    return raftFormat(context, '{value} B', {'value': bytes});
  }
  if (bytes < mib) {
    return raftFormat(context, '{value} KB', {
      'value': (bytes / 1024).toStringAsFixed(1),
    });
  }
  final value = double.parse((bytes / mib).toStringAsFixed(1));
  return raftFormat(context, '{value} MB', {
    'value': value == value.roundToDouble() ? value.toInt() : value,
  });
}

LimitNoticeCopy limitNoticeCopy(
  BuildContext context,
  WorkspaceController w, {
  required String gate,
  UploadLimitContext? upload,
  HistoryLimitNotice? history,
  ExternalLimitNotice? external,
  int agentTries = 0,
}) => limitNoticeCopyFor(
  context,
  serverName: w.server?.string('name') ?? '',
  gate: gate,
  upload: upload,
  history: history,
  external: external,
  agentTries: agentTries,
);

LimitNoticeCopy limitNoticeCopyFor(
  BuildContext context, {
  required String serverName,
  required String gate,
  UploadLimitContext? upload,
  HistoryLimitNotice? history,
  ExternalLimitNotice? external,
  int agentTries = 0,
}) {
  final v = _gateValues();
  final base = <String, Object?>{
    'server': serverName,
    'days': v.days,
    'monthly': v.monthly,
    'single': v.single,
    'proSingle': v.proSingle,
  };
  String fmt(String key, [Map<String, Object?> extra = const {}]) =>
      raftFormat(context, key, {...base, ...extra});
  switch (gate) {
    case WebBillingGate.history:
      final title = fmt('See your whole chat history');
      if (history == null) {
        return (
          title: title,
          hint: fmt(
            "On Free, you and your agents can only read the last {days} days of messages, while on Pro all of {server}'s history can be read and searched.",
          ),
        );
      }
      if (history.date != null) {
        return (
          title: title,
          hint: historyLimitTargetHint(
            context,
            date: history.date!,
            days: v.days,
            agentTries: agentTries,
          ),
        );
      }
      final count = history.count!;
      return (
        title: title,
        hint: historyLimitCountedHint(
          context,
          scope: history.scope!,
          capped: history.capped,
          one: count == 1,
          count: NumberFormat.decimalPattern(
            Localizations.maybeLocaleOf(context)?.toLanguageTag(),
          ).format(count),
          days: v.days,
          channel: history.channel,
          agentTries: agentTries,
        ),
      );
    case WebBillingGate.uploadMonthlyQuota:
      if (upload != null && upload.quota != null) {
        final quota = upload.quota!;
        final values = <String, Object?>{
          'monthly': formatUploadSize(context, quota.limitBytes),
          'remaining': formatUploadSize(context, quota.remainingBytes),
          'date': DateFormat.MMMd(
            Localizations.maybeLocaleOf(context)?.toLanguageTag(),
          ).format(quota.resetsAt),
        };
        final title = quota.remainingBytes >= monthlyUploadUsedUpBelowBytes
            ? fmt('Not enough uploads left this month')
            : fmt("This month's uploads are used up");
        final files = upload.files;
        final String hint;
        if (files.isEmpty) {
          hint = fmt(
            "{server} has used this month's {monthly} of uploads; it resets on {date}. Pro has no monthly limit.",
            values,
          );
        } else if (files.length == 1) {
          hint = fmt(
            "{file} is {size}, and {server} has {remaining} left of this month's {monthly} of uploads; it resets on {date}. Pro has no monthly limit.",
            {
              ...values,
              'file': files.single.name,
              'size': formatUploadSize(context, files.single.size),
            },
          );
        } else {
          hint = fmt(
            "{server} has {remaining} left of this month's {monthly} of uploads, not enough for these {count} files; it resets on {date}. Pro has no monthly limit.",
            {...values, 'count': files.length},
          );
        }
        return (title: title, hint: hint);
      }
      return (
        title: fmt("This month's uploads are used up"),
        hint: fmt(
          'Free uploads up to {monthly} a month. Pro has no monthly limit.',
        ),
      );
    case WebBillingGate.uploadFileSize:
      final files = upload?.files ?? const <LimitFile>[];
      final title = fmt('Upload larger files');
      if (upload == null) {
        return (
          title: title,
          hint: fmt(
            'Free uploads files up to {single} each. On Pro, a file can be up to {proSingle}.',
          ),
        );
      }
      return (
        title: title,
        hint: files.length == 1
            ? fmt(
                '{file} is {size}. Free uploads files up to {single} each; on Pro, a file can be up to {proSingle}.',
                {
                  'file': files.single.name,
                  'size': formatUploadSize(context, files.single.size),
                },
              )
            : fmt(
                '{count} files are over {single}. Free uploads files up to {single} each; on Pro, a file can be up to {proSingle}.',
                {'count': files.length},
              ),
      );
    case WebBillingGate.externalChannelFreeLimit:
      final channel = external?.channel;
      if (external != null && channel != null && external.connect) {
        return (
          title: fmt('Connect {server} to {channel}', {'channel': channel}),
          hint: fmt(
            "{server}'s Free plan allows 1 external channel. Pro has no limit.",
            {'channel': channel},
          ),
        );
      }
      final title = fmt('Share more channels outside {server}');
      if (channel == null || channel.isEmpty) {
        return (
          title: title,
          hint: fmt(
            'Free includes 1 external channel, and {server} already has one. On Pro, {server} can share as many as it needs.',
          ),
        );
      }
      return (
        title: title,
        hint: external!.openInvite
            ? fmt(
                'Free includes 1 external channel, and {server} has an open invite to {channel}. On Pro, {server} can share as many as it needs.',
                {'channel': channel},
              )
            : fmt(
                "Free includes 1 external channel, and {server}'s is {channel}. On Pro, {server} can share as many as it needs.",
                {'channel': channel},
              ),
      );
    default:
      return (
        title: fmt('Upgrade {server} to Pro'),
        hint: fmt(
          'Pro lifts the Free limits on chat history, file uploads and Joint Channels.',
        ),
      );
  }
}

Future<void> showLimitNotice(
  BuildContext context,
  WorkspaceController w, {
  required String gate,
  required String title,
  required String hint,
}) async {
  await RaftConfirmDialog.show(
    context,
    RaftConfirmDialog(
      surfaceKey: const ValueKey('limit-notice'),
      confirmKey: const ValueKey('limit-notice-upgrade'),
      title: title,
      content: RaftCssText(hint),
      confirmLabel: raftText(context, 'Upgrade to Pro'),
      cancelLabel: raftText(context, 'Close'),
      confirmVariant: RaftButtonRecipeVariant.primary,
      initialFocusCancel: true,
      onConfirm: () => openWebBillingOrToast(context, w, gate: gate),
    ),
  );
}

class LimitNoticeHost extends StatefulWidget {
  const LimitNoticeHost({
    super.key,
    required this.controller,
    required this.queue,
    required this.child,
  });
  final WorkspaceController controller;
  final LimitNoticeQueue queue;
  final Widget child;

  @override
  State<LimitNoticeHost> createState() => _LimitNoticeHostState();
}

class _LimitNoticeHostState extends State<LimitNoticeHost> {
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    widget.queue.addListener(_drain);
    WidgetsBinding.instance.addPostFrameCallback((_) => _drain());
  }

  @override
  void didUpdateWidget(LimitNoticeHost old) {
    super.didUpdateWidget(old);
    if (old.queue != widget.queue) {
      old.queue.removeListener(_drain);
      widget.queue.addListener(_drain);
    }
  }

  @override
  void dispose() {
    widget.queue.removeListener(_drain);
    super.dispose();
  }

  void _drain() {
    if (_showing || !mounted) return;
    final w = widget.controller;
    LimitNoticeRequest? request;
    while ((request = widget.queue.take()) != null) {
      if (request!.serverId == null || request.serverId == w.server?.id) break;
      request = null;
    }
    if (request == null) return;
    final shown = request;
    _showing = true;
    final copy = limitNoticeCopy(
      context,
      w,
      gate: shown.gate,
      upload: shown.upload,
    );
    unawaited(
      showLimitNotice(
        context,
        w,
        gate: shown.gate,
        title: copy.title,
        hint: copy.hint,
      ).whenComplete(() {
        _showing = false;
        if (mounted) _drain();
      }),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
