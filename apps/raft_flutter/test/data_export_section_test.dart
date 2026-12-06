// Settings › Account › Data & privacy (Web v1.45.0 features/settings/account/
// DataExportSection.tsx, dataExport/*; server routes/dataExports.ts): every
// state of one person's export, from "no export yet" to the saved zip. The
// API is faked at the HTTP transport, so the routes, the headers and the
// bodies this app really sends are what the tests see.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/raft_navigation_history.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/account_data_privacy_section.dart';
import 'package:raft_flutter/features/data_export_link.dart';
import 'package:raft_flutter/features/data_export_section.dart'
    show DataExportCard, DataExportLoad, dataExportFiles;
import 'package:raft_flutter/features/server_data_privacy_section.dart'
    show ServerDataPrivacyBody, serverDataExportMount;
import 'package:raft_flutter/platform/attachment_files.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/parity_harness.dart' show loadParityFonts;

typedef _Answer = FutureOr<(int, Object?)> Function(Object? data);

class _Call {
  _Call(this.key, this.data, this.headers);
  final String key;
  final Object? data;
  final Map<String, dynamic> headers;
}

/// `'METHOD /path'` → `(status, body)`, now or later. A `Uint8List` body is
/// sent as a zip, a [ResponseBody] as it is (its own type and stream),
/// anything else as JSON; a status of 400 or more arrives as a refusal.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.routes);
  final Map<String, _Answer> routes;
  final calls = <_Call>[];

  List<_Call> of(String key) => [
    for (final call in calls)
      if (call.key == key) call,
  ];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    final key = '${options.method} ${options.path}';
    calls.add(_Call(key, options.data, options.headers));
    final answer = routes[key];
    final (status, body) = answer == null
        ? (404, {'error': 'Not found', 'code': 'not_found'})
        : await answer(options.data);
    if (body is ResponseBody) return body;
    final headers = {
      Headers.contentTypeHeader: [
        body is Uint8List ? 'application/zip' : 'application/json',
      ],
    };
    // Dio itself turns a status of 400 or more into the refusal, with the
    // body read the way the request asked for (JSON, bytes or a stream).
    return body is Uint8List
        ? ResponseBody.fromBytes(body, status, headers: headers)
        : ResponseBody.fromString(jsonEncode(body), status, headers: headers);
  }

  @override
  void close({bool force = false}) {}
}

class _Client extends RaftClient {
  _Client(this.adapter)
    : super(
        origin: 'https://raft.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = adapter,
      ) {
    user = RaftRecord({'id': 'u-1', 'name': 'dana', 'email': 'dana@raft.test'});
    selectServer('s1');
  }
  final _Adapter adapter;

  @override
  void connect() {}
}

const _exportId = '44444444-4444-4444-8444-444444444444';
const _otherServer = '66666666-6666-4666-8666-666666666666';

Map<String, Object?> _item({
  String id = _exportId,
  String status = 'ready',
  String createdAt = '2026-11-10T10:00:00.000Z',
  String? expiresAt = '2026-11-17T10:00:00.000Z',
  int? sizeBytes = 2048,
  List<Object?> volumes = const [
    {'index': 1, 'sizeBytes': 2048},
  ],
}) => {
  'id': id,
  'kind': 'personal',
  'status': status,
  'createdAt': createdAt,
  'expiresAt': expiresAt,
  'sizeBytes': sizeBytes,
  'volumes': volumes,
  'errorCode': null,
};

Map<String, Object?> _list({
  List<Object?> exports = const [],
  bool available = true,
  String? nextAllowedAt,
  List<String> contextServerIds = const [],
}) => {
  'exports': exports,
  'available': available,
  'nextAllowedAt': nextAllowedAt,
  'contextServerIds': contextServerIds,
};

(WorkspaceController, _Client, _Adapter) _workspace(
  Map<String, _Answer> routes,
) {
  final adapter = _Adapter(routes);
  final client = _Client(adapter);
  final w = WorkspaceController(client);
  final server = RaftRecord({
    'id': 's1',
    'name': 'Fixture',
    'slug': 'fixture',
    'role': 'owner',
  });
  final other = RaftRecord({
    'id': _otherServer,
    'name': 'Side project',
    'slug': 'side',
    'role': 'member',
  });
  w
    ..server = server
    ..servers = [server, other];
  addTearDown(w.dispose);
  return (w, client, adapter);
}

/// The object store behind a signed link: it streams the zip, as Dio's
/// download expects.
class _StoreAdapter implements HttpClientAdapter {
  _StoreAdapter(this.bytes);
  final Uint8List bytes;
  final urls = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    urls.add(options.uri.toString());
    return ResponseBody(
      Stream<Uint8List>.value(bytes),
      200,
      headers: {
        Headers.contentLengthHeader: ['${bytes.length}'],
        Headers.contentTypeHeader: ['application/zip'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// An object store that sends the first bytes of a large zip and then holds
/// the rest, so a test can leave the page while the part is still coming.
class _SlowStoreAdapter implements HttpClientAdapter {
  final body = StreamController<Uint8List>();
  var asked = false, cancelled = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    asked = true;
    unawaited(cancel?.then((_) => cancelled = true));
    body.add(Uint8List.fromList([0x50, 0x4b, 0x03, 0x04]));
    return ResponseBody(
      body.stream,
      200,
      headers: {
        Headers.contentLengthHeader: ['${1 << 30}'],
        Headers.contentTypeHeader: ['application/zip'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// The save path an Android phone takes: the platform channel picks the
/// document and writes it, and is told when a transfer did not finish.
AttachmentFiles _androidFiles({
  required HttpClientAdapter store,
  required Directory staging,
}) => dataExportFiles(
  androidSave: true,
  dio: Dio()..httpClientAdapter = store,
  stagingDirectory: () async => staging,
);

/// A save picker that answers without a dialog, writing real files.
(AttachmentFiles, Directory, List<String>) _files({
  bool cancelled = false,
  HttpClientAdapter? store,

  /// Holds the save picker open, so a test can look at the row while one
  /// part is being saved.
  Future<void>? hold,
}) {
  final dir = Directory.systemTemp.createTempSync('raft-export-test');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });
  final picked = <String>[];
  final files = AttachmentFiles(
    dio: Dio()..httpClientAdapter = store ?? _StoreAdapter(Uint8List(0)),
    stagingDirectory: () async => dir,
    pickDestination: (name, mime) async {
      picked.add('$name|$mime');
      if (hold != null) await hold;
      return cancelled ? null : p.join(dir.path, 'saved-$name');
    },
  );
  return (files, dir, picked);
}

Future<void> _pump(
  WidgetTester t,
  WorkspaceController w, {
  AttachmentFiles? files,
  DateTime Function()? now,
  bool dark = false,
  Key? capture,
  Size size = const Size(1200, 4000),
  double textScale = 1,

  /// False: the page is gone (Settings closed), and any dialog it opened is
  /// left on the navigator.
  bool shown = true,

  /// False while something still animates (a dialog's busy button).
  bool settle = true,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(dark: dark),
      // The boundary sits above the navigator, so a shot holds the dialogs and
      // toasts too, not only the page under them.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: RepaintBoundary(
          key: capture,
          child: RaftToastHost(child: child!),
        ),
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: shown
              ? AccountDataPrivacySection(controller: w, files: files, now: now)
              : const SizedBox(),
        ),
      ),
    ),
  );
  if (settle) await t.pumpAndSettle();
}

/// Writes what the section looks like to `DATA_EXPORT_SHOTS_OUT`, the way the
/// other screenshot tests of this suite do (no comparison: the reference is
/// Web's own screen, read by hand).
const _shotsOut = 'DATA_EXPORT_SHOTS_OUT';

Future<void> _shot(WidgetTester t, GlobalKey capture, String name) =>
    t.runAsync(() async {
      final render =
          capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final file = File('${Platform.environment[_shotsOut]}/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
    });

Finder _section = find.byKey(const ValueKey('data-export-section'));
Finder _request = find.byKey(const ValueKey('data-export-request'));
Finder _row = find.byKey(const ValueKey('data-export-row-$_exportId'));
Finder _download(int volume) =>
    find.byKey(ValueKey('data-export-download-$_exportId-$volume'));

bool _enabled(WidgetTester t, Finder button) =>
    t.widget<RaftButton>(button).onPressed != null;

/// Waits for work the fake clock cannot do: the zip is read and written
/// through real streams and real files, which only run inside [runAsync].
/// [done] is what the test is waiting for, so a save that never happens fails
/// on its own assertion rather than on this helper's limit.
Future<void> _until(WidgetTester t, bool Function() done) async {
  for (var round = 0; round < 100 && !done(); round++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await t.pump(const Duration(milliseconds: 5));
  }
  await t.pump();
}

void main() {
  group('whether the section is there at all', () {
    testWidgets('off for this person (the list 404): the usage data switch '
        'alone, and no export', (t) async {
      final (w, _, adapter) = _workspace(const {});
      await _pump(t, w);
      expect(adapter.of('GET /me/data-exports'), hasLength(1));
      expect(find.byKey(const ValueKey('usage-data-switch')), findsOne);
      expect(_section, findsNothing);
      expect(find.text('Data & privacy'), findsNothing);
      expect(find.text('Product analytics'), findsOne);
    });

    testWidgets('answered but not available: the same', (t) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(available: false)),
      });
      await _pump(t, w);
      expect(_section, findsNothing);
      expect(find.byKey(const ValueKey('usage-data-switch')), findsOne);
    });

    testWidgets('on: one Data & privacy section with both of them', (t) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list()),
      });
      await _pump(t, w);
      expect(find.text('Data & privacy'), findsOne);
      expect(find.byKey(const ValueKey('usage-data-switch')), findsOne);
      expect(find.text('Export my data'), findsOne);
      expect(_enabled(t, _request), isTrue);
    });

    testWidgets('opening another server while the list is read keeps it: '
        'these exports are the account\'s, not a server\'s', (t) async {
      late final WorkspaceController w;
      final (made, _, _) = _workspace({
        'GET /me/data-exports': (_) {
          // The person opened another server while the read was in flight.
          // Opening one moves the workspace generation too, so the fence a
          // server's own reads use would drop this answer.
          w.client.selectServer(_otherServer);
          w.server = w.servers.last;
          return (200, _list());
        },
      });
      w = made;
      await _pump(t, w);
      expect(w.server!.id, _otherServer, reason: 'the switch happened');
      expect(find.text('Export my data'), findsOne);
    });

    testWidgets('another account signed in on the open page: the first '
        "account's exports go, and the new account's are read", (t) async {
      late final _Client client;
      final (w, made, adapter) = _workspace({
        'GET /me/data-exports': (_) =>
            (200, _list(exports: [if (client.user?.id == 'u-1') _item()])),
      });
      client = made;
      await _pump(t, w);
      expect(_row, findsOne);

      client.user = RaftRecord({
        'id': 'u-2',
        'name': 'eli',
        'email': 'eli@raft.test',
      });
      // Settings builds its sections again when the account changes.
      await _pump(t, w);
      expect(adapter.of('GET /me/data-exports'), hasLength(2));
      expect(_row, findsNothing, reason: "u-1's export is not u-2's");
    });
  });

  group('what one export says', () {
    testWidgets('being prepared: Export is off, and the list is read again '
        'every 5 s until it is ready', (t) async {
      var status = 'queued';
      final (w, _, adapter) = _workspace({
        'GET /me/data-exports': (_) =>
            (200, _list(exports: [_item(status: status)], nextAllowedAt: null)),
      });
      await _pump(t, w);
      expect(find.textContaining("Preparing. We'll email you"), findsOne);
      expect(_enabled(t, _request), isFalse, reason: 'one in flight at a time');
      expect(adapter.of('GET /me/data-exports'), hasLength(1));

      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(adapter.of('GET /me/data-exports'), hasLength(2));

      status = 'ready';
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(adapter.of('GET /me/data-exports'), hasLength(3));
      expect(find.textContaining('Ready'), findsOne);

      // Ready: nothing is being prepared, so the re-read stops.
      await t.pump(const Duration(seconds: 30));
      await t.pumpAndSettle();
      expect(adapter.of('GET /me/data-exports'), hasLength(3));
    });

    testWidgets('back in view while one is being prepared: read again at '
        'once, not in five seconds', (t) async {
      final (w, _, adapter) = _workspace({
        'GET /me/data-exports': (_) =>
            (200, _list(exports: [_item(status: 'running')])),
      });
      await _pump(t, w);
      expect(adapter.of('GET /me/data-exports'), hasLength(1));
      w.setForeground(false);
      await t.pump();
      w.setForeground(true);
      await t.pump();
      await t.pumpAndSettle();
      expect(adapter.of('GET /me/data-exports'), hasLength(2));
    });

    testWidgets('ready: its size, the day it goes, and Download', (t) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
      });
      await _pump(t, w);
      expect(find.text('Export of November 10'), findsOne);
      expect(find.text('Ready · 2.0 KB · Deleted on November 17'), findsOne);
      expect(_download(1), findsOne);
      expect(find.text('Download'), findsOne);
    });

    testWidgets("couldn't be prepared: the wait does not count it, so Export "
        'is offered again', (t) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) =>
            (200, _list(exports: [_item(status: 'failed', sizeBytes: null)])),
      });
      await _pump(t, w);
      expect(
        find.text(
          "Couldn't be prepared. It doesn't count toward the 7 days: you can ask again.",
        ),
        findsOne,
      );
      expect(_download(1), findsNothing);
      expect(_enabled(t, _request), isTrue);
    });

    testWidgets('expired: the archive is gone and there is no Download', (
      t,
    ) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) =>
            (200, _list(exports: [_item(status: 'expired')])),
      });
      await _pump(t, w);
      expect(find.text('Expired: the archive was deleted.'), findsOne);
      expect(_download(1), findsNothing);
      expect(
        find.byKey(const ValueKey('data-export-delete-$_exportId')),
        findsOne,
      );
    });

    testWidgets('deleted: not listed at all', (t) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) =>
            (200, _list(exports: [_item(status: 'deleted')])),
      });
      await _pump(t, w);
      expect(_row, findsNothing);
      expect(_section, findsOne);
    });

    testWidgets('several parts: one button each', (t) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (
          200,
          _list(
            exports: [
              _item(
                volumes: const [
                  {'index': 1, 'sizeBytes': 2048},
                  {'index': 2, 'sizeBytes': 1024},
                ],
              ),
            ],
          ),
        ),
      });
      await _pump(t, w);
      expect(find.text('Part 1'), findsOne);
      expect(find.text('Part 2'), findsOne);
      expect(find.text('Download'), findsNothing);
    });

    testWidgets('one part being saved leaves the others offered', (t) async {
      // Web spins the part it is writing and leaves the rest clickable.
      final hold = Completer<void>();
      final (files, _, _) = _files(cancelled: true, hold: hold.future);
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (
          200,
          _list(
            exports: [
              _item(
                volumes: const [
                  {'index': 1, 'sizeBytes': 2048},
                  {'index': 2, 'sizeBytes': 1024},
                ],
              ),
            ],
          ),
        ),
        'POST /me/data-exports/$_exportId/download': (_) =>
            (200, {'url': 'https://store.invalid/one.zip'}),
      });
      await _pump(t, w, files: files);
      await t.tap(_download(1));
      await _until(t, () => !_enabled(t, _download(1)));
      expect(_enabled(t, _download(1)), isFalse, reason: 'this one is saving');
      expect(_enabled(t, _download(2)), isTrue);
      hold.complete();
      await _until(t, () => _enabled(t, _download(1)));
    });

    testWidgets('the wait is on: Export is off and says when', (t) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) =>
            (200, _list(nextAllowedAt: '2026-11-17T10:00:00.000Z')),
      });
      await _pump(t, w, now: () => DateTime.utc(2026, 11, 14));
      expect(_enabled(t, _request), isFalse);
      expect(
        find.text(
          'You can export your data once every 7 days. You can ask again on November 17.',
        ),
        findsOne,
      );
    });

    testWidgets('the wait is over: Export is offered and says nothing', (
      t,
    ) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) =>
            (200, _list(nextAllowedAt: '2026-11-17T10:00:00.000Z')),
      });
      await _pump(t, w, now: () => DateTime.utc(2026, 11, 18));
      expect(_enabled(t, _request), isTrue);
      expect(find.byKey(const ValueKey('data-export-cooldown')), findsNothing);
    });
  });

  group('downloading the archive', () {
    testWidgets('a signed link: the zip is written under the archive\'s name', (
      t,
    ) async {
      final zip = Uint8List.fromList([0x50, 0x4b, 0x03, 0x04, 9, 9]);
      final store = _StoreAdapter(zip);
      final (files, dir, picked) = _files(store: store);
      final (w, _, adapter) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
        'POST /me/data-exports/$_exportId/download': (_) =>
            (200, {'url': 'https://store.invalid/one.zip'}),
      });
      await _pump(t, w, files: files);
      final saved = File(
        p.join(dir.path, 'saved-raft-export-me-2026-11-10.zip'),
      );
      final told = find.textContaining('Saved raft-export-me-2026-11-10.zip');
      await t.tap(_download(1));
      await _until(t, () => told.evaluate().isNotEmpty);
      expect(
        adapter.of('POST /me/data-exports/$_exportId/download').single.data,
        {'volume': 1},
      );
      expect(store.urls, ['https://store.invalid/one.zip']);
      expect(picked, ['raft-export-me-2026-11-10.zip|application/zip']);
      expect(saved.readAsBytesSync(), zip);
      expect(told, findsOne);
    });

    testWidgets('leaving the page while a part is coming stops it there: '
        'the rest of the archive is not fetched for nobody', (t) async {
      final store = _SlowStoreAdapter();
      addTearDown(store.body.close);
      final (files, _, picked) = _files(store: store);
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
        'POST /me/data-exports/$_exportId/download': (_) =>
            (200, {'url': 'https://store.invalid/one.zip'}),
      });
      await _pump(t, w, files: files);
      await t.tap(_download(1));
      await _until(t, () => store.asked);
      expect(picked, hasLength(1));

      await t.pumpWidget(const SizedBox());
      await _until(t, () => store.cancelled);
      expect(store.cancelled, isTrue);
    });

    testWidgets('a server that streams the zip: those bytes are written', (
      t,
    ) async {
      final zip = Uint8List.fromList([0x50, 0x4b, 0x03, 0x04, 1, 2, 3, 4]);
      final (files, dir, _) = _files();
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
        'POST /me/data-exports/$_exportId/download': (_) => (200, zip),
      });
      await _pump(t, w, files: files);
      final saved = File(
        p.join(dir.path, 'saved-raft-export-me-2026-11-10.zip'),
      );
      await t.tap(_download(1));
      await _until(t, saved.existsSync);
      expect(saved.readAsBytesSync(), zip);
    });

    testWidgets('the save dialog closed: nothing downloaded, nothing said', (
      t,
    ) async {
      final (files, dir, picked) = _files(cancelled: true);
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
        'POST /me/data-exports/$_exportId/download': (_) =>
            (200, {'url': 'https://store.invalid/one.zip'}),
      });
      await _pump(t, w, files: files);
      await t.tap(_download(1));
      // The answer is read as a stream, which runs on the real event loop.
      await _until(t, () => picked.isNotEmpty);
      await t.pumpAndSettle();
      expect(picked, hasLength(1));
      expect(dir.listSync(), isEmpty);
      expect(find.textContaining('Saved'), findsNothing);
      expect(find.textContaining("Couldn't download it"), findsNothing);
    });

    testWidgets('refused because this sign-in is under a day old: the row '
        'says that, not "try again"', (t) async {
      final (files, _, _) = _files();
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
        'POST /me/data-exports/$_exportId/download': (_) => (
          403,
          {
            'error': 'This sign-in is less than a day old.',
            'code': 'data_export_session_too_new',
          },
        ),
      });
      await _pump(t, w, files: files);
      await t.tap(_download(1));
      await t.pumpAndSettle();
      expect(
        find.textContaining('download from a device you\'ve been signed in on'),
        findsOne,
      );
      expect(find.textContaining("Couldn't download it"), findsNothing);
    });
  });

  testWidgets('Delete: confirmed, the export goes and the list is read again', (
    t,
  ) async {
    var deleted = false;
    final (w, _, adapter) = _workspace({
      'GET /me/data-exports': (_) =>
          (200, _list(exports: deleted ? const [] : [_item()])),
      'DELETE /me/data-exports/$_exportId': (_) {
        deleted = true;
        return (200, {'deleted': true});
      },
    });
    await _pump(t, w);
    await t.tap(find.byKey(const ValueKey('data-export-delete-$_exportId')));
    await t.pumpAndSettle();
    expect(find.text('Delete this export?'), findsOne);
    await t.tap(
      find.byKey(const ValueKey('data-export-delete-confirm-$_exportId')),
    );
    await t.pumpAndSettle();
    expect(adapter.of('DELETE /me/data-exports/$_exportId'), hasLength(1));
    expect(_row, findsNothing);
  });

  testWidgets('deleted elsewhere while Delete was being confirmed: the '
      'confirm still goes through, and the row is gone', (t) async {
    var listed = true;
    final (w, _, adapter) = _workspace({
      'GET /me/data-exports': (_) =>
          (200, _list(exports: [if (listed) _item(status: 'running')])),
      'DELETE /me/data-exports/$_exportId': (_) =>
          (404, {'error': 'Not found', 'code': 'not_found'}),
    });
    await _pump(t, w);
    await t.tap(find.byKey(const ValueKey('data-export-delete-$_exportId')));
    await t.pumpAndSettle();
    // Another device deletes it; the 5 s re-read of a preparing export sees
    // that while this confirm is open, and the row under it goes.
    listed = false;
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(_row, findsNothing);
    await t.tap(
      find.byKey(const ValueKey('data-export-delete-confirm-$_exportId')),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(adapter.of('DELETE /me/data-exports/$_exportId'), hasLength(1));
    expect(find.text('Delete this export?'), findsNothing);
  });

  testWidgets('a refused delete says the row\'s words, not the server\'s', (
    t,
  ) async {
    final (w, _, _) = _workspace({
      'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
      'DELETE /me/data-exports/$_exportId': (_) => (
        409,
        {
          'error': 'This export is being written and cannot be deleted yet.',
          'code': 'data_export_busy',
        },
      ),
    });
    await _pump(t, w);
    await t.tap(find.byKey(const ValueKey('data-export-delete-$_exportId')));
    await t.pumpAndSettle();
    await t.tap(
      find.byKey(const ValueKey('data-export-delete-confirm-$_exportId')),
    );
    await t.pumpAndSettle();
    expect(find.text("Couldn't delete it. Try again."), findsOne);
    expect(find.textContaining('being written'), findsNothing);
  });

  group('asking for one', () {
    testWidgets('the scope, then the password the server asks for, sent with '
        'the same scope; the new export shows as preparing', (t) async {
      var created = false;
      final (w, _, adapter) = _workspace({
        'GET /me/data-exports': (_) => (
          200,
          _list(exports: created ? [_item(status: 'queued')] : const []),
        ),
        'POST /me/data-exports': (data) {
          if (data is Map && data['password'] == 'hunter2') {
            created = true;
            return (202, {'export': _item(status: 'queued')});
          }
          return (
            403,
            {
              'error': "Confirm it's you before exporting data.",
              'code': 'reauth_required',
              'details': {
                'methods': ['password'],
              },
            },
          );
        },
      });
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('data-export-dialog-scope')), findsOne);
      await t.tap(find.byKey(const ValueKey('data-export-include-files')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('data-export-dialog-password')),
        findsOne,
      );
      await t.enterText(find.byType(RaftTextInput).last, 'hunter2');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();

      expect(find.byType(RaftTextInput), findsNothing, reason: 'it closed');
      const scope = {
        'serverIds': 'all',
        'includeContext': false,
        'includeFiles': true,
      };
      expect(adapter.of('POST /me/data-exports').map((call) => call.data), [
        {'scope': scope},
        {'scope': scope, 'password': 'hunter2'},
      ]);
      expect(find.textContaining("Preparing. We'll email you"), findsOne);
      expect(_enabled(t, _request), isFalse);
    });

    testWidgets('a sign-in under a day old: the dialog says to export from an '
        'older one, and nothing is created', (t) async {
      final (w, _, adapter) = _workspace({
        'GET /me/data-exports': (_) => (200, _list()),
        'POST /me/data-exports': (_) => (
          403,
          {
            'error': 'This sign-in is less than a day old.',
            'code': 'data_export_session_too_new',
          },
        ),
      });
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('data-export-dialog-banner')), findsOne);
      expect(find.textContaining('less than a day ago'), findsOne);
      expect(adapter.of('POST /me/data-exports'), hasLength(1));
      expect(_row, findsNothing);
    });

    testWidgets('only the servers I choose, with none chosen: it asks for one '
        'and sends nothing', (t) async {
      final (w, _, adapter) = _workspace({
        'GET /me/data-exports': (_) => (200, _list()),
        'POST /me/data-exports': (_) => (202, {'export': _item()}),
      });
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-scope-chosen')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      expect(find.text('Choose at least one server.'), findsOne);
      expect(adapter.of('POST /me/data-exports'), isEmpty);

      await t.tap(find.byKey(const ValueKey('data-export-server-s1')));
      await t.pumpAndSettle();
      expect(find.text('Choose at least one server.'), findsNothing);
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      expect(adapter.of('POST /me/data-exports').single.data, {
        'scope': {
          'serverIds': ['s1'],
          'includeContext': false,
          'includeFiles': false,
        },
      });
    });

    testWidgets("other people's messages: offered only where a server in "
        'scope allows it, and sent then', (t) async {
      final (w, _, adapter) = _workspace({
        'GET /me/data-exports': (_) =>
            (200, _list(contextServerIds: const [_otherServer])),
        'POST /me/data-exports': (_) => (202, {'export': _item()}),
      });
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      // All servers, and one of them allows it.
      expect(
        find.byKey(const ValueKey('data-export-include-context')),
        findsOne,
      );
      await t.tap(find.byKey(const ValueKey('data-export-scope-chosen')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-server-s1')));
      await t.pumpAndSettle();
      // Only a server that does not allow it: the question is not asked.
      expect(
        find.byKey(const ValueKey('data-export-include-context')),
        findsNothing,
      );
      await t.tap(
        find.byKey(const ValueKey('data-export-server-$_otherServer')),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-include-context')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      expect(adapter.of('POST /me/data-exports').single.data, {
        'scope': {
          'serverIds': [_otherServer, 's1'],
          'includeContext': true,
          'includeFiles': false,
        },
      });
    });

    testWidgets('an emailed code: Send code, then the code goes with the '
        'request', (t) async {
      var created = false;
      final (w, _, adapter) = _workspace({
        'GET /me/data-exports': (_) => (
          200,
          _list(exports: created ? [_item(status: 'queued')] : const []),
        ),
        'POST /me/data-exports/email-code': (_) =>
            (200, {'sent': true, 'expiresAt': '2026-11-10T10:10:00.000Z'}),
        'POST /me/data-exports': (data) {
          if (data is Map && data['emailCode'] == '123456') {
            created = true;
            return (202, {'export': _item(status: 'queued')});
          }
          return (
            403,
            {
              'error': "Confirm it's you.",
              'code': 'reauth_required',
              'details': {
                'methods': ['email_code'],
              },
            },
          );
        },
      });
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('data-export-dialog-emailCode')),
        findsOne,
      );
      expect(find.text("We'll email a code to dana@raft.test."), findsOne);
      expect(find.text('Send code'), findsOne);
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      expect(adapter.of('POST /me/data-exports/email-code'), hasLength(1));
      expect(find.text('Code sent to dana@raft.test'), findsOne);

      await t.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('second-factor-answer-totp')),
          matching: find.byType(EditableText),
        ),
        '123456',
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      expect(
        adapter.of('POST /me/data-exports').last.data,
        containsPair('emailCode', '123456'),
      );
      expect(find.textContaining("Preparing. We'll email you"), findsOne);
    });
  });

  group('on a phone', () {
    // The row's words must keep their width: the parts and Delete wrap, and
    // go under the words when there is no room beside them (Web
    // `flex flex-wrap`). An overflow fails the test on its own.
    void readable(WidgetTester t) {
      expect(t.takeException(), isNull);
      for (final text in [
        find.textContaining('Export of'),
        find.textContaining('Ready'),
        find.text('Export my data'),
      ]) {
        expect(t.getSize(text.first).width, greaterThan(60));
      }
    }

    testWidgets('360 px wide, an export in three parts', (t) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (
          200,
          _list(
            exports: [
              _item(
                volumes: const [
                  {'index': 1, 'sizeBytes': 1},
                  {'index': 2, 'sizeBytes': 1},
                  {'index': 3, 'sizeBytes': 1},
                ],
              ),
            ],
          ),
        ),
      });
      await _pump(t, w, size: const Size(360, 800));
      readable(t);
      expect(_download(3), findsOne);
    });

    testWidgets('360 px wide, the largest text (3.1x), one part', (t) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
      });
      await _pump(t, w, size: const Size(360, 800), textScale: 3.1);
      readable(t);
      expect(_download(1), findsOne);
    });
  });

  group('while the account changes under it', () {
    testWidgets('another account signs in while the dialog is open: the '
        'password typed for the first is never sent, and the dialog goes', (
      t,
    ) async {
      late final _Client client;
      final (w, made, adapter) = _workspace({
        'GET /me/data-exports': (_) => (200, _list()),
        'POST /me/data-exports': (_) => (
          403,
          {
            'error': "Confirm it's you before exporting data.",
            'code': 'reauth_required',
            'details': {
              'methods': ['password'],
            },
          },
        ),
      });
      client = made;
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      await t.enterText(find.byType(RaftTextInput).last, 'account-a-secret');
      await t.pumpAndSettle();

      client.user = RaftRecord({'id': 'u-2', 'name': 'eli'});
      await t.pump();
      final submit = find.byKey(const ValueKey('data-export-submit'));
      if (submit.evaluate().isNotEmpty) await t.tap(submit);
      await t.pumpAndSettle();
      expect(
        adapter
            .of('POST /me/data-exports')
            .where((call) => (call.data as Map).containsKey('password')),
        isEmpty,
      );
      expect(
        find.byKey(const ValueKey('data-export-dialog-password')),
        findsNothing,
      );
    });

    testWidgets('Settings closed while the link was being asked for: no '
        'save dialog opens', (t) async {
      final answered = Completer<(int, Object?)>();
      final (files, _, picked) = _files();
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
        'POST /me/data-exports/$_exportId/download': (_) => answered.future,
      });
      await _pump(t, w, files: files);
      await t.tap(_download(1));
      await t.pump();
      await _pump(t, w, files: files, shown: false);
      answered.complete((200, {'url': 'https://store.invalid/one.zip'}));
      await _until(t, () => picked.isNotEmpty);
      expect(picked, isEmpty);
    });

    testWidgets('another account signed in while the link was being asked '
        'for: no save dialog opens for it', (t) async {
      late final _Client client;
      final answered = Completer<(int, Object?)>();
      final (files, _, picked) = _files();
      final (w, made, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
        'POST /me/data-exports/$_exportId/download': (_) => answered.future,
      });
      client = made;
      await _pump(t, w, files: files);
      await t.tap(_download(1));
      await t.pump();
      client.user = RaftRecord({'id': 'u-2', 'name': 'eli'});
      answered.complete((200, {'url': 'https://store.invalid/one.zip'}));
      await _until(t, () => picked.isNotEmpty);
      expect(picked, isEmpty);
    });
  });

  group('what a download answer may be', () {
    testWidgets('a proxy answered with a web page: nothing is saved, and the '
        'row says it could not download', (t) async {
      final (files, _, picked) = _files();
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
        'POST /me/data-exports/$_exportId/download': (_) => (
          200,
          ResponseBody.fromString(
            '<html><body>Proxy Error</body></html>',
            200,
            headers: {
              Headers.contentTypeHeader: ['text/html'],
            },
          ),
        ),
      });
      await _pump(t, w, files: files);
      await t.tap(_download(1));
      await _until(
        t,
        () =>
            find.text("Couldn't download it. Try again.").evaluate().isNotEmpty,
      );
      expect(picked, isEmpty);
      expect(find.textContaining('Saved'), findsNothing);
      expect(find.text("Couldn't download it. Try again."), findsOne);
    });

    testWidgets('a link sent with a space before it is still the link', (
      t,
    ) async {
      final zip = Uint8List.fromList([0x50, 0x4b, 0x03, 0x04, 7]);
      final store = _StoreAdapter(zip);
      final (files, _, _) = _files(store: store);
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
        'POST /me/data-exports/$_exportId/download': (_) => (
          200,
          ResponseBody.fromString(
            ' {"url":"https://store.invalid/one.zip"}',
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json; charset=utf-8'],
            },
          ),
        ),
      });
      await _pump(t, w, files: files);
      await t.tap(_download(1));
      await _until(t, () => store.urls.isNotEmpty);
      expect(store.urls, ['https://store.invalid/one.zip']);
    });

    testWidgets('leaving the page while the server streams the zip stops '
        'the stream there', (t) async {
      var stopped = false;
      final body = StreamController<Uint8List>(onCancel: () => stopped = true);
      addTearDown(body.close);
      body.add(Uint8List.fromList([0x50, 0x4b, 0x03, 0x04]));
      final (files, _, _) = _files();
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
        'POST /me/data-exports/$_exportId/download': (_) => (
          200,
          ResponseBody(
            body.stream,
            200,
            headers: {
              Headers.contentTypeHeader: ['application/zip'],
              Headers.contentLengthHeader: ['${1 << 30}'],
            },
          ),
        ),
      });
      await _pump(t, w, files: files);
      await t.tap(_download(1));
      await _until(t, () => body.hasListener);
      await t.pumpWidget(const SizedBox());
      await _until(t, () => stopped);
      expect(stopped, isTrue);
    });

    testWidgets('on Android, a part cut off on the way leaves no empty or '
        'half file where the person chose to save it', (t) async {
      final channel = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        AttachmentFiles.channel,
        (call) async {
          channel.add(call.method);
          if (call.method == 'chooseSave') {
            final args = call.arguments as Map;
            return args['trackIncomplete'] == true
                ? {'uri': 'content://saved/one.zip', 'saveToken': 't1'}
                : 'content://saved/one.zip';
          }
          return null;
        },
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          AttachmentFiles.channel,
          null,
        ),
      );
      final store = _SlowStoreAdapter();
      addTearDown(store.body.close);
      final dir = Directory.systemTemp.createTempSync('raft-export-android');
      addTearDown(() => dir.deleteSync(recursive: true));
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
        'POST /me/data-exports/$_exportId/download': (_) =>
            (200, {'url': 'https://store.invalid/one.zip'}),
      });
      await _pump(
        t,
        w,
        files: _androidFiles(store: store, staging: dir),
      );
      await t.tap(_download(1));
      await _until(t, () => store.asked);
      await t.pumpWidget(const SizedBox());
      await _until(t, () => channel.contains('discardSave'));
      expect(channel, contains('discardSave'));
    });
  });

  group('the dialog, step by step', () {
    testWidgets('too many wrong passwords: the dialog says until when', (
      t,
    ) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list()),
        'POST /me/data-exports': (data) =>
            data is Map && data['password'] != null
            ? (
                429,
                {
                  'error': 'Too many wrong passwords.',
                  'code': 'reauth_locked',
                  'details': {'lockedUntil': '2026-11-10T10:30:00.000Z'},
                },
              )
            : (
                403,
                {
                  'error': "Confirm it's you.",
                  'code': 'reauth_required',
                  'details': {
                    'methods': ['password'],
                  },
                },
              ),
      });
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      await t.enterText(find.byType(RaftTextInput).last, 'wrong');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      expect(find.textContaining('after .'), findsNothing);
      expect(
        find.textContaining(
          RegExp(r'Too many wrong passwords\. Try again after \S*\d'),
        ),
        findsOne,
      );
    });

    testWidgets('locked with no time sent: still a whole sentence', (t) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list()),
        'POST /me/data-exports': (data) =>
            data is Map && data['password'] != null
            ? (
                429,
                {'error': 'Too many wrong passwords.', 'code': 'reauth_locked'},
              )
            : (
                403,
                {
                  'error': "Confirm it's you.",
                  'code': 'reauth_required',
                  'details': {
                    'methods': ['password'],
                  },
                },
              ),
      });
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      await t.enterText(find.byType(RaftTextInput).last, 'wrong');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      expect(find.textContaining('after .'), findsNothing);
      expect(find.text('Too many requests. Try again later.'), findsOne);
    });

    testWidgets('Enter while a new code is being sent sends nothing else', (
      t,
    ) async {
      final sent = Completer<(int, Object?)>();
      var codes = 0;
      final (w, _, adapter) = _workspace({
        'GET /me/data-exports': (_) => (200, _list()),
        'POST /me/data-exports/email-code': (_) =>
            ++codes == 1 ? (200, {'sent': true}) : sent.future,
        'POST /me/data-exports': (_) => (
          403,
          {
            'error': "Confirm it's you.",
            'code': 'reauth_required',
            'details': {
              'methods': ['email_code'],
            },
          },
        ),
      });
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pumpAndSettle();
      final field = find.descendant(
        of: find.byKey(const ValueKey('second-factor-answer-totp')),
        matching: find.byType(EditableText),
      );
      await t.enterText(field, '123456');
      await t.pumpAndSettle();
      final before = adapter.of('POST /me/data-exports').length;
      await t.tap(find.byKey(const ValueKey('data-export-email-resend')));
      await t.pump();
      await t.showKeyboard(field);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      sent.complete((200, {'sent': true}));
      await t.pumpAndSettle();
      expect(adapter.of('POST /me/data-exports'), hasLength(before));
    });

    testWidgets('a request taken after Settings closed reads no list for the '
        'page that is gone', (t) async {
      final taken = Completer<(int, Object?)>();
      final (w, _, adapter) = _workspace({
        'GET /me/data-exports': (_) => (200, _list()),
        'POST /me/data-exports': (_) => taken.future,
      });
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('data-export-submit')));
      await t.pump();
      await _pump(t, w, shown: false, settle: false);
      final reads = adapter.of('GET /me/data-exports').length;
      taken.complete((202, {'export': _item(status: 'queued')}));
      await t.pumpAndSettle();
      expect(adapter.of('GET /me/data-exports'), hasLength(reads));
    });
  });

  group('what a row keeps saying', () {
    testWidgets("a download that failed is not still said once the export "
        'has expired', (t) async {
      const other = '55555555-5555-4555-8555-555555555555';
      var expired = false;
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (
          200,
          _list(
            exports: [
              _item(status: expired ? 'expired' : 'ready'),
              // Being prepared, so the list is read again every 5 s.
              _item(id: other, status: 'running'),
            ],
          ),
        ),
        'POST /me/data-exports/$_exportId/download': (_) =>
            (500, {'error': 'Broken.', 'code': 'internal'}),
      });
      await _pump(t, w);
      await t.tap(_download(1));
      await _until(
        t,
        () =>
            find.text("Couldn't download it. Try again.").evaluate().isNotEmpty,
      );
      expect(find.text("Couldn't download it. Try again."), findsOne);
      expired = true;
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(find.textContaining('Expired'), findsOne);
      expect(find.text("Couldn't download it. Try again."), findsNothing);
    });

    testWidgets('the wait ends while the page stays open: Export comes '
        'back', (t) async {
      var now = DateTime.utc(2026, 11, 17, 9, 59, 30);
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) =>
            (200, _list(nextAllowedAt: '2026-11-17T10:00:00.000Z')),
      });
      await _pump(t, w, now: () => now);
      expect(_enabled(t, _request), isFalse);
      now = DateTime.utc(2026, 11, 17, 10, 0, 30);
      await t.pump(const Duration(minutes: 1));
      expect(_enabled(t, _request), isTrue);
    });

    testWidgets('no wait to count down: the card is not built again every '
        'minute for nothing', (t) async {
      var reads = 0;
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list()),
      });
      await _pump(
        t,
        w,
        now: () {
          reads++;
          return DateTime.utc(2026, 11, 10, 12);
        },
      );
      final before = reads;
      await t.pump(const Duration(minutes: 3));
      expect(reads, before);
    });
  });

  group('what it looks like', () {
    // One PNG per state, for the comparison against Web's own screen. Off
    // unless DATA_EXPORT_SHOTS_OUT names a directory.
    final out = Platform.environment[_shotsOut];
    for (final dark in [false, true]) {
      final theme = dark ? 'dark' : 'light';
      testWidgets('the card in each state ($theme)', skip: out == null, (
        t,
      ) async {
        await t.runAsync(loadParityFonts);
        final states = <String, Map<String, Object?>>{
          'empty': _list(),
          'preparing': _list(exports: [_item(status: 'queued')]),
          'ready': _list(exports: [_item()]),
          'parts': _list(
            exports: [
              _item(
                sizeBytes: 3221225472,
                volumes: const [
                  {'index': 1, 'sizeBytes': 2147483648},
                  {'index': 2, 'sizeBytes': 1073741824},
                ],
              ),
            ],
          ),
          'failed': _list(exports: [_item(status: 'failed', sizeBytes: null)]),
          'expired': _list(
            exports: [_item(status: 'expired', sizeBytes: null)],
          ),
          'cooldown': _list(nextAllowedAt: '2026-11-17T10:00:00.000Z'),
        };
        for (final state in states.entries) {
          final capture = GlobalKey();
          final (w, _, _) = _workspace({
            'GET /me/data-exports': (_) => (200, state.value),
          });
          await _pump(
            t,
            w,
            dark: dark,
            capture: capture,
            now: () => DateTime.utc(2026, 11, 12, 9),
            size: const Size(1000, 700),
          );
          await _shot(t, capture, 'account-${state.key}-$theme');
          await t.pumpWidget(const SizedBox());
        }
      });

      testWidgets('the dialog in each step ($theme)', skip: out == null, (
        t,
      ) async {
        await t.runAsync(loadParityFonts);
        final capture = GlobalKey();
        final (w, _, _) = _workspace({
          'GET /me/data-exports': (_) =>
              (200, _list(contextServerIds: const [_otherServer])),
          'POST /me/data-exports': (data) => (
            401,
            {
              'error': 'Enter your password.',
              'code': 'reauth_required',
              'methods': ['password'],
            },
          ),
        });
        await _pump(
          t,
          w,
          dark: dark,
          capture: capture,
          size: const Size(1000, 900),
        );
        await t.tap(_request);
        await t.pumpAndSettle();
        // Each shot says what it must hold: a boundary that stops capturing
        // the dialog would write the page under it and no assertion would
        // notice.
        expect(
          find.byKey(const ValueKey('data-export-dialog-scope')),
          findsOne,
        );
        await _shot(t, capture, 'account-dialog-scope-$theme');
        await t.tap(find.byKey(const ValueKey('data-export-scope-chosen')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(ValueKey('data-export-server-$_otherServer')));
        await t.pumpAndSettle();
        expect(find.text('Only the servers I choose'), findsOne);
        await _shot(t, capture, 'account-dialog-chosen-$theme');
        await t.tap(find.byKey(const ValueKey('data-export-submit')));
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('data-export-dialog-password')),
          findsOne,
        );
        await _shot(t, capture, 'account-dialog-password-$theme');
        await t.pumpWidget(const SizedBox());
      });
    }
  });

  // utils/dataExportLink.ts and dataExportHooks.ts useLinkedDataExport: the
  // email's `/?data_export=<id>` lands on the export's settings page, which
  // marks it and takes the link off the address.
  group('the emailed link', () {
    const otherExport = '55555555-5555-4555-8555-555555555555';
    final servers = [
      RaftRecord({'id': 's1', 'slug': 'fixture'}),
      RaftRecord({'id': _otherServer, 'slug': 'side'}),
    ];
    Uri link(String query) => Uri.parse('https://app.raft.build/?$query');

    test('a personal export opens the account settings of the server open '
        'now, on its section', () {
      final at = dataExportLanding(
        link('data_export=${_exportId.toUpperCase()}'),
        servers,
        currentSlug: 'side',
      );
      expect(
        at?.uri.toString(),
        '/s/side/settings/account?data_export=$_exportId#data-export',
      );
      // No server open: the first one.
      expect(
        dataExportLanding(link('data_export=$_exportId'), servers)?.serverSlug,
        'fixture',
      );
    });

    test("a server export opens that server's administration, unless it is "
        'not one of the person\'s', () {
      expect(
        dataExportLanding(
          link('data_export=$_exportId&data_export_server=$_otherServer'),
          servers,
          currentSlug: 'fixture',
        )?.uri.toString(),
        '/s/side/settings/administration?data_export=$_exportId'
        '#server-data-export',
      );
      expect(
        dataExportLanding(
          link(
            'data_export=$_exportId&'
            'data_export_server=77777777-7777-4777-8777-777777777777',
          ),
          servers,
          currentSlug: 'fixture',
        )?.uri.path,
        '/s/fixture/settings/account',
      );
    });

    test('anything else is no landing', () {
      for (final other in [
        'https://app.raft.build/?data_export=not-an-id',
        'https://app.raft.build/?data_export=$_exportId&x=1',
        'https://app.raft.build/?data_export=$_exportId&data_export=$_exportId',
        'https://app.raft.build/?data_export=$_exportId&data_export_server=x',
        'https://app.raft.build/s/fixture?data_export=$_exportId',
        'https://app.raft.build/?data_export=$_exportId#x',
      ]) {
        expect(
          dataExportLanding(Uri.parse(other), servers),
          isNull,
          reason: other,
        );
      }
      expect(
        dataExportLanding(link('data_export=$_exportId'), const []),
        isNull,
      );
    });

    // The address the app root would have opened (bound to its server
    // first, as the root binds a server's history).
    void open(WorkspaceController w, String address) {
      final next = RaftLocation.parse(address);
      if (w.location.serverSlug != next.serverSlug) {
        w.navigation.bind('fixture', next);
      } else {
        w.navigation.navigate(next, kind: RaftNavigationKind.push);
      }
      w.notifyListeners();
    }

    // The settings page builds its sections again whenever its address
    // changes: so does this host.
    Future<void> pumpFollowing(
      WidgetTester t,
      WorkspaceController w,
      Widget Function() section,
    ) async {
      t.view.physicalSize = const Size(1200, 4000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ListenableBuilder(
                listenable: w,
                builder: (_, _) => section(),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    bool marked(WidgetTester t, String id) => t
        .widget<RaftListRow>(
          find.descendant(
            of: find.byKey(ValueKey('data-export-row-$id')),
            matching: find.byType(RaftListRow),
          ),
        )
        .selected;

    testWidgets('marks its export, takes the link off the address and keeps '
        'the mark when the page is built again', (t) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (
          200,
          _list(
            exports: [
              _item(),
              _item(id: otherExport),
            ],
          ),
        ),
      });
      open(w, '/s/fixture/settings/account?data_export=$_exportId#data-export');
      await pumpFollowing(t, w, () => AccountDataPrivacySection(controller: w));
      expect(marked(t, _exportId), isTrue);
      expect(marked(t, otherExport), isFalse);
      expect(
        w.location.uri.toString(),
        '/s/fixture/settings/account#data-export',
      );
      // A resize or a layout switch builds the section anew: still marked.
      await t.pumpWidget(const SizedBox());
      await pumpFollowing(t, w, () => AccountDataPrivacySection(controller: w));
      expect(marked(t, _exportId), isTrue);
      // A second link, with the page open, marks the other one.
      open(w, '/s/fixture/settings/account?data_export=$otherExport');
      await t.pumpAndSettle();
      expect(marked(t, otherExport), isTrue);
      expect(marked(t, _exportId), isFalse);
      expect(w.location.query(dataExportLinkParam), isNull);
    });

    testWidgets('the mark goes once the address leaves the tab, and does '
        'not come back with it', (t) async {
      final (w, _, _) = _workspace({
        'GET /me/data-exports': (_) => (200, _list(exports: [_item()])),
      });
      open(w, '/s/fixture/settings/account?data_export=$_exportId#data-export');
      await pumpFollowing(t, w, () => AccountDataPrivacySection(controller: w));
      expect(marked(t, _exportId), isTrue);
      // Elsewhere, then the account settings again: no link, no mark.
      open(w, '/s/fixture/channel/c1');
      await t.pumpAndSettle();
      open(w, '/s/fixture/settings/account');
      await t.pumpAndSettle();
      expect(marked(t, _exportId), isFalse);
      // Another settings tab is leaving too.
      open(w, '/s/fixture/settings/account?data_export=$_exportId');
      await t.pumpAndSettle();
      expect(marked(t, _exportId), isTrue);
      open(w, '/s/fixture/settings/notifications');
      await t.pumpAndSettle();
      open(w, '/s/fixture/settings/account');
      await t.pumpAndSettle();
      expect(marked(t, _exportId), isFalse);
    });

    testWidgets('with data export off here, the link still comes off the '
        'address', (t) async {
      final (w, _, adapter) = _workspace(const {});
      open(w, '/s/fixture/settings/account?data_export=$_exportId#data-export');
      await pumpFollowing(t, w, () => AccountDataPrivacySection(controller: w));
      expect(adapter.of('GET /me/data-exports'), hasLength(1));
      expect(
        w.location.uri.toString(),
        '/s/fixture/settings/account#data-export',
      );
    });

    testWidgets("a server export is marked in that server's list, and only "
        'on its administration page', (t) async {
      final (w, _, _) = _workspace({
        'GET /servers/s1/data-exports': (_) => (200, _list(exports: [_item()])),
      });
      final mount = serverDataExportMount(w)!;
      Widget server() => DataExportLoad(
        controller: w,
        mount: mount,
        builder: (_, view) => view == null
            ? const SizedBox()
            : ServerDataPrivacyBody(controller: w, mount: mount, view: view),
      );
      // The account page's address is not this section's.
      open(w, '/s/fixture/settings/account?data_export=$_exportId');
      await pumpFollowing(t, w, server);
      expect(find.byType(DataExportCard), findsOne);
      expect(marked(t, _exportId), isFalse);
      expect(w.location.query(dataExportLinkParam), _exportId);
      open(
        w,
        '/s/fixture/settings/administration?data_export=$_exportId'
        '&data_export_server=s1#server-data-export',
      );
      await t.pumpAndSettle();
      expect(marked(t, _exportId), isTrue);
      expect(
        w.location.uri.toString(),
        '/s/fixture/settings/administration#server-data-export',
      );
    });
  });
}
