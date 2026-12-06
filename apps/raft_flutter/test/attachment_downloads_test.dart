// #398: resumable attachment downloads (data layer).
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart' show RaftApiException;
import 'package:raft_flutter/data/attachment_downloads.dart';
import 'package:raft_flutter/data/attachment_image_repository.dart';

/// Answers with [respond] per request; records the Range headers.
class _Host {
  _Host._(this.server);
  final HttpServer server;
  final ranges = <String?>[];
  late Future<void> Function(HttpRequest request, int index) respond;

  static Future<_Host> start() async {
    final host = _Host._(
      await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    );
    host.server.listen((request) async {
      host.ranges.add(request.headers.value('range'));
      await host.respond(request, host.ranges.length - 1);
    });
    return host;
  }

  String get url => 'http://127.0.0.1:${server.port}/blob';
}

final _body = Uint8List.fromList([for (var i = 0; i < 4000; i++) i % 253]);

Future<void> _whole(HttpRequest request, {int status = 200}) async {
  request.response
    ..statusCode = status
    ..headers.set('etag', '"e1"')
    ..contentLength = _body.length
    ..add(_body);
  await request.response.close();
}

Future<void> _from(HttpRequest request, int start, {int? claimed}) async {
  request.response
    ..statusCode = 206
    ..headers.set('etag', '"e1"')
    ..headers.set(
      'content-range',
      'bytes ${claimed ?? start}-${_body.length - 1}/${_body.length}',
    )
    ..contentLength = _body.length - start
    ..add(_body.sublist(start));
  await request.response.close();
}

void main() {
  late _Host host;
  late Directory folder;
  late File partial;
  final dio = Dio();
  const noWait = [Duration.zero, Duration.zero, Duration.zero];
  setUpAll(() => HttpOverrides.global = null);

  setUp(() async {
    host = await _Host.start();
    folder = await Directory.systemTemp.createTemp('raft-dl398-unit');
    partial = File('${folder.path}/a.bin.raft-resume');
  });
  tearDown(() async {
    await host.server.close(force: true);
    await folder.delete(recursive: true);
  });

  /// A partial an earlier run (or app start) left: [bytes] of the body and
  /// the validators it was fetched with.
  Future<void> leave(int bytes) async {
    await partial.writeAsBytes(_body.sublist(0, bytes));
    await File(
      '${partial.path}.json',
    ).writeAsString(jsonEncode({'total': _body.length, 'validator': '"e1"'}));
  }

  Future<void> run({List<Duration> delays = noWait, CancelToken? cancel}) =>
      resumeAttachmentDownload(
        open: signedAttachmentOpen(
          ({required refresh}) async => host.url,
          dio: dio,
        ),
        partial: partial,
        cancel: cancel ?? CancelToken(),
        onProgress: (_, _) {},
        retryDelays: delays,
      );

  test(
    'a partial left by an earlier run resumes with Range and If-Range',
    () async {
      await leave(1500);
      host.respond = (request, _) async {
        expect(request.headers.value('if-range'), '"e1"');
        await _from(request, 1500);
      };
      await run();
      expect(host.ranges, ['bytes=1500-']);
      expect(await partial.readAsBytes(), _body);
      expect(File('${partial.path}.json').existsSync(), isFalse);
    },
  );

  test(
    'a server that ignores Range (200) restarts cleanly from byte 0',
    () async {
      await leave(1500);
      host.respond = (request, _) => _whole(request);
      await run();
      expect(host.ranges, ['bytes=1500-']);
      expect(await partial.readAsBytes(), _body);
    },
  );

  test('a 206 that does not continue the held bytes starts over', () async {
    await leave(1500);
    host.respond = (request, index) =>
        index == 0 ? _from(request, 1500, claimed: 1000) : _whole(request);
    await run();
    expect(host.ranges, ['bytes=1500-', null]);
    expect(await partial.readAsBytes(), _body);
  });

  test('416 discards the held bytes and starts over', () async {
    await leave(1500);
    host.respond = (request, index) async {
      if (index == 0) {
        request.response
          ..statusCode = 416
          ..headers.set('content-range', 'bytes */${_body.length}');
        await request.response.close();
        return;
      }
      await _whole(request);
    };
    await run();
    expect(host.ranges, ['bytes=1500-', null]);
    expect(await partial.readAsBytes(), _body);
  });

  test(
    'a lapsed signature (403) signs again; a missing file (404) fails',
    () async {
      var signed = 0;
      host.respond = (request, index) async {
        if (index == 0) {
          request.response.statusCode = 403;
          await request.response.close();
          return;
        }
        await _whole(request);
      };
      await resumeAttachmentDownload(
        open: signedAttachmentOpen(({required refresh}) async {
          signed++;
          if (signed > 1) expect(refresh, isTrue);
          return host.url;
        }, dio: dio),
        resigns: true,
        partial: partial,
        cancel: CancelToken(),
        onProgress: (_, _) {},
        retryDelays: noWait,
      );
      expect(signed, 2);
      expect(await partial.readAsBytes(), _body);

      host.ranges.clear();
      await partial.delete();
      host.respond = (request, _) async {
        request.response.statusCode = 404;
        await request.response.close();
      };
      await expectLater(run(), throwsA(isA<DioException>()));
      expect(host.ranges, hasLength(1), reason: 'no retry of a 404');
    },
  );

  test('cancel stops it and keeps the bytes so far', () async {
    final cancel = CancelToken();
    final gate = Completer<void>();
    host.respond = (request, _) async {
      request.response
        // The first part must reach the client before the gate opens.
        ..bufferOutput = false
        ..headers.set('etag', '"e1"')
        ..contentLength = _body.length
        ..add(_body.sublist(0, 1000));
      await request.response.flush();
      await gate.future;
      request.response.add(_body.sublist(1000));
      await request.response.close();
    };
    var received = 0;
    final running = resumeAttachmentDownload(
      open: signedAttachmentOpen(
        ({required refresh}) async => host.url,
        dio: dio,
      ),
      partial: partial,
      cancel: cancel,
      onProgress: (bytes, _) => received = bytes,
      retryDelays: noWait,
    );
    while (received < 1000) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    cancel.cancel();
    await expectLater(running, throwsA(isA<AttachmentDownloadCancelled>()));
    gate.complete();
    expect(await partial.length(), 1000);
    expect(File('${partial.path}.json').existsSync(), isTrue);
  });

  test(
    'a staged save keeps its bytes when stopped; the next one resumes',
    () async {
      final gate = Completer<void>();
      host.respond = (request, index) async {
        if (index > 0) return _from(request, 1000);
        request.response
          ..bufferOutput = false
          ..headers.set('etag', '"e1"')
          ..contentLength = _body.length
          ..add(_body.sublist(0, 1000));
        await request.response.flush();
        await gate.future;
        request.response.add(_body.sublist(1000));
        await request.response.close();
      };
      final downloads = AttachmentDownloads(retryDelays: noWait);
      addTearDown(downloads.dispose);
      AttachmentDownload start() => downloads.stage(
        scope: 'visitor',
        id: 'a',
        partial: partial,
        open: signedAttachmentOpen(
          ({required refresh}) async => host.url,
          dio: dio,
        ),
      );
      final first = start();
      expect(identical(downloads.of('visitor', 'a'), first), isTrue);
      expect(identical(start(), first), isTrue, reason: 'asking again joins');
      while (!await partial.exists() || await partial.length() < 1000) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      first.cancel();
      await expectLater(
        first.done,
        throwsA(isA<AttachmentDownloadCancelled>()),
      );
      gate.complete();
      expect(await partial.length(), 1000);

      final second = start();
      await second.done;
      expect(host.ranges, [null, 'bytes=1000-']);
      expect(await partial.readAsBytes(), _body);
      expect(downloads.of('visitor', 'a'), isNull);
    },
  );

  test('an API client that throws 416 starts over too', () async {
    await leave(1500);
    var calls = 0;
    await resumeAttachmentDownload(
      open: (headers, cancel, {required refresh}) async {
        if (calls++ == 0) {
          expect(headers['range'], 'bytes=1500-');
          throw const RaftApiException('Range Not Satisfiable', status: 416);
        }
        expect(headers, isEmpty);
        return ResponseBody.fromBytes(
          _body,
          200,
          headers: {
            'content-length': ['${_body.length}'],
          },
        );
      },
      partial: partial,
      cancel: CancelToken(),
      onProgress: (_, _) {},
      retryDelays: noWait,
    );
    expect(calls, 2);
    expect(await partial.readAsBytes(), _body);
  });

  test(
    'the cache keeps a fresh partial across a restart, not a stale one',
    () async {
      final root = await Directory.systemTemp.createTemp('raft-dl398-cache');
      addTearDown(() => root.delete(recursive: true));
      final key = AttachmentImageStoreKey(
        identity: AttachmentImageKey.identityOf('https://x.invalid', 'u', 's'),
        channelId: 'c1',
        entry: '["a","rev","file"]',
      );
      final first = AttachmentDiskCache(() async => root);
      final fresh = (await first.partialFile(key, filename: 'a.bin'))!;
      await fresh.writeAsBytes(_body.sublist(0, 100));
      final staleKey = AttachmentImageStoreKey(
        identity: key.identity,
        channelId: 'c1',
        entry: '["b","rev","file"]',
      );
      final stale = (await first.partialFile(staleKey, filename: 'b.bin'))!;
      await stale.writeAsBytes(_body.sublist(0, 100));
      await stale.setLastModified(
        DateTime.now().subtract(
          AttachmentDiskCache.resumeMaxAge + const Duration(days: 1),
        ),
      );
      final restarted = AttachmentDiskCache(() async => root);
      expect(await restarted.entryCount(), 0, reason: 'never an entry');
      expect(fresh.existsSync(), isTrue);
      expect(stale.existsSync(), isFalse);
    },
  );

  test(
    'a retry right after Cancel starts again, not the cancelled one',
    () async {
      final gate = Completer<void>();
      host.respond = (request, index) async {
        if (index > 0) return _from(request, 1000);
        request.response
          ..bufferOutput = false
          ..headers.set('etag', '"e1"')
          ..contentLength = _body.length
          ..add(_body.sublist(0, 1000));
        await request.response.flush();
        await gate.future;
        request.response.add(_body.sublist(1000));
        await request.response.close();
      };
      final downloads = AttachmentDownloads(retryDelays: noWait);
      addTearDown(downloads.dispose);
      AttachmentDownload start() => downloads.stage(
        scope: 'visitor',
        id: 'a',
        partial: partial,
        open: signedAttachmentOpen(
          ({required refresh}) async => host.url,
          dio: dio,
        ),
      );
      final first = start();
      while (!await partial.exists() || await partial.length() < 1000) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      first.cancel();
      // Still winding down: it is not a running download any more.
      expect(downloads.of('visitor', 'a'), isNull);
      final second = start();
      expect(identical(second, first), isFalse, reason: 'a new download');
      expect(identical(downloads.of('visitor', 'a'), second), isTrue);
      await expectLater(
        first.done,
        throwsA(isA<AttachmentDownloadCancelled>()),
      );
      gate.complete();
      await second.done;
      expect(host.ranges, [null, 'bytes=1000-']);
      expect(await partial.readAsBytes(), _body);
    },
  );

  test('a redirect the client does not follow fails at once', () async {
    host.respond = (request, _) async {
      request.response
        ..statusCode = 302
        ..headers.set('location', 'http://127.0.0.1:9/elsewhere');
      await request.response.close();
    };
    final noFollow = Dio()..options.followRedirects = false;
    addTearDown(noFollow.close);
    await expectLater(
      resumeAttachmentDownload(
        open: signedAttachmentOpen(
          ({required refresh}) async => host.url,
          dio: noFollow,
        ),
        partial: partial,
        cancel: CancelToken(),
        onProgress: (_, _) {},
        retryDelays: List.filled(8, Duration.zero),
      ),
      throwsA(isA<DioException>()),
    );
    expect(host.ranges, hasLength(1), reason: 'no retry of a redirect');
  });

  test(
    'a refusal (401/403) is final unless the signer signs again, at most twice',
    () async {
      host.respond = (request, _) async {
        request.response.statusCode = 403;
        await request.response.close();
      };
      Future<void> refused({required bool resigns}) => resumeAttachmentDownload(
        open: signedAttachmentOpen(
          ({required refresh}) async => host.url,
          dio: dio,
        ),
        resigns: resigns,
        partial: partial,
        cancel: CancelToken(),
        onProgress: (_, _) {},
        retryDelays: List.filled(8, Duration.zero),
      );
      await expectLater(refused(resigns: false), throwsA(isA<DioException>()));
      expect(host.ranges, hasLength(1), reason: 'a fixed address: no retry');
      host.ranges.clear();
      await expectLater(refused(resigns: true), throwsA(isA<DioException>()));
      expect(host.ranges, hasLength(3), reason: 'signed again twice, no more');
    },
  );

  for (final claim in ['bytes 1000-1999/*', 'bytes 1000-4999/4000']) {
    test('a 206 of "$claim" does not finish a short file', () async {
      await partial.writeAsBytes(_body.sublist(0, 1000));
      await File('${partial.path}.json')
          .writeAsString(jsonEncode({'total': null, 'validator': '"e1"'}));
      host.respond = (request, index) async {
        if (index > 0) return _whole(request);
        request.response
          ..statusCode = 206
          ..headers.set('etag', '"e1"')
          ..headers.set('content-range', claim)
          ..contentLength = 1000
          ..add(_body.sublist(1000, 2000));
        await request.response.close();
      };
      await run();
      expect(host.ranges, ['bytes=1000-', null]);
      expect(await partial.readAsBytes(), _body);
    });
  }

  test(
    'a 206 that sends fewer bytes than its range resumes after them',
    () async {
      await leave(1000);
      host.respond = (request, index) async {
        if (index > 0) return _from(request, 2000);
        request.response
          ..statusCode = 206
          ..headers.set('etag', '"e1"')
          ..headers.set('content-range', 'bytes 1000-1999/${_body.length}')
          ..contentLength = 1000
          ..add(_body.sublist(1000, 2000));
        await request.response.close();
      };
      await run();
      expect(host.ranges, ['bytes=1000-', 'bytes=2000-']);
      expect(await partial.readAsBytes(), _body);
    },
  );

  test('a partial that holds every byte finishes without a request', () async {
    await leave(_body.length);
    host.respond = (request, _) => _whole(request);
    await run();
    expect(host.ranges, isEmpty);
    expect(await partial.readAsBytes(), _body);
    expect(File('${partial.path}.json').existsSync(), isFalse);
  });

  test('a cached file named like a partial stays in the cache', () async {
    final root = await Directory.systemTemp.createTemp('raft-dl398-cache');
    addTearDown(() => root.delete(recursive: true));
    final key = AttachmentImageStoreKey(
      identity: AttachmentImageKey.identityOf('https://x.invalid', 'u', 's'),
      channelId: 'c1',
      entry: '["n","rev","file"]',
    );
    final first = AttachmentDiskCache(() async => root);
    final held = await first.fetchFile(
      key,
      filename: 'notes.raft-resume.txt',
      download: (destination, _, _) => destination.writeAsBytes([1, 2, 3]),
    );
    held!.release();
    expect(await first.entryCount(), 1);
    final restarted = AttachmentDiskCache(() async => root);
    expect(await restarted.entryCount(), 1, reason: 'not taken for a partial');
  });
}
