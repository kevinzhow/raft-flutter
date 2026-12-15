import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/channel_footer_states.dart';
import 'package:raft_flutter/features/forward_composer_page.dart'
    show forwardRecentTargets;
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

  /// v1.63 put Feishu beside Slack on `ChannelExternalMember.provider`. Web's
  /// only filter is `mentionable !== false` (MessageInput), and its second line
  /// is the member's own provider, then the workspace it comes from
  /// (externalMemberMentionDescription, #231).
  test('a Feishu participant is offered, named by its own chat app', () {
    final member = {
      'provider': 'feishu',
      'id': 'ou_7',
      'displayName': 'Mei Lin',
      'handles': ['meilin'],
    };
    final suggestion = externalMentionSuggestion(
      'https://example.invalid',
      member,
    );
    expect(suggestion, isNotNull);
    expect(suggestion!.name, 'meilin');
    expect(suggestion.detail, 'Feishu');
    expect(suggestion.typeLabel, 'Feishu');
    expect(
      externalMentionSuggestion('https://example.invalid', {
        ...member,
        'workspaceName': 'Lagoon',
      })!.detail,
      'Feishu · Lagoon',
    );
    // No provider at all: the badge falls back to Slack (MentionSuggestionList
    // `candidate.externalProvider ?? "slack"`), and the second line names only
    // what is known, never an empty app or a leading separator.
    final unnamed = externalMentionSuggestion('https://example.invalid', {
      ...member,
      'provider': '',
      'workspaceName': 'Lagoon',
    });
    expect(unnamed?.typeLabel, isNull);
    expect(unnamed?.detail, 'Lagoon');
    expect(
      externalMentionSuggestion('https://example.invalid', {
        ...member,
        'provider': '',
      })?.detail,
      isNull,
    );
    // Slack keeps its words, and a provider neither side names reads as sent.
    expect(
      externalMentionSuggestion('https://example.invalid', {
        ...member,
        'provider': 'slack',
      })!.detail,
      'Slack',
    );
    expect(
      externalMentionSuggestion('https://example.invalid', {
        ...member,
        'provider': 'matrix',
      })!.detail,
      'matrix',
    );
    // A member the server says is not mentionable stays out whatever its app.
    expect(
      externalMentionSuggestion('https://example.invalid', {
        ...member,
        'mentionable': false,
      }),
      isNull,
    );
  });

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

  test(
    'retired joint limit does not hide an otherwise forwardable channel',
    () {
      final channel = RaftChannel({
        'id': 'c',
        'type': 'joint',
        'joined': true,
        'jointBillingLocked': true,
        'jointOverLimitGraceEndsAt': '2026-10-01T00:00:00Z',
      });
      expect(forwardRecentTargets([channel], []), [channel]);
    },
  );

  test('external freeze can lock a private channel at its deadline', () {
    final row = {'type': 'private', 'externalFreezeAt': '2026-11-18T00:00:00Z'};
    expect(externalFreezeActive(row, DateTime.utc(2026, 11, 17)), isFalse);
    expect(externalFreezeActive(row, DateTime.utc(2026, 11, 18)), isTrue);
  });
}
