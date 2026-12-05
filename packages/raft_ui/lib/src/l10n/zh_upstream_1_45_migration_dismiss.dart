// Closing a failed migration notice (LastMigration `dismiss`): the refusals of
// `POST /agents/:id/migration/dismiss`. English key -> Web zh-cn wording,
// verbatim (packages/web/src/i18n/messages/zh-cn.ts, tag v1.45.0).
const Map<String, String> zhCatalogUpstream145MigrationDismiss = {
  // migration.error.superseded
  "A newer migration started after this one. Refresh the migration status.":
      "这次迁移之后又发起了新的迁移。请刷新迁移状态。",
  // migration.error.notDismissible
  "Only a failed migration can be dismissed. Refresh the migration status.":
      "只有失败的迁移才能关闭。请刷新迁移状态。",
  // migration.error.dismissFailed
  "Raft could not dismiss this migration. Refresh the migration status and try again.":
      "Raft 无法关闭这条迁移记录。请刷新迁移状态后重试。",
};
