import 'external_invite_api.dart';

class ExternalInviteReview {
  ExternalInviteReview(ExternalJson preview, String? ownEmail)
    : slotsLeft = externalInviteSlots(preview) {
    List<String> addresses(String key) {
      final value = preview[key];
      return value is List ? value.whereType<String>().toList() : const [];
    }

    final outsiders = [
      ...addresses('valid'),
      for (final row in externalRows(preview['guestsElsewhere']))
        if (row['email'] case final String email) email,
    ];
    final existingMembers = addresses('alreadyInChannelMembers');
    final members = [...addresses('alreadyMembers'), ...existingMembers];
    final own = ownEmail?.toLowerCase();
    final selves = {
      for (final email in [
        ...addresses('self'),
        if (own != null && own.isNotEmpty)
          ...[
            ...outsiders,
            ...members,
          ].where((email) => email.toLowerCase() == own),
      ])
        email.toLowerCase(): email,
    };
    bool isSelf(String email) => selves.containsKey(email.toLowerCase());
    outsiderEmails = outsiders.where((email) => !isSelf(email)).toList();
    memberEmails = members.where((email) => !isSelf(email)).toList();
    notSent = [
      for (final email in selves.values) (email: email, reason: "That's you"),
      for (final email in addresses('alreadyInChannel'))
        if (!existingMembers.contains(email) && !isSelf(email))
          (email: email, reason: 'Already in this channel'),
      for (final email in addresses('alreadyPending'))
        if (!isSelf(email)) (email: email, reason: 'Already invited'),
      for (final email in addresses('invalid'))
        (email: email, reason: 'Not an email address'),
    ];
  }

  final int? slotsLeft;
  late final List<String> outsiderEmails;
  late final List<String> memberEmails;
  late final List<({String email, String reason})> notSent;
  List<String> get recipients => [...outsiderEmails, ...memberEmails];
}

int? externalInviteSlots(ExternalJson? result) {
  final value = result?['slotsLeft'];
  return value is int && value >= 0 ? value : null;
}
