import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/attachment_image_repository.dart';
import 'package:raft_flutter/data/followed_threads_store.dart';
import 'package:raft_flutter/data/history_capacity.dart';
import 'package:raft_flutter/data/message_history.dart';
import 'package:raft_flutter/data/message_translation_store.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/raft_navigation_history.dart';
import 'package:raft_flutter/data/workspace_cache.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_entity_directory.dart';
import 'package:raft_flutter/data/workspace_navigation.dart';
import 'package:raft_flutter/platform/history_capacity.dart';
import 'package:raft_flutter/platform/session_owner.dart';
import 'package:raft_flutter/platform/workspace_cache.dart';

class _ScriptAdapter implements HttpClientAdapter {
  final handlers =
      <
        String,
        FutureOr<({int status, Object body})> Function(RequestOptions)
      >{};

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    final key = '${o.method} ${o.path}';
    final handler = handlers[key];
    final result = handler != null
        ? await handler(o)
        : (status: 200, body: <String, dynamic>{});
    return ResponseBody.fromString(
      jsonEncode(result.body),
      result.status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<RaftClient> _signedInClient(
  _ScriptAdapter adapter, {
  String origin = 'https://ce.invalid',
  Map<String, dynamic> user = const {'id': 'alice', 'name': 'alice'},
  String? serverId = 's1',
}) async {
  adapter.handlers.putIfAbsent(
    'GET /auth/me',
    () =>
        (_) => (status: 200, body: user),
  );
  final store = MemorySessionStore();
  await store.write(
    origin,
    Session(accessToken: 'A1', refreshToken: 'R1', cachedUser: user),
  );
  final client = RaftClient(
    origin: origin,
    sessionStore: store,
    transport: Dio()..httpClientAdapter = adapter,
  );
  await client.restore();
  if (serverId != null) client.selectServer(serverId);
  return client;
}

class _InMemoryWorkspaceCache implements WorkspaceCache {
  final data = <String, dynamic>{};
  final translations = <String, List<Map<String, dynamic>>>{};
  Completer<void>? pauseNextServersWrite;
  Completer<void>? serversWriteEntered;

  String _k(String o, String p, String s, String kind, String id) =>
      '$o|$p|$s|$kind|$id';

  @override
  Future<dynamic> read(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
  ) async => data[_k(origin, principal, server, kind, id)];

  @override
  Future<void> write(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
    dynamic value,
  ) async {
    if (kind == 'servers' && pauseNextServersWrite != null) {
      final gate = pauseNextServersWrite!;
      pauseNextServersWrite = null;
      if (serversWriteEntered != null && !serversWriteEntered!.isCompleted) {
        serversWriteEntered!.complete();
      }
      await gate.future;
    }
    final key = _k(origin, principal, server, kind, id);
    if (value == null) {
      data.remove(key);
    } else {
      data[key] = value;
    }
  }

  @override
  Future<void> revokeChannel(
    String origin,
    String principal,
    String server,
    String channelId,
  ) async {
    translations[server]?.removeWhere((e) => e['channelId'] == channelId);
  }

  @override
  Future<void> revokeServer(
    String origin,
    String principal,
    String server,
  ) async {
    translations.remove(server);
  }

  @override
  Future<void> clearAccount(String origin, String principal) async {
    data.clear();
    translations.clear();
  }

  @override
  Future<List<Map<String, dynamic>>> readTranslations(
    String origin,
    String principal,
    String server,
  ) async => List<Map<String, dynamic>>.from(translations[server] ?? const []);

  @override
  Future<void> writeTranslations(
    String origin,
    String principal,
    String server,
    List<Map<String, dynamic>> entries,
  ) async {
    translations.putIfAbsent(server, () => []).addAll(entries);
  }

  @override
  Future<void> close() async {}
}

class _DirectEventClient extends RaftClient {
  _DirectEventClient(
    this.adapter, {
    super.origin = 'https://ce.invalid',
    required super.sessionStore,
  }) : super(transport: Dio()..httpClientAdapter = adapter);

  final _ScriptAdapter adapter;
  final bus = StreamController<RaftEvent>.broadcast(sync: true);

  @override
  Stream<RaftEvent> get events => bus.stream;

  @override
  void connect() {}

  @override
  void joinChannel(String id) {}

  @override
  Future<void> dispose() async {
    await bus.close();
    await super.dispose();
  }
}

void main() {
  group('Remaining apps/raft_flutter counterexamples (documented bugs before fix)', () {
    test('CE-SS-8: NativeSessionOwner.claim() is a no-op after probe() timeout removes registration and guest registers', () async {
      addTearDown(
        () => IsolateNameServer.removePortNameMapping(sessionOwnerName),
      );
      var preempted = false;
      final fg = NativeSessionOwner(supported: true);
      final guest = NativeSessionOwner(
        supported: true,
        onPreempt: () async => preempted = true,
      );
      addTearDown(fg.release);
      addTearDown(guest.release);

      await fg.claim();
      expect(fg.claimed, isTrue);
      final fgPort = IsolateNameServer.lookupPortByName(sessionOwnerName);
      expect(fgPort, isNotNull);

      // Simulate foreground failing to answer probe within timeout (e.g.
      // iOS suspended UI engine): probe removes fg's mapping.
      final (probeResult, _) = await NativeSessionOwner.probe(
        timeout: Duration.zero,
      );
      expect(probeResult, OwnerProbe.none);
      expect(IsolateNameServer.lookupPortByName(sessionOwnerName), isNull);

      // Background guest registers while foreground is suspended.
      expect(guest.registerGuest(), isTrue);
      final guestPort = IsolateNameServer.lookupPortByName(sessionOwnerName);
      expect(guestPort, isNotNull);
      expect(guestPort, isNot(fgPort));

      // Foreground resumes and calls claim(): BUG — sees _port != null and
      // returns immediately without re-registering or preempting guest.
      await fg.claim();
      expect(preempted, isFalse);
      expect(
        IsolateNameServer.lookupPortByName(sessionOwnerName),
        equals(guestPort),
      );
    });

    test('CE-CN-3: AttachmentDiskCache.readPreview() calls tokenless remove(key) on expiry and deletes a concurrently written fresh preview', () async {
      final dir = await Directory.systemTemp.createTemp('raft_ce_cn3_');
      addTearDown(() => dir.delete(recursive: true));
      var now = DateTime.utc(2026, 1, 1);
      final cache = AttachmentDiskCache(() async => dir, clock: () => now);
      const key = AttachmentImageStoreKey(
        identity: '["https://ce.invalid","alice","s1"]',
        channelId: 'c1',
        entry: 'preview-1',
      );

      await cache.writePreview(key, Uint8List.fromList([1, 2, 3]));
      // Advance past 14-day previewFreshness, staying within 30-day idleExpiry.
      now = now.add(const Duration(days: 15));

      final freshBytes = Uint8List.fromList([9, 8, 7, 6]);
      // readPreview enters _access.begin(path) before writePreview enters
      // _serial -> _access.write; writePreview waits for read's handle,
      // writes freshBytes, and then readPreview's tokenless remove(key)
      // queues right behind writePreview and deletes the fresh preview.
      final readFuture = cache.readPreview(key);
      final writeFuture = cache.writePreview(key, freshBytes);
      final results = await Future.wait<Object?>([readFuture, writeFuture]);
      expect(results[0], isNull);

      // BUG: the freshly written preview was deleted by expired readPreview.
      expect(await cache.readPreview(key), isNull);
    });

    test('CE-CN-4: AttachmentImageRepository _SourceFetch.waiters iteration throws ConcurrentModificationError on reentrant invalidation during progress', () async {
      const scope = AttachmentImageScope(
        origin: 'https://ce.invalid',
        principal: 'alice',
        server: 's1',
        generation: 1,
        role: 'member',
      );
      final key1 = AttachmentImageKey(
        scope: scope,
        channelId: 'c1',
        attachmentId: 'att1',
        revision: 'rev1',
        target: AttachmentDecodeTarget.box(100, 100, devicePixelRatio: 1),
      );
      final key2 = AttachmentImageKey(
        scope: scope,
        channelId: 'c1',
        attachmentId: 'att1',
        revision: 'rev1',
        target: AttachmentDecodeTarget.box(400, 400, devicePixelRatio: 1),
      );

      final repo = AttachmentImageRepository(
        scope: scope,
        retainedAuthority: (_) => true,
        decoder: (bytes, _) async => DecodedAttachmentImage(
          provider: MemoryImage(bytes),
          encodedBytes: bytes.length,
          decodedBytes: 4,
          release: () async {},
        ),
      );
      addTearDown(repo.dispose);

      final loadGate = Completer<Uint8List>();
      late CancelToken capturedToken;
      final lease1 = repo.acquire(
        key1,
        authorized: () => true,
        load: (cancel) {
          capturedToken = cancel;
          return loadGate.future;
        },
      );
      final lease2 = repo.acquire(
        key2,
        authorized: () => true,
        load: (_) => loadGate.future,
      );
      addTearDown(lease1.release);
      addTearDown(lease2.release);

      // Allow both entries to join _SourceFetch.waiters.
      await Future<void>.delayed(Duration.zero);

      // Reentrant listener drops key2 (mutating fetch.waiters) during progress
      // fan-out without disposing lease1's own notifier mid-notification.
      lease1.progress.addListener(() {
        repo.invalidate(key2);
      });

      Object? caught;
      final prevOnError = FlutterError.onError;
      FlutterError.onError = (details) => caught ??= details.exception;
      addTearDown(() => FlutterError.onError = prevOnError);

      try {
        capturedToken.progressSink!(50, 100);
      } catch (e) {
        caught = e;
      }

      // BUG: iterating `for (final waiter in waiters)` without `.toList()`
      // throws ConcurrentModificationError.
      expect(caught, isA<ConcurrentModificationError>());
      loadGate.complete(Uint8List.fromList([1, 2, 3, 4]));
    });

    test('CE-CN-5: MessageTranslationStore 404/501 handler reads live _serverId/_public and disables translations on the newly switched server', () async {
      final adapter = _ScriptAdapter();
      final batchGate = Completer<({int status, Object body})>();
      adapter.handlers['POST /public/servers/pub1/message-translations:batch'] =
          (_) => batchGate.future;

      final client = await _signedInClient(
        adapter,
        user: {
          'id': 'alice',
          'preferredLanguage': 'en',
          'preferredTranslationMode': 'manual',
        },
      );
      addTearDown(client.dispose);
      final w = WorkspaceController(client);
      addTearDown(w.dispose);
      w.server = RaftRecord({'id': 's1', 'role': 'member'});
      w.translations.adoptServerSettings({
        'translationEnabled': true,
        'translationAvailable': true,
        'canManageTranslation': false,
      });
      expect(w.translations.settings.available, isTrue);

      // Visit public server pub1 whose translation endpoint will 404.
      w.translations.usePublicServer(
        const PublicTranslationScope(
          serverId: 'pub1',
          slug: 'pub1',
          enabled: true,
          available: true,
        ),
      );
      final msg = RaftMessage({
        'id': 'm1',
        'channelId': 'c1',
        'seq': 1,
        'senderId': 'bob',
        'senderType': 'user',
        'content': 'Bonjour',
      });
      final req = w.translations.translate(msg);

      // Switch back to private server s1 before pub1's 404 arrives.
      w.translations.clearPublicServer();
      expect(w.translations.settings.available, isTrue);

      batchGate.complete((status: 404, body: {'error': 'not mounted'}));
      await req;

      // BUG: _fail(404) read live _serverId ('s1') and disabled s1's gate.
      expect(w.translations.settings.available, isFalse);
      expect(w.translations.settings.providerAvailable, isFalse);
    });

    test('CE-CN-6: MessageTranslationStore lacks batch-serial fencing so a slower stale batch overwrites a newer language translation', () async {
      final adapter = _ScriptAdapter();
      final slowEnBatch = Completer<({int status, Object body})>();
      adapter.handlers['POST /message-translations:batch'] = (o) {
        final data = o.data as Map;
        if (data['targetLanguage'] == 'en') return slowEnBatch.future;
        return (
          status: 200,
          body: {
            'results': [
              {
                'messageId': 'm1',
                'status': 'translated',
                'translatedContent': 'JA_FRESH',
                'targetLanguage': 'ja',
              },
            ],
          },
        );
      };

      final client = await _signedInClient(
        adapter,
        user: {
          'id': 'alice',
          'preferredLanguage': 'en',
          'preferredTranslationMode': 'manual',
        },
      );
      addTearDown(client.dispose);
      final w = WorkspaceController(client);
      addTearDown(w.dispose);
      w.server = RaftRecord({'id': 's1', 'role': 'member'});
      w.translations.adoptServerSettings({
        'translationEnabled': true,
        'translationAvailable': true,
        'canManageTranslation': false,
      });

      final msg = RaftMessage({
        'id': 'm1',
        'channelId': 'c1',
        'seq': 1,
        'senderId': 'bob',
        'senderType': 'user',
        'content': 'Hola',
      });

      // Batch 1 (target=en) stays in flight.
      final batch1 = w.translations.requestTranslations([msg]);

      // User switches target language to 'ja' and Batch 2 completes fast.
      await client.replaceUser({
        'id': 'alice',
        'preferredLanguage': 'ja',
        'preferredTranslationMode': 'manual',
      });
      await w.translations.requestTranslations([msg]);
      expect(w.translations.present(msg).translatedContent, 'JA_FRESH');

      // Batch 1 (stale 'en') now resolves and overwrites _entries['m1']!
      slowEnBatch.complete((
        status: 200,
        body: {
          'results': [
            {
              'messageId': 'm1',
              'status': 'translated',
              'translatedContent': 'EN_STALE',
              'targetLanguage': 'en',
            },
          ],
        },
      ));
      await batch1;

      // BUG: newer 'ja' translation was overwritten by stale 'en' batch.
      expect(w.translations.present(msg).translatedContent, isNull);
    });

    test('CE-CN-7: Revoked channel translations stay in _dirty and are resurrected into SQLite after switching servers', () async {
      final adapter = _ScriptAdapter();
      adapter.handlers['POST /message-translations:batch'] = (_) => (
        status: 200,
        body: {
          'results': [
            {
              'messageId': 'm_secret',
              'status': 'translated',
              'translatedContent': 'TOP SECRET EN',
              'targetLanguage': 'en',
            },
          ],
        },
      );

      final cache = DriftWorkspaceCache(NativeDatabase.memory());
      addTearDown(cache.close);
      final client = await _signedInClient(
        adapter,
        user: {
          'id': 'alice',
          'preferredLanguage': 'en',
          'preferredTranslationMode': 'manual',
        },
      );
      addTearDown(client.dispose);
      final w = WorkspaceController(client, cache: cache);
      addTearDown(w.dispose);
      w.server = RaftRecord({'id': 's1', 'role': 'member'});
      w.translations.adoptServerSettings({
        'translationEnabled': true,
        'translationAvailable': true,
        'canManageTranslation': false,
      });

      final msg = RaftMessage({
        'id': 'm_secret',
        'channelId': 'c_secret',
        'seq': 1,
        'senderId': 'bob',
        'senderType': 'user',
        'content': 'Confidentiel',
      });
      await w.translations.translate(msg);

      // Revoke c_secret BEFORE the 800ms persist debounce flushes.
      w.sessionScope.revokeChannel('c_secret');

      // Switch to another server s2: client.serverId != 's1' bypasses
      // _isChannelRevoked in WorkspaceDeviceStore.writeDeviceTranslations.
      client.selectServer('s2');
      w.server = RaftRecord({'id': 's2', 'role': 'member'});

      // Flush pending dirty translations and drain device write queue.
      w.translations.flushDevice();
      await w.flushCache();

      // BUG: revoked c_secret translation was resurrected in SQLite under s1.
      final stored = await cache.readTranslations(
        'https://ce.invalid',
        'alice',
        's1',
      );
      expect(stored.any((row) => row['messageId'] == 'm_secret'), isTrue);
    });

    test('CE-CN-8: WorkspaceEntityDirectory REST computers refresh fails to clear _offlineObservedAt after machine recovers online', () async {
      const scope = WorkspaceEntityScope(
        origin: 'https://ce.invalid',
        principal: 'alice',
        serverId: 's1',
        generation: 1,
        role: 'admin',
        capabilities: {WorkspaceEntityKind.computers},
      );
      var serverStatus = 'online';
      var serverVersion = 1;
      final dir = WorkspaceEntityDirectory(
        scope: () => scope,
        query: (_) async => {
          'machines': [
            {
              'id': 'm1',
              'name': 'Mac',
              'status': serverStatus,
              'statusVersion': serverVersion,
            },
          ],
        },
      );
      addTearDown(dir.dispose);
      dir.clock = () => DateTime.utc(2026, 11, 29, 12, 0, 0);

      await dir.refresh(WorkspaceEntityKind.computers);
      expect(dir.computerOfflineObservedAtMs('m1'), isNull);

      // Live event observes m1 going offline -> records _offlineObservedAt.
      dir.receive(
        const RaftEvent('machine:status', {
          'serverId': 's1',
          'machineId': 'm1',
          'status': 'offline',
          'statusVersion': 2,
        }),
      );
      final observedAt = dir.computerOfflineObservedAtMs('m1');
      expect(
        observedAt,
        DateTime.utc(2026, 11, 29, 12, 0, 0).millisecondsSinceEpoch,
      );

      // Machine recovers online via REST snapshot (missed socket online event).
      serverStatus = 'online';
      serverVersion = 3;
      await dir.refresh(WorkspaceEntityKind.computers, force: true);

      expect(dir.computer('m1')?['status'], 'online');
      // BUG: stale _offlineObservedAt remains set on an online machine.
      expect(dir.computerOfflineObservedAtMs('m1'), observedAt);
    });

    test('CE-CN-10: WorkspaceNavigation.collapseRepeatedEntries() decrements _index without decrementing _phoneFloor, leaving phoneFloor > index', () {
      final nav = WorkspaceNavigation();
      nav.bind('s1', RaftLocation.parse('/s/acme/c/c1'));
      nav.navigate(RaftLocation.parse('/s/acme/c/c1?thread=c1:m1'));
      // Closing side panel replaces entry with /s/acme/c/c1 -> repeated run.
      nav.navigate(
        RaftLocation.parse('/s/acme/c/c1'),
        kind: RaftNavigationKind.replace,
      );
      nav.navigate(RaftLocation.parse('/s/acme/c/c2'));
      nav.markLayoutCrossing();

      expect(nav.index, 2);
      expect(nav.phoneFloor, 2);

      expect(nav.collapseRepeatedEntries(), isTrue);

      // BUG: _index decremented to 1 (entries.length == 2), but _phoneFloor
      // stayed 2 -> phoneFloor > index and out of bounds of entries.
      expect(nav.entries.length, 2);
      expect(nav.index, 1);
      expect(nav.phoneFloor, greaterThan(nav.index));
    });

    test('CE-CN-13: clearRevokedChannelProjection omits queue.dropReceipt so refreshUnread() resurrects revoked channel unread count and persists it', () async {
      final adapter = _ScriptAdapter();
      adapter.handlers['POST /channels/c_secret/unread'] = (_) => (
        status: 200,
        body: {'unreadCount': 4, 'readStateVersion': 2, 'maxReadSeq': '10'},
      );
      var serverIncludesSecret = true;
      adapter.handlers['GET /channels/unread'] = (_) => (
        status: 200,
        body: {
          'channels': serverIncludesSecret
              ? {
                  'c_secret': {
                    'unreadCount': 4,
                    'readState': {
                      'kind': 'present',
                      'maxReadSeq': '10',
                      'readStateVersion': 1,
                      'latestActivity': {'seq': '14'},
                    },
                  },
                }
              : <String, dynamic>{},
        },
      );

      final cache = _InMemoryWorkspaceCache();
      final client = await _signedInClient(adapter);
      addTearDown(client.dispose);
      final w = WorkspaceController(client, cache: cache);
      addTearDown(w.dispose);
      w.server = RaftRecord({'id': 's1', 'role': 'member'});
      w.channels = [
        RaftChannel({'id': 'c_secret', 'name': 'secret', 'joined': true}),
      ];

      // Mark c_secret unread -> holds PendingUnreadReceipt(v=2, count=4)
      // because snapshot still reported older version 1.
      await w.conversationReads.markUnread('c_secret');
      expect(w.conversationReads.unread['c_secret'], 4);
      expect(w.conversationReads.queue.receipt('c_secret'), isNotNull);

      // Revoke c_secret: server removes it from unread summary, local
      // revoke clears unread['c_secret'], but leaves queue.receipt intact.
      serverIncludesSecret = false;
      w.sessionScope.revokeChannel('c_secret');
      expect(w.conversationReads.unread.containsKey('c_secret'), isFalse);

      // Next refreshUnread re-applies held queue.receipts without filtering
      // revoked channels and persists the resurrected count to disk cache.
      await w.refreshUnread();
      await w.flushCache();

      // BUG: revoked channel unread count resurrected in memory and cache.
      expect(w.conversationReads.unread['c_secret'], 4);
      final cachedUnread =
          cache.data['https://ce.invalid|alice|s1|unread|'] as Map?;
      expect(cachedUnread?['c_secret'], 4);
    });

    test('CE-CN-14: ConversationReadRepository._sendRead() clears newer unread messages and mentions when latestActivity > maxReadSeq', () async {
      final adapter = _ScriptAdapter();
      final readPostStarted = Completer<void>();
      final releaseReadPost = Completer<({int status, Object body})>();
      adapter.handlers['POST /channels/c1/read'] = (_) {
        if (!readPostStarted.isCompleted) readPostStarted.complete();
        return releaseReadPost.future;
      };

      adapter.handlers['GET /auth/me'] = (_) =>
          (status: 200, body: {'id': 'alice', 'name': 'alice'});
      final store = MemorySessionStore();
      await store.write(
        'https://ce.invalid',
        Session(
          accessToken: 'A1',
          refreshToken: 'R1',
          cachedUser: const {'id': 'alice', 'name': 'alice'},
        ),
      );
      final client = _DirectEventClient(adapter, sessionStore: store);
      addTearDown(client.dispose);
      await client.restore();
      client.selectServer('s1');

      final w = WorkspaceController(client);
      addTearDown(w.dispose);
      w.server = RaftRecord({'id': 's1', 'role': 'member'});
      final ch = RaftChannel({'id': 'c1', 'name': 'general', 'joined': true});
      w.channels = [ch];
      w.channel = ch;
      w.messageDomain.ledger.switchServer('s1');
      w.messageDomain.ledger.ingest([
        {
          'id': 'm10',
          'channelId': 'c1',
          'seq': 10,
          'senderType': 'user',
          'senderId': 'bob',
          'content': 'older',
        },
      ], expectedGeneration: w.messageDomain.ledger.generation);
      w.messageDomain.visibleIds['c1'] = {'m10'};

      // Start markRead for seq=10; hold POST in flight.
      final readFuture = w.conversationReads.markRead('c1');
      await readPostStarted.future;

      // User scrolls away from bottom; a newer mentioning message seq=11 arrives.
      w.conversationReads.scrolledAway.set('c1', false);
      w.conversationReads.receiveUnread({
        'id': 'm11',
        'channelId': 'c1',
        'seq': 11,
        'senderType': 'user',
        'senderId': 'bob',
        'content': '@alice urgent',
        'mentions': [
          {'type': 'user', 'id': 'alice'},
        ],
      });
      expect(w.conversationReads.unread['c1'], 1);
      expect(w.conversationReads.mentions.contains('c1'), isTrue);
      expect(w.conversationReads.latestActivity['c1'], BigInt.from(11));

      // Older read receipt (maxReadSeq=10) completes.
      releaseReadPost.complete((
        status: 200,
        body: {'maxReadSeq': '10', 'readStateVersion': 1},
      ));
      await readFuture;

      // BUG: _sendRead unconditionally zeroed unread['c1'] and cleared
      // mention even though latestActivity (11) > maxReadSeq (10).
      expect(w.conversationReads.unread['c1'], 0);
      expect(w.conversationReads.mentions.contains('c1'), isFalse);
    });

    test('CE-CN-15: FollowedThreadsStore._acknowledge() erases unfollow override so an echo refresh() resurrects the unfollowed thread', () async {
      const scope = WorkspaceEntityScope(
        origin: 'https://ce.invalid',
        principal: 'alice',
        serverId: 's1',
        generation: 1,
        role: 'member',
        capabilities: {},
      );
      final staleRow = {
        'parentMessageId': 'p1',
        'threadChannelId': 't1',
        'parentChannelId': 'c1',
        'unreadCount': 0,
        'latestActivitySeq': '5',
      };
      final store = FollowedThreadsStore(
        scope: () => scope,
        query: (_, {query}) async => {
          'threads': [staleRow],
        },
        command: (_, _) async => {'threadChannelId': 't1'},
      );
      addTearDown(store.dispose);

      await store.refresh();
      expect(store.isFollowing('p1'), isTrue);
      expect(store.threads, hasLength(1));

      // Unfollow succeeds; _acknowledge deletes p1 from _byParent BEFORE
      // checking `_byParent.containsKey('p1') == false`, erasing override!
      await store.unfollow('p1');
      expect(store.isFollowing('p1'), isFalse);

      // Eventually consistent echo refresh still contains p1.
      await store.refresh();

      // BUG: unfollowed thread is resurrected instead of staying suppressed.
      expect(store.isFollowing('p1'), isTrue);
      expect(store.threads, hasLength(1));
    });

    test('CE-CN-16: FollowedThreadsStore._projectKnownRead() ignores readStateVersion and overwrites server Mark-as-Unread back to 0', () async {
      const scope = WorkspaceEntityScope(
        origin: 'https://ce.invalid',
        principal: 'alice',
        serverId: 's1',
        generation: 1,
        role: 'member',
        capabilities: {},
      );
      var responseRow = <String, dynamic>{
        'parentMessageId': 'p1',
        'threadChannelId': 't1',
        'parentChannelId': 'c1',
        'unreadCount': 0,
        'latestActivitySeq': '10',
        'readStateVersion': 1,
      };
      final store = FollowedThreadsStore(
        scope: () => scope,
        query: (_, {query}) async => {
          'threads': [responseRow],
        },
        command: (_, _) async => const <String, dynamic>{},
      );
      addTearDown(store.dispose);

      await store.refresh();
      expect(store.threads.single['unreadCount'], 0);

      // User marks t1 unread on another device: server serves newer
      // readStateVersion=2 with unreadCount=1 at the same latestActivitySeq.
      responseRow = {
        'parentMessageId': 'p1',
        'threadChannelId': 't1',
        'parentChannelId': 'c1',
        'unreadCount': 1,
        'firstUnreadMessageId': 'm10',
        'latestActivitySeq': '10',
        'readStateVersion': 2,
      };
      await store.refresh();

      // BUG: _projectKnownRead saw local unreadCount==0 at same seq=10 and
      // ignored readStateVersion=2, wiping unreadCount back to 0.
      expect(store.threads.single['unreadCount'], 0);
      expect(store.threads.single['firstUnreadMessageId'], isNull);
    });

    test('CE-CN-18: WorkspaceServerDirectory.bootstrap() un-revokes server revoked in flight and recoverMembership() overwrites newer role after device.save', () async {
      // Part A: bootstrap() has no fence and un-revokes a server revoked
      // while client.servers() was in flight.
      final adapterA = _ScriptAdapter();
      final serversGate = Completer<({int status, Object body})>();
      adapterA.handlers['GET /servers'] = (_) => serversGate.future;
      adapterA.handlers['GET /channels'] = (_) => (status: 200, body: []);
      adapterA.handlers['GET /channels/dms'] = (_) => (status: 200, body: []);
      adapterA.handlers['GET /channels/unread'] = (_) =>
          (status: 200, body: {'channels': {}});

      final cacheA = _InMemoryWorkspaceCache();
      final clientA = await _signedInClient(adapterA, serverId: null);
      addTearDown(clientA.dispose);
      final wA = WorkspaceController(clientA, cache: cacheA);
      addTearDown(wA.dispose);

      final boot = wA.bootstrap();
      await Future<void>.delayed(Duration.zero);
      wA.revokeServer('s_revoked');
      expect(wA.sessionScope.revokedServers.contains('s_revoked'), isTrue);

      serversGate.complete((
        status: 200,
        body: [
          {'id': 's_revoked', 'name': 'Revoked', 'role': 'member'},
        ],
      ));
      await boot;

      // BUG A: bootstrap() removed 's_revoked' from revokedServers & selected it.
      expect(wA.sessionScope.revokedServers.contains('s_revoked'), isFalse);
      expect(wA.server?.id, 's_revoked');

      // Part B: recoverMembership() has no post-await fence after device.save,
      // so a concurrent role upgrade applied during device.save is overwritten.
      final adapterB = _ScriptAdapter();
      adapterB.handlers['GET /servers'] = (_) => (
        status: 200,
        body: [
          {'id': 's1', 'name': 'One', 'role': 'member'},
        ],
      );
      final cacheB = _InMemoryWorkspaceCache();
      final saveEntered = Completer<void>();
      final releaseSave = Completer<void>();
      cacheB.serversWriteEntered = saveEntered;
      cacheB.pauseNextServersWrite = releaseSave;

      final clientB = await _signedInClient(adapterB, serverId: 's1');
      addTearDown(clientB.dispose);
      final wB = WorkspaceController(clientB, cache: cacheB);
      addTearDown(wB.dispose);
      wB.servers = [
        RaftRecord({'id': 's1', 'name': 'One', 'role': 'member'}),
      ];
      wB.server = wB.servers.single;

      final recover = wB.recoverMembership();
      await saveEntered.future;

      // Live role update promotes user to admin while device.save awaits.
      wB.applyMembershipRole({
        'userId': 'alice',
        'serverId': 's1',
        'role': 'admin',
      });
      expect(wB.server?.string('role'), 'admin');

      releaseSave.complete();
      await recover;

      // BUG B: recoverMembership resumed after await device.save without
      // re-checking _membershipRevision and reverted server role to 'member'.
      expect(wB.server?.string('role'), 'member');
    });

    test('CE-CN-19a: SqliteHistoryCapacity.setBudget() piggybacks on running maintain() instead of running a new pass under the lowered cap', () async {
      const account = HistoryAccount('https://ce-cap.invalid', 'alice');
      const scope = MessageHistoryScope(
        origin: 'https://ce-cap.invalid',
        principal: 'alice',
        server: 's1',
        channel: 'c1',
        parentChannel: 'c1',
        authority: 'member',
      );
      final db = DriftWorkspaceCache(
        NativeDatabase.memory(),
        historyBudget: 5 << 30,
        historyHardLimitEnabled: false,
        automaticHistoryMaintenance: false,
      );
      addTearDown(db.close);
      await db.messageHistory.acceptEvents(scope, [
        for (var i = 1; i <= 50; i++)
          {'id': 'm$i', 'channelId': 'c1', 'seq': '$i', 'content': 'x' * 256},
      ]);

      final pausedAfterMeasure = Completer<void>();
      final releaseMaintain = Completer<void>();
      var usageReads = 0;
      Future<T> order<T>(Future<T> Function() action) async {
        final res = await action();
        if (res is HistoryDiskUsage) {
          usageReads++;
          if (usageReads == 1 && !pausedAfterMeasure.isCompleted) {
            pausedAfterMeasure.complete();
            await releaseMaintain.future;
          }
        }
        return res;
      }

      final cap = SqliteHistoryCapacity(
        db,
        order,
        ready: () async {},
        advance: (_) async => 1,
        now: DateTime.now,
        defaultBudget: 5 << 30,
        automatic: false,
      );
      addTearDown(cap.close);

      // Start maintenance while budget is 5 GiB; pause right after initial
      // budget measurement (budgetAtStart = 5 GiB, target = 0).
      final firstMaintain = cap.maintain(account);
      await pausedAfterMeasure.future;

      // Concurrently lower budget via setBudget(512 MiB).
      final setBudgetFuture = cap.setBudget(account, 512 << 20);
      await Future<void>.delayed(Duration.zero);

      releaseMaintain.complete();
      await Future.wait([firstMaintain, setBudgetFuture]);

      // BUG: setBudget called maintain(account), which returned the already
      // running 5 GiB future instead of chaining a fresh pass for 512 MiB.
      // Exactly one maintain() lifecycle executed (3 _usageNow calls: start,
      // post-evict-loop, final return), never a second pass (which would be 6).
      expect(usageReads, 3);
    });

    test('CE-CN-19b: SqliteHistoryCapacity.admitNow() throws HistoryCapacityExceeded and sets hardFull without scheduling maintain()', () async {
      const account = HistoryAccount('https://ce-hard.invalid', 'alice');
      const scope = MessageHistoryScope(
        origin: 'https://ce-hard.invalid',
        principal: 'alice',
        server: 's1',
        channel: 'c1',
        parentChannel: 'c1',
        authority: 'member',
      );
      final cache = DriftWorkspaceCache(
        NativeDatabase.memory(),
        historyBudget: 128 << 10,
        automaticHistoryMaintenance: true,
        historyAvailableSpace: (_) async => 2 << 30,
      );
      addTearDown(cache.close);
      final cap = cache.messageHistory.capacity;

      List<Map<String, dynamic>> batch(int start, int count) => [
        for (var i = 0; i < count; i++)
          {
            'id': 'm-${start + i}',
            'channelId': 'c1',
            'seq': '${start + i}',
            'content': 'payload-${start + i}-${'a' * 8192}',
          },
      ];

      // Store ~64 KiB (under 128 KiB budget) and let the initial automatic
      // 1s maintenance timer drain cleanly so _timer is inactive and
      // _dirty[account] is reset to 0 (non-null).
      await cache.messageHistory.acceptEvents(scope, batch(1, 5));
      await Future<void>.delayed(const Duration(milliseconds: 1150));

      // Grow to ~150 KiB (over 128 KiB budget, below 1.5x = 192 KiB hard
      // cap, completely unprotected & evictable). Because _dirty[account]
      // was 0 (not null) and delta < 8 MiB, changed() schedules no timer.
      await cache.messageHistory.acceptEvents(scope, batch(6, 7));
      final before = await cap.usage(account);
      expect(before.retainedCharge, greaterThan(before.budget));
      expect(before.hardFull, isFalse);

      // Next ~40 KiB write crosses 1.5x hard cap -> admitNow throws and
      // marks hardFull WITHOUT scheduling automatic maintenance!
      await expectLater(
        cache.messageHistory.acceptEvents(scope, batch(13, 4)),
        throwsA(isA<HistoryCapacityExceeded>()),
      );
      expect((await cap.usage(account)).hardFull, isTrue);

      // Even after giving the automatic maintenance timer > 1.2s to fire,
      // no maintenance was scheduled and the identical write stays wedged.
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect((await cap.usage(account)).rows, 12);
      await expectLater(
        cache.messageHistory.acceptEvents(scope, batch(13, 4)),
        throwsA(isA<HistoryCapacityExceeded>()),
      );
    });

    test('CE-CN-20a: SqliteMessageHistory.acceptPage() commits deleted denial marker when payload is invalid, letting a stale pre-revocation page succeed', () async {
      const scope = MessageHistoryScope(
        origin: 'https://ce-hist.invalid',
        principal: 'alice',
        server: 's1',
        channel: 'c1',
        parentChannel: 'c1',
        authority: 'member',
      );
      final cache = DriftWorkspaceCache(NativeDatabase.memory());
      addTearDown(cache.close);
      final db = cache.messageHistory;

      // Capture revision BEFORE revocation (simulates an in-flight read).
      final preRevokeRev = await db.revision(scope);

      // Revoke c1 -> writes denialKind with revision = preRevokeRev + 1.
      await cache.revokeChannel(
        scope.origin,
        scope.principal,
        scope.server,
        scope.channel,
      );
      final postRevokeRev = await db.revision(scope);
      expect(postRevokeRev, greaterThan(preRevokeRev));

      // Sanity check: pre-revocation stale page is blocked by denial marker.
      final stalePage = MessageHistoryPage(
        {
          'messages': [
            {
              'id': 'm_secret',
              'channelId': 'c1',
              'seq': '1',
              'content': 'secret',
            },
          ],
        },
        scope: scope,
        revision: preRevokeRev,
        before: null,
        after: null,
        local: false,
      );
      await db.acceptPage(stalePage);
      expect(await db.readPage(scope), isNull);

      // Now an invalid page at postRevokeRev runs DELETE denialKind inside
      // db.transaction and returns early -> COMMITS the lifted denial!
      final invalidPage = MessageHistoryPage(
        {
          'messages': [
            {
              'id': 'm_bad',
              'channelId': 'c1',
              'seq': 'not-a-uint64',
              'content': 'corrupt',
            },
          ],
        },
        scope: scope,
        revision: postRevokeRev,
        before: null,
        after: null,
        local: false,
      );
      await db.acceptPage(invalidPage);

      // BUG: retrying the stale pre-revocation page now succeeds because
      // the denial marker was committed-deleted by the invalid payload.
      await db.acceptPage(stalePage);
      final resurrected = await db.readPage(scope);
      expect(resurrected, isNotNull);
      expect(resurrected!.rows.map((r) => r['id']), ['m_secret']);
    });

    test('CE-CN-20b: SqliteMessageHistory.acceptPage() empty forward page sets upper=0 and fails to tombstone stale local rows > after', () async {
      const scope = MessageHistoryScope(
        origin: 'https://ce-hist.invalid',
        principal: 'alice',
        server: 's1',
        channel: 'c1',
        parentChannel: 'c1',
        authority: 'member',
      );
      final cache = DriftWorkspaceCache(NativeDatabase.memory());
      addTearDown(cache.close);
      final db = cache.messageHistory;

      // Seed local history with seqs 1..5.
      await db.acceptPage(
        MessageHistoryPage(
          {
            'messages': [
              for (var i = 1; i <= 5; i++)
                {
                  'id': 'm$i',
                  'channelId': 'c1',
                  'seq': '$i',
                  'content': 'msg $i',
                },
            ],
          },
          scope: scope,
          revision: await db.revision(scope),
          before: null,
          after: null,
          local: false,
        ),
      );

      // Server deleted seqs 4 and 5: forward catch-up after=3 returns [].
      await db.acceptPage(
        MessageHistoryPage(
          {'messages': <Map<String, dynamic>>[]},
          scope: scope,
          revision: await db.revision(scope),
          before: null,
          after: BigInt.from(3),
          local: false,
        ),
      );

      // BUG: upper defaulted to BigInt.zero (< lower=4), so seqs 4 and 5
      // were never tombstoned and remain visible in local history.
      final stored = await db.readPage(scope);
      expect(stored!.rows.map((r) => r['seq']), ['1', '2', '3', '4', '5']);
    });
  });
}
