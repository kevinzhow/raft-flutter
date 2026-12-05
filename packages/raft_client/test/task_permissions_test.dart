import 'package:raft_client/raft_client.dart';
import 'package:test/test.dart';

void main() {
  test(
    'taskPermissions.ts gates writes through the admitted parent channel',
    () {
      const channelTypes = [
        (type: 'channel', jointRole: null),
        (type: 'private', jointRole: null),
        (type: 'joint', jointRole: 'host'),
        (type: 'joint', jointRole: 'participant'),
        (type: 'dm', jointRole: null),
      ];
      for (final role in ['owner', 'admin', 'member', 'guest', 'visitor']) {
        for (final (index, kind) in channelTypes.indexed) {
          for (final membership in [null, 'member', 'admin']) {
            if (kind.type == 'dm' && membership == null) continue;
            for (final blocked in [
              null,
              'archivedAt',
              'deletedAt',
              'canPost',
            ]) {
              final resource = RaftChannel({
                'id': 'c1',
                'name': 'project',
                'type': kind.type,
                'jointRole': kind.jointRole,
                'joined': membership != null,
                'channelRole': membership,
                if (blocked != null) blocked: false,
              });
              final expected =
                  membership != null &&
                  role != 'visitor' &&
                  (role != 'guest' || index < 3) &&
                  blocked == null;
              final canWrite = raftCanWriteTaskChannel(role, resource);
              expect(
                canWrite,
                expected,
                reason: '$role / $kind / $membership / $blocked',
              );
              expect(
                raftAuthorizeTaskWrite(
                  canWriteChannel: canWrite,
                  readOnlyReason: null,
                ),
                expected,
              );
              expect(
                raftAuthorizeTaskWrite(
                  canWriteChannel: canWrite,
                  readOnlyReason: 'historical_joint_task',
                ),
                isFalse,
              );
            }
          }
        }
      }
    },
  );

  test('taskChannelWrite.ts: a Lounge needs no membership, an unloaded row '
      'is left to the server', () {
    RaftChannel lounge({bool? canPost, Object? archivedAt}) => RaftChannel({
      'id': 'lg1',
      'name': 'bot-lounge',
      'type': 'channel',
      'joined': false,
      'loungeAgentId': 'a1',
      'canPost': ?canPost,
      'archivedAt': ?archivedAt,
    });
    for (final role in ['owner', 'member', 'guest']) {
      expect(raftCanWriteTaskChannel(role, lounge()), isTrue, reason: role);
      expect(raftCanWriteTaskChannel(role, lounge(canPost: true)), isTrue);
      expect(raftCanWriteTaskChannel(role, lounge(canPost: false)), isFalse);
      expect(
        raftCanWriteTaskChannel(role, lounge(archivedAt: '2026-01-01')),
        isFalse,
      );
      expect(raftCanWriteTaskChannel(role, null), isTrue, reason: role);
    }
    expect(raftCanWriteTaskChannel('visitor', lounge()), isFalse);
    expect(raftCanWriteTaskChannel('visitor', null), isFalse);
    // A channel row that says the viewer left stays a known "no".
    expect(
      raftCanWriteTaskChannel(
        'member',
        RaftChannel({'id': 'c1', 'name': 'p', 'joined': false}),
      ),
      isFalse,
    );
  });
}
