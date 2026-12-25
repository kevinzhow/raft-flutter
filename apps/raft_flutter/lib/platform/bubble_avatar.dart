import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import '../features/sender_avatar_projection.dart';
import 'content_target.dart';
import 'conversation_bubbles.dart';

/// A picture for NativeBubbleArt.kt: a `glyph`, square `pixels` on a
/// `background`, or the encoded bytes of a `photo`.
///
/// Android draws it. Flutter must not: drawing to an image while Raft has no
/// window (which is when a message notifies) crashes the process.
typedef BubblePicture = Map<String, Object>;

/// The pictures of a conversation bubble: the bubble's own (a DM's peer, a
/// channel's `#`, a thread's mark) and its sender's.
typedef BubbleArt = ({BubblePicture conversation, BubblePicture sender});

/// How long a new message waits for an avatar that has to be downloaded.
const bubblePhotoTimeout = Duration(milliseconds: 1500);

Future<BubbleArt> bubbleArt(
  WorkspaceController w,
  ContentTarget target,
  BubbleSender sender,
) async {
  final directory = w.services.entityDirectory;
  final agent = sender.type == 'agent';
  final dm = w.dms.where((d) => d.id == target.channelId).firstOrNull;
  final person = await bubbleFace(
    projectSenderAvatar(
      origin: w.client.origin,
      senderId: sender.id,
      senderType: agent ? 'agent' : 'user',
      agents: [?directory.agent(sender.id)],
      members: [?directory.member(sender.id)],
      carriedAvatarUrl: switch (dm?.json['peerAvatarUrl']) {
        final String url when dm?.string('peerId') == sender.id => url,
        _ => null,
      },
    ),
  );
  final type = w.channels
      .where((c) => c.id == target.channelId)
      .firstOrNull
      ?.type;
  return (
    conversation: target.parentMessageId != null
        ? const {'glyph': 'thread'}
        : target.kind == 'dm'
        ? person
        : {
            'glyph': switch (type) {
              'private' => 'lock',
              'joint' => 'branch',
              _ => 'hash',
            },
          },
    sender: person,
  );
}

/// [face] as RaftAvatarContent draws it.
Future<BubblePicture> bubbleFace(SenderAvatarProjection face) async {
  try {
    if (face.uploadedUrl case final url?) {
      return {
        'photo': await RaftImageBytes.instance
            .load(url)
            .timeout(bubblePhotoTimeout),
      };
    }
    if (face.kind == 'agent' && face.pixelKey == raftOttieAvatarKey) {
      final art = await rootBundle.load(
        'packages/raft_ui/assets/otter/wave.webp',
      );
      return {'photo': Uint8List.sublistView(art)};
    }
  } catch (_) {
    /* As in the app: a photo that does not load is the placeholder. */
  }
  if (face.kind == 'agent') {
    final art = raftPixelAvatarData(face.pixelKey ?? raftDefaultPixelAvatarKey);
    return _pixels(raftPixelAvatarColor(art.background).toARGB32(), [
      for (final row in art.rows)
        for (final key in row.split(''))
          key == '_'
              ? 0
              : raftPixelAvatarColor(raftPixelAvatarPalette[key]!).toARGB32(),
    ]);
  }
  final recipe = switch (face.pixelKey) {
    final String stored => RaftHumanAvatarRecipe.read(stored),
    _ => null,
  };
  if (recipe == null) return const {'glyph': 'user'};
  final art = composeRaftHumanAvatar(recipe);
  return _pixels(art.background, art.pixels);
}

BubblePicture _pixels(int background, List<int> colors) => {
  'background': background,
  'pixels': Int32List.fromList(colors),
};
