// Source: packages/shared/src/activityUnreadPredicate.ts at v1.45.0
// Source: packages/server/src/services/inboxUnreadEligibility.ts at v1.45.0

/// System subtypes that are never a person's unread, wherever the count is
/// read: Web's `ACTIVITY_UNCOUNTED_SYSTEM_SUBTYPES` (the noise pair) and, for
/// a `user` reader, `AGENT_ONLY_SYSTEM_SUBTYPES`
/// (packages/shared/src/activityUnreadPredicate.ts). One set, because every
/// reader of this rule in the app is a person.
///
/// Each RisingWave view carries its own literal copy of the noise pair; the
/// server pins them equal. Change them together.
const uncountedSystemSubtypes = {
  'agent.server_role_hint',
  'channel.self_unfollow_thread',
  'task.deleted_summary',
};

bool _allowedForPeople(Map message) =>
    message['countsUnread'] != false && message['quietForPeople'] != true;

/// The kind half of Web `peopleActivityRowMessage`. An absent subtype
/// does not prevent movement; the unread projection can still be ambiguous.
bool peopleActivityKind(Map message) =>
    _allowedForPeople(message) &&
    !uncountedSystemSubtypes.contains(message['systemSubtype']);

/// Whether [message] counts toward a person's unread, by THE unread rule
/// (packages/server/src/services/inboxUnreadEligibility.ts) as the shared
/// `countsForViewer` applies it
/// (packages/shared/src/activityUnreadPredicate.ts). The reader's own send and
/// the read cursor are the caller's half, as is the row kind: a task
/// conversation counts chat only, and a muted conversation counts nothing
/// after its boundary.
///
/// Null when the event did not carry the provenance the rule needs: a system
/// message with no `systemSubtype` key at all, which the lean `message:new`
/// projection omits (Web returns `boolean | null` here for the same reason).
/// The caller chooses, because what corrects a wrong guess differs: an
/// Activity row is re-read, while the sidebar count waits for the next
/// `/channels/unread`.
///
/// A personal mention does not override an exclusion. It lights the @ without
/// counting: the server keeps the two rules apart
/// (`inboxRowMessageCountsUnreadSql` takes no mention arm,
/// `inboxPersonalMentionSql` takes no exclusions), and the agreed contract
/// case `predicate_channel_history_only_mentioning_viewer` expects
/// `counts: false` with `mention: true`.
bool? personUnreadCounts(Map message, {required String? viewer}) {
  // The server reads `counts_unread` and `quiet_for_people` for a message of
  // any type, where Web's `countsForViewer` passes every non-system message
  // before reaching them. Only system rows carry either column, so the two
  // agree on every real message; this follows the server.
  if (!_allowedForPeople(message)) return false;
  if (message['messageType'] != 'system') return true;
  if (!message.containsKey('systemSubtype')) return null;
  if (viewer != null &&
      message['causalActorType'] == 'user' &&
      message['causalActorId'] == viewer) {
    return false;
  }
  return !uncountedSystemSubtypes.contains(message['systemSubtype']);
}
