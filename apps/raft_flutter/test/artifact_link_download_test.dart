// #398: an artifact link's download (the legacy in-app viewer) is not the
// viewer's when the app's downloads hold it: closing the viewer does not stop
// the save, and a cut connection continues from the last byte with Range.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/attachment_downloads.dart';
import 'package:raft_flutter/features/artifact_download_controller.dart';
import 'package:raft_flutter/platform/artifact_download_bridge.dart';
import 'package:raft_flutter/platform/attachment_files.dart';

import 'support/range_storage.dart';

const _length = 64 * 1024;

Future<void> _until(bool Function() condition, String reason) async {
  final deadline = DateTime.now().add(const Duration(seconds: 6));
  while (!condition() && DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(condition(), isTrue, reason: reason);
}

void main() {
  setUpAll(() => HttpOverrides.global = null);

  late RangeStorage storage;
  late Directory root;
  late AttachmentDownloads downloads;
  late ArtifactDownloadController controller;
  late File destination;
  var picked = 0;

  /// The viewer's controller for [origin], saving through [downloads] into
  /// [root].
  ArtifactDownloadController mount(Uri origin) {
    final staging = Directory('${root.path}/staging')..createSync();
    destination = File('${root.path}/report.bin');
    return ArtifactDownloadController(
      origin: origin,
      downloads: downloads,
      files: (dio) => AttachmentFiles(
        dio: dio,
        pickDestination: (_, _) async {
          picked++;
          await destination.create(); // ACTION_CREATE_DOCUMENT creates it.
          return destination.path;
        },
        stagingDirectory: () async => staging,
        discardIncompleteDestination: true,
        discardDestination: (path) async {
          final file = File(path);
          if (await file.exists()) await file.delete();
        },
        androidSave: false,
      ),
    );
  }

  Future<void> start({int? holdAfter, int? cutAfter}) async {
    storage = await RangeStorage.start(_length)
      ..holdAfter = holdAfter
      ..cutAfter = cutAfter;
    root = await Directory.systemTemp.createTemp('raft-artifact-link-');
    downloads = AttachmentDownloads(retryDelays: const [Duration.zero]);
    controller = mount(Uri.parse(storage.url('')));
    addTearDown(() async {
      controller.dispose();
      downloads.dispose();
      await storage.close();
      await root.delete(recursive: true);
    });
  }

  ArtifactDownloadRequest request() => ArtifactDownloadRequest(
    url: storage.url('/report.bin'),
    filename: 'report.bin',
    mimeType: 'application/octet-stream',
    cookie: 'fixture_artifact=memory-only',
  );

  test('closing the viewer does not stop the save', () async {
    await start(holdAfter: _length ~/ 4);
    controller.receive(request());
    await _until(() => storage.ranges.isNotEmpty, 'the transfer started');
    controller.retire();
    storage.release();
    await _until(
      () =>
          destination.existsSync() &&
          destination.lengthSync() == storage.body.length,
      'the save finished after the viewer closed',
    );
    expect(await destination.readAsBytes(), storage.body);
  });

  test('a cut connection continues from the last byte with Range', () async {
    const cut = 20000;
    await start(cutAfter: cut);
    controller.receive(request());
    await _until(
      () => controller.status == ArtifactDownloadStatus.saved,
      'the save finished',
    );
    expect(storage.ranges, [null, 'bytes=$cut-']);
    expect(await destination.readAsBytes(), storage.body);
  });

  for (final (name, status) in [
    ('a redirect to another origin', 302),
    ('a refusal', 403),
  ]) {
    test('$name fails at once, not after every retry', () async {
      final elsewhere = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final source = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final hits = <String>[];
      elsewhere.listen((request) async {
        hits.add('elsewhere');
        await request.response.close();
      });
      source.listen((request) async {
        hits.add(request.uri.path);
        request.response.statusCode = status;
        if (status == 302) {
          request.response.headers.set(
            'location',
            'http://127.0.0.1:${elsewhere.port}/report.bin',
          );
        }
        await request.response.close();
      });
      root = await Directory.systemTemp.createTemp('raft-artifact-link-');
      downloads = AttachmentDownloads(
        retryDelays: List.filled(8, Duration.zero),
      );
      controller = mount(Uri.parse('http://127.0.0.1:${source.port}'));
      addTearDown(() async {
        controller.dispose();
        downloads.dispose();
        await source.close(force: true);
        await elsewhere.close(force: true);
        await root.delete(recursive: true);
      });
      controller.receive(
        ArtifactDownloadRequest(
          url: 'http://127.0.0.1:${source.port}/report.bin',
          filename: 'report.bin',
          mimeType: 'application/octet-stream',
          cookie: 'fixture_artifact=memory-only',
        ),
      );
      await _until(
        () => controller.status == ArtifactDownloadStatus.failed,
        'the save failed',
      );
      expect(hits, ['/report.bin'], reason: 'one request, no retries');
      expect(controller.unsupportedOrigin, status == 302);
    });
  }

  test(
    'a second viewer saving the same link does not start a second save',
    () async {
      await start(holdAfter: _length ~/ 4);
      picked = 0;
      final other = mount(Uri.parse(storage.url('')));
      addTearDown(other.dispose);
      controller.receive(request());
      await _until(() => storage.ranges.isNotEmpty, 'the first save started');
      other.receive(request());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(picked, 1, reason: 'no second picker');
      expect(other.status, isNot(ArtifactDownloadStatus.saving));
      storage.release();
      await _until(
        () => controller.status == ArtifactDownloadStatus.saved,
        'the first save finished',
      );
      expect(other.status, isNot(ArtifactDownloadStatus.failed));
      expect(await destination.readAsBytes(), storage.body);
    },
  );
}
