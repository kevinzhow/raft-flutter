// Web 1.45 AgentWorkerTimeline.tsx `WorkerTimelineDetail`: one Worker
// launch's timeline, pushed one level into the Workers view as a runtime
// sub-agent's detail is: a head (the Worker and its conversation, its state,
// Stop while it runs), its facts, then its events in order, one item per
// turn, messages as "View message" links. Message text and tool input and
// output are never in it.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/raft_location.dart';
import '../data/workspace_controller.dart';
import 'agent_activity_summaries.dart' show formatTurnDuration;
import 'agent_detail_view.dart' show agentTimeFormatter;
import 'agent_workers.dart';
import 'agent_workers_view.dart';
import 'icu_message.dart';
import 'private_route_guard.dart' show workspaceAuthority;
import 'task_content_slot.dart' show openTaskFromList;
import 'worker_observability_text.dart';

/// Web `ViewMessageLink` and `useOpenMessage`: finds where the message is
/// read (the viewer's own permissions) and opens it there (Web
/// messagePlace.ts): a task's message in the task over its channel, a thread
/// reply in its parent channel with the thread open, any other in its
/// conversation. "Message not found" when it cannot be found. [current]
/// false (a later click, the timeline closed) opens nothing; [leaveFor]
/// leaves the profile the timeline is on for the message.
Future<void> openWorkerMessage(
  BuildContext context,
  WorkspaceController w,
  String messageId, {
  required bool Function() current,
  Future<void> Function(Future<void> Function() open)? leaveFor,
}) async {
  final authority = workspaceAuthority(w);
  final toast = RaftToastHost.maybeOf(context);
  final notFound = raftText(context, 'Message not found');
  final wide = !RaftAdaptiveWorkspace.compactOf(context);
  bool live() => current() && authority == workspaceAuthority(w);
  Map? target;
  try {
    final data = await w.query(
      '/messages/context/${Uri.encodeComponent(messageId)}',
      query: {'before': '0', 'after': '0'},
    );
    final id = data is Map ? (data['targetMessageId'] ?? messageId) : messageId;
    final messages = data is Map ? data['messages'] : null;
    target = messages is List
        ? messages.whereType<Map>().where((m) => m['id'] == id).firstOrNull
        : null;
  } catch (_) {
    target = null;
  }
  if (authority != workspaceAuthority(w)) return;
  final channelId = target?['channelId'], id = target?['id'];
  if (channelId is! String || id is! String) {
    toast?.show(notFound, tone: RaftToastRecipeTone.error);
    return;
  }
  if (!live()) return;
  // Web `resolveMessagePlace`: a channel or DM in the sidebar answers at
  // once; any other conversation (a thread's or a task's) is asked for.
  final known = [
    ...w.channels,
    ...w.dms,
  ].where((c) => c.id == channelId).firstOrNull;
  Map? conversation;
  if (known == null || known.type == 'thread' || known.type == 'task') {
    try {
      final data = await w.query('/channels/${Uri.encodeComponent(channelId)}');
      conversation = data is Map ? data : null;
    } catch (_) {
      // Opened where it was posted, as before.
      conversation = null;
    }
    if (!live()) return;
  }
  final open = switch (conversation) {
    {
      'type': 'task',
      'parentChannelId': final String parent,
      'taskId': final String task,
    } =>
      () => _openTaskMessage(w, parent, task, channelId, id, wide: wide),
    // jumpToMessage opens a reply through its parent channel in its thread.
    {'type': 'thread', 'parentChannelId': final String parent} =>
      () => w.jumpToMessage(parent, id),
    _ => () => w.jumpToMessage(channelId, id),
  };
  await (leaveFor == null ? open() : leaveFor(open));
}

/// Web `openMessagePlace` `task`: the task's own conversation over the
/// channel it lives in, at the message (as a Search task hit opens).
Future<void> _openTaskMessage(
  WorkspaceController w,
  String parent,
  String task,
  String conversation,
  String message, {
  required bool wide,
}) async {
  final parentType = [
    ...w.channels,
    ...w.dms,
  ].where((c) => c.id == parent).firstOrNull?.type;
  if (openTaskFromList(
    w,
    {'kind': 'task', 'taskId': task, 'parentChannelId': parent},
    wide: wide,
    focusedMessageId: message,
    // A joint channel's task conversation is resolved by the task itself.
    conversationId: parentType == 'joint' ? null : conversation,
    canonicalParentRoute: parentType == 'dm' ? RaftRoute.dm : RaftRoute.channel,
  )) {
    await w.resolveConversationChannel(parent);
  }
}

/// One timeline item as the view shows it (Web `EventItem`).
class _EventItem {
  _EventItem(
    this.seq,
    this.kind,
    this.at,
    this.variant,
    this.title, {
    this.detail = const [],
    this.warning = false,
  });
  final int seq;
  final String kind, at, title;
  final RaftTimelineVariant variant;
  final bool warning;

  /// Words, or a message id for a "View message" link.
  final List<({String? text, String? messageId})> detail;
}

typedef _Part = ({String? text, String? messageId});
_Part _text(String text) => (text: text, messageId: null);
_Part _view(String messageId) => (text: null, messageId: messageId);

bool _endedWithError(String? reason) =>
    reason == 'exited' || reason == 'start_failed' || reason == 'turn_failed';

int _between(String? from, String to) {
  final a = from == null ? null : DateTime.tryParse(from);
  final b = DateTime.tryParse(to);
  if (a == null || b == null) return 0;
  return math.max<int>(0, b.difference(a).inMilliseconds);
}

int _int(Object? value) => value is num ? value.toInt() : 0;
String? _str(Object? value) => value is String ? value : null;

/// Web `eventItems`: a turn's start folds into its end (one item per turn; a
/// turn still running shows its start); a report that is only the Worker's
/// word to its parent (`needs_parent`) is left out, and the text of any
/// report but progress is never shown.
List<_EventItem> _eventItems(
  BuildContext context,
  List<WorkerTimelineEvent> events,
  String parent,
  String worker,
) {
  final tr = workerTranslate(context);
  String span(int ms) => workerSpan(ms, translate: tr);
  String fmt(String s, [Map<String, Object?> v = const {}]) =>
      raftFormat(context, s, v);
  final endedTurns = {
    for (final e in events)
      if (e.kind == 'turn_ended') _int(e.data['turn']),
  };
  final items = <_EventItem>[];
  void push(
    WorkerTimelineEvent e,
    RaftTimelineVariant variant,
    String title, {
    List<_Part> detail = const [],
    bool warning = false,
  }) => items.add(
    _EventItem(
      e.seq,
      e.kind,
      e.occurredAt,
      variant,
      title,
      detail: detail,
      warning: warning,
    ),
  );
  const neutral = RaftTimelineVariant.neutral;
  for (final e in events) {
    final d = e.data;
    switch (e.kind) {
      case 'handed_out':
        push(
          e,
          neutral,
          fmt('Handed out by @{parent}', {'parent': parent}),
          detail: [
            if (_str(d['object']) case final object?) _text(object),
            if (_str(d['model']) case final model?) _text(model),
          ],
        );
      case 'delegated':
        // #22: another conversation handed over (or one it may only post in).
        push(
          e,
          neutral,
          d['mode'] == 'full'
              ? fmt('Handed over by @{parent}', {'parent': parent})
              : fmt('Allowed to post here by @{parent}', {'parent': parent}),
          detail: [if (_str(d['object']) case final o?) _text(o)],
        );
      case 'undelegated':
        push(
          e,
          neutral,
          fmt('Handed back to @{parent}', {'parent': parent}),
          detail: [if (_str(d['object']) case final o?) _text(o)],
        );
      case 'delivered':
        final via = switch (d['via']) {
          'new_turn' => fmt('started a new turn'),
          'steered' => fmt('added to the running turn'),
          _ => fmt('queued'),
        };
        final title = switch (d['sender']) {
          'human' => fmt('Got a message from a person'),
          'agent' => fmt('Got a message from an agent'),
          _ => fmt('Got a system notice'),
        };
        push(
          e,
          neutral,
          title,
          detail: [
            _text(via),
            if (_str(d['messageId']) case final id?) _view(id),
          ],
        );
      case 'turn_started':
        final turn = _int(d['turn']);
        if (!endedTurns.contains(turn)) {
          push(
            e,
            RaftTimelineVariant.information,
            fmt('Turn {turn} · running', {'turn': turn}),
          );
        }
      case 'turn_ended':
        final sent = d['sent'] is List ? (d['sent'] as List).length : 0;
        final tokens = d['tokens'];
        final outcome = d['outcome'];
        push(
          e,
          outcome == 'completed'
              ? RaftTimelineVariant.success
              : RaftTimelineVariant.warning,
          icuText(
            context,
            'Turn {turn} · {span} · {toolCalls, plural, one {# tool call} other {# tool calls}}',
            {
              'turn': _int(d['turn']),
              'span': formatTurnDuration(context, _int(d['durationMs'])),
              'toolCalls': _int(d['toolCalls']),
            },
          ),
          detail: [
            _text(
              icuText(
                context,
                '{count, plural, one {# message sent} other {# messages sent}}',
                {'count': sent},
              ),
            ),
            if (tokens is Map)
              _text(
                fmt('{tokens} tokens', {
                  'tokens': compactWorkerTokens(
                    _int(tokens['input']) + _int(tokens['output']),
                  ),
                }),
              ),
            if (outcome != 'completed')
              _text(fmt(outcome == 'failed' ? 'failed' : 'interrupted')),
          ],
        );
      case 'reported':
        final kind = d['reportKind'];
        if (kind == 'needs_parent') break;
        final text = _str(d['text']);
        push(
          e,
          neutral,
          kind == 'progress'
              ? text != null && text.isNotEmpty
                    ? fmt('Progress: {text}', {'text': text})
                    : fmt('Progress reported')
              : kind == 'needs_decision'
              ? fmt('Asked @{parent} for a decision', {'parent': parent})
              : fmt('Told @{parent} this is out of scope', {'parent': parent}),
        );
      case 'quiet':
        final tool = _str(d['tool']);
        final where = d['doing'] == 'model'
            ? fmt('in the model')
            : tool != null
            ? fmt('in {tool}', {'tool': tool})
            : fmt('in a tool');
        // Silent in the model is the stall; in a tool, a long call.
        final warning = d['doing'] == 'model';
        push(
          e,
          warning ? RaftTimelineVariant.warning : neutral,
          fmt('No activity for {span}', {
            'span': span(_between(_str(d['quietSinceAt']), e.occurredAt)),
          }),
          detail: [_text(where)],
          warning: warning,
        );
      case 'active':
        push(
          e,
          neutral,
          fmt('Active again after {span}', {
            'span': span(_between(_str(d['quietSinceAt']), e.occurredAt)),
          }),
        );
      case 'human_waiting':
        push(
          e,
          RaftTimelineVariant.warning,
          fmt("A person's message waited {span}", {
            'span': span(_between(_str(d['sinceAt']), e.occurredAt)),
          }),
          detail: [if (_str(d['messageId']) case final id?) _view(id)],
          warning: true,
        );
      case 'handed_to_parent':
        push(
          e,
          neutral,
          d['reason'] == 'overdue'
              ? fmt('Handed back to @{parent} · waited {span}', {
                  'parent': parent,
                  'span': span(_int(d['waitedMs'])),
                })
              : fmt('Handed back to @{parent} when it ended', {
                  'parent': parent,
                }),
          detail: [if (_str(d['messageId']) case final id?) _view(id)],
        );
      case 'human_settled':
        final values = {
          'who': d['by'] == 'worker' ? worker : '@$parent',
          'span': span(_int(d['waitedMs'])),
          'parent': parent,
        };
        final how = d['how'];
        final unanswered = how == 'expired_24h';
        push(
          e,
          unanswered
              ? RaftTimelineVariant.warning
              : RaftTimelineVariant.success,
          switch (how) {
            'replied' => fmt('{who} answered after {span}', values),
            'reacted' => fmt('{who} reacted after {span}', values),
            'deleted' => fmt('The message was deleted after {span}', values),
            'agent_left' => fmt(
              '@{parent} left the channel after {span}',
              values,
            ),
            _ => fmt('No one answered in 24 hours'),
          },
          detail: [if (_str(d['messageId']) case final id?) _view(id)],
          warning: unanswered,
        );
      case 'ended':
        final reason = _str(d['reason']);
        final ran = span(_int(d['durationMs']));
        final waitingOn = _str(d['waitingOn']);
        final title = reason == 'done'
            ? fmt('Finished · ran {span}', {'span': ran})
            : reason == 'waiting_on'
            ? waitingOn != null
                  ? fmt('Paused, waiting on @{person} · ran {span}', {
                      'person': waitingOn,
                      'span': ran,
                    })
                  : fmt('Paused, waiting on someone else · ran {span}', {
                      'span': ran,
                    })
            : fmt('Stopped ({reason}) · ran {span}', {
                'reason': reason == null
                    ? ''
                    : workerEndReason(
                            reason,
                            parent,
                            translate: tr,
                            stoppedBy: _str(d['stoppedBy']),
                            waitingOn: waitingOn,
                          ) ??
                          reason,
                'span': ran,
              });
        final handedBack = _int(d['handedBack']);
        push(
          e,
          reason == 'done'
              ? RaftTimelineVariant.success
              : _endedWithError(reason)
              ? RaftTimelineVariant.warning
              : neutral,
          title,
          detail: [
            _text(_str(d['note']) ?? fmt('no note')),
            if (handedBack > 0)
              _text(fmt('{count} handed back', {'count': handedBack})),
          ],
        );
    }
  }
  return items;
}

/// `intl.formatNumber(n, {notation: "compact", maximumFractionDigits: 1})`
/// in English: 950, 1.2K, 3.4M; one that rounds up to 1000 of a unit is one
/// of the next (999950: 1M).
String compactWorkerTokens(int n) {
  if (n < 1000) return '$n';
  const units = ['K', 'M', 'B', 'T'];
  var unit = 0;
  double rounded(int unit) => (n / math.pow(1000, unit + 1) * 10).round() / 10;
  var value = rounded(unit);
  while (value >= 1000 && unit < units.length - 1) {
    value = rounded(++unit);
  }
  final text = value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1);
  return '$text${units[unit]}';
}

/// Web `STATE_CHIP` / `stateOf`: the head's state.
Widget _stateChip(BuildContext context, {required bool live, String? reason}) {
  final (label, tone, light) = live
      ? ('Working', RaftSubagentChipTone.busy, RaftSubagentChipLight.busy)
      : reason == null
      // Its live row went, its end (and why) not read yet.
      ? ('Ended', RaftSubagentChipTone.muted, RaftSubagentChipLight.offline)
      : reason == 'done'
      ? ('Completed', RaftSubagentChipTone.success, RaftSubagentChipLight.done)
      : _endedWithError(reason)
      ? ('Error', RaftSubagentChipTone.warning, RaftSubagentChipLight.error)
      : ('Stopped', RaftSubagentChipTone.muted, RaftSubagentChipLight.offline);
  return RaftSubagentStateChip(
    key: ValueKey('worker-timeline-state-$label'),
    label: raftText(context, label),
    tone: tone,
    light: light,
  );
}

/// Web `WorkerTimelineDetail`: one launch's timeline; Back returns to the
/// list. [live] is its live row while it runs, [ended] its recent row once it
/// ended; either moving on reads the timeline again.
class AgentWorkerTimelineDetail extends StatefulWidget {
  const AgentWorkerTimelineDetail({
    super.key,
    required this.controller,
    required this.agentId,
    required this.open,
    required this.panel,
    required this.live,
    required this.ended,
    required this.view,
    required this.onBack,
  });
  final WorkspaceController controller;
  final String agentId;
  final OpenWorkerTimeline open;
  final WorkersPanel panel;
  final WorkersReadRow? live;
  final RecentWorker? ended;
  final AgentWorkers view;
  final VoidCallback onBack;

  @override
  State<AgentWorkerTimelineDetail> createState() =>
      _AgentWorkerTimelineDetailState();
}

class _AgentWorkerTimelineDetailState extends State<AgentWorkerTimelineDetail> {
  late final reader = WorkerTimelineReader(
    w: widget.controller,
    agentId: widget.agentId,
    launchId: widget.open.launchId,
  );

  /// Web `useOpenMessage` `latestRef`: only the latest View message opens.
  int _messageRequest = 0;

  void _openMessage(String messageId) {
    final request = ++_messageRequest;
    unawaited(
      openWorkerMessage(
        context,
        widget.controller,
        messageId,
        current: () => mounted && request == _messageRequest,
        leaveFor: widget.panel.leaveFor,
      ),
    );
  }

  /// Web `refreshKey`: its live row's state, or its end once known.
  String get _refreshKey =>
      widget.live?.timelineKey ?? 'ended:${widget.ended?.endedAt ?? 'pending'}';

  @override
  void initState() {
    super.initState();
    reader.load(_refreshKey);
  }

  @override
  void didUpdateWidget(AgentWorkerTimelineDetail oldWidget) {
    super.didUpdateWidget(oldWidget);
    reader.load(_refreshKey);
  }

  @override
  void dispose() {
    reader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: reader,
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final t = RaftTokens.of(context);
    final open = widget.open, live = widget.live, ended = widget.ended;
    final parent = widget.panel.parentHandle;
    final f = agentTimeFormatter(context, widget.controller);
    String clock(String iso) => f.clock(iso, seconds: true).toUpperCase();
    final tr = workerTranslate(context);
    final loaded = reader.status == WorkerTimelineStatus.loaded;
    final events = loaded ? reader.events : const <WorkerTimelineEvent>[];
    final endEvent = events.where((e) => e.kind == 'ended').firstOrNull;
    final handedOut = events.where((e) => e.kind == 'handed_out').firstOrNull;
    final reason = ended?.reason ?? _str(endEvent?.data['reason']);
    final model = live?.model ?? _str(handedOut?.data['model']);
    final startedAt = ended?.startedAt ?? live?.since ?? handedOut?.occurredAt;
    final endedAt = ended?.endedAt ?? endEvent?.occurredAt;
    final turns = events.where((e) => e.kind == 'turn_started').length;
    // #22: a Worker that holds no conversation is named alone.
    final title = open.object != null
        ? '${open.worker} · ${open.object}'
        : open.worker;
    final startMs = startedAt == null
        ? null
        : DateTime.tryParse(startedAt)?.millisecondsSinceEpoch;
    final endMs = endedAt == null
        ? null
        : DateTime.tryParse(endedAt)?.millisecondsSinceEpoch;
    final heldMs = startMs == null
        ? null
        : math.max<int>(0, (endMs ?? widget.view.nowMs) - startMs);
    final endReason = reason == null
        ? null
        : workerEndReason(
            reason,
            parent,
            translate: tr,
            stoppedBy: ended?.stoppedBy ?? _str(endEvent?.data['stoppedBy']),
            waitingOn: ended?.waitingOn ?? _str(endEvent?.data['waitingOn']),
          );
    final items = _eventItems(context, events, parent, open.worker);
    return ColoredBox(
      color: t.colors['layer-canvas']!,
      child: Column(
        key: const ValueKey('worker-timeline'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftSubagentDetailHead(
            title: title,
            mono: true,
            chip: _stateChip(context, live: live != null, reason: reason),
            backLabel: raftText(context, 'Back to subagents'),
            onBack: widget.onBack,
            trailing: live != null && widget.panel.canStop
                ? WorkerStopControl(
                    controller: widget.controller,
                    agentId: widget.agentId,
                    parentHandle: parent,
                    row: live,
                    view: widget.view,
                    computerOffline: widget.panel.computerOffline,
                    outline: true,
                  )
                : null,
          ),
          Expanded(
            child: reader.status == WorkerTimelineStatus.unavailable
                ? RaftProductEmptyState(
                    key: const ValueKey('worker-timeline-unavailable'),
                    title: raftText(
                      context,
                      "Can't open this Worker's timeline",
                    ),
                    icon: (context, size, color) =>
                        RaftIcon(RaftGlyph.bot, size: size, color: color),
                  )
                : Semantics(
                    container: true,
                    label: title,
                    child: CustomScrollView(
                      slivers: [
                        SliverPadding(
                          padding: raftScrollPadding(context, EdgeInsets.zero),
                          sliver: SliverMainAxisGroup(
                            slivers: [
                              SliverToBoxAdapter(
                                child: RaftSubagentFacts(
                                  entries: [
                                    if (open.object != null)
                                      RaftDescriptionEntry(
                                        raftText(
                                          context,
                                          'Handled conversation',
                                        ),
                                        open.object!,
                                      ),
                                    if (model != null)
                                      RaftDescriptionEntry(
                                        raftText(context, 'Model'),
                                        model,
                                      ),
                                    if (startedAt != null)
                                      RaftDescriptionEntry(
                                        raftTextZh(context, 'Started', '开始'),
                                        clock(startedAt),
                                      ),
                                    if (heldMs != null)
                                      RaftDescriptionEntry(
                                        raftText(context, 'Time'),
                                        [
                                          workerSpan(heldMs, translate: tr),
                                          if (turns > 0)
                                            icuText(
                                              context,
                                              '{count, plural, one {# turn} other {# turns}}',
                                              {'count': turns},
                                            ),
                                        ].join(' · '),
                                      ),
                                    if (endReason != null)
                                      RaftDescriptionEntry(
                                        raftTextZh(context, 'Ended', '结束'),
                                        endReason,
                                      ),
                                  ],
                                ),
                              ),
                              if (!loaded)
                                SliverToBoxAdapter(
                                  child: RaftSubagentSection(
                                    child: RaftSubagentsCaption(
                                      raftText(context, 'Loading…'),
                                      key: const ValueKey(
                                        'worker-timeline-loading',
                                      ),
                                      placement:
                                          RaftSubagentsCaptionPlacement.inline,
                                    ),
                                  ),
                                )
                              else
                                RaftSubagentSection.sliver(
                                  sliver: SliverMainAxisGroup(
                                    slivers: [
                                      RaftTimelineSliver(
                                        key: const ValueKey(
                                          'worker-timeline-events',
                                        ),
                                        count: items.length,
                                        entryAt: (context, i) => _entry(
                                          context,
                                          items[i],
                                          clock(items[i].at),
                                        ),
                                      ),
                                      SliverToBoxAdapter(
                                        child: RaftSubagentsCaption(
                                          raftText(
                                            context,
                                            "Kept for 7 days. Message text and tool input and output are never recorded; the Worker's progress lines and ending note are.",
                                          ),
                                          placement:
                                              RaftSubagentsCaptionPlacement
                                                  .underTimeline,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  RaftTimelineEntry _entry(
    BuildContext context,
    _EventItem item,
    String time,
  ) => RaftTimelineEntry(
    key: ValueKey('worker-timeline-event-${item.seq}'),
    status: null,
    variant: item.variant,
    warning: item.warning,
    title: item.title,
    meta: time,
    detail: item.detail.isEmpty
        ? null
        : RaftTimelineFacts(
            parts: [
              for (final part in item.detail)
                if (part.messageId case final id?)
                  RaftTimelineFact.link(
                    raftText(context, 'View message'),
                    key: ValueKey('worker-timeline-message-$id'),
                    onPressed: () => _openMessage(id),
                  )
                else
                  RaftTimelineFact(part.text ?? ''),
            ],
          ),
  );
}
