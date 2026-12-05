import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/source_time_formatter.dart' show sourceTimeNow;
import 'action_card_spec.dart';
import 'activity_day_groups.dart';
import 'activity_list_view.dart';
import 'activity_load_failed.dart';
import 'activity_row_time.dart';
import 'activity_to_answer_state.dart';
import 'icu_message.dart';
import 'reading_anchor.dart';

int? _deadlineDays(DateTime deadline, DateTime now) {
  final remaining = deadline.difference(now).inMicroseconds;
  const day = Duration.microsecondsPerDay;
  if (remaining <= 0 || remaining > 30 * day) return null;
  return (remaining + day - 1) ~/ day;
}

String activityToAnswerSubtitle(BuildContext context, int count) => raftFormat(
  context,
  count == 1 ? '{count} card waiting on you' : '{count} cards waiting on you',
  {'count': count},
);

String _outcomeLabel(BuildContext context, ActivityAnswerOutcome outcome) =>
    switch (outcome) {
      (state: 'executed', byName: final String name) => raftFormat(
        context,
        'Answered by {name}',
        {'name': name},
      ),
      (state: 'closed', byName: final String name) => raftFormat(
        context,
        'Closed by {name}',
        {'name': name},
      ),
      _ => raftText(context, switch (outcome.state) {
        'executed' => 'Answered',
        'withdrawn' => 'Withdrawn',
        'expired' => 'Expired',
        'closed' => 'Closed',
        _ => 'No longer waiting',
      }),
    };

/// Uses the Activity row, day groups and first-load states for the separate
/// To answer wire list. Opening is delegated to the mounted Activity host.
class ActivityToAnswerList extends StatelessWidget {
  const ActivityToAnswerList({
    super.key,
    required this.state,
    required this.user,
    required this.surface,
    required this.onRetry,
    required this.onOpen,
    required this.agentAvatarUrl,
  });

  final ActivityToAnswerState state;
  final Map<String, dynamic>? user;
  final Color surface;
  final VoidCallback onRetry;
  final ValueChanged<Map<String, dynamic>> onOpen;
  final String? Function(String) agentAvatarUrl;

  @override
  Widget build(BuildContext context) {
    if (state.items.isEmpty) {
      return switch (state.status) {
        ActivityAnswerStatus.loading => const ActivityInboxLoadingList(),
        ActivityAnswerStatus.failed => ActivityLoadFailed(
          key: const ValueKey('to-answer-load-failed'),
          onRetry: onRetry,
        ),
        ActivityAnswerStatus.loaded => Center(
          child: RaftProductEmptyState(
            title: raftText(context, 'No cards are waiting on you'),
            description: raftText(
              context,
              'When an agent asks you something, needs your OK or requests access, the card shows here, and leaves once it is answered.',
            ),
            icon: (context, size, color) =>
                RaftIcon(RaftGlyph.circleHelp, size: size, color: color),
          ),
        ),
      };
    }
    final groups = groupActivityRowsByDay(
      state.items,
      formatter: activityRowFormatter(context, user),
      now: sourceTimeNow(),
    );
    final sorted = [for (final group in groups) ...group.rows];
    final ids = [for (final row in sorted) row['messageId'] as String];
    final indexes = {
      for (final (index, id) in ids.indexed) ValueKey<String>(id): index,
    };
    // A reread lists a new card first and drops one that ended, both above a
    // reader who has scrolled down; the anchor keeps the cards they see where
    // they are (Web: the browser's scroll anchoring).
    return RaftAnchoredScroller(
      builder: (context, controller, anchor) {
        anchor.observe(
          view: null,
          keys: ids,
          rowStates: [for (final id in ids) state.outcomeFor(id)],
          position: controller.hasClients ? controller.position : null,
        );
        return ActivityListView(
          key: const PageStorageKey('activity-to-answer'),
          controller: controller,
          groups: groups,
          dayGroupSpacing: RaftSpace.half,
          keyFor: (row) => ValueKey<String>(row['messageId'] as String),
          indexOfKey: (key) => indexes[key],
          surface: surface,
          rowBuilder: (context, row, _) => RaftAnchoredRow(
            controller: anchor.controller,
            rowKey: row['messageId'] as String,
            child: _answerRow(context, row),
          ),
        );
      },
    );
  }

  Widget _answerRow(BuildContext context, Map<String, dynamic> row) {
    final requester = cardObject(row['requester']);
    final name =
        cardString(requester['name']) ?? raftText(context, 'Someone who left');
    final conversation = cardObject(row['conversation']);
    final parent = cardObject(conversation['parent']);
    final dm = raftText(context, 'Direct message');
    final channelName = cardString(conversation['name']) ?? '';
    final parentName = cardString(parent['name']);
    final parentPlace = parent['type'] == 'dm'
        ? dm
        : parentName == null
        ? null
        : '#$parentName';
    final (where, contextGlyph) = switch (conversation['type']) {
      'thread' => (raftText(context, 'Thread'), RaftGlyph.thread),
      'task' => (raftText(context, 'Task'), RaftGlyph.listTodo),
      'dm' => (dm, RaftGlyph.directMessage),
      'private' => (channelName, RaftGlyph.lock),
      _ => (channelName, RaftGlyph.hash),
    };
    final caption = parentPlace == null ? where : '$parentPlace · $where';
    final request = cardObject(row['request']);
    final title = actionCardCopy(
      context,
      request['title'],
      (ref) => cardString(ref['fallback']) ?? '',
    );
    final note = cardString(row['text']) ?? '';
    final outcome = state.outcomeFor(row['messageId'] as String);
    final body = outcome != null
        ? _outcomeLabel(context, outcome)
        : title.isEmpty || note.isEmpty
        ? '$title$note'
        : raftFormat(context, '{title}: {note}', {
            'title': title,
            'note': note,
          });
    final (kind, icon) = switch (row['kind']) {
      'request' => ('Request', RaftGlyph.keyRound),
      'confirm' => ('Confirm', RaftGlyph.checkCircle),
      _ => ('Question', RaftGlyph.circleHelp),
    };
    final kindLabel = raftText(context, kind);
    final named = row['addressee'] == 'you';
    final addressee = raftText(context, named ? 'Asks you' : 'Anyone');
    final more = row['moreQuestions'];
    final requesterId = cardString(requester['id']);
    final agent = requester['type'] == 'agent';
    final deadline = row['kind'] == 'request'
        ? DateTime.tryParse(cardString(row['expiresAt']) ?? '')
        : null;
    return ActivityRowTimeBuilder(
      at: row['createdAt'],
      user: user,
      additionalTimeKey: deadline == null
          ? null
          : (now) => _deadlineDays(deadline, now),
      builder: (context, time) {
        final days = deadline == null
            ? null
            : _deadlineDays(deadline, sourceTimeNow());
        final deadlineNote = days == null
            ? null
            : icuText(
                context,
                '{count, plural, one {Expires in # day} other {Expires in # days}}',
                {'count': days},
              );
        final tokens = RaftTokens.of(context);
        return RaftInboxItem(
          ended: outcome != null,
          semanticLabel:
              '$name, $caption, $body, $kindLabel, $addressee'
              '${deadlineNote == null ? '' : ', $deadlineNote'}'
              '${time == null ? '' : ', ${time.words}'}',
          title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
          contextLine: Row(
            spacing: RaftSpace.x1_5,
            children: [
              RaftIcon(contextGlyph, size: 12, color: tokens.ui.foregroundHint),
              Flexible(
                child: Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          leading: RaftAvatarSlot(
            name: name,
            slot: RaftAvatarSlotContext.listRow,
            agent: agent,
            avatarUrl: agent && requesterId != null
                ? agentAvatarUrl(requesterId)
                : null,
          ),
          body: outcome == null
              ? Text(body, maxLines: 2, overflow: TextOverflow.ellipsis)
              : Row(
                  spacing: RaftSpace.x1,
                  children: [
                    const RaftIcon(RaftGlyph.check, size: 14),
                    Flexible(
                      child: Text(
                        body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
          timestamp: time == null ? null : Text(time.shown),
          timestampTooltip: time?.words,
          timestampAtRest: time?.older == false,
          metadata: Wrap(
            spacing: RaftSpace.x1_5,
            runSpacing: RaftSpace.x1_5,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RaftBadge(
                label: kindLabel,
                glyph: icon,
                appearance: RaftBadgeRecipeAppearance.soft,
              ),
              if (named)
                RaftBadge(
                  label: addressee,
                  glyph: RaftGlyph.atSign,
                  stateVariant: RaftBadgeStateVariant.you,
                )
              else
                RaftBadge(
                  label: addressee,
                  glyph: RaftGlyph.users,
                  appearance: RaftBadgeRecipeAppearance.soft,
                  variant: RaftBadgeRecipeVariant.muted,
                ),
              if (more is int && more > 0)
                RaftBadge(
                  label: icuText(
                    context,
                    '{count, plural, one {+# more} other {+# more}}',
                    {'count': more},
                  ),
                  appearance: RaftBadgeRecipeAppearance.outline,
                ),
              if (deadlineNote != null)
                Text(
                  deadlineNote,
                  style: tokens.scale(
                    RaftTypeScale.callout,
                    color: tokens.ui.foregroundHint,
                  ),
                ),
            ],
          ),
          onOpen: () => onOpen(row),
        );
      },
    );
  }
}
