import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/channel_footer_states.dart';
import 'package:raft_flutter/features/external_mentions.dart';

import 'support/joint_channel_fixture.dart' show fixture;

void main() {
  test(
    'explicitly non-mentionable external people stay out of suggestions',
    () {
      final member = {
        'provider': 'slack',
        'id': 'projection',
        'displayName': 'External',
        'handles': ['external'],
      };
      expect(
        externalMentionSuggestion('https://example.invalid', member),
        isNotNull,
      );
      expect(
        externalMentionSuggestion('https://example.invalid', {
          ...member,
          'mentionable': false,
        }),
        isNull,
      );
    },
  );

  test(
    'a guest posts in its joined channel of any type and never gets a Join',
    () async {
      final (workspace, _) = await fixture('guest');
      addTearDown(workspace.dispose);
      final now = DateTime(2026, 11, 18);
      for (final type in ['channel', 'private', 'joint']) {
        workspace.channel = RaftChannel({
          'id': 'guest',
          'type': type,
          'joined': true,
        });
        expect(
          channelFooterKind(workspace, now),
          ChannelFooterKind.composer,
          reason: type,
        );
      }
      workspace.channel = RaftChannel({
        'id': 'guest',
        'type': 'channel',
        'joined': false,
      });
      expect(channelFooterKind(workspace, now), ChannelFooterKind.none);
      // Defense-in-depth (shared canGuestReadChannel): a Guest never gets a
      // composer or Lounge banner on a DM, an Agent Lounge, or a deleted channel.
      for (final row in [
        {'id': 'dm1', 'type': 'dm'},
        {'id': 'l1', 'type': 'channel', 'loungeAgentId': 'a1', 'canPost': true},
        {
          'id': 'l2',
          'type': 'channel',
          'loungeAgentId': 'a1',
          'canPost': false,
        },
        {
          'id': 'del',
          'type': 'channel',
          'joined': true,
          'deletedAt': '2026-11-18T00:00:00Z',
        },
      ]) {
        workspace.channel = RaftChannel(row);
        expect(
          channelFooterKind(workspace, now),
          ChannelFooterKind.none,
          reason: '${row['id']}',
        );
      }
    },
  );

  test('external freeze can lock a private channel at its deadline', () {
    final row = {'type': 'private', 'externalFreezeAt': '2026-11-18T00:00:00Z'};
    expect(jointChannelReadOnly(row, DateTime.utc(2026, 11, 17)), isFalse);
    expect(jointChannelReadOnly(row, DateTime.utc(2026, 11, 18)), isTrue);
  });
}
