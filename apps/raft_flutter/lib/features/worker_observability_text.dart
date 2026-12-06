// Worker observability wording (Web 1.45
// components/agent/workerObservabilityText.ts): a Worker's spans, why it
// ended and the conversation's line. The words are catalog entries; [translate] formats a
// catalog source with its values (raftFormat in the app).
import 'conversation_worker_state.dart';

typedef WorkerTranslate = String Function(
  String source,
  Map<String, Object?> values,
);

/// shared workerEvents.ts `WORKER_QUIET_AFTER_MS`.
const workerQuietAfterMs = 10 * 60000;

/// shared workerEvents.ts `WORKER_HUMAN_WAITING_AFTER_MS`.
const workerHumanWaitingAfterMs = 2 * 60000;

/// "12m", "2h 5m", "3d 4h": a Worker's span, in whole minutes (at least 1).
String workerSpan(int ms, {required WorkerTranslate translate}) {
  final minutes = ms < 60000 ? 1 : ms ~/ 60000;
  if (minutes < 60) return translate('{minutes}m', {'minutes': minutes});
  final hours = minutes ~/ 60;
  if (hours < 24) {
    return translate('{hours}h {minutes}m', {
      'hours': hours,
      'minutes': minutes % 60,
    });
  }
  return translate('{days}d {hours}h', {
    'days': hours ~/ 24,
    'hours': hours % 24,
  });
}

/// Why a Worker ended, in the ended record's words (Web
/// `formatWorkerEndReason`): `finished`, `paused, waiting on @x`, `stopped by
/// @x`, … [stoppedBy] and [waitingOn] are handles without `@`. Null for a
/// reason this client does not know.
String? workerEndReason(
  String reason,
  String parentHandle, {
  required WorkerTranslate translate,
  String? stoppedBy,
  String? waitingOn,
}) => switch (reason) {
  'done' => translate('finished', const {}),
  'expired' => translate('expired', const {}),
  'stopped_by_person' || 'stopped_by' =>
    stoppedBy != null
        ? translate('stopped by @{person}', {'person': stoppedBy})
        : translate('stopped by a person', const {}),
  'stopped' => translate('stopped by @{parent}', {'parent': parentHandle}),
  'waiting_on' =>
    waitingOn != null
        ? translate('paused, waiting on @{person}', {'person': waitingOn})
        : translate('paused, waiting on someone else', const {}),
  'parent_restarted' => translate('@{parent} restarted', {
    'parent': parentHandle,
  }),
  'daemon_shutdown' => translate('the Computer shut down', const {}),
  'start_failed' => translate("it couldn't start", const {}),
  'exited' || 'turn_failed' => translate('it hit an error', const {}),
  _ => null,
};

/// Where a line's warning ink goes: none, its tail, or the whole line (a
/// hand-back still waiting).
enum WorkerLineTone { normal, warningTail, warningAll }

/// One line: [who] may be cut short when the line is too long; [tail] (time,
/// who waits, the warning) never is.
class WorkerLineParts {
  const WorkerLineParts({
    required this.who,
    required this.tail,
    required this.tone,
    required this.urgency,
    required this.heldMs,
  });
  final String who, tail;
  final WorkerLineTone tone;

  /// For the combined line: how urgent its warning is (higher first; 0
  /// none), and how long the Worker has held the conversation.
  final int urgency, heldMs;
}

/// One agent's line in a conversation, or null for none (Web
/// `formatConversationWorkerLine`). [agentHandle] null: an agent the
/// conversation cannot name ("A Worker …", never a made-up handle).
/// [reduced]: Live agent activity is off (no tool).
WorkerLineParts? conversationWorkerLine(
  HeldConversationWorkerState held,
  String? agentHandle,
  int nowMs, {
  required WorkerTranslate translate,
  bool reduced = false,
}) {
  final state = held.state;
  final agent = agentHandle ?? '';
  final unnamed = agentHandle == null;
  int age(String? iso) {
    final at = iso == null ? null : DateTime.tryParse(iso);
    if (at == null) return 0;
    final ms = nowMs - at.millisecondsSinceEpoch;
    return ms < 0 ? 0 : ms;
  }

  String span(int ms) => workerSpan(ms, translate: translate);
  final heldMs = age(state.sinceAt);
  final worker = state.worker;
  final handling = unnamed
      ? translate('A Worker is handling this', const {})
      : worker != null
      ? translate('Worker {worker} of @{agent} is handling this', {
          'worker': worker,
          'agent': agent,
        })
      : translate('A Worker of @{agent} is handling this', {'agent': agent});
  final who = unnamed
      ? translate('A Worker', const {})
      : worker != null
      ? translate('Worker {worker} of @{agent}', {
          'worker': worker,
          'agent': agent,
        })
      : translate('A Worker of @{agent}', {'agent': agent});
  final waitingMs = age(state.waitingSinceAt ?? state.sinceAt);
  final quietMs = state.quietSinceAt == null ? null : age(state.quietSinceAt);
  final tool = state.tool;
  WorkerLineParts working() {
    final shown = !reduced && state.doing == 'tool' && tool != null
        ? tool
        : null;
    return WorkerLineParts(
      who: handling,
      tail: shown == null
          ? span(heldMs)
          : '${span(heldMs)} · ${translate('running {tool}', {'tool': shown})}',
      tone: WorkerLineTone.normal,
      urgency: 0,
      heldMs: heldMs,
    );
  }

  switch (state.kind) {
    case 'handed_back':
      final from = state.waitingFrom;
      return WorkerLineParts(
        who: unnamed
            ? translate('A message went back to its agent', const {})
            : from != null
            ? translate("@{person}'s message went back to @{agent}", {
                'person': from,
                'agent': agent,
              })
            : translate('A message went back to @{agent}', {'agent': agent}),
        tail: translate('waiting {span}', {'span': span(waitingMs)}),
        tone: WorkerLineTone.warningAll,
        urgency: 2000000000 + waitingMs,
        heldMs: heldMs,
      );
    case 'waiting':
      final warn = waitingMs >= workerHumanWaitingAfterMs;
      final from = state.waitingFrom;
      return WorkerLineParts(
        who: handling,
        tail: from != null
            ? translate('@{person} waiting {span}', {
                'person': from,
                'span': span(waitingMs),
              })
            : translate('someone waiting {span}', {'span': span(waitingMs)}),
        tone: warn ? WorkerLineTone.warningTail : WorkerLineTone.normal,
        urgency: warn ? 2000000000 + waitingMs : 0,
        heldMs: heldMs,
      );
    case 'stalled':
      // Since when it went silent, from the state, or the Worker's own name
      // to put on a counted guess; else the working line.
      if (worker == null && quietMs == null) return working();
      final seen = nowMs - held.stateSeenAtMs;
      final silentMs = quietMs ?? workerQuietAfterMs + (seen < 0 ? 0 : seen);
      return WorkerLineParts(
        who: who,
        tail: translate('no activity for {span}', {'span': span(silentMs)}),
        tone: WorkerLineTone.warningTail,
        urgency: 1000000000 + silentMs,
        heldMs: heldMs,
      );
    case 'handling':
      final inToolMs = quietMs ?? nowMs - held.doingSeenAtMs;
      if (!unnamed &&
          !reduced &&
          state.doing == 'tool' &&
          tool != null &&
          inToolMs >= workerQuietAfterMs) {
        return WorkerLineParts(
          who: who,
          tail: translate('in {tool} for {span}', {
            'tool': tool,
            'span': span(inToolMs),
          }),
          tone: WorkerLineTone.normal,
          urgency: 0,
          heldMs: heldMs,
        );
      }
      return working();
    default:
      return null;
  }
}

/// Several agents' Workers in one conversation: one line, "2 Workers are
/// handling this · 12m" (the longest held), or with a warning the most
/// urgent one's tail in place of the time (Web `combineWorkerLines`).
WorkerLineParts combineWorkerLines(
  List<WorkerLineParts> lines, {
  required WorkerTranslate translate,
}) {
  WorkerLineParts? urgent;
  var heldMs = 0;
  for (final line in lines) {
    if (line.urgency > (urgent?.urgency ?? 0)) urgent = line;
    if (line.heldMs > heldMs) heldMs = line.heldMs;
  }
  return WorkerLineParts(
    who: translate('{count} Workers are handling this', {
      'count': lines.length,
    }),
    tail: urgent?.tail ?? workerSpan(heldMs, translate: translate),
    tone: urgent == null ? WorkerLineTone.normal : WorkerLineTone.warningTail,
    urgency: urgent?.urgency ?? 0,
    heldMs: heldMs,
  );
}
