// "Privacy and permissions" on an installed App's detail (Web 1.45
// features/apps: InstalledAppPrivacy.tsx, appPrivacyLines.ts, App detail
// v6): what the App can see in Raft, from the installation as the server
// reads it, and what it says it keeps itself.
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'management_support.dart' show managementLaunch, managementStrings;

/// One line of "What it can see in Raft" (Web `AppPrivacyLine`): English
/// source [text], with the raw [name] of a permission this build has no
/// line for, and whether an update still waits on an admin to approve it.
class AppPrivacyLine {
  const AppPrivacyLine(
    this.key,
    this.text, {
    this.name,
    this.awaitingApproval = false,
  });

  final String key, text;
  final String? name;
  final bool awaitingApproval;
}

/// Each Raft login scope as a line a person reads, in the order every App's
/// card keeps (name and avatar first). `openid` only says someone signed in,
/// which every line implies: no line. The agent-messaging scopes say one
/// thing.
const _scopeLines = <String, String?>{
  'profile': 'Your name and avatar',
  'identity': 'Which server you’re on',
  'email': 'Your email address',
  'agent:read': 'Agents’ names and avatars (not their conversations)',
  'agent_computer:read': 'Which computer each agent runs on, and the people who own or attached it (only a private ID for people the hidden member list keeps from you)',
  'app:read': 'Which Apps this server has',
  'agent:event:write': 'Send messages to the agent you authorize',
  'agent:notification:write': 'Send messages to the agent you authorize',
  'agent:action_request:write': 'Ask the agent you authorize to take an action',
  'agent:voice': 'Ask agents what they’re doing',
  'openid': null,
};

/// Each installation data group as a line, in the groups' order;
/// `agent_reminder_write` and `bot_tasks` are the ones that write.
const _groupLines = <String, String>{
  'server': 'The server and members’ roles',
  'agent': 'The agent list',
  'channel': 'The channel list',
  'computer': 'The computer list',
  'agent_reminder_write': 'Agent reminders (it can set them)',
  'server_admins': 'Which people are the server’s owners and admins',
  'bot_tasks': 'Tasks (it can create them in channels it has joined, and assign and update the ones it created)',
};

const _otherLine = 'Another permission: {name}';

/// [values] approved, then the ones [pending] adds (marked), each sorted by
/// [order] (unknown ones last).
List<(String, bool)> _ranked(
  List<String> values,
  List<String>? pending,
  Iterable<String> order,
) {
  final known = order.toList();
  int rank(String value) {
    final index = known.indexOf(value);
    return index == -1 ? known.length : index;
  }

  List<String> sorted(Iterable<String> list) =>
      list.toSet().toList()..sort((a, b) => rank(a) - rank(b));
  final approved = values.toSet();
  return [
    for (final value in sorted(approved)) (value, false),
    for (final value in sorted([
      for (final value in pending ?? const <String>[])
        if (!approved.contains(value)) value,
    ]))
      (value, true),
  ];
}

/// What an App sees of a person who signs in with Raft (Web
/// `appPrivacySeesLines`): the login [scopes] this Server approved and the
/// ones an update waiting for approval adds ([pending], marked), one line
/// per thing. Messages and files are never among them.
List<AppPrivacyLine> appPrivacySeesLines(
  List<String> scopes, {
  List<String>? pending,
}) {
  final lines = <AppPrivacyLine>[];
  final said = <String>{};
  for (final (scope, awaiting) in _ranked(scopes, pending, _scopeLines.keys)) {
    if (!_scopeLines.containsKey(scope)) {
      lines.add(
        AppPrivacyLine(
          'scope:$scope',
          _otherLine,
          name: scope,
          awaitingApproval: awaiting,
        ),
      );
      continue;
    }
    final text = _scopeLines[scope];
    if (text == null || !said.add(text)) continue;
    lines.add(AppPrivacyLine('scope:$scope', text, awaitingApproval: awaiting));
  }
  return lines;
}

/// What the App reads on its own, with no one signed in (Web
/// `appPrivacyReadsLines`): the data [groups] this Server approved, and the
/// ones an update waiting for approval adds ([pending], marked).
List<AppPrivacyLine> appPrivacyReadsLines(
  List<String> groups, {
  List<String>? pending,
}) => [
  for (final (group, awaiting) in _ranked(groups, pending, _groupLines.keys))
    AppPrivacyLine(
      'group:$group',
      _groupLines[group] ?? _otherLine,
      name: _groupLines.containsKey(group) ? null : group,
      awaitingApproval: awaiting,
    ),
];

/// The installation as `GET …/install/app-notifications` reads it (Web
/// `InstalledAppAccess`): the login scopes and data groups this Server
/// approved and, while an update waits for approval, the ones it asks for.
class InstalledAppAccess {
  const InstalledAppAccess({
    required this.approvedScopes,
    required this.approvedGroups,
    this.pendingScopes,
    this.pendingGroups,
  });

  factory InstalledAppAccess.of(Map<String, dynamic> state) {
    final waiting = state['approval_required'] == true;
    return InstalledAppAccess(
      approvedScopes: managementStrings(state['approved_scopes']),
      approvedGroups: managementStrings(state['approved_groups']),
      pendingScopes: waiting
          ? managementStrings(state['requested_scopes'])
          : null,
      pendingGroups: waiting
          ? managementStrings(state['requested_groups'])
          : null,
    );
  }

  final List<String> approvedScopes, approvedGroups;
  final List<String>? pendingScopes, pendingGroups;
}

/// "Privacy and permissions" (Web InstalledAppPrivacy): "What it can see in
/// Raft" for App managers ([canManage]) once the installation is read
/// ([access]), and "What it keeps itself" for everyone, side by side where
/// the detail is wide. What it can see: a ✓ line per login scope approved
/// (an update's additions marked), then Messages and Files, which no login
/// scope reads unless the App posts as an account here ([senderHandle]),
/// then what it reads with no one signed in. What it keeps: the
/// developer's own words ([dataAccessSummary]) and its privacy policy.
class InstalledAppPrivacy extends StatelessWidget {
  const InstalledAppPrivacy({
    super.key,
    required this.canManage,
    required this.access,
    required this.developer,
    required this.dataAccessSummary,
    this.privacyPolicyUrl,
    this.senderHandle,
  });

  final bool canManage;
  final InstalledAppAccess? access;
  final String developer;
  final String? dataAccessSummary, privacyPolicyUrl, senderHandle;

  @override
  Widget build(BuildContext context) {
    final access = this.access;
    final sees = canManage && access != null
        ? _SeesCard(access: access, senderHandle: senderHandle)
        : null;
    final keeps = _KeepsCard(
      developer: developer,
      dataAccessSummary: dataAccessSummary,
      privacyPolicyUrl: privacyPolicyUrl,
    );
    return RaftConnectedAppDetailSection(
      key: const ValueKey('connected-app-privacy'),
      title: 'Privacy and permissions',
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Web `@xl:grid-cols-2`: side by side from 36rem of its own width.
          if (sees == null) return keeps;
          return constraints.maxWidth >= 576
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: RaftSpace.x6,
                  children: [
                    Expanded(child: sees),
                    Expanded(child: keeps),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: RaftSpace.x5,
                  children: [sees, keeps],
                );
        },
      ),
    );
  }
}

/// A card's title and the line under it.
class _CardHead extends StatelessWidget {
  const _CardHead(this.title, this.description);

  final String title, description;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.half,
      children: [
        Text(
          raftText(context, title),
          style: t.scale(
            RaftTypeScale.subhead,
            weight: FontWeight.w600,
            color: t.ui.foreground,
          ),
        ),
        Text(
          description,
          style: t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted),
        ),
      ],
    );
  }
}

class _SeesCard extends StatelessWidget {
  const _SeesCard({required this.access, required this.senderHandle});

  final InstalledAppAccess access;
  final String? senderHandle;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final note = t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted);
    final sees = appPrivacySeesLines(
      access.approvedScopes,
      pending: access.pendingScopes,
    );
    final reads = appPrivacyReadsLines(
      access.approvedGroups,
      pending: access.pendingGroups,
    );
    final handle = senderHandle;
    final reach = handle == null
        ? raftText(context, 'Can’t see')
        : raftFormat(
            context,
            'Only in channels @{handle} is invited to, and DMs sent to it',
            {'handle': handle},
          );
    return Column(
      key: const ValueKey('connected-app-privacy-sees'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        _CardHead(
          'What it can see in Raft',
          raftText(context, 'Raft checks it against what was approved'),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x1,
          children: [
            for (final line in sees)
              _Line(
                key: ValueKey('connected-app-privacy-${line.key}'),
                yes: true,
                line: line,
              ),
            for (final (key, label) in const [
              ('connected-app-privacy-messages', 'Messages'),
              ('connected-app-privacy-files', 'Files'),
            ])
              _Line(
                key: ValueKey(key),
                yes: handle != null,
                line: AppPrivacyLine(key, label),
                note: Text(reach, style: note),
              ),
          ],
        ),
        if (reads.isEmpty)
          Text(
            key: const ValueKey('connected-app-privacy-reads-none'),
            raftText(
              context,
              'Without anyone signing in, it reads nothing here.',
            ),
            style: note,
          )
        else ...[
          Text(
            key: const ValueKey('connected-app-privacy-reads-title'),
            raftText(context, 'Without anyone signing in, it can also read:'),
            style: note,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x1,
            children: [
              for (final line in reads)
                _Line(
                  key: ValueKey('connected-app-privacy-${line.key}'),
                  yes: true,
                  line: line,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// One line: a ✓ or – mark, the text and, after it, its note or the
/// "Awaiting approval" badge, wrapping under the text when they don't fit.
class _Line extends StatelessWidget {
  const _Line({super.key, required this.yes, required this.line, this.note});

  final bool yes;
  final AppPrivacyLine line;
  final Widget? note;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final name = line.name;
    final text = name == null
        ? raftText(context, line.text)
        : raftFormat(context, line.text, {'name': name});
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: RaftSpace.x2,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: RaftSpace.half),
          child: _Mark(yes: yes),
        ),
        Expanded(
          child: Wrap(
            spacing: RaftSpace.x2,
            runSpacing: RaftSpace.half,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                text,
                style: t.scale(RaftTypeScale.callout, color: t.ui.foreground),
              ),
              ?note,
              if (line.awaitingApproval)
                RaftBadge(
                  label: raftText(context, 'Awaiting approval'),
                  appearance: RaftBadgeRecipeAppearance.soft,
                  variant: RaftBadgeRecipeVariant.warning,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The ✓ or – leading a line (Web hand-rolls it too: raft-ui has no
/// checklist), on the success fill when it can see it.
class _Mark extends StatelessWidget {
  const _Mark({required this.yes});

  final bool yes;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    const size = RaftSpace.x4 + RaftSpace.half;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: yes
              ? t.colors['success-soft'] ?? t.ui.fillMuted
              : t.ui.fillMuted,
        ),
        child: RaftIcon(
          yes ? RaftGlyph.check : RaftGlyph.minus,
          size: RaftSpace.x3 - RaftSpace.half / 2,
          color: yes
              ? t.colors['success-strong'] ?? t.ui.success
              : t.ui.foreground,
        ),
      ),
    );
  }
}

class _KeepsCard extends StatelessWidget {
  const _KeepsCard({
    required this.developer,
    required this.dataAccessSummary,
    required this.privacyPolicyUrl,
  });

  final String developer;
  final String? dataAccessSummary, privacyPolicyUrl;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final summary = dataAccessSummary?.trim() ?? '';
    final policy = privacyPolicyUrl;
    return Column(
      key: const ValueKey('connected-app-privacy-keeps'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        _CardHead(
          'What it keeps itself',
          raftFormat(context, 'Stated by {developer}', {
            'developer': developer,
          }),
        ),
        if (summary.isNotEmpty)
          Text(
            key: const ValueKey('connected-app-privacy-keeps-text'),
            summary,
            style: t.scale(RaftTypeScale.callout, color: t.ui.foreground),
          )
        else
          Text(
            key: const ValueKey('connected-app-privacy-keeps-none'),
            raftText(context, 'The developer hasn’t said.'),
            style: t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted),
          ),
        if (policy != null && policy.startsWith('https://'))
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: RaftConnectedAppUrlLink(
              key: const ValueKey('connected-app-privacy-policy-link'),
              url: policy,
              label: raftText(context, 'Privacy policy'),
              onOpen: () => managementLaunch(policy),
            ),
          ),
      ],
    );
  }
}
