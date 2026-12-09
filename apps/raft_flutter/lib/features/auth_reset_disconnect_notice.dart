import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/password_disconnect_preview.dart';
import 'account_disconnect_computer_list.dart';
import 'icu_message.dart';

class AuthResetDisconnectNotice extends StatefulWidget {
  const AuthResetDisconnectNotice({
    super.key,
    required this.scope,
    required this.load,
  });

  final ({String origin, String token}) scope;

  final Future<ResetDisconnectPreview?> Function() load;

  @override
  State<AuthResetDisconnectNotice> createState() =>
      _AuthResetDisconnectNoticeState();
}

class _AuthResetDisconnectNoticeState extends State<AuthResetDisconnectNotice> {
  late Future<ResetDisconnectPreview?> preview = widget.load();

  @override
  void didUpdateWidget(AuthResetDisconnectNotice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.scope != oldWidget.scope) preview = widget.load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: preview,
    builder: (context, snapshot) {
      const key = Key('reset-device-login-notice');
      const everywhere = 'Setting a new password signs you out everywhere.';
      // FutureBuilder can retain the previous result while the next read is
      // pending. Never display Computer names for a different link or server.
      final data = snapshot.connectionState == ConnectionState.done
          ? snapshot.data
          : null;
      return switch (data) {
        null => const RaftBanner(
          key: key,
          status: RaftBannerRecipeStatus.info,
          description: "Setting a new password signs you out everywhere. Computers and agent credentials set up through a device login (Raft Computer, the raft CLI) stop working too, so you'll need to log in on them again.",
        ),
        NamedResetDisconnectPreview(:final computers)
            when computers.isNotEmpty =>
          RaftBanner(
            key: key,
            live: false,
            title: everywhere,
            descriptionBuilder: (style) => AccountDisconnectComputerList(
              computers: computers,
              style: style,
            ),
          ),
        WithheldResetDisconnectPreview(:final computers, :final agents)
            when computers > 0 =>
          RaftBanner(
            key: key,
            live: false,
            title: everywhere,
            descriptionBuilder: (style) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: RaftSpace.x2,
              children: [
                Text(
                  icuText(
                    context,
                    '{computers, plural, one {# Computer} other {# Computers}}{agents, plural, =0 {} one { with # agent} other { with # agents}} will go offline. You can see which after signing in.',
                    {'computers': computers, 'agents': agents},
                  ),
                  style: style,
                ),
                Text(raftText(context, computerReconnectNotice), style: style),
              ],
            ),
          ),
        _ => const RaftBanner(
          key: key,
          status: RaftBannerRecipeStatus.info,
          description: everywhere,
        ),
      };
    },
  );
}
