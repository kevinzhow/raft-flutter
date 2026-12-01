abstract interface class WorkspaceCache {
  Future<dynamic> read(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
  );
  Future<void> write(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
    dynamic value,
  );
  Future<void> revokeChannel(
    String origin,
    String principal,
    String server,
    String channel,
  );
  Future<void> clearAccount(String origin, String principal);

  Future<List<Map<String, dynamic>>> readTranslations(
    String origin,
    String principal,
    String server,
  );

  Future<void> writeTranslations(
    String origin,
    String principal,
    String server,
    List<Map<String, dynamic>> entries,
  );
  Future<void> revokeServer(String origin, String principal, String server);
  Future<void> close();
}

abstract interface class CommittedWorkspaceCache {
  Future<dynamic> readCommittedWindow(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
  );
}
