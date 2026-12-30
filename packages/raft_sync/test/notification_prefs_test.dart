import 'package:raft_sync/raft_sync.dart';
import 'package:test/test.dart';

Map<String, dynamic> payload(
  int? version, {
  bool muted = true,
  bool server = false,
}) => {
  'serverId': 's',
  'scopeId': server ? 's' : 'c',
  'prefs': server
      ? {'serverPushMuted': muted}
      : {'activityMuted': muted, 'muteFromSeq': '42'},
  if (version != null) 'prefsVersion': version,
};
void main() {
  test('source parser preserves optional supported bit and exact preference version', () {
    final update = readNotificationPrefsUpdate(payload(2))!;
    expect(update['state'], {
      'activityMuted': true,
      'muteFromSeq': '42',
      'prefsVersion': 2,
    });
    expect(
      readNotificationPrefsUpdate({
        'serverId': 's',
        'scopeId': 'c',
        'prefs': {},
      }),
      isNull,
    );
  });
  test('a serverPushMode level without serverPushMuted maps to muted', () {
    Map<String, dynamic> mode(Object? value) => {
      'serverId': 's',
      'scopeId': 's',
      'prefs': {'serverPushMode': value},
    };
    expect(
      readNotificationPrefsUpdate(mode('none'))!['serverPushMuted'],
      isTrue,
    );
    expect(
      readNotificationPrefsUpdate(mode('all'))!['serverPushMuted'],
      isFalse,
    );
    expect(
      readNotificationPrefsUpdate(mode('mentions'))!['serverPushMuted'],
      isFalse,
    );
    expect(readNotificationPrefsUpdate(mode('nonsense')), isNull);
    // The boolean still wins when both are present.
    expect(
      readNotificationPrefsUpdate({
        'serverId': 's',
        'scopeId': 's',
        'prefs': {'serverPushMuted': false, 'serverPushMode': 'none'},
      })!['serverPushMuted'],
      isFalse,
    );
  });
  test(
    'sparse preference core drops same-version conflict and regressions',
    () {
      final sync = NotificationPrefsSync();
      expect(
        sync.consume(
          readNotificationPrefsUpdate(payload(2))!,
        )!['state']['activityMuted'],
        true,
      );
      expect(
        sync.consume(readNotificationPrefsUpdate(payload(2, muted: false))!),
        isNull,
      );
      expect(
        sync.consume(readNotificationPrefsUpdate(payload(1, muted: false))!),
        isNull,
      );
      expect(
        sync.consume(
          readNotificationPrefsUpdate(payload(100, muted: false))!,
        )!['state']['activityMuted'],
        false,
      );
      expect(sync.core.pendingRequests(), isEmpty);
    },
  );
  test(
    'legacy versionless updates pass through; scope/reset isolate versions',
    () {
      final sync = NotificationPrefsSync();
      sync.consume(readNotificationPrefsUpdate(payload(100))!);
      expect(
        sync.consume(
          readNotificationPrefsUpdate(payload(null, muted: false))!,
        )!['state']['activityMuted'],
        false,
      );
      expect(
        sync.consume(
          readNotificationPrefsUpdate(payload(1, server: true))!,
        )!['serverPushMuted'],
        true,
      );
      sync.revokeChannel('c');
      expect(sync.consume(readNotificationPrefsUpdate(payload(1))!), isNotNull);
      sync.reset();
      expect(sync.core.state(notificationPrefsDomain, 'channel:c'), isNull);
    },
  );
}
