import 'package:flutter/widgets.dart';

import '../design_primitives.dart';
import '../icons.dart';
import '../localization.dart';
import '../raft/css_box.dart';
import '../raft/ui_tokens.dart';
import '../space.dart';
import '../theme.dart';
import '../tokens/tokens.dart';
import 'agent_context_view_filter.dart';
import 'agent_context_view_text.dart';
import 'raft_delivery_parse.dart';

/// Alias matching Web's `AgentContextViewRaftDelivery`.
typedef RaftAgentContextViewRaftDelivery = RaftAgentContextViewRaftNotice;

enum _NoticeKind { inbox, task, message, generic }

_NoticeKind _kindOf(RaftNoticeSegment segment) => switch (segment) {
  RaftInboxNoticeSegment() => _NoticeKind.inbox,
  RaftTaskNoticeSegment() => _NoticeKind.task,
  RaftMessageNoticeSegment() => _NoticeKind.message,
  RaftGenericNoticeSegment() => _NoticeKind.generic,
  RaftTextSegment() => _NoticeKind.generic,
};

RaftGlyph _glyphOf(_NoticeKind kind) => switch (kind) {
  _NoticeKind.inbox => RaftGlyph.inbox,
  _NoticeKind.task => RaftGlyph.listTodo,
  _NoticeKind.message => RaftGlyph.message,
  _NoticeKind.generic => RaftGlyph.info,
};

String? _parseHeaderIsoTime(String? value) {
  if (value == null || value.isEmpty) return null;
  final iso = value.replaceFirst(' ', 'T');
  return DateTime.tryParse(iso) == null ? null : iso;
}

/// Renders a Raft delivery text (`RaftDelivery`) as a structured card of notice
/// rows (`AgentContextViewRaftNotice.tsx`).
class RaftAgentContextViewRaftNotice extends StatelessWidget {
  const RaftAgentContextViewRaftNotice({
    super.key,
    required this.text,
    required this.delivery,
    required this.isOpen,
    required this.onToggle,
    this.search,
    this.formatMessageTime,
    this.onCopyText,
    this.currentMatchKey,
  });

  final String text;
  final RaftDelivery delivery;
  final bool Function(int segmentIndex) isOpen;
  final ValueChanged<int> onToggle;
  final AgentContextViewPartSearch? search;
  final AgentContextViewTimeFormatter? formatMessageTime;
  final ValueChanged<String>? onCopyText;
  final GlobalKey? currentMatchKey;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final hairline = t.ui.lineHairline;
    final pattern = search?.pattern;
    final pieces = pattern != null
        ? splitAgentContextViewHits(text, pattern)
        : null;
    final kinds = <_NoticeKind>[];
    for (final segment in delivery.segments) {
      if (segment is RaftTextSegment) continue;
      final kind = _kindOf(segment);
      if (!kinds.contains(kind)) kinds.add(kind);
    }

    return Container(
      key: const ValueKey('agent-context-view-delivery'),
      decoration: raftSnapBorder(
        context,
        BoxDecoration(
          borderRadius: BorderRadius.circular(RaftRadius.control),
          border: Border.all(color: hairline, width: RaftSpace.hairline),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (delivery.notices > 1)
            Container(
              key: const ValueKey('agent-context-view-delivery-header'),
              padding: const EdgeInsets.symmetric(
                horizontal: RaftSpace.x3,
                vertical: RaftSpace.x2,
              ),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: hairline,
                    width: RaftSpace.hairline,
                  ),
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: RaftSpace.x6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        agentContextViewFormatIcu(
                          context,
                          'Raft delivered {count, plural, one {# notice} other {# notices}}',
                          {'count': delivery.notices},
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.scale(
                          t.desktop
                              ? RaftTypeScale.headline
                              : RaftTypeScale.body,
                          weight: FontWeight.w600,
                          color: t.ui.foreground,
                        ),
                      ),
                    ),
                    const SizedBox(width: RaftSpace.x2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: RaftSpace.x1_5,
                      children: [
                        for (final kind in kinds)
                          RaftIcon(
                            _glyphOf(kind),
                            size: 16,
                            color: t.ui.foregroundMuted,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          for (var i = 0; i < delivery.segments.length; i++) ...[
            if (i > 0)
              SizedBox(
                height: RaftSpace.hairline,
                child: ColoredBox(color: hairline),
              ),
            _buildSegment(context, delivery.segments[i], i, pieces),
          ],
        ],
      ),
    );
  }

  Widget _buildSegment(
    BuildContext context,
    RaftNoticeSegment segment,
    int index,
    List<AgentContextViewTextPiece>? pieces,
  ) {
    final t = RaftTokens.of(context);
    if (segment is RaftTextSegment) {
      final style = t.scale(RaftTypeScale.caption, color: t.ui.foregroundMuted);
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RaftSpace.x3,
          vertical: RaftSpace.x2,
        ),
        child: pieces != null
            ? RaftAgentContextViewHighlightedPieces(
                pieces: sliceAgentContextViewPieces(
                  pieces,
                  segment.start,
                  segment.end,
                ),
                search: search,
                style: style,
                currentMatchKey: currentMatchKey,
              )
            : Text(text.substring(segment.start, segment.end), style: style),
      );
    }

    return _NoticeRow(
      notice: segment,
      text: text,
      pieces: pieces,
      open: isOpen(index),
      segmentIndex: index,
      onToggle: onToggle,
      search: search,
      formatMessageTime: formatMessageTime,
      onCopyText: onCopyText,
      currentMatchKey: currentMatchKey,
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({
    required this.notice,
    required this.text,
    required this.pieces,
    required this.open,
    required this.segmentIndex,
    required this.onToggle,
    required this.search,
    required this.formatMessageTime,
    required this.onCopyText,
    this.currentMatchKey,
  });

  final RaftNoticeSegment notice;
  final String text;
  final List<AgentContextViewTextPiece>? pieces;
  final bool open;
  final int segmentIndex;
  final ValueChanged<int> onToggle;
  final AgentContextViewPartSearch? search;
  final AgentContextViewTimeFormatter? formatMessageTime;
  final ValueChanged<String>? onCopyText;
  final GlobalKey? currentMatchKey;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final kind = _kindOf(notice);
    final shown = pieces != null
        ? sliceAgentContextViewPieces(pieces!, notice.start, notice.end)
        : null;
    final matches = open || shown == null
        ? 0
        : shown.where((p) => p.hit != null).length;
    final (:summarySpans, :meta) = _summaryOf(context, t);
    final messageNotice = notice is RaftMessageNoticeSegment
        ? notice as RaftMessageNoticeSegment
        : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: open,
          child: RaftInteractive(
            key: ValueKey('agent-context-view-notice-toggle-$segmentIndex'),
            onPressed: () => onToggle(segmentIndex),
            builder: (context, state) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: RaftSpace.x3,
                  vertical: RaftSpace.x2,
                ),
                decoration: BoxDecoration(
                  color: state.hovered || state.pressed
                      ? t.ui.fillMuted
                      : agentContextViewTransparent,
                  borderRadius: BorderRadius.circular(RaftRadius.chip),
                  border: state.focusVisible
                      ? Border.all(
                          color: t.ui.foreground,
                          width: RaftSpace.half,
                        )
                      : null,
                ),
                child: Row(
                  children: [
                    RaftIcon(
                      _glyphOf(kind),
                      size: 16,
                      color: t.ui.foregroundMuted,
                    ),
                    const SizedBox(width: RaftSpace.x2),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: t.scale(
                            RaftTypeScale.callout,
                            color: t.ui.foreground,
                          ),
                          children: summarySpans,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (matches > 0) ...[
                      const SizedBox(width: RaftSpace.x2),
                      Text(
                        agentContextViewFormatIcu(
                          context,
                          '{count, plural, one {# match} other {# matches}}',
                          {'count': matches},
                        ),
                        style: t.scale(
                          RaftTypeScale.caption,
                          color: t.ui.foreground,
                        ),
                      ),
                    ],
                    if (meta != null) ...[
                      const SizedBox(width: RaftSpace.x2),
                      Text(
                        meta,
                        style: t.scale(
                          RaftTypeScale.monoMeta,
                          mono: true,
                          color: t.ui.foregroundHint,
                        ),
                      ),
                    ],
                    const SizedBox(width: RaftSpace.x2),
                    RaftIcon(
                      open ? RaftGlyph.chevronUp : RaftGlyph.chevronDown,
                      size: 16,
                      color: t.ui.foreground,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        if (messageNotice != null && messageNotice.body.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              36,
              0,
              RaftSpace.x3,
              RaftSpace.x2,
            ),
            child: Text(
              messageNotice.body,
              style: t.scale(RaftTypeScale.callout, color: t.ui.foreground),
            ),
          ),
        // Display only (security review): attached frames render as plain text rows.
        if (messageNotice != null && messageNotice.attached != null)
          _AttachedFrames(attached: messageNotice.attached!),
        if (open)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              36,
              0,
              RaftSpace.x3,
              RaftSpace.x3,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: RaftSpace.x2,
              children: [
                ..._buildFieldGroups(context),
                RaftAgentContextViewCodeBlock(
                  title: Text(
                    raftText(context, 'Original text'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  actions: [
                    RaftAgentContextViewCopyIconButton(
                      text: text.substring(notice.start, notice.end),
                      copyLabel: raftText(context, 'Copy original text'),
                      copiedLabel: raftText(context, 'Original text copied'),
                      onCopyText: onCopyText,
                    ),
                  ],
                  body: shown != null
                      ? RaftAgentContextViewHighlightedPieces(
                          pieces: shown,
                          search: search,
                          style: t.scale(
                            RaftTypeScale.monoCode,
                            mono: true,
                            color: t.ui.foreground,
                          ),
                          currentMatchKey: currentMatchKey,
                        )
                      : Text(
                          text.substring(notice.start, notice.end),
                          style: t.scale(
                            RaftTypeScale.monoCode,
                            mono: true,
                            color: t.ui.foreground,
                          ),
                        ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  ({List<InlineSpan> summarySpans, String? meta}) _summaryOf(
    BuildContext context,
    RaftTokens t,
  ) {
    final semibold = t.scale(
      RaftTypeScale.callout,
      weight: FontWeight.w600,
      color: t.ui.foreground,
    );
    final muted = t.scale(RaftTypeScale.callout, color: t.ui.foregroundMuted);
    final monoHint = t.scale(
      RaftTypeScale.monoMeta,
      mono: true,
      color: t.ui.foregroundHint,
    );
    final fmtTime =
        formatMessageTime ?? agentContextViewDefaultFormatMessageTime;

    switch (notice) {
      case final RaftInboxNoticeSegment inbox:
        if (inbox.targets.length == 1) {
          final only = inbox.targets.first;
          return (
            summarySpans: [
              TextSpan(
                text: raftFormat(context, 'Inbox {target}', {
                  'target': only.target,
                }),
                style: semibold,
              ),
              if (only.latestSender != null)
                TextSpan(
                  text:
                      '  ${raftFormat(context, 'new from @{sender}', {'sender': only.latestSender!})}',
                  style: muted,
                ),
            ],
            meta: only.pending == null
                ? null
                : raftFormat(context, '{count} unread', {
                    'count': only.pending!,
                  }),
          );
        }
        return (
          summarySpans: [
            TextSpan(
              text: agentContextViewFormatIcu(
                context,
                'Inbox · {count, plural, one {# conversation} other {# conversations}}',
                {'count': inbox.targets.length},
              ),
              style: semibold,
            ),
          ],
          meta: inbox.pendingTotal == null
              ? null
              : raftFormat(context, '{count} unread', {
                  'count': inbox.pendingTotal!,
                }),
        );
      case final RaftTaskNoticeSegment task:
        if (task.tasks.length == 1) {
          final only = task.tasks.first;
          return (
            summarySpans: [
              TextSpan(
                text: raftFormat(context, 'Task {ref} · {title}', {
                  'ref': only.ref,
                  'title': only.title,
                }),
                style: semibold,
              ),
            ],
            meta: only.status,
          );
        }
        return (
          summarySpans: [
            TextSpan(
              text: agentContextViewFormatIcu(
                context,
                '{count, plural, one {# task} other {# tasks}} waiting on you',
                {'count': task.count ?? task.tasks.length},
              ),
              style: semibold,
            ),
          ],
          meta: null,
        );
      case final RaftMessageNoticeSegment msg:
        final target = msg.target ?? '';
        final isoTime = _parseHeaderIsoTime(msg.time);
        final String heading;
        if (msg.externalSender != null) {
          final ext = msg.externalSender!;
          final sourceLabel = switch (ext.source) {
            AgentExternalSenderSource.slack => raftText(context, 'Slack'),
            AgentExternalSenderSource.feishu => raftText(context, 'Feishu'),
            AgentExternalSenderSource.external => raftTextKeyed(
              context,
              'External',
              'agentContextView.notice.externalSource',
            ),
          };
          heading = raftFormat(context, '{name} ({source}) in {target}', {
            'name': ext.displayName,
            'source': sourceLabel,
            'target': target,
          });
        } else if (msg.sender != null) {
          heading = raftFormat(context, '@{sender} in {target}', {
            'sender': msg.sender!,
            'target': target,
          });
        } else {
          heading = raftFormat(context, 'Message in {target}', {
            'target': target,
          });
        }
        return (
          summarySpans: [
            TextSpan(text: heading, style: semibold),
            if (isoTime != null)
              TextSpan(text: '  ${fmtTime(isoTime)}', style: monoHint),
          ],
          meta: null,
        );
      case final RaftGenericNoticeSegment generic:
        return (
          summarySpans: [
            TextSpan(text: raftText(context, 'Raft notice'), style: semibold),
            if (generic.label.isNotEmpty)
              TextSpan(text: '  ${generic.label}', style: muted),
          ],
          meta: null,
        );
      case RaftTextSegment():
        return (summarySpans: const [], meta: null);
    }
  }

  List<Widget> _buildFieldGroups(BuildContext context) {
    final groups = <List<(String, String)>>[];
    switch (notice) {
      case final RaftInboxNoticeSegment inbox:
        for (final target in inbox.targets) {
          groups.add([
            (raftText(context, 'Conversation'), target.target),
            if (target.pending != null)
              (
                raftTextKeyed(
                  context,
                  'Unread',
                  'agentContextView.notice.field.unread',
                ),
                '${target.pending}',
              ),
            if (target.latestSender != null)
              (raftText(context, 'Latest from'), '@${target.latestSender}'),
            if (target.preview != null)
              (raftText(context, 'Latest message'), target.preview!),
            if (target.mentioned)
              (
                raftTextKeyed(
                  context,
                  'Mentioned you',
                  'agentContextView.notice.field.mentioned',
                ),
                raftText(context, 'Yes'),
              ),
          ]);
        }
      case final RaftTaskNoticeSegment task:
        for (final item in task.tasks) {
          groups.add([
            (raftText(context, 'Task'), '${item.ref} ${item.title}'),
            (
              raftTextKeyed(
                context,
                'Status',
                'agentContextView.notice.field.status',
              ),
              item.status,
            ),
            if (item.why != null && item.why!.isNotEmpty)
              (raftText(context, 'Why'), item.why!),
          ]);
        }
      case final RaftMessageNoticeSegment msg:
        groups.add([for (final f in msg.fields) (f.key, f.value)]);
      case final RaftGenericNoticeSegment generic:
        if (generic.label.isNotEmpty) {
          groups.add([(raftText(context, 'Notice'), generic.label)]);
        }
      case RaftTextSegment():
        break;
    }

    return [
      for (final group in groups)
        if (group.isNotEmpty)
          RaftAgentContextViewDescriptionList(
            items: [
              for (final (key, value) in group)
                RaftAgentContextViewDescriptionItem(
                  label: key,
                  measureText: value,
                  child: Text(value),
                ),
            ],
          ),
    ];
  }
}

class _AttachedFrames extends StatelessWidget {
  const _AttachedFrames({required this.attached});

  final RaftAttached attached;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      if (attached.about != null)
        (raftText(context, 'Sender description'), attached.about!.description),
      for (final att in attached.attachments)
        (raftText(context, 'Attachment'), '${att.filename} (id:${att.id})'),
      for (final task in attached.tasks)
        (
          raftText(context, 'Task'),
          [
            task.ref,
            task.status,
            if (task.assignee != null) task.assignee!,
          ].join(' '),
        ),
      if (attached.replyRef != null)
        (raftText(context, 'Task conversation'), attached.replyRef!),
      for (final value in attached.values)
        (raftFormat(context, 'Other ({key})', {'key': value.key}), value.text),
      if (attached.skipped.isNotEmpty)
        (
          raftText(context, 'Not shown'),
          agentContextViewFormatIcu(
            context,
            '{count, plural, one {# attached item} other {# attached items}}',
            {'count': attached.skipped.length},
          ),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      key: const ValueKey('agent-context-view-notice-attached'),
      padding: const EdgeInsetsDirectional.fromSTEB(
        36,
        0,
        RaftSpace.x3,
        RaftSpace.x2,
      ),
      child: RaftAgentContextViewDescriptionList(
        items: [
          for (final (key, value) in rows)
            RaftAgentContextViewDescriptionItem(
              label: key,
              measureText: value,
              child: Text(value),
            ),
        ],
      ),
    );
  }
}
