import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/attachment_disk_cache.dart';
import 'package:raft_flutter/data/attachment_image_store.dart';
import 'package:raft_flutter/data/cache_clear.dart';
import 'package:raft_flutter/data/channel_revocation.dart';
import 'package:raft_flutter/data/notification_levels.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/raft_navigation_history.dart';
import 'package:raft_flutter/data/read_write_queue.dart';
import 'package:raft_flutter/data/workspace_navigation.dart';
import 'package:raft_flutter/platform/background_inbox.dart';
import 'package:raft_flutter/platform/device_memory.dart';
import 'package:raft_flutter/platform/memory_budgets.dart';
import 'package:raft_flutter/platform/session_owner.dart';

void main() {
  group('P2/P4/P5 Property-Based Tests (apps/raft_flutter)', () {
    test('RaftMemoryBudgets is positive, active >= idle, and monotonic across all platforms, RAM sizes, and lowRam flags', () {
      final sizes = [
        0,
        1,
        512 * 1024 * 1024,
        2 * 1024 * 1024 * 1024,
        3 * 1024 * 1024 * 1024,
        4 * 1024 * 1024 * 1024,
        6 * 1024 * 1024 * 1024,
        8 * 1024 * 1024 * 1024,
        12 * 1024 * 1024 * 1024,
        16 * 1024 * 1024 * 1024,
        32 * 1024 * 1024 * 1024,
        64 * 1024 * 1024 * 1024,
      ];
      for (final platform in TargetPlatform.values) {
        RaftMemoryBudgets? prevNormal;
        for (final bytes in sizes) {
          final b = RaftMemoryBudgets.forPlatform(
            platform,
            memory: DeviceMemoryInfo(bytes, lowRam: false),
          );
          expect(b.imageCacheEntries, greaterThan(0));
          expect(b.imageCacheBytes, greaterThan(0));
          expect(b.attachmentImageEntries, greaterThan(0));
          expect(b.attachmentImageEncodedBytes, greaterThan(0));
          expect(b.attachmentImageDecodedBytes, greaterThan(0));
          expect(
            b.attachmentImageActiveDecodedBytes >=
                b.attachmentImageDecodedBytes,
            isTrue,
          );
          if (prevNormal != null) {
            expect(
              b.attachmentImageDecodedBytes >=
                  prevNormal.attachmentImageDecodedBytes,
              isTrue,
              reason: '$platform bytes=$bytes regressed idle budget',
            );
            expect(
              b.attachmentImageActiveDecodedBytes >=
                  prevNormal.attachmentImageActiveDecodedBytes,
              isTrue,
              reason: '$platform bytes=$bytes regressed active budget',
            );
          }
          prevNormal = b;

          // lowRam always clamps to base (low) tier
          final low = RaftMemoryBudgets.forPlatform(
            platform,
            memory: DeviceMemoryInfo(bytes, lowRam: true),
          );
          final base = RaftMemoryBudgets.forPlatform(platform);
          expect(
            low.attachmentImageDecodedBytes,
            base.attachmentImageDecodedBytes,
          );
          expect(
            low.attachmentImageActiveDecodedBytes,
            base.attachmentImageActiveDecodedBytes,
          );
        }
      }
    });

    test('CacheClear isolates arbitrary hook failures, runs every hook in order, and coalesces concurrent runs across 100 seeds', () async {
      final prevOnError = FlutterError.onError;
      FlutterError.onError = (_) {};
      addTearDown(() => FlutterError.onError = prevOnError);

      for (var seed = 1; seed <= 100; seed++) {
        final rng = math.Random(seed);
        final cc = CacheClear();
        final n = 1 + rng.nextInt(8);
        final ran = <String>[];
        final expectCleared = <String>[];
        final expectFailed = <String>{};
        for (var i = 0; i < n; i++) {
          final name = 'h$i';
          final shouldFail = rng.nextBool();
          if (shouldFail) {
            expectFailed.add(name);
          } else {
            expectCleared.add(name);
          }
          cc.register(name, () async {
            ran.add(name);
            if (shouldFail) throw StateError('fail $name');
          });
        }
        final results = await Future.wait([cc.run(), cc.run()]);
        expect(identical(results[0], results[1]), isTrue);
        expect(ran, [for (var i = 0; i < n; i++) 'h$i']);
        expect(results[0].cleared, expectCleared);
        expect(results[0].failed.keys.toSet(), expectFailed);
        expect(results[0].ok, expectFailed.isEmpty);
      }
    });

    test('raft_navigation_history maintains non-negative depth, push truncation, and cross-server back rejection across 300 seeds', () {
      const servers = ['acme', 'beta'];
      const paths = ['c/c1', 'c/c2', 'activity', 'tasks', 'saved', 'search'];
      for (var seed = 1; seed <= 300; seed++) {
        final rng = math.Random(seed);
        var depth = 0;
        var entries = <int, String>{0: '/s/acme/c/c1'};
        var index = 0;
        for (var step = 0; step < 30; step++) {
          final kind = RaftNavigationKind.values[rng.nextInt(3)];
          final slug = servers[rng.nextInt(servers.length)];
          final path = '/s/$slug/${paths[rng.nextInt(paths.length)]}';
          depth = nextRaftNavigationDepth(depth, kind);
          expect(depth >= 0, isTrue);

          if (kind == RaftNavigationKind.push) {
            index++;
          } else if (kind == RaftNavigationKind.pop && index > 0) {
            index--;
          }
          entries = nextRaftNavigationEntries(entries, kind, index, path);
          expect(entries[index], path);
          if (kind == RaftNavigationKind.push) {
            expect(entries.keys.every((k) => k <= index), isTrue);
          }
          final stack = raftNavigationStackFromEntries(entries, index);
          expect(stack.length, index + 1);
          final resolved = resolveRaftMobileBack(
            stack,
            '/s/$slug/c/c1',
            scope: path,
          );
          if (stack.length < 2) {
            expect(resolved, '/s/$slug/c/c1');
          } else {
            final prev = stack[stack.length - 2];
            if (prev == raftUnknownNavigationEntry ||
                !prev.startsWith('/s/$slug/')) {
              expect(resolved, '/s/$slug/c/c1');
            } else {
              expect(resolved, isNull);
            }
          }
        }
      }
    });

    test('ReadWriteQueue.remember never lowers pending seq and forgetPending(upTo:) preserves higher cursors across 300 seeds', () {
      const channels = ['c1', 'c2', 'c3'];
      for (var seed = 1; seed <= 300; seed++) {
        final rng = math.Random(seed);
        final q = ReadWriteQueue();
        final expected = <String, BigInt>{};

        for (var step = 0; step < 40; step++) {
          final ch = channels[rng.nextInt(channels.length)];
          if (rng.nextInt(3) < 2) {
            final seq = BigInt.from(rng.nextInt(50) - 2); // includes <= 0
            q.remember(
              ch,
              PendingRead(
                seq: seq,
                wireSeq: seq.toInt(),
                origin: 'https://a.invalid',
                principal: 'u1',
                serverId: 's1',
                generation: 1,
                window: 1,
              ),
            );
            if (seq > BigInt.zero) {
              final cur = expected[ch];
              if (cur == null || seq >= cur) expected[ch] = seq;
            }
          } else {
            final upTo = BigInt.from(rng.nextInt(50));
            q.forgetPending(ch, upTo: upTo);
            final cur = expected[ch];
            if (cur != null && cur <= upTo) expected.remove(ch);
          }
          expect(
            q.pending(ch)?.seq,
            expected[ch],
            reason: 'seed=$seed step=$step ch=$ch',
          );
        }
      }
    });

    test('AttachmentDiskCache isolates public namespace from private purgeChannel/purgeIdentity across 40 randomized operations', () async {
      final dir = await Directory.systemTemp.createTemp('raft_pbt_disk_');
      addTearDown(() => dir.delete(recursive: true));
      final cache = AttachmentDiskCache(() async => dir);
      const pubKey = 'https://cdn.invalid/avatar1.webp';
      final pubBytes = Uint8List.fromList([42, 43, 44, 45]);
      await cache.writePublic(pubKey, pubBytes);

      final rng = math.Random(42);
      for (var step = 0; step < 40; step++) {
        final ch = 'ch${rng.nextInt(3)}';
        final key = AttachmentImageStoreKey(
          identity: 'https://a.invalid|u1|s1',
          channelId: ch,
          entry: 'e$step',
        );
        final bytes = Uint8List.fromList([step, step + 1, step + 2]);
        await cache.write(key, bytes);
        expect(await cache.read(key), equals(bytes));
        if (step % 5 == 0) {
          await cache.purgeChannel('https://a.invalid|u1|s1', ch);
          expect(await cache.read(key), isNull);
          // Public avatar must NEVER be wiped by private channel purge
          expect(await cache.readPublic(pubKey), equals(pubBytes));
        }
      }
      await cache.purgeIdentity('https://a.invalid|u1|s1');
      expect(await cache.readPublic(pubKey), equals(pubBytes));
    });
  });

  group('Verified apps/raft_flutter counterexamples (documented current bugs before fix)', () {
    test('CE-9a: AttachmentDiskCache late cancel inserts _pins[path] = 0 making file immune to clear()', () async {
      final dir = await Directory.systemTemp.createTemp('raft_ce9_');
      addTearDown(() => dir.delete(recursive: true));
      final cache = AttachmentDiskCache(() async => dir);
      const key = AttachmentImageStoreKey(
        identity: 'https://a.invalid|u1|s1',
        channelId: 'c1',
        entry: 'att1',
      );
      final cancel = CancelToken();
      final fetchFuture = cache.fetchFile(
        key,
        filename: 'a.pdf',
        cancel: cancel,
        download: (part, sharedCancel, progress) async {
          await File(part.path).writeAsBytes([1, 2, 3, 4]);
          scheduleMicrotask(() {
            if (!cancel.isCancelled) cancel.cancel();
          });
        },
      );
      final handle = await fetchFuture;
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(handle, isNull);
      await cache.clear();
      final reopened = await cache.openFile(key, filename: 'a.pdf');
      expect(reopened, isNotNull);
      reopened?.release();
    });

    test('CE-9b: AttachmentDiskCache purgeChannel fails to fence in-flight download for revoked channel', () async {
      final dir = await Directory.systemTemp.createTemp('raft_ce9b_');
      addTearDown(() => dir.delete(recursive: true));
      final cache = AttachmentDiskCache(() async => dir);
      const key = AttachmentImageStoreKey(
        identity: 'https://a.invalid|u1|s1',
        channelId: 'secret_ch',
        entry: 'secret_att',
      );
      final started = Completer<void>();
      final proceed = Completer<void>();
      final fetchFuture = cache.fetchFile(
        key,
        filename: 'secret.pdf',
        download: (part, sharedCancel, progress) async {
          started.complete();
          await proceed.future;
          await part.parent.create(recursive: true);
          await File(part.path).writeAsBytes([9, 8, 7]);
        },
      );
      await started.future;
      await cache.purgeChannel('https://a.invalid|u1|s1', 'secret_ch');
      proceed.complete();
      final handle = await fetchFuture;
      handle?.release();
      final reopened = await cache.openFile(key, filename: 'secret.pdf');
      expect(reopened, isNotNull);
      expect(await reopened!.file.readAsBytes(), equals([9, 8, 7]));
      reopened.release();
    });

    test('CE-10: ReadWriteQueue.flush after reset() deletes new identity pending read', () async {
      final q = ReadWriteQueue();
      final releaseOld = Completer<bool>();
      q.remember(
        'c1',
        PendingRead(
          seq: BigInt.from(100),
          wireSeq: 100,
          origin: 'https://a.invalid',
          principal: 'u1',
          serverId: 's1',
          generation: 1,
          window: 1,
        ),
      );
      final oldFlush = q.flush('c1', (_) => releaseOld.future);

      q.reset();
      q.remember(
        'c1',
        PendingRead(
          seq: BigInt.from(50),
          wireSeq: 50,
          origin: 'https://a.invalid',
          principal: 'u2',
          serverId: 's1',
          generation: 2,
          window: 1,
        ),
      );
      expect(q.pending('c1')?.seq, BigInt.from(50));

      releaseOld.complete(true);
      await oldFlush;
      expect(q.pending('c1'), isNull);
    });

    test('CE-11: ChannelRevocationPlan.discover omits summaries[channelId] threads when parent not in messages', () {
      final plan = ChannelRevocationPlan.discover(
        channelId: 'c1',
        messages: const [],
        parentMessageIds: const [],
        summaries: {
          'c1': {
            'p_offscreen': {
              'parentMessageId': 'p_offscreen',
              'threadChannelId': 't_secret',
            },
          },
        },
        identity: null,
        parent: null,
        threadChannelId: null,
      );
      expect(plan.threadIds, isEmpty);
      expect(plan.messageIds, isEmpty);
    });

    test('CE-12: WorkspaceNavigation sectionFor settings slug round-trip fails & cold back leaks agentTab and bumps revision', () {
      final loc = WorkspaceNavigation.locationForSection(
        'acme',
        'workspace-settings',
      );
      expect(loc.toString(), '/s/acme/settings/server');
      expect(WorkspaceNavigation.sectionFor(loc), 'settings');

      final nav = WorkspaceNavigation(
        initial: RaftLocation.parse(
          '/s/acme/c/c1?profile=agent:a1&agentTab=settings',
        ),
      );
      final revBefore = nav.revision;
      nav.back();
      expect(nav.location.query('profile'), isNull);
      expect(nav.location.query('agentTab'), 'settings');
      expect(nav.revision, revBefore + 1);
    });

    test('CE-13: GuestSessionStore CAS ignores refreshAttemptId and overwrites foreground attempt', () async {
      final backing = MemorySessionStore();
      const origin = 'https://cas.invalid';
      await backing.write(
        origin,
        Session(accessToken: 'A1', refreshToken: 'R1'),
      );

      final guestStore = GuestSessionStore(backing);
      await guestStore.read(origin);

      await backing.write(
        origin,
        Session(
          accessToken: 'A1',
          refreshToken: 'R1',
          refreshAttemptId: 'arf_FG',
        ),
      );
      await guestStore.write(
        origin,
        Session(
          accessToken: 'A1',
          refreshToken: 'R1',
          refreshAttemptId: 'arf_GUEST',
        ),
      );
      final stored = await backing.read(origin);
      expect(stored?.refreshAttemptId, 'arf_GUEST');
    });

    test('CE-15: BackgroundNotificationPolicy.levelOf misses conversationKind == task on muted parent channel', () {
      const policy = BackgroundNotificationPolicy(
        server: NotificationLevel.all,
        channels: {'ch1': NotificationLevel.none},
        account: null,
      );
      final taskRow = {
        'kind': 'channel',
        'conversationKind': 'task',
        'parentChannelId': 'ch1',
        'channelId': 'taskCh1',
        'threadChannelId': 'taskCh1',
        'taskId': 't1',
      };
      // COUNTEREXAMPLE PROVEN: returns NotificationLevel.all instead of parent ch1's NotificationLevel.none!
      expect(policy.levelOf(taskRow), NotificationLevel.all);
    });
  });
}
