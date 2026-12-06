// #398: an attachment download is not a page's. It shows no full-screen or
// modal state, keeps going when the user leaves, shows the same progress on
// return, resumes a cut connection from the last byte with a Range request,
// and stops without writing when the account or server changes.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/attachment_image_repository.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/attachment_view.dart';
import 'package:raft_flutter/platform/attachment_files.dart';
import 'package:raft_ui/raft_ui.dart';

/// A storage host that serves one body, honours `Range: bytes=N-` (206 with
/// `Content-Range`), can hold the body after [holdAfter] bytes until [release]
/// and can cut the first response after [cutAfter] bytes.
class _Storage {
  _Storage._(this.server);
  final HttpServer server;
  late Uint8List body;
  int? holdAfter, cutAfter;
  Completer<void> gate = Completer<void>();
  final ranges = <String?>[];
  final ifRanges = <String?>[];

  static Future<_Storage> start(int length) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final storage = _Storage._(server)
      ..body = Uint8List.fromList([for (var i = 0; i < length; i++) i % 251]);
    server.listen(storage._serve);
    return storage;
  }

  Future<void> _serve(HttpRequest request) async {
    final range = request.headers.value('range');
    ranges.add(range);
    ifRanges.add(request.headers.value('if-range'));
    final response = request.response;
    var start = 0;
    final match = RegExp(r'^bytes=(\d+)-$').firstMatch(range ?? '');
    if (match != null) start = int.parse(match[1]!);
    response.headers.set('etag', '"v1"');
    response.headers.set('accept-ranges', 'bytes');
    if (start > 0) {
      response.statusCode = 206;
      response.headers.set(
        'content-range',
        'bytes $start-${body.length - 1}/${body.length}',
      );
    }
    response.contentLength = body.length - start;
    final rest = body.sublist(start);
    final cut = ranges.length == 1 ? cutAfter : null;
    if (cut != null) {
      // Headers promise the whole body; the connection dies part way.
      final socket = await response.detachSocket();
      socket.add(rest.sublist(0, cut));
      await socket.flush();
      socket.destroy();
      return;
    }
    final hold = holdAfter;
    if (hold != null && start < hold) {
      response.add(rest.sublist(0, hold - start));
      await response.flush();
      await gate.future;
      response.add(rest.sublist(hold - start));
    } else {
      response.add(rest);
    }
    await response.close();
  }

  void release() {
    if (!gate.isCompleted) gate.complete();
  }

  String url(String path) => 'http://127.0.0.1:${server.port}$path';
  Future<void> close() async {
    release();
    await server.close(force: true);
  }
}

class _Client extends RaftClient {
  _Client(this.storage)
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
      );
  final _Storage storage;
  int signed = 0;
  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    if (path.endsWith('/url')) {
      signed++;
      return {'url': storage.url('/blob/file?sig=$signed')};
    }
    if (path.contains('attachment-preview/enabled')) return {'enabled': true};
    return <String, dynamic>{};
  }
}

class _Pushes extends NavigatorObserver {
  final routes = <Route<dynamic>>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) routes.add(route);
  }
}

class _Rig {
  _Rig(this.storage, this.client, this.w, this.cache, this.saved);
  final _Storage storage;
  final _Client client;
  final WorkspaceController w;
  final AttachmentDiskCache cache;
  final Directory saved;
  final card = ValueNotifier<bool>(true);
  final pushes = _Pushes();
  File destination(String name) => File('${saved.path}/$name');
}

const _length = 64 * 1024;

Future<_Rig> _mount(
  WidgetTester tester, {
  String filename = 'report.zip',
  String mimeType = 'application/zip',
  Size size = const Size(1280, 800),
  double textScale = 1,
  int? holdAfter,
  int? cutAfter,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final setup = await tester.runAsync(() async {
    final storage = await _Storage.start(_length)
      ..holdAfter = holdAfter
      ..cutAfter = cutAfter;
    final root = await Directory.systemTemp.createTemp('raft-dl398-cache');
    final saved = await Directory.systemTemp.createTemp('raft-dl398-saved');
    final staging = await Directory.systemTemp.createTemp('raft-dl398-stage');
    return (storage, root, saved, staging);
  });
  final (storage, root, saved, staging) = setup!;
  final cache = AttachmentDiskCache(() async => root);
  final client = _Client(storage)..user = RaftRecord({'id': 'alice'});
  client.selectServer('server');
  final w = WorkspaceController(client, attachmentImageStore: cache)
    ..server = RaftRecord({'id': 'server', 'role': 'owner'})
    ..channel = RaftChannel({'id': 'channel', 'joined': true});
  w.channels = [w.channel!];
  final rig = _Rig(storage, client, w, cache, saved);
  final files = AttachmentFiles(
    pickDestination: (name, _) async => rig.destination(name).path,
    stagingDirectory: () async => staging,
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    rig.card.dispose();
    w.dispose();
    await tester.runAsync(() async {
      await storage.close();
      await client.dispose();
      for (final d in [root, saved, staging]) {
        if (await d.exists()) await d.delete(recursive: true);
      }
    });
  });
  final metadata = {
    'id': 'att-1',
    'channelId': 'channel',
    'filename': filename,
    'mimeType': mimeType,
    'sizeBytes': _length,
  };
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme(dark: false),
      navigatorObservers: [rig.pushes],
      builder: (context, child) => RaftToastHost(child: child!),
      home: Scaffold(
        body: ValueListenableBuilder<bool>(
          valueListenable: rig.card,
          // The message list scrolls; a tall card at 3.1x does too.
          builder: (_, shown, _) => SingleChildScrollView(
            child: shown
                ? Align(
                    alignment: Alignment.topLeft,
                    child: AttachmentView(
                      controller: w,
                      files: files,
                      metadata: metadata,
                    ),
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

Finder get _cardBar => find.descendant(
  of: find.byType(RaftAttachmentCard),
  matching: find.byType(RaftProgressBar),
);

double? _cardProgress(WidgetTester tester) => _cardBar.evaluate().isEmpty
    ? null
    : tester.widget<RaftProgressBar>(_cardBar.first).value;

Future<void> _tapCard(WidgetTester tester) async {
  await tester.tap(find.byType(RaftAttachmentCard));
  await tester.pump();
}

/// Each test ends with its toasts closed (their own timers).
void _testWidgets(String name, Future<void> Function(WidgetTester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      // Toast timers, and the storage client's 60 s idle-connection timer.
      await tester.pump(const Duration(seconds: 61));
    });

void main() {
  setUpAll(() => HttpOverrides.global = null);

  _testWidgets('a download shows its progress on the card and in a toast, '
      'with no modal or full-screen state', (tester) async {
    final rig = await _mount(tester, holdAfter: _length ~/ 4);
    await _tapCard(tester);
    await _settle(tester, () => (_cardProgress(tester) ?? 0) > 0);
    expect(rig.pushes.routes, isEmpty, reason: 'nothing covers the app');
    expect(find.byType(RaftAlertDialog), findsNothing);
    expect(find.byType(RaftFileTransferPanel), findsNothing);
    expect(
      find.byType(ModalBarrier),
      findsOneWidget,
      reason: 'only the page route\'s own barrier',
    );
    expect(_cardProgress(tester), closeTo(25, .5));
    expect(find.text('Downloading report.zip'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(RaftToastPortal),
        matching: find.text('Cancel'),
      ),
      findsOneWidget,
    );
    rig.storage.release();
    await _settle(
      tester,
      () => find.text('Saved report.zip').evaluate().isNotEmpty,
    );
    expect(find.text('Saved report.zip'), findsOneWidget);
  });

  _testWidgets('the download continues after the page is gone and saves', (
    tester,
  ) async {
    final rig = await _mount(tester, holdAfter: _length ~/ 4);
    await _tapCard(tester);
    await _settle(tester, () => (_cardProgress(tester) ?? 0) > 0);
    rig.card.value = false;
    await tester.pump();
    expect(find.byType(AttachmentView), findsNothing);
    rig.storage.release();
    final file = rig.destination('report.zip');
    await _settle(
      tester,
      () => find.text('Saved report.zip').evaluate().isNotEmpty,
    );
    expect(find.text('Saved report.zip'), findsOneWidget);
    final bytes = await tester.runAsync(file.readAsBytes);
    expect(bytes, rig.storage.body);
  });

  _testWidgets('a card shown again shows the running download\'s progress', (
    tester,
  ) async {
    final rig = await _mount(tester, holdAfter: _length ~/ 2);
    await _tapCard(tester);
    await _settle(tester, () => (_cardProgress(tester) ?? 0) > 0);
    rig.card.value = false;
    await tester.pump();
    rig.card.value = true;
    await tester.pump();
    await _settle(tester, () => _cardProgress(tester) != null);
    expect(_cardProgress(tester), closeTo(50, .5));
    rig.storage.release();
    await _settle(
      tester,
      () => find.text('Saved report.zip').evaluate().isNotEmpty,
    );
    expect(_cardProgress(tester), isNull, reason: 'done: the bar goes');
  });

  _testWidgets('a cut connection resumes from the last byte with Range', (
    tester,
  ) async {
    const cut = 20000;
    final rig = await _mount(tester, cutAfter: cut);
    await _tapCard(tester);
    await _settle(
      tester,
      () => find.text('Saved report.zip').evaluate().isNotEmpty,
    );
    expect(rig.storage.ranges, [null, 'bytes=$cut-']);
    expect(rig.storage.ifRanges.last, '"v1"');
    expect(rig.client.signed, 2, reason: 'a fresh signature for the resume');
    final bytes = await tester.runAsync(
      rig.destination('report.zip').readAsBytes,
    );
    expect(bytes, rig.storage.body);
  });

  _testWidgets('a server switch stops the download without writing', (
    tester,
  ) async {
    final rig = await _mount(tester, holdAfter: _length ~/ 4);
    await _tapCard(tester);
    await _settle(tester, () => (_cardProgress(tester) ?? 0) > 0);
    rig.client.selectServer('other');
    rig.w
      ..server = RaftRecord({'id': 'other', 'role': 'owner'})
      ..notifyListeners();
    await tester.pump();
    rig.storage.release();
    await _settle(tester, () => false);
    expect(
      await tester.runAsync(rig.destination('report.zip').exists),
      isFalse,
    );
    expect(await tester.runAsync(rig.cache.entryCount), 0);
    expect(find.text('Saved report.zip'), findsNothing);
  });

  _testWidgets('a PDF tapped on a phone downloads in place, then opens', (
    tester,
  ) async {
    final rig = await _mount(
      tester,
      filename: 'report.pdf',
      mimeType: 'application/pdf',
      size: const Size(360, 800),
      holdAfter: _length ~/ 4,
    );
    await _tapCard(tester);
    await _settle(tester, () => (_cardProgress(tester) ?? 0) > 0);
    expect(rig.pushes.routes, isEmpty, reason: 'no full-screen download page');
    expect(find.byType(RaftFileTransferPanel), findsNothing);
    expect(find.text('Downloading report.pdf'), findsOneWidget);
    rig.storage.release();
    await _settle(tester, () => rig.pushes.routes.isNotEmpty);
    expect(rig.pushes.routes, hasLength(1), reason: 'the preview opens');
  });

  for (final scale in [1.0, 3.1]) {
    _testWidgets('360x800 at ${scale}x: card progress and toast fit', (
      tester,
    ) async {
      final rig = await _mount(
        tester,
        filename: 'quarterly-report-with-a-long-name-final-v2.zip',
        size: const Size(360, 800),
        textScale: scale,
        holdAfter: _length ~/ 4,
      );
      await _tapCard(tester);
      await _settle(tester, () => (_cardProgress(tester) ?? 0) > 0);
      expect(tester.takeException(), isNull);
      expect(_cardProgress(tester), isNotNull);
      expect(find.textContaining('Downloading quarterly'), findsOneWidget);
      rig.storage.release();
      await _settle(
        tester,
        () => find.textContaining('Saved quarterly').evaluate().isNotEmpty,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
