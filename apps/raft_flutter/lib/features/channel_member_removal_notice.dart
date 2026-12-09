import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

/// The removal receipt reports a person who still has access through another
/// server. Older servers omit the field after an ordinary removal.
void showChannelMemberRemovalNotice(
  BuildContext context,
  Object? response,
  String name,
) {
  if (response case {'stillInChannel': final Map membership}) {
    final through = membership['through'];
    final text = membership['text'];
    final String? title;
    if (name.trim().isNotEmpty &&
        through is List &&
        through.isNotEmpty &&
        through.every(
          (server) => switch (server) {
            {'id': String(), 'name': final String name} =>
              name.trim().isNotEmpty,
            _ => false,
          },
        )) {
      title = raftFormat(
        context,
        '{name} is still in the channel through {servers}. Only your server’s side of their membership was removed.',
        {
          'name': name,
          'servers': agentContextViewFormatList(context, [
            for (final server in through) (server as Map)['name'] as String,
          ]),
        },
      );
    } else {
      title = text is String && text.trim().isNotEmpty ? text : null;
    }
    if (title == null) return;
    RaftToastHost.maybeOf(context)?.show(
      title,
      tone: RaftToastRecipeTone.info,
      duration: RaftToastController.actionTimeout,
      dismissible: true,
    );
  }
}
