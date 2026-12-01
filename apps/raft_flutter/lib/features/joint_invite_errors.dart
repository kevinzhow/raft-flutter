library;

import '../data/user_error.dart';

typedef JointInviteFormat = String Function(
  String source,
  Map<String, Object?> values,
);

String? describeJointInviteError(
  Map<String, dynamic> details,
  String? currentServerSlug,
  JointInviteFormat format,
) {
  final server = details['targetServerSlug'];
  final slug = server is String && server.isNotEmpty ? server : null;
  switch (details['code']) {
    case 'joint_invitee_not_found':
    case 'joint_invitee_not_admin':
      final invitee = details['invitee'];
      if (slug == null || invitee is! String || invitee.isEmpty) return null;
      return format(
        details['code'] == 'joint_invitee_not_found'
            ? 'No one matching {invitee} was found on server "{server}". Check the handle or email.'
            : '{invitee} must be an owner or admin of server "{server}" to be invited.',
        {'invitee': invitee, 'server': slug},
      );
    case 'joint_target_server_invalid':
      if (slug != null &&
          currentServerSlug != null &&
          slug == currentServerSlug) {
        return format(
          "You can't invite this server to its own joint channel.",
          const {},
        );
      }
      if (slug == null) return null;
      return format('Server "{server}" wasn\'t found. Check the slug.', {
        'server': slug,
      });
    case 'joint_invite_required':
      return format('At least one invited person is required', const {});
    default:
      return null;
  }
}

String jointInviteAcceptErrorText(Object error, JointInviteFormat format) =>
    userErrorText(
      error,
      fallback: format("Couldn't accept the Joint Channel invite.", const {}),
      codeText: {
        'joint_free_server_limit': format(
          'This Joint Channel already has 2 free servers. Upgrade either side to Pro, or have a free server leave, to continue (30 servers max).',
          const {},
        ),
        'joint_server_limit': format(
          'Joint Channels are limited to {max} servers. To request a higher limit, send feedback from Settings.',
          const {'max': 30},
        ),
      },
      where: 'joint invite accept',
    );
