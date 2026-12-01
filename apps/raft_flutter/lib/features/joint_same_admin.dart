library;

import 'package:raft_client/raft_client.dart';

bool jointInvitesSelf(
  Iterable<String> invitedPeople,
  ({String name, String email})? user,
) {
  if (user == null) return false;
  return invitedPeople.any((raw) {
    final token = raw.trim();
    if (token.contains('@') && !token.startsWith('@')) {
      return user.email.isNotEmpty &&
          token.toLowerCase() == user.email.toLowerCase();
    }
    return user.name.isNotEmpty &&
        token.replaceFirst(RegExp(r'^@'), '') == user.name;
  });
}

RaftRecord? findSameAdminJointTarget({
  required Iterable<RaftRecord> servers,
  required String? currentServerSlug,
  required ({String name, String email})? user,
  required String targetServerSlug,
  required Iterable<String> invitedPeople,
}) {
  final slug = targetServerSlug.trim();
  if (slug.isEmpty || slug == currentServerSlug) return null;
  if (!jointInvitesSelf(invitedPeople, user)) return null;
  final target = servers.where((s) => s.string('slug') == slug).firstOrNull;
  final role = target?.string('role');
  if (target == null || (role != 'owner' && role != 'admin')) return null;
  return target;
}

({String name, String email})? jointSelf(RaftRecord? user) => user == null
    ? null
    : (name: user.string('name'), email: user.string('email'));

List<String> jointPeople(String value) => value
    .split(RegExp(r'[\n,]+'))
    .map((v) => v.trim())
    .where((v) => v.isNotEmpty)
    .toSet()
    .toList();
