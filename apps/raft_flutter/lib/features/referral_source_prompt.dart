// Web v1.45 ReferralSourcePrompt and referralSourcePromptRule (flag
// referral_source_prompt_v0): "How did you hear about Raft?" for a new
// account the owner setup survey never reached (an invited member, someone
// who joined by link or asked for access). A floating card over the
// workspace, not a dialog: chat stays usable underneath, and nothing takes
// focus.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/onboarding_display_style.dart';
import '../data/plain_listenable.dart';
import '../data/raft_location.dart' show RaftRoute;
import '../data/workspace_controller.dart';
import 'management_support.dart';
import 'server_setup_gate.dart' show setupSurveySources;

/// Accounts older than this are long-standing users and are never asked.
const referralSourcePromptAccountAge = Duration(days: 30);

/// The server keeps 200 characters of the free text (PATCH /auth/me).
const referralSourceOtherMaxLength = 200;

/// What the card is decided from (Web `ReferralSourcePromptFacts`; Flutter
/// has no embedded pages and no activity-only agent page).
typedef ReferralSourcePromptFacts = ({
  /// The flag for the current server; anything but a resolved "on" is off.
  bool flagEnabled,

  /// The signed-in person as the server last answered.
  RaftRecord? user,

  /// The person's role in the server on screen; null outside a server.
  String? serverRole,

  /// Web `shouldSuppressAnnouncements`: setup is owed, still being read, or
  /// was on screen for this server in this run.
  bool setupSuppressed,

  /// The new-account display style is still owed (it takes the slot first).
  bool displayStylePending,

  /// An announcement waits: one prompt at a time, and it goes first.
  bool announcementPending,

  /// The server's Settings, where a person went to do something else.
  bool settingsPage,

  /// The person who closed the card ("Not now") in this run.
  String? dismissedForUserId,
  DateTime now,
});

/// Account age comes from `profileSetupCompletedAt`: the user payload has no
/// creation time, and this stamp is written when the account is created (or
/// when a sign-up picks its handle minutes later). Missing or unreadable is
/// not a new account, so not asked.
bool _newAccount(Object? stamp, DateTime now) {
  if (stamp is! String || stamp.isEmpty) return false;
  final at = DateTime.tryParse(stamp);
  return at != null && now.difference(at) <= referralSourcePromptAccountAge;
}

bool shouldShowReferralSourcePrompt(ReferralSourcePromptFacts facts) {
  final user = facts.user;
  if (!facts.flagEnabled || user == null) return false;
  // Answered or skipped, on any device: both live on the user record. A
  // payload without the fields (an older server) is not asked either.
  bool unset(String key) =>
      user.json.containsKey(key) && user.json[key] == null;
  if (!unset('referralSource') || !unset('referralSourceSkippedAt')) {
    return false;
  }
  if (!_newAccount(user.json['profileSetupCompletedAt'], facts.now)) {
    return false;
  }
  // Only inside a server the person belongs to; a guest sees one channel of
  // someone else's server.
  if (facts.serverRole == null || facts.serverRole == 'guest') return false;
  if (facts.setupSuppressed) return false;
  if (facts.displayStylePending || facts.announcementPending) return false;
  if (facts.settingsPage) return false;
  return facts.dismissedForUserId != user.id;
}

/// What Submit sends: the free text only for "other", trimmed and cut to
/// [referralSourceOtherMaxLength]; an empty one is left out (stored null).
Map<String, Object> referralSourceAnswerFields(String source, String other) {
  final trimmed = other.trim();
  final text = trimmed.length > referralSourceOtherMaxLength
      ? trimmed.substring(0, referralSourceOtherMaxLength)
      : trimmed;
  return source == 'other' && text.isNotEmpty
      ? {'referralSource': source, 'referralSourceOther': text}
      : {'referralSource': source};
}

/// What Skip sends: the same PATCH stamps `referral_source_skipped_at`.
const referralSourceSkipFields = {'referralSourceSkipped': true};

/// "Not now" (Escape or the close button) lasts for this run only: in
/// memory, per person, so another account signing in here is still asked.
/// Nothing is written, so a restart or another device asks again.
abstract final class ReferralSourcePromptSession {
  static String? _dismissedForUserId;
  static String? get dismissedForUserId => _dismissedForUserId;
  static final _changes = PlainListenable();
  static Listenable get changes => _changes;

  static void dismiss(String userId) {
    _dismissedForUserId = userId;
    _changes.notify();
  }

  @visibleForTesting
  static void debugReset() => _dismissedForUserId = null;
}

/// Mounted around the workspace, so the card only ever shows inside a
/// server, never on sign-up or a public page.
class ReferralSourcePromptHost extends StatefulWidget {
  const ReferralSourcePromptHost({
    super.key,
    required this.controller,
    required this.child,
    this.now,
  });
  final WorkspaceController controller;
  final Widget child;

  /// Clock of the account age (tests).
  final DateTime Function()? now;

  @override
  State<ReferralSourcePromptHost> createState() =>
      _ReferralSourcePromptHostState();
}

class _ReferralSourcePromptHostState extends State<ReferralSourcePromptHost> {
  WorkspaceController get w => widget.controller;
  Listenable? _watched;
  bool _scheduled = false;

  /// The flag under [_flagScope] (account and server): the last evaluated
  /// value renders at once, a fresh evaluation replaces it.
  bool _flag = false;
  String? _flagScope;

  @override
  void initState() {
    super.initState();
    _watch();
  }

  @override
  void didUpdateWidget(covariant ReferralSourcePromptHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) _watch();
  }

  void _watch() {
    _watched?.removeListener(_changed);
    _watched = Listenable.merge([
      w,
      w.services.announcementGate,
      w.services.announcements,
      OnboardingDisplayStyle.changes,
      ReferralSourcePromptSession.changes,
    ])..addListener(_changed);
  }

  @override
  void dispose() {
    _watched?.removeListener(_changed);
    super.dispose();
  }

  /// Gate and store notifications can arrive mid-build (a gate detaching):
  /// the card is reconsidered after the frame.
  void _changed() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) setState(() {});
    });
  }

  void _evaluateFlag() {
    final server = w.server?.id, user = w.client.user?.id;
    final scope = '${w.client.generation}|$user|$server';
    if (scope == _flagScope) return;
    _flagScope = scope;
    _flag =
        server != null &&
        (cachedServerFlag(w, RaftFeatureFlags.referralSourcePrompt) ?? false);
    if (server == null || user == null) return;
    final identity = pageIdentity(w);
    unawaited(() async {
      try {
        final result = await w.command(
          'POST',
          '/feature-flags/evaluate',
          data: featureFlagEvaluateBody(
            keys: const [RaftFeatureFlags.referralSourcePrompt],
            serverId: server,
          ),
        );
        final on =
            result is Map &&
            (result['evaluations'] as List? ?? []).whereType<Map>().any(
              (f) =>
                  f['key'] == RaftFeatureFlags.referralSourcePrompt &&
                  f['enabled'] == true,
            );
        rememberServerFlag(
          w,
          RaftFeatureFlags.referralSourcePrompt,
          on,
          identity,
        );
        if (mounted && _flagScope == scope) setState(() => _flag = on);
      } catch (_) {
        // Unevaluated stays off, as on the Web.
      }
    }());
  }

  @override
  Widget build(BuildContext context) {
    final user = w.client.user, serverId = w.server?.id;
    ReferralSourcePromptFacts facts({required bool flag}) => (
      flagEnabled: flag,
      user: user,
      serverRole: w.server?.json['role'] as String?,
      setupSuppressed: w.services.announcementGate.suppressed(serverId),
      displayStylePending: OnboardingDisplayStyle.pending,
      announcementPending: w.services.announcements.pending.isNotEmpty,
      // Every Settings page (Web: the /s/<slug>/settings prefix), including
      // the ones the app names as their own sections (Billing, Server, …).
      settingsPage:
          w.location.route == RaftRoute.settings || w.section == 'settings',
      dismissedForUserId: ReferralSourcePromptSession.dismissedForUserId,
      now: (widget.now ?? DateTime.now)(),
    );
    // The flag is asked only when it is all that stands between this person
    // and the card: a long-standing or answered account never costs a read.
    if (shouldShowReferralSourcePrompt(facts(flag: true))) _evaluateFlag();
    final show = shouldShowReferralSourcePrompt(facts(flag: _flag));
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (show)
          // Keyed by person: another account starts from an empty form.
          RaftFloatingNoticePlace(
            key: ValueKey('referral-source-prompt-${user!.id}'),
            child: _ReferralSourcePromptCard(userId: user.id, save: _save),
          ),
      ],
    );
  }

  /// PATCH /auth/me; its answer replaces the signed-in user, which is what
  /// takes the card down.
  Future<void> _save(Map<String, Object> fields) async {
    final client = w.client;
    final generation = client.generation, userId = client.user?.id;
    final result = await client.request('PATCH', '/auth/me', data: fields);
    // Another account (or a new session) by now: its user is not ours to
    // replace.
    if (!identical(w.client, client) ||
        client.generation != generation ||
        client.user?.id != userId) {
      return;
    }
    if (result is Map && result['id'] != null) {
      await client.replaceUser(Map<String, dynamic>.from(result));
    } else {
      await client.reloadUser();
    }
    if (mounted) setState(() {});
  }
}

enum _Status { idle, submitting, skipping, failed }

class _ReferralSourcePromptCard extends StatefulWidget {
  const _ReferralSourcePromptCard({required this.userId, required this.save});
  final String userId;
  final Future<void> Function(Map<String, Object> fields) save;

  @override
  State<_ReferralSourcePromptCard> createState() =>
      _ReferralSourcePromptCardState();
}

class _ReferralSourcePromptCardState extends State<_ReferralSourcePromptCard> {
  _Status status = _Status.idle;
  String? source;
  final other = TextEditingController();

  bool get saving => status == _Status.submitting || status == _Status.skipping;

  @override
  void dispose() {
    other.dispose();
    super.dispose();
  }

  Future<void> _send(_Status action, Map<String, Object> fields) async {
    setState(() => status = action);
    try {
      await widget.save(fields);
    } catch (_) {
      if (mounted) setState(() => status = _Status.failed);
    }
  }

  void _submit() {
    final chosen = source;
    if (chosen == null || saving) return;
    unawaited(
      _send(_Status.submitting, referralSourceAnswerFields(chosen, other.text)),
    );
  }

  void _skip() {
    if (saving) return;
    unawaited(_send(_Status.skipping, referralSourceSkipFields));
  }

  /// Escape and the close button mean "not now", not "never": Escape is the
  /// reflex for getting anything out of the way, often before it was read,
  /// so it writes nothing. Skip is the labelled way to decline.
  void _notNow() => ReferralSourcePromptSession.dismiss(widget.userId);

  @override
  Widget build(BuildContext context) => RaftReferralSourcePromptCard(
    options: {
      for (final MapEntry(key: id, value: label) in setupSurveySources.entries)
        id: raftText(context, label),
    },
    value: source,
    onChanged: saving
        ? null
        : (next) => setState(() {
            source = next;
            // A new choice is a new attempt.
            if (status == _Status.failed) status = _Status.idle;
          }),
    other: other,
    otherMaxLength: referralSourceOtherMaxLength,
    failed: status == _Status.failed,
    submitting: status == _Status.submitting,
    saving: saving,
    onNotNow: _notNow,
    onSkip: _skip,
    onSubmit: _submit,
  );
}
