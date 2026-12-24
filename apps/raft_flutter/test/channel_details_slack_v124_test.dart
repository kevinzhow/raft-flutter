import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/feature_flag_client_facts.dart';
import 'package:raft_flutter/features/channel_settings.dart';
import 'package:raft_flutter/features/management_support.dart'
    show pageIdentity, rememberServerFlag;
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show fixture;

void main() {
  testWidgets(
    'Details shows the unified IM bridge row instead of the old Slack pairing',
    (t) async {
      final (w, api) = (await t.runAsync(() => fixture('owner')))!;
      addTearDown(w.dispose);
      final channel = RaftChannel({
        'id': 'c1',
        'name': 'work',
        'type': 'channel',
        'joined': true,
        'channelCapabilities': {'editChannelMetadata': true},
      });
      w.channel = channel;
      w.channels = [channel];
      rememberServerFlag(
        w,
        RaftFeatureFlags.slackBridge,
        true,
        pageIdentity(w),
      );
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'slack_bridge_v0', 'enabled': true},
          {'key': 'feishu_bridge_v0', 'enabled': false},
        ],
      };
      api.routes['GET /channels/c1/members'] = (_) => {
        'humans': [],
        'agents': [],
      };
      api.routes['GET /servers/s1/sidebar-order'] = (_) => <String, dynamic>{};
      api.routes['GET /channels/c1/message-display-settings'] = (_) =>
          <String, dynamic>{};
      api.routes['GET /channels/c1/notification-settings'] = (_) => {
        'activityMuted': false,
      };
      api.routes['GET /channels/c1/im-bridge'] = (_) => {
        'channelId': 'c1',
        'canManage': true,
        'link': null,
        'providers': [
          {
            'id': 'slack',
            'displayName': 'Slack',
            'usable': true,
            'unusableReason': null,
            'attentionReason': null,
            'accountName': 'Acme',
            'conversationsPath': '/channels/c1/im-bridge/conversations',
            'capabilities': {
              'pausable': false,
              'deliveriesList': false,
              'reauthorize': true,
              'replaceCredentials': false,
              'files': {'toIm': true, 'fromIm': true},
              'reactions': {'toIm': true, 'fromIm': true},
              'edits': {'toIm': false, 'fromIm': true},
              'deletes': {'toIm': false, 'fromIm': false},
              'threads': {'toIm': true, 'fromIm': true},
              'mentions': {'toIm': true, 'fromIm': true},
            },
          },
        ],
      };
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: ChannelSettings(
              controller: w,
              channel: channel,
              isPanel: true,
              details: true,
              onClose: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      Finder key(String value) => find.byKey(ValueKey(value));
      // The old Slack pairing row was retired from channel settings (Web
      // v1.71.2 EditChannelDialog uses ChannelImBridgeRow).
      expect(key('channel-settings-slack-open'), findsNothing);
      expect(key('channel-settings-im-bridge'), findsOneWidget);
      expect(find.text('Not connected'), findsOneWidget);
      expect(key('channel-settings-im-bridge-open'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
