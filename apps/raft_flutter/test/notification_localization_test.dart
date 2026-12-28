import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/platform/notification_localization.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  test('a finished agent migration names the agent', () {
    expect(
      notificationCopy['push.title.agent_migration_completed'],
      '{0} finished moving',
    );
    expect(
      localizeNotificationKey('push.title.agent_migration_completed', [
        'Cody',
      ], (english) => english),
      'Cody finished moving',
    );
    expect(
      localizeNotificationKey('push.title.agent_migration_completed', [
        'Cody',
      ], (english) => raftChinese[english] ?? english),
      'Cody 已迁移完成',
    );
    // Missing args keep the server's English instead of a placeholder.
    expect(
      localizeNotificationKey(
        'push.title.agent_migration_completed',
        const [],
        (english) => english,
      ),
      isNull,
    );
  });
}
