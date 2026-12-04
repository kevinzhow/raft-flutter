// v1.33 split the create capability in two and refuses a guest among a new
// channel's first members. The dialog offers only the visibility the viewer
// may create, falls a choice it may not back to the other one, and never
// offers or sends a guest.
// Source: Web packages/web/src/components/channel/CreateChannelDialog.tsx:172-259
// and packages/web/src/utils/channelLocalMembership.ts:36-44 at
// v1.33.1-source.1 (da842d091); server refusal
// packages/server/src/services/channelService.ts:493-496 (403
// guest_other_channel).
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/channel_members.dart';
import 'package:raft_flutter/features/create_channel_dialog.dart';

Map<String, dynamic> member(String id, {String role = 'member'}) => {
  'userId': id,
  'name': id,
  'role': role,
};

void main() {
  group('the visibility a viewer may create', () {
    test('a choice the viewer may not create falls back to the other', () {
      // CreateChannelDialog.tsx:199-202.
      expect(
        channelCreateVisibility('public', canPublic: false, canPrivate: true),
        'private',
      );
      expect(
        channelCreateVisibility('private', canPublic: true, canPrivate: false),
        'public',
      );
    });

    test('a choice the viewer may create is kept', () {
      for (final requested in ['public', 'private', 'external']) {
        expect(
          channelCreateVisibility(requested, canPublic: true, canPrivate: true),
          requested,
          reason: requested,
        );
      }
    });

    test(
      'neither capability leaves the choice alone, for the server to refuse',
      () {
        expect(
          channelCreateVisibility(
            'public',
            canPublic: false,
            canPrivate: false,
          ),
          'public',
        );
        expect(
          channelCreateVisibility(
            'private',
            canPublic: false,
            canPrivate: false,
          ),
          'private',
        );
      },
    );

    test('external is not a visibility either capability renames', () {
      expect(
        channelCreateVisibility('external', canPublic: false, canPrivate: true),
        'external',
      );
    });
  });

  group('guests are never a new channel\'s first members', () {
    test('a guest is not offered in the create picker', () {
      final members = [member('bob'), member('vera', role: 'guest')];
      final candidates = channelCreateCandidates(
        channelMemberCandidatesFrom(const [], members, 'alice'),
        members,
      );
      expect(candidates.map((c) => c.id), ['bob']);
    });

    test('the shared projection itself still carries everyone', () {
      // Adding to a channel that already exists is a different rule, so the
      // projection the add-members picker shares must not drop guests.
      final candidates = channelMemberCandidatesFrom(const [], [
        member('bob'),
        member('vera', role: 'guest'),
      ], 'alice');
      expect(candidates.map((c) => c.id), ['bob', 'vera']);
    });

    test('a guest the picker never offered is not sent either', () {
      final members = [member('bob'), member('vera', role: 'guest')];
      final offered = channelCreateCandidates(
        channelMemberCandidatesFrom(const [], members, 'alice'),
        members,
      );
      // A prefilled id (an action card's initialHumans) that no offered,
      // loaded member matches is left out, as AddMembersDialog does.
      expect(channelCreateHumanIds({'bob', 'vera', 'stranger'}, offered), [
        'bob',
      ]);
    });

    test('a member of another server in the roster is still offered', () {
      final candidates = channelMemberCandidatesFrom(const [], [
        {'userId': 'kim', 'name': 'kim', 'role': 'admin'},
        {'userId': 'lee', 'name': 'lee'},
      ], 'alice');
      expect(candidates.map((c) => c.id), ['kim', 'lee']);
    });
  });

  group('adding to a channel that already exists', () {
    RaftChannel channel({String type = 'channel', String id = 'c1'}) =>
        RaftChannel({'id': id, 'type': type, 'name': 'work'});
    Map<String, dynamic> guest(String bound) => {
      'userId': 'vera',
      'name': 'vera',
      'role': 'guest',
      'guestChannel': {'id': bound},
    };

    test('a guest may be added to the one channel they are bound to', () {
      expect(channelMemberAddable(guest('c1'), channel()), isTrue);
    });

    test('a guest may not be added to any other channel', () {
      expect(channelMemberAddable(guest('other'), channel()), isFalse);
    });

    test('a guest may not be added to a joint channel, even their own', () {
      expect(
        channelMemberAddable(guest('c1'), channel(type: 'joint')),
        isFalse,
      );
    });

    test('a guest with no bound channel may not be added anywhere', () {
      expect(
        channelMemberAddable({
          'userId': 'vera',
          'name': 'vera',
          'role': 'guest',
        }, channel()),
        isFalse,
      );
    });

    test('anyone who is not a guest may be added', () {
      for (final role in ['owner', 'admin', 'member', null]) {
        expect(
          channelMemberAddable({
            'userId': 'kim',
            'name': 'kim',
            'role': ?role,
          }, channel()),
          isTrue,
          reason: '$role',
        );
      }
    });
  });

  group('the capability keys v1.33 split', () {
    test('owner, admin and member may create both kinds', () {
      for (final role in ['owner', 'admin', 'member']) {
        for (final capability in [
          'createPublicChannels',
          'createPrivateChannels',
        ]) {
          expect(
            raftCanInWorkspace(role, capability),
            isTrue,
            reason: '$role $capability',
          );
        }
      }
    });

    test('a guest may create neither, and the retired union agrees', () {
      expect(raftCanInWorkspace('guest', 'createPublicChannels'), isFalse);
      expect(raftCanInWorkspace('guest', 'createPrivateChannels'), isFalse);
      expect(raftCanInWorkspace('guest', 'createChannels'), isFalse);
      expect(raftCanInWorkspace('member', 'createChannels'), isTrue);
    });
  });
}
