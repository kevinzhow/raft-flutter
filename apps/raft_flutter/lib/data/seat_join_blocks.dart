import 'system_notification_projection.dart';

class SeatJoinBlock {
  const SeatJoinBlock({required this.id, required this.name});
  final String id, name;
}

bool seatJoinBlocksAsked(Map<String, dynamic>? server) {
  final role = server?['role'];
  return server?['id'] is String && role is String && role != 'guest';
}

List<SeatJoinBlock> parseSeatJoinBlocks(dynamic raw) {
  final rows = raw is Map ? raw['blocks'] : null;
  if (rows is! List) return const [];
  return List.unmodifiable([
    for (final row in rows)
      if (row is Map &&
          row['id'] is String &&
          (row['id'] as String).isNotEmpty &&
          row['name'] is String)
        SeatJoinBlock(id: row['id'] as String, name: row['name'] as String),
  ]);
}

List<SystemNotice> seatJoinBlockNotices(
  List<SeatJoinBlock> blocks, {
  required String serverName,
}) => [
  for (final block in blocks)
    SystemNotice(
      id: 'seat-join-blocked:${block.id}',
      kind: SystemNoticeKind.warning,
      title: "$serverName · ${block.name} couldn't join",
      body: 'Upgrade needed for ${block.name} to join',
      destination: SystemNoticeDestination.seatJoin,
      fingerprint: 'seat-join-blocked:${block.id}',
      parameters: {'server': serverName, 'name': block.name},
    ),
];
