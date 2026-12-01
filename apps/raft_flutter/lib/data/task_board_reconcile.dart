import 'resource_row_reconcile.dart' show stabilizeRows;

Map<String, dynamic> mergeTaskFields(
  Map<String, dynamic> existing,
  Map incoming,
) {
  final merged = <String, dynamic>{...existing};
  for (final MapEntry(:key, :value) in incoming.entries) {
    if (key is String) merged[key] = value;
  }
  if (incoming.containsKey('description') &&
      !incoming.containsKey('descriptionPreview')) {
    merged.remove('descriptionPreview');
  }
  return merged;
}

int compareTaskNumbers(Map a, Map b) =>
    (b['taskNumber'] as num? ?? 0).compareTo(a['taskNumber'] as num? ?? 0);

List<Map<String, dynamic>> sortedLane(List<Map<String, dynamic>> lane) {
  var sorted = true;
  for (var i = 1; i < lane.length && sorted; i++) {
    sorted = compareTaskNumbers(lane[i - 1], lane[i]) <= 0;
  }
  return sorted ? lane : (List.of(lane)..sort(compareTaskNumbers));
}

List<Map<String, dynamic>>? insertTask(
  List<Map<String, dynamic>> lane,
  Map<String, dynamic> task, {
  required bool more,
}) {
  final index = lane.indexWhere((row) => compareTaskNumbers(task, row) < 0);
  if (index < 0) return more ? null : [...lane, task];
  return [...lane]..insert(index, task);
}

({List<Map<String, dynamic>> rows, String? cursor}) reconcileTaskWindow({
  required List<Map<String, dynamic>> fetched,
  required List<Map<String, dynamic>> current,
  required String? fetchedCursor,
  required String? currentCursor,
  required int window,
  required Set<Object?> fetchedIds,
}) {
  final rows = stabilizeRows(fetched, current, taskKey);
  if (current.length <= window || fetchedCursor == null) {
    return (rows: rows, cursor: fetchedCursor);
  }
  final own = {for (final row in fetched) row['id']};
  final shared = current.lastIndexWhere((row) => own.contains(row['id']));
  final tail = current
      .skip(shared < 0 ? window : shared + 1)
      .where((row) => !fetchedIds.contains(row['id']));
  return (rows: [...rows, ...tail], cursor: currentCursor);
}

String? taskKey(Map row) => row['id'] is String ? 'task:${row['id']}' : null;
