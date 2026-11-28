import 'package:raft_client/raft_client.dart';
import 'package:test/test.dart';

import 'support/get_cache_harness.dart';

void main() {
  test('older runtime errors do not require a spawn failure reason', () {
    final old = {'message': 'Could not start'};
    expect(RaftAgentRuntimeError(old).spawnFailureReason, isNull);
    expect(
      RaftAgentRuntimeError({
        ...old,
        'spawnFailureReason': 'session_runtime_mismatch',
      }).spawnFailureReason,
      'session_runtime_mismatch',
    );
  });

  test('older and newer roster rows expose optional server avatars', () {
    final roster = RaftServerMemberFields({
      'roster': {
        'servers': [
          {'id': 'old', 'name': 'Old', 'slug': 'old'},
          {
            'id': 'new',
            'name': 'New',
            'slug': 'new',
            'avatarUrl': 'https://example.invalid/avatar',
          },
        ],
      },
    }).roster!;

    expect(roster.servers.first.avatarUrl, isNull);
    expect(roster.servers.last.avatarUrl, 'https://example.invalid/avatar');
  });

  test(
    'channel page requests ask for 200-character previews at every cursor',
    () async {
      final client = await openGetCacheClient(GetCacheWire(), DateTime.now);
      addTearDown(client.dispose);

      for (final (before, after) in [
        (null, null),
        (BigInt.from(12), null),
        (null, BigInt.from(17)),
      ]) {
        final response = await client.messagePage(
          'channel',
          before: before,
          after: after,
        );
        final query = Uri.splitQueryString(response['query'] as String);
        expect(query['threadPreviewChars'], '200');
        expect(query['before'], before?.toString());
        expect(query['after'], after?.toString());
      }
    },
  );

  test(
    'joint server avatar is optional and other wire fields are preserved',
    () {
      final peer = {
        'serverId': 'peer',
        'serverName': 'Peer',
        'serverSlug': 'peer',
        'role': 'participant',
        'status': 'active',
        'channelName': 'general',
      };
      final channel = RaftChannel({
        'jointServers': [
          peer,
          {...peer, 'serverAvatarUrl': 'https://example.invalid/avatar'},
        ],
      });

      expect(RaftChannel({}).jointServers, isNull);
      expect(channel.jointServers!.first.json, peer);
      expect(channel.jointServers!.first.serverAvatarUrl, isNull);
      expect(
        channel.jointServers!.last.serverAvatarUrl,
        'https://example.invalid/avatar',
      );
    },
  );
}
