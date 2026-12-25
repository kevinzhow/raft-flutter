// Web v1.71.2 a Feishu connection's Status (components/settings/
// FeishuBridgeStatus.tsx, v3 §2.1): the one place on its page that says what
// is wrong with it, one row per problem, each with what happened and how to
// fix it — the refused App Secret, the permissions the app lacks (as one row),
// and files from the last 7 days that never reached Feishu. A member reads
// what they can know with "· An owner or admin can fix it" and no buttons;
// the permission details and the files are for owners and admins. With
// nothing wrong there is no block.

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/im_bridge_copy.dart';
import 'icu_message.dart';

const Map<String, String> _scopeConsequences = {
  'im:resource': 'Images and files from Raft show in Feishu as a link to Raft.',
  'im:message:readonly': 'Images and files sent in Feishu show in Raft as unavailable. Raft uses this only for files in messages the bot receives, never to read chat history.',
  'im:chat:readonly': "Feishu members show without their real names and can't be @-mentioned from Raft.",
};

class FeishuBridgeStatus extends StatelessWidget {
  const FeishuBridgeStatus({
    super.key,
    required this.manager,
    required this.reauthRequired,
    required this.canReplace,
    required this.missingScopes,
    required this.unsentFiles,
    required this.notesFailed,
    required this.permissionMissing,
    required this.busy,
    required this.onReplaceCredentials,
    required this.onReadAgain,
  });

  /// An owner or admin managing the connection: the details and the buttons.
  final bool manager;

  /// The installation needs its App Secret again (its state, not the Replace
  /// form's).
  final bool reauthRequired;

  /// Replace credentials can be offered (its form isn't open already).
  final bool canReplace;
  final List<String> missingScopes;
  final int unsentFiles;

  /// The details (permissions, files) couldn't be read.
  final bool notesFailed;

  /// The overview says the app lacks a permission.
  final bool permissionMissing;
  final bool busy;
  final VoidCallback onReplaceCredentials;
  final VoidCallback onReadAgain;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    String withSuffix(String reason) {
      if (manager) return reason;
      return imBridgeReasonLine(
            reason,
            raftText(context, 'An owner or admin can fix it'),
          ) ??
          reason;
    }

    // While the secret is refused nothing syncs, so a missing permission isn't
    // the problem yet.
    final scopes = reauthRequired
        ? const <({String scope, String consequence})>[]
        : [
            for (final scope in missingScopes)
              if (_scopeConsequences[scope] case final consequence?)
                (scope: scope, consequence: consequence),
          ];
    // The details couldn't be read (a manager: Try again, even with an earlier
    // answer still shown), or a member when the overview reports a missing
    // permission.
    final scopesUnread =
        !reauthRequired &&
        (manager ? notesFailed : scopes.isEmpty && permissionMissing);
    if (!reauthRequired &&
        scopes.isEmpty &&
        !scopesUnread &&
        unsentFiles == 0) {
      return const SizedBox.shrink();
    }
    final warning = t.colors['warning-strong'] ?? t.strong;
    Widget icon() => Padding(
      padding: const EdgeInsets.only(top: RaftSpace.half),
      child: RaftIcon(RaftGlyph.alertTriangle, size: 18, color: warning),
    );
    Widget description(String text) =>
        Text(text, style: t.scale(RaftTypeScale.callout, color: t.muted));

    return Column(
      key: const ValueKey('feishu-bridge-status'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        RaftSettingsSectionHeader(
          label: raftText(context, 'Status'),
          bottom: 0,
        ),
        RaftListRowGroup(
          children: [
            if (reauthRequired)
              RaftListRow(
                key: const ValueKey('feishu-bridge-reauth'),
                variant: RaftListRowVariant.plain,
                interactive: false,
                children: [
                  icon(),
                  Expanded(
                    child: RaftListRowBody(
                      children: [
                        RaftListRowTitle(
                          'Feishu no longer accepts the App Secret',
                        ),
                        RaftListRowDescription(
                          manager
                              ? raftText(
                                  context,
                                  "Messages aren't syncing. Enter the app's current App Secret to continue.",
                                )
                              : withSuffix(
                                  raftText(context, "Messages aren't syncing."),
                                ),
                          wrap: true,
                        ),
                      ],
                    ),
                  ),
                  if (manager && canReplace)
                    RaftButton(
                      key: const ValueKey('feishu-bridge-replace-open'),
                      label: raftText(context, 'Replace credentials'),
                      uiVariant: RaftButtonVariant.outline,
                      uiSize: RaftButtonSize.md,
                      onPressed: busy ? null : onReplaceCredentials,
                    ),
                ],
              ),
            if (scopes.isNotEmpty)
              RaftListRow(
                key: const ValueKey('feishu-bridge-missing-scopes'),
                variant: RaftListRowVariant.plain,
                interactive: false,
                children: [
                  icon(),
                  Expanded(
                    child: RaftListRowBody(
                      children: [
                        // The count picks the plural form (one permission vs N).
                        Text(
                          icuText(
                            context,
                            '{count, plural, one {Feishu app is missing a permission} other {Feishu app is missing # permissions}}',
                            {'count': scopes.length},
                          ),
                          key: const ValueKey(
                            'feishu-bridge-missing-scopes-title',
                          ),
                          style: t.scale(
                            RaftTypeScale.subhead,
                            weight: FontWeight.w600,
                            color: t.strong,
                          ),
                        ),
                        for (final entry in scopes)
                          Text(
                            raftFormat(context, '{scope}: {consequence}', {
                              'scope': entry.scope,
                              'consequence': raftText(
                                context,
                                entry.consequence,
                              ),
                            }),
                            key: ValueKey(
                              'feishu-bridge-missing-scope-${entry.scope}',
                            ),
                            style: t.scale(
                              RaftTypeScale.callout,
                              color: t.muted,
                            ),
                          ),
                        description(
                          raftText(
                            context,
                            'Messages still sync. Add these under Permissions in the Feishu developer console, publish a new version, and have a Feishu tenant admin approve it under Admin Console › Workplace › App Review.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            if (scopesUnread)
              RaftListRow(
                key: const ValueKey('feishu-bridge-missing-scopes-unread'),
                variant: RaftListRowVariant.plain,
                interactive: false,
                children: [
                  icon(),
                  Expanded(
                    child: RaftListRowBody(
                      children: [
                        RaftListRowTitle(
                          permissionMissing && scopes.isEmpty
                              ? 'Feishu app is missing a permission'
                              : "Couldn't check the app's permissions and files",
                        ),
                        description(
                          manager
                              ? raftText(
                                  context,
                                  "Couldn't load which permissions are missing, or which files didn't reach Feishu.",
                                )
                              : withSuffix(
                                  raftText(context, 'Messages still sync.'),
                                ),
                        ),
                      ],
                    ),
                  ),
                  if (manager)
                    RaftButton(
                      key: const ValueKey('feishu-bridge-status-retry'),
                      label: raftText(context, 'Try again'),
                      uiVariant: RaftButtonVariant.outline,
                      uiSize: RaftButtonSize.md,
                      onPressed: onReadAgain,
                    ),
                ],
              ),
            if (unsentFiles > 0)
              RaftListRow(
                key: const ValueKey('feishu-bridge-unsent-files'),
                variant: RaftListRowVariant.plain,
                interactive: false,
                children: [
                  icon(),
                  Expanded(
                    child: RaftListRowBody(
                      children: [
                        RaftListRowTitle("Some files didn't reach Feishu"),
                        RaftListRowDescription(
                          icuText(
                            context,
                            '{count, plural, one {# file} other {# files}} from the last 7 days couldn\'t be sent to Feishu after repeated tries. Their messages were sent without them; open them in Raft.',
                            {'count': unsentFiles},
                          ),
                          wrap: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
