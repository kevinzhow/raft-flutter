import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/password_disconnect_preview.dart';
import 'icu_message.dart';

/// The named Computer rows shared by password changes and lost-device sign-out.
class AccountDisconnectComputerList extends StatelessWidget {
  const AccountDisconnectComputerList({
    super.key,
    required this.computers,
    required this.style,
  });

  final List<PasswordDisconnectComputer> computers;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final semibold = RaftScale.fontWeight['semibold']?.toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x2,
      children: [
        Text(
          raftText(context, 'This will disconnect:'),
          style: style.copyWith(
            fontWeight: semibold == null ? null : raftFontWeight(semibold),
          ),
        ),
        RaftListRowGroup(
          children: [
            for (final computer in computers)
              RaftListRow(
                key: ValueKey(computer.id),
                variant: RaftListRowVariant.plain,
                interactive: false,
                children: [
                  RaftListRowBody(
                    children: [
                      RaftListRowTitle(computer.name, localize: false),
                      RaftListRowSubtitle(
                        icuText(
                          context,
                          '{server} · {agents, plural, =0 {No agents on it} one {# agent stops} other {# agents stop}}',
                          {
                            'server': computer.serverName,
                            'agents': computer.agentCount,
                          },
                        ),
                        localize: false,
                      ),
                    ],
                  ),
                ],
              ),
          ],
        ),
        Text(
          raftText(
            context,
            'To reconnect a Computer, run raft-computer setup --machine on it and approve the sign-in with an owner or admin account: its page under Computers shows the exact command, and its agents come back with it.',
          ),
          style: style,
        ),
      ],
    );
  }
}
