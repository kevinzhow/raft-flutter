// #398: a public page's attachment download behaves like a member one: no
// modal or full-screen state, it keeps going when the message leaves the
// screen, shows its progress again on return, and resumes a cut connection
// from the last byte with a Range request.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/attachment_downloads.dart';
import 'package:raft_flutter/features/download_notices.dart';
import 'package:raft_flutter/features/public_attachments.dart';
import 'package:raft_flutter/platform/attachment_files.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/range_storage.dart';

const _length = 64 * 1024;
const _zip = PublicAttachment(
  id: 'pa-1',
  filename: 'bundle.zip',
  mimeType: 'application/zip',
  sizeBytes: _length,
);

class _Pushes extends NavigatorObserver {
  final routes = <Route<dynamic>>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) routes.add(route);
  }
}

class _Rig {
  _Rig(this.storage, this.saved);
  final RangeStorage storage;
  final Directory saved;
  final message = ValueNotifier<bool>(true);
  final pushes = _Pushes();
  File get destination => File('${saved.path}/${_zip.filename}');
}

/// The app's owner of downloads no workspace holds (the app root's).
Widget _appScope(AttachmentDownloads downloads, Widget child) =>
    AttachmentDownloadsScope(downloads: downloads, child: child);

Future<_Rig> _mount(
  WidgetTester tester, {
  Size size = const Size(390, 800),
  int? holdAfter,
  int? cutAfter,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final setup = await tester.runAsync(() async {
    final storage = await RangeStorage.start(_length)
      ..holdAfter = holdAfter
      ..cutAfter = cutAfter;
    final saved = await Directory.systemTemp.createTemp('raft-dl398-saved');
    final staging = await Directory.systemTemp.createTemp('raft-dl398-stage');
    return (storage, saved, staging);
  });
  final (storage, saved, staging) = setup!;
  final rig = _Rig(storage, saved);
  final downloads = AttachmentDownloads(
    retryDelays: const [Duration.zero, Duration.zero],
  );
  final files = AttachmentFiles(
    pickDestination: (name, _) async => '${saved.path}/$name',
    stagingDirectory: () async => staging,
    androidSave: false,
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    rig.message.dispose();
    downloads.dispose();
    await tester.runAsync(() async {
      await storage.close();
      for (final d in [saved, staging]) {
        if (await d.exists()) await d.delete(recursive: true);
      }
    });
  });
  final urls = PublicAttachmentUrls(api: storage.url(''), slug: 'open-server');
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme(dark: false),
      navigatorObservers: [rig.pushes],
      builder: (context, child) =>
          RaftToastHost(child: _appScope(downloads, child!)),
      home: Scaffold(
        body: ValueListenableBuilder<bool>(
          valueListenable: rig.message,
          builder: (_, shown, _) => SingleChildScrollView(
            child: shown
                ? PublicAttachments(
                    attachments: const [_zip],
                    urls: urls,
                    files: files,
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    ),
  );
  return rig;
}

/// Pumps, giving real socket and file I/O turns, until [done] or ~4 s.
Future<void> _settle(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 160 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 30));
  }
}

bool _shown(String text) => find.text(text).evaluate().isNotEmpty;

Finder get _cardBar => find.descendant(
  of: find.byType(RaftAttachmentCard),
  matching: find.byType(RaftProgressBar),
);

double? _cardProgress(WidgetTester tester) => _cardBar.evaluate().isEmpty
    ? null
    : tester.widget<RaftProgressBar>(_cardBar.first).value;

void _testWidgets(String name, Future<void> Function(WidgetTester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      // Toast timers, and the storage client's 60 s idle-connection timer.
      await tester.pump(const Duration(seconds: 61));
    });

void main() {
  setUpAll(() => HttpOverrides.global = null);

  _testWidgets('a public download shows progress in a toast with no modal '
      'state, and saves after the message left the screen', (tester) async {
    final rig = await _mount(tester, holdAfter: _length ~/ 4);
    await tester.tap(find.byType(RaftAttachmentCard));
    await tester.pump();
    await _settle(tester, () => _shown('Downloading bundle.zip'));
    expect(_shown('Downloading bundle.zip'), isTrue);
    expect(rig.pushes.routes, isEmpty, reason: 'nothing covers the page');
    expect(find.byType(RaftAlertDialog), findsNothing);
    expect(find.byType(RaftFileTransferPanel), findsNothing);

    rig.message.value = false;
    await tester.pump();
    expect(find.byType(PublicAttachments), findsNothing);
    rig.storage.release();
    await _settle(tester, () => _shown('Saved bundle.zip'));
    expect(_shown('Saved bundle.zip'), isTrue);
    final bytes = await tester.runAsync(rig.destination.readAsBytes);
    expect(bytes, rig.storage.body);
  });

  _testWidgets('the public card shown again shows the running download', (
    tester,
  ) async {
    final rig = await _mount(tester, holdAfter: _length ~/ 2);
    await tester.tap(find.byType(RaftAttachmentCard));
    await tester.pump();
    await _settle(tester, () => (_cardProgress(tester) ?? 0) > 0);
    rig.message.value = false;
    await tester.pump();
    rig.message.value = true;
    await tester.pump();
    await _settle(tester, () => _cardProgress(tester) != null);
    expect(_cardProgress(tester), closeTo(50, .5));
    rig.storage.release();
    await _settle(tester, () => _shown('Saved bundle.zip'));
    expect(_cardProgress(tester), isNull, reason: 'done: the bar goes');
  });

  _testWidgets('a cut public download resumes from the last byte', (
    tester,
  ) async {
    const cut = 20000;
    final rig = await _mount(tester, cutAfter: cut);
    await tester.tap(find.byType(RaftAttachmentCard));
    await tester.pump();
    await _settle(tester, () => _shown('Saved bundle.zip'));
    expect(rig.storage.ranges, [null, 'bytes=$cut-']);
    final bytes = await tester.runAsync(rig.destination.readAsBytes);
    expect(bytes, rig.storage.body);
  });

  test('a second save of the same file while the picker is open does not '
      'start', () async {
    final storage = await RangeStorage.start(_length);
    final saved = await Directory.systemTemp.createTemp('raft-dl398-saved');
    final staging = await Directory.systemTemp.createTemp('raft-dl398-stage');
    final downloads = AttachmentDownloads(retryDelays: const [Duration.zero]);
    addTearDown(() async {
      downloads.dispose();
      await storage.close();
      await saved.delete(recursive: true);
      await staging.delete(recursive: true);
    });
    final picks = <Completer<String?>>[];
    final files = AttachmentFiles(
      pickDestination: (_, _) {
        picks.add(Completer<String?>());
        return picks.last.future;
      },
      stagingDirectory: () async => staging,
      androidSave: false,
    );
    final url = storage.url('/bundle.zip');
    Future<String?> save() => saveThroughDownloads(
      () => null,
      files: files,
      downloads: downloads,
      url: url,
      scope: 'public',
      id: _zip.id,
      filename: _zip.filename,
      mimeType: _zip.mimeType,
      partial: () => files.resumableStaging('public|${_zip.id}'),
      open: signedAttachmentOpen(({required refresh}) async => url),
      authorized: () => true,
    );
    final first = save();
    while (picks.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final second = save();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(picks, hasLength(1), reason: 'no second picker');
    expect(await second, isNull);
    picks.single.complete('${saved.path}/one.zip');
    expect(await first, '${saved.path}/one.zip');
    expect(await File('${saved.path}/one.zip').readAsBytes(), storage.body);
  });
}
