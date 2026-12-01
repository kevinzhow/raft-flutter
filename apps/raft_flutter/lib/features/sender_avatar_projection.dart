import 'package:raft_ui/raft_ui.dart' show isHumanAvatarUrl;

import 'external_sender.dart';
import 'public_avatar_url.dart';

class SenderAvatarProjection {
  const SenderAvatarProjection({
    required this.identity,
    required this.kind,
    this.uploadedUrl,
    this.pixelKey,
  });
  final String identity, kind;

  final String? uploadedUrl, pixelKey;
}

bool raftUploadedHumanAvatar(String? value) {
  final uri = value == null ? null : Uri.tryParse(value);
  return uri != null &&
      RegExp(
        r'^/(?:api/)?avatars/users/[0-9a-f]+\.webp$',
        caseSensitive: false,
      ).hasMatch(uri.path);
}

enum RaftHumanAvatarSource { uploaded, pixel, placeholder }

RaftHumanAvatarSource raftHumanAvatarSource(String? avatarUrl) {
  if (raftUploadedHumanAvatar(avatarUrl)) return RaftHumanAvatarSource.uploaded;
  if (isHumanAvatarUrl(avatarUrl)) return RaftHumanAvatarSource.pixel;
  return RaftHumanAvatarSource.placeholder;
}

SenderAvatarProjection projectSenderAvatar({
  required String origin,
  required String senderId,
  required String senderType,
  required List<Map<String, dynamic>> agents,
  required List<Map<String, dynamic>> members,
  Map<String, dynamic>? currentUser,
  Map<String, dynamic>? externalAuthor,
  String? carriedAvatarUrl,
  List<Map<String, dynamic>> channelAgents = const [],
  List<Map<String, dynamic>> channelMembers = const [],
}) {
  if (senderType == 'external_projection') {
    return SenderAvatarProjection(
      identity: '$senderType:$senderId',
      kind: 'app',
      uploadedUrl: raftPublicAvatarUrl(
        origin,
        externalSenderPresentation(externalAuthor).avatarUrl,
      ),
    );
  }
  final isAgent = senderType == 'agent';
  Map<String, dynamic>? resolved;
  for (final rows
      in isAgent ? [channelAgents, agents] : [channelMembers, members]) {
    for (final row in rows) {
      if ((isAgent ? row['id'] : row['userId'] ?? row['id']) == senderId) {
        resolved = row;
        break;
      }
    }
    if (resolved != null) break;
  }
  final rawUrl = resolved == null ? carriedAvatarUrl : resolved['avatarUrl'];
  if (isAgent) {
    final pixel = rawUrl is String && rawUrl.startsWith('pixel:')
        ? rawUrl.substring(6)
        : null;
    return SenderAvatarProjection(
      identity: 'agent:$senderId',
      kind: 'agent',
      pixelKey: pixel,
      uploadedUrl: pixel == null
          ? raftPublicAvatarUrl(origin, rawUrl is String ? rawUrl : null)
          : null,
    );
  }
  if (currentUser?['id'] == senderId) resolved ??= currentUser;
  final humanUrl = resolved == null ? carriedAvatarUrl : resolved['avatarUrl'];
  return SenderAvatarProjection(
    identity: 'user:$senderId',
    kind: 'human',
    uploadedUrl: humanUrl is String && raftUploadedHumanAvatar(humanUrl)
        ? raftPublicAvatarUrl(origin, humanUrl)
        : null,
    pixelKey:
        raftHumanAvatarSource(humanUrl is String ? humanUrl : null) ==
            RaftHumanAvatarSource.pixel
        ? humanUrl as String
        : null,
  );
}

Map<String, SenderAvatarProjection> projectTaskFilterAvatars({
  required String origin,
  required Iterable<String> identityKeys,
  required List<Map<String, dynamic>> agents,
  required List<Map<String, dynamic>> members,
  Map<String, dynamic>? currentUser,
}) => {
  for (final key in identityKeys)
    if (key.startsWith('user:') || key.startsWith('agent:'))
      key: projectSenderAvatar(
        origin: origin,
        senderId: key.substring(key.indexOf(':') + 1),
        senderType: key.substring(0, key.indexOf(':')),
        agents: agents,
        members: members,
        currentUser: currentUser,
      ),
};
