bool historyBodyDamaged(Map<dynamic, dynamic> row) =>
    row['content'] == null &&
    row['messageType'] != 'system' &&
    row['deleted'] != true &&
    row['deletedAt'] == null;

bool historyAnyBodyDamaged(Iterable<dynamic>? rows) =>
    rows != null && rows.any((row) => row is Map && historyBodyDamaged(row));
