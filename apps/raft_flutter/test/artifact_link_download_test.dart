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

  Future<void> start({int? holdAfter, int? cutAfter}) async {
    storage = await RangeStorage.start(_length)
      ..holdAfter = holdAfter
      ..cutAfter = cutAfter;
    root = await Directory.systemTemp.createTemp('raft-artifact-link-');
    final staging = await Directory('${root.path}/staging').create();
    destination = File('${root.path}/report.bin');
    downloads = AttachmentDownloads(retryDelays: const [Duration.zero]);
    controller = ArtifactDownloadController(
      origin: Uri.parse(storage.url('')),
      downloads: downloads,
      files: (dio) => AttachmentFiles(
        dio: dio,
        pickDestination: (_, _) async {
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
}
