// The save picker of Artifact downloads in tests (#398): every save lands in
// [folder] under its own name, its bytes come through the download's own
// transfer, and [saved] records (name, type, length).
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/platform/attachment_files.dart';

class ArtifactSaves extends AttachmentFiles {
  ArtifactSaves(this.saved, this.folder)
    : super(
        androidSave: false,
        pickDestination: (name, _) async => '${folder.path}/$name',
        stagingDirectory: () async => folder,
      );
  final List<(String, String, int)> saved;
  final Directory folder;

  @override
  Future<String?> save({
    required String url,
    required String filename,
    required String mimeType,
    required CancelToken cancel,
    required bool Function() authorized,
    required void Function(int, int) onProgress,
    Future<void> Function(File temporary)? transfer,
  }) async {
    final out = File('${folder.path}/$filename');
    await transfer!(out);
    if (!authorized()) return null;
    saved.add((filename, mimeType, await out.length()));
    return out.path;
  }
}

/// Pumps, giving real file I/O turns, until [done] or ~4 s.
Future<void> settleSaves(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 160 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 30));
  }
}
