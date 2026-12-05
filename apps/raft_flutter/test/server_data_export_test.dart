// Settings › Administration › Data & privacy (Web v1.45.0 features/settings/
// administration/ServerDataPrivacySection.tsx; server routes/dataExports.ts,
// routes/servers.ts data-export-settings): the owner's context switch and
// Export server data inside the administration page, where the server itself
// decides who sees them. The data export calls are faked at the HTTP
// transport, so this also sees the `X-Server-Id` each one carries.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/administration_view.dart';
import 'package:raft_flutter/features/data_export_section.dart';
import 'package:raft_flutter/features/delete_server_confirm.dart';
import 'package:raft_flutter/features/server_data_privacy_section.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/parity_harness.dart' show loadParityFonts;

typedef _Answer = FutureOr<(int, Object?)> Function(Object? data);

class _Call {
  _Call(this.data, this.headers);
  final Object? data;
  final Map<String, dynamic> headers;
}

/// The data export routes, keyed `'METHOD /path'`. A status of 400 or more
/// arrives as a refusal, as it does from a real server.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.routes);
  final Map<String, _Answer> routes;
  final calls = <String, List<_Call>>{};

  List<_Call> of(String key) => calls[key] ?? const [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    final key = '${options.method} ${options.path}';
    calls.putIfAbsent(key, () => []).add(_Call(options.data, options.headers));
    final answer = routes[key];
    final (status, body) = answer == null
        ? (404, {'error': 'Not found', 'code': 'not_found'})
        : await answer(options.data);
    final headers = {
      Headers.contentTypeHeader: ['application/json'],
    };
    if (status >= 400) {
      throw DioException(
        requestOptions: options,
        response: Response<dynamic>(
          requestOptions: options,
          statusCode: status,
          data: body,
          headers: Headers.fromMap(headers),
        ),
      );
    }
    return ResponseBody.fromString(jsonEncode(body), status, headers: headers);
  }

  @override
  void close({bool force = false}) {}
}

/// The administration page's own reads go through [RaftClient.request], which
/// this answers in memory; the data export calls do not (they carry their own
/// server header), so those reach [_Adapter].
class _Client extends RaftClient {
  _Client(this.pages, _Adapter adapter)
    : super(
        origin: 'https://raft.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = adapter,
      ) {
    user = RaftRecord({'id': 'u-owner', 'name': 'owner'});
    selectServer('s1');
  }

  final Map<String, Object? Function(Object? data)> pages;

  @override
  void connect() {}

  @override
  Future<dynamic> request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authorized = true,
    bool retried = false,
    UploadCancellation? cancellation,
    void Function(int, int)? onSendProgress,
    Map<String, dynamic>? headers,
    bool acceptServerExit = false,
    Duration? receiveTimeout,
  }) async {
    final page = pages['$method $path'];
    if (page == null) {
      throw RaftApiException('Not found: $method $path', status: 404);
    }
    return page(data);
  }
}

/// What the administration page reads for its other sections.
Map<String, Object? Function(Object?)> _pages() => {
  'GET /servers/s1/members': (_) => [
    {
      'userId': 'u-owner',
      'name': 'owner',
      'displayName': null,
      'email': 'owner@raft.test',
      'role': 'owner',
    },
  ],
  'GET /agents': (_) => [],
  'GET /servers/s1/invites': (_) => [],
  'GET /servers/s1/join-links': (_) => [],
  'GET /servers/s1/agreement': (_) => {'enabled': false, 'agreement': null},
  'GET /servers/s1/settings': (_) => {
    'settings': {
      'onboardSettings': {
        'onboardingAgentId': null,
        'agentAllChannelGreetingEnabled': true,
      },
    },
  },
  'GET /servers/s1/setup-projection': (_) => {
    'surface': 'none',
    'phase': 'complete',
  },
  'GET /servers/s1/translation-settings': (_) => {
    'translationEnabled': false,
    'translationAvailable': true,
    'canManageTranslation': true,
  },
  'POST /feature-flags/evaluate': (_) => {'evaluations': []},
  'GET /servers/s1/product-analytics-settings': (_) => {
    'productAnalyticsEnabled': true,
    'canManageProductAnalytics': true,
  },
  'GET /channels': (_) => [],
  'GET /channels/dm': (_) => [],
};

const _exportId = '55555555-5555-4555-8555-555555555555';

Map<String, Object?> _item({
  String status = 'ready',
  String createdAt = '2026-11-10T10:00:00.000Z',
}) => {
  'id': _exportId,
  'kind': 'server',
  'status': status,
  'createdAt': createdAt,
  'expiresAt': '2026-11-17T10:00:00.000Z',
  'sizeBytes': 4096,
  'volumes': const [
    {'index': 1, 'sizeBytes': 4096},
  ],
  'errorCode': null,
};

Map<String, Object?> _list({
  List<Object?> exports = const [],
  bool available = true,
  bool closed = false,
  String? nextAllowedAt,
}) => {
  'exports': exports,
  'available': available,
  'closed': closed,
  'nextAllowedAt': nextAllowedAt,
};

Map<String, Object?> _summary({
  int publicChannels = 3,
  int messages = 1200,
  int files = 4,
  int fileBytes = 2048,
  String? historyFrom = '2026-11-05T00:00:00.000Z',
}) => {
  'publicChannels': publicChannels,
  'messages': messages,
  'messagesCapped': false,
  'files': files,
  'fileBytes': fileBytes,
  'filesCapped': false,
  'historyFrom': historyFrom,
};

/// The routes of a server whose data export is on, with [extra] layered over
/// them (a refusal, a count that cannot be read).
Map<String, _Answer> _routes({
  Map<String, Object?>? list,
  Map<String, Object?>? settings,
  Map<String, _Answer> extra = const {},
}) => {
  'GET /servers/s1/data-exports': (_) => (200, list ?? _list()),
  'GET /servers/s1/data-exports/summary': (_) => (200, _summary()),
  'POST /servers/s1/data-exports': (_) => (202, {'export': _item()}),
  'GET /servers/s1/data-export-settings': (_) => (
    200,
    settings ?? const {'memberContextExportEnabled': false, 'canManage': true},
  ),
  'PATCH /servers/s1/data-export-settings': (data) => (
    200,
    {
      'memberContextExportEnabled':
          data is Map && data['memberContextExportEnabled'] == true,
      'canManage': true,
    },
  ),
  ...extra,
};

(WorkspaceController, _Adapter) _workspace(
  Map<String, _Answer> routes, {
  String role = 'owner',
}) {
  final adapter = _Adapter(routes);
  final client = _Client(_pages(), adapter);
  final w = WorkspaceController(client);
  final server = RaftRecord({
    'id': 's1',
    'name': 'Fixture',
    'slug': 'fixture',
    'role': role,
  });
  w
    ..server = server
    ..servers = [server];
  addTearDown(w.dispose);
  return (w, adapter);
}

Future<void> _pump(
  WidgetTester t,
  WorkspaceController w, {
  bool dark = false,
  Key? capture,
  Size size = const Size(1200, 6000),
  double textScale = 1,
  Widget? page,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(dark: dark),
      // The boundary sits above the navigator, so a shot holds the dialog too,
      // not only the page under it.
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
          child:
              page ??
              AdministrationView(
                controller: w,
                frontendOrigin: Uri.parse('https://app.raft.test'),
              ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

/// Writes what the section looks like to `DATA_EXPORT_SHOTS_OUT`, as the
/// account section's test does.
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

Finder _section = find.byKey(const ValueKey('server-data-export-section'));
Finder _contextSwitch = find.byKey(
  const ValueKey('server-data-export-context-switch'),
);
Finder _request = find.byKey(const ValueKey('server-data-export-request'));
Finder _submit = find.byKey(const ValueKey('data-export-submit'));

bool _enabled(WidgetTester t, Finder button) =>
    t.widget<RaftButton>(button).onPressed != null;

void main() {
  group('whether the server section is there at all', () {
    testWidgets('off for this server (the list 404): product analytics alone', (
      t,
    ) async {
      final (w, adapter) = _workspace(const {});
      await _pump(t, w);
      expect(adapter.of('GET /servers/s1/data-exports'), hasLength(1));
      expect(_section, findsNothing);
      expect(_contextSwitch, findsNothing);
      expect(find.text('Product analytics'), findsOne);
      expect(find.text('Data & privacy'), findsNothing);
      expect(find.byKey(const ValueKey('admin-product-analytics')), findsOne);
    });

    testWidgets('on, but not for this caller (not an owner): the same', (
      t,
    ) async {
      final (w, _) = _workspace(_routes(list: _list(available: false)));
      await _pump(t, w);
      expect(_section, findsNothing);
      expect(find.text('Product analytics'), findsOne);
    });

    testWidgets('an admin: product analytics alone, and the list is never '
        'read (only an owner may export a server)', (t) async {
      final (w, adapter) = _workspace(_routes(), role: 'admin');
      await _pump(t, w);
      expect(_section, findsNothing);
      expect(_contextSwitch, findsNothing);
      expect(find.text('Product analytics'), findsOne);
      expect(adapter.of('GET /servers/s1/data-exports'), isEmpty);
    });

    testWidgets('an owner: one Data & privacy section with the switch and '
        'the export, read with this server attached', (t) async {
      final (w, adapter) = _workspace(_routes());
      await _pump(t, w);
      expect(find.text('Data & privacy'), findsOne);
      expect(find.text('Product analytics'), findsNothing);
      expect(find.byKey(const ValueKey('admin-product-analytics')), findsOne);
      expect(_section, findsOne);
      expect(_contextSwitch, findsOne);
      expect(find.text('Export server data'), findsOne);
      expect(
        find.textContaining("The messages in this server's public channels"),
        findsOne,
      );
      expect(_enabled(t, _request), isTrue);
      for (final key in const [
        'GET /servers/s1/data-exports',
        'GET /servers/s1/data-export-settings',
      ]) {
        expect(
          adapter.of(key).single.headers['X-Server-Id'],
          's1',
          reason: '$key is addressed to the server it is about',
        );
      }
    });
  });

  group("the owner's context switch", () {
    testWidgets('off, then on: saved for this server', (t) async {
      final (w, adapter) = _workspace(_routes());
      await _pump(t, w);
      expect(t.widget<RaftSwitch>(_contextSwitch).value, isFalse);
      expect(
        find.textContaining("Allow members to export this server's context"),
        findsOne,
      );
      await t.tap(_contextSwitch);
      await t.pumpAndSettle();
      final saved = adapter.of('PATCH /servers/s1/data-export-settings').single;
      expect(saved.data, {'memberContextExportEnabled': true});
      expect(saved.headers['X-Server-Id'], 's1');
      expect(t.widget<RaftSwitch>(_contextSwitch).value, isTrue);
    });

    testWidgets('someone who may read it but not change it: off and shown, '
        'not changeable', (t) async {
      final (w, adapter) = _workspace(
        _routes(
          settings: const {
            'memberContextExportEnabled': true,
            'canManage': false,
          },
        ),
      );
      await _pump(t, w);
      expect(t.widget<RaftSwitch>(_contextSwitch).value, isTrue);
      expect(t.widget<RaftSwitch>(_contextSwitch).onChanged, isNull);
      await t.tap(_contextSwitch, warnIfMissed: false);
      await t.pumpAndSettle();
      expect(adapter.of('PATCH /servers/s1/data-export-settings'), isEmpty);
    });

    testWidgets("the save is refused: the switch says so and stays as it was", (
      t,
    ) async {
      final (w, _) = _workspace(
        _routes(
          extra: {
            'PATCH /servers/s1/data-export-settings': (_) =>
                (403, {'error': 'No', 'code': 'forbidden'}),
          },
        ),
      );
      await _pump(t, w);
      await t.tap(_contextSwitch);
      await t.pumpAndSettle();
      expect(find.textContaining("Couldn't save this setting"), findsOne);
      expect(t.widget<RaftSwitch>(_contextSwitch).value, isFalse);
    });
  });

  group('while the server changes under it', () {
    testWidgets('another server opened while the export dialog is open: the '
        'dialog goes, and nothing is asked of either server', (t) async {
      final (w, adapter) = _workspace(_routes());
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      expect(_submit, findsOne);
      final other = RaftRecord({
        'id': 's2',
        'name': 'Other',
        'slug': 'other',
        'role': 'owner',
      });
      w
        ..servers = [...w.servers, other]
        ..server = other
        ..notifyListeners();
      await t.pumpAndSettle();
      expect(_submit, findsNothing);
      expect(adapter.of('POST /servers/s1/data-exports'), isEmpty);
      expect(adapter.of('POST /servers/s2/data-exports'), isEmpty);
    });

    testWidgets("a refused save of the last server's switch is not said on "
        'the next one', (t) async {
      final refused = Completer<(int, Object?)>();
      final (w, _) = _workspace(
        _routes(
          extra: {
            'PATCH /servers/s1/data-export-settings': (_) => refused.future,
          },
        ),
      );
      await _pump(
        t,
        w,
        page: ServerContextExportSwitch(controller: w, serverId: 's1'),
      );
      await t.tap(_contextSwitch);
      await t.pump();
      w.server = RaftRecord({
        'id': 's2',
        'name': 'Other',
        'slug': 'other',
        'role': 'owner',
      });
      refused.complete((403, {'error': 'No', 'code': 'forbidden'}));
      await t.pumpAndSettle();
      expect(find.textContaining("Couldn't save this setting"), findsNothing);
    });

    testWidgets("the switch moved to another server reads that server's", (
      t,
    ) async {
      final (w, adapter) = _workspace(
        _routes(
          extra: {
            'GET /servers/s2/data-export-settings': (_) => (
              200,
              const {'memberContextExportEnabled': true, 'canManage': true},
            ),
          },
        ),
      );
      await _pump(
        t,
        w,
        page: ServerContextExportSwitch(controller: w, serverId: 's1'),
      );
      expect(t.widget<RaftSwitch>(_contextSwitch).value, isFalse);
      w.server = RaftRecord({
        'id': 's2',
        'name': 'Other',
        'slug': 'other',
        'role': 'owner',
      });
      await _pump(
        t,
        w,
        page: ServerContextExportSwitch(controller: w, serverId: 's2'),
      );
      expect(adapter.of('GET /servers/s2/data-export-settings'), hasLength(1));
      expect(t.widget<RaftSwitch>(_contextSwitch).value, isTrue);
    });

    testWidgets('a phone at the largest text (3.1x): the export row keeps '
        'its words', (t) async {
      final (w, _) = _workspace(_routes(list: _list(exports: [_item()])));
      await _pump(
        t,
        w,
        size: const Size(360, 800),
        textScale: 3.1,
        page: Builder(
          builder: (context) {
            final mount = DataExportMount.server(id: 's1', slug: 'fixture');
            return DataExportLoad(
              controller: w,
              mount: mount,
              builder: (context, view) => view == null
                  ? const SizedBox()
                  : ServerDataPrivacyBody(
                      controller: w,
                      mount: mount,
                      view: view,
                    ),
            );
          },
        ),
      );
      expect(t.takeException(), isNull);
      expect(
        t.getSize(find.textContaining('Export of').first).width,
        greaterThan(60),
      );
    });
  });

  group('asking for a server export', () {
    testWidgets('what it would hold now, and the files asked for with it', (
      t,
    ) async {
      final (w, adapter) = _workspace(_routes());
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      expect(
        find.text('3 public channels, 1,200 messages and 4 files (2.0 KB).'),
        findsOne,
      );
      expect(
        find.text(
          'Messages from November 5 on: the Free plan keeps the last 30 days.',
        ),
        findsOne,
      );
      expect(
        find.textContaining('The messages in public channels, with their'),
        findsOne,
      );
      expect(find.textContaining('Not included: private channels'), findsOne);
      await t.tap(
        find.byKey(const ValueKey('server-data-export-include-files')),
      );
      await t.pumpAndSettle();
      await t.tap(_submit);
      await t.pumpAndSettle();
      final asked = adapter.of('POST /servers/s1/data-exports').single;
      expect(asked.data, {
        'scope': {'includeFiles': true, 'fullHistoryAfterClose': false},
      });
      expect(asked.headers['X-Server-Id'], 's1');
      expect(_submit, findsNothing);
      // The list is read again, so the new export shows at once.
      expect(adapter.of('GET /servers/s1/data-exports'), hasLength(2));
    });

    testWidgets('one channel, and the counts the server stopped counting', (
      t,
    ) async {
      // Web writes the count as one ICU plural message, so the singular arm
      // and the `+` of a capped count come from the same line.
      final (w, _) = _workspace(
        _routes(
          extra: {
            'GET /servers/s1/data-exports/summary': (_) => (
              200,
              {
                ..._summary(publicChannels: 1, messages: 5000, files: 100),
                'messagesCapped': true,
                'filesCapped': true,
              },
            ),
          },
        ),
      );
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      expect(
        find.text('1 public channel, 5,000+ messages and 100+ files (2.0 KB).'),
        findsOne,
      );
    });

    testWidgets('a closed server: its full history, and that is what is '
        'asked for', (t) async {
      final (w, adapter) = _workspace(_routes(list: _list(closed: true)));
      await _pump(t, w);
      expect(
        find.text('This server is closed. Its export holds its full history.'),
        findsOne,
      );
      await t.tap(_request);
      await t.pumpAndSettle();
      expect(
        find.textContaining('The messages in public channels, with their'),
        findsNothing,
      );
      await t.tap(_submit);
      await t.pumpAndSettle();
      expect(adapter.of('POST /servers/s1/data-exports').single.data, {
        'scope': {'includeFiles': false, 'fullHistoryAfterClose': true},
      });
    });

    testWidgets('the count cannot be read: it can still be asked for', (
      t,
    ) async {
      final (w, adapter) = _workspace(
        _routes(
          extra: {
            'GET /servers/s1/data-exports/summary': (_) =>
                (500, {'error': 'Nope', 'code': 'server_error'}),
          },
        ),
      );
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      expect(
        find.textContaining("Couldn't count what the export will hold"),
        findsOne,
      );
      expect(_enabled(t, _submit), isTrue);
      await t.tap(_submit);
      await t.pumpAndSettle();
      expect(adapter.of('POST /servers/s1/data-exports'), hasLength(1));
    });

    testWidgets('refused because the caller is not an owner: the dialog says '
        'that, and nothing is created', (t) async {
      final (w, _) = _workspace(
        _routes(
          extra: {
            'POST /servers/s1/data-exports': (_) => (
              403,
              {'error': 'Owners only.', 'code': 'data_export_owner_only'},
            ),
          },
        ),
      );
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      await t.tap(_submit);
      await t.pumpAndSettle();
      expect(
        find.text("Only the server's owners can export its data."),
        findsOne,
      );
      expect(_submit, findsOne);
    });

    testWidgets('refused because the window is over: the dialog says that', (
      t,
    ) async {
      final (w, _) = _workspace(
        _routes(
          extra: {
            'POST /servers/s1/data-exports': (_) => (
              409,
              {'error': 'Too late.', 'code': 'data_export_window_over'},
            ),
          },
        ),
      );
      await _pump(t, w);
      await t.tap(_request);
      await t.pumpAndSettle();
      await t.tap(_submit);
      await t.pumpAndSettle();
      expect(
        find.text("This server's data can no longer be exported."),
        findsOne,
      );
    });
  });

  group('the server export rows', () {
    testWidgets('the wait is on: Export is off and says when the server may '
        'be exported again', (t) async {
      final (w, _) = _workspace(
        _routes(list: _list(nextAllowedAt: '2099-01-02T00:00:00.000Z')),
      );
      await _pump(t, w);
      expect(_enabled(t, _request), isFalse);
      expect(
        find.byKey(const ValueKey('server-data-export-cooldown')),
        findsOne,
      );
      expect(
        find.textContaining('A server can be exported once every 24 hours.'),
        findsOne,
      );
    });

    testWidgets("couldn't be prepared: the 24 hours do not count it, so "
        'Export is offered again', (t) async {
      final (w, _) = _workspace(
        _routes(
          list: _list(exports: [_item(status: 'failed')]),
        ),
      );
      await _pump(t, w);
      expect(
        find.textContaining("It doesn't count toward the 24 hours"),
        findsOne,
      );
      expect(find.textContaining('toward the 7 days'), findsNothing);
      expect(_enabled(t, _request), isTrue);
    });

    testWidgets('ready: its size, the day it goes, and Download', (t) async {
      final (w, _) = _workspace(_routes(list: _list(exports: [_item()])));
      await _pump(t, w);
      expect(find.text('Ready · 4.0 KB · Deleted on November 17'), findsOne);
      expect(
        find.byKey(const ValueKey('data-export-download-$_exportId-1')),
        findsOne,
      );
      expect(find.text('Export of November 10'), findsOne);
    });
  });

  group('the delete-server warning', () {
    Future<void> openDelete(WidgetTester t, WorkspaceController w) async {
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => RaftButton(
                key: const ValueKey('open-delete'),
                label: 'Delete server',
                onPressed: () => confirmDeleteServer(context, w),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.byKey(const ValueKey('open-delete')));
      await t.pumpAndSettle();
    }

    /// Cancel, so the call returns and drops what it was holding.
    Future<void> closeDelete(WidgetTester t) async {
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
    }

    final hint = find.byKey(const ValueKey('server-delete-export-hint'));

    testWidgets('an owner who may still export it is pointed at Data & '
        'privacy first', (t) async {
      final (w, adapter) = _workspace(_routes());
      await openDelete(t, w);
      expect(adapter.of('GET /servers/s1/data-exports'), hasLength(1));
      expect(hint, findsOne);
      expect(
        find.textContaining("Export the server's data before you delete it"),
        findsOne,
      );
      expect(find.byKey(const Key('server-delete-slug-input')), findsOne);
      await closeDelete(t);
    });

    testWidgets('data export off here: the warning says nothing about it', (
      t,
    ) async {
      final (w, _) = _workspace(const {});
      await openDelete(t, w);
      expect(hint, findsNothing);
      expect(find.byKey(const Key('server-delete-slug-input')), findsOne);
      await closeDelete(t);
    });
  });

  group('what it looks like', () {
    final out = Platform.environment[_shotsOut];
    for (final dark in [false, true]) {
      final theme = dark ? 'dark' : 'light';
      testWidgets('the section and the dialog ($theme)', skip: out == null, (
        t,
      ) async {
        await t.runAsync(loadParityFonts);
        for (final state in <String, Map<String, _Answer>>{
          'server-empty': _routes(),
          'server-ready': _routes(list: _list(exports: [_item()])),
          'server-closed': _routes(list: _list(closed: true)),
          'server-cooldown': _routes(
            list: _list(nextAllowedAt: '2099-01-02T00:00:00.000Z'),
          ),
        }.entries) {
          final capture = GlobalKey();
          final (w, _) = _workspace(state.value);
          await _pump(
            t,
            w,
            dark: dark,
            capture: capture,
            size: const Size(1000, 1400),
          );
          // Data & privacy sits below the fold of the administration page: a
          // shot of the top of that page would be the same picture in every
          // state, so scroll to the section and say it is on screen.
          await t.ensureVisible(_section);
          await t.pumpAndSettle();
          expect(_section, findsOne);
          await _shot(t, capture, '${state.key}-$theme');
          await t.pumpWidget(const SizedBox());
        }
        final capture = GlobalKey();
        final (w, _) = _workspace(_routes());
        await _pump(
          t,
          w,
          dark: dark,
          capture: capture,
          size: const Size(1000, 1400),
        );
        await t.ensureVisible(_request);
        await t.pumpAndSettle();
        await t.tap(_request);
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('data-export-dialog-scope')),
          findsOne,
        );
        await _shot(t, capture, 'server-dialog-$theme');
        await t.pumpWidget(const SizedBox());
      });
    }
  });
}
