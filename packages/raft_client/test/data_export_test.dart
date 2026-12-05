// Data export (Web v1.45.0 features/settings/dataExport/dataExportApi.ts;
// server routes/dataExports.ts): the two mounts, the scopes as the server
// parses them, the refusals the dialog words, and the two shapes a download
// answers with (a signed link, or the zip itself).
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:raft_client/raft_client.dart';
import 'package:test/test.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.answer);

  /// The answer: a `Uint8List` body is sent as it is with [contentType], a
  /// [ResponseBody] as it is, anything else as JSON.
  final (int, Object?) Function(RequestOptions) answer;
  final calls = <RequestOptions>[];
  String contentType = 'application/json';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    calls.add(options);
    final (status, body) = answer(options);
    final headers = {
      Headers.contentTypeHeader: [contentType],
      // The server's `refuse()` repeats the body's wait in the header.
      if (body is Map && body['retryAfterSeconds'] is num)
        'retry-after': ['${body['retryAfterSeconds']}'],
    };
    // Dio itself turns a status of 400 or more into the refusal, with the
    // body read the way the request asked for (JSON, bytes or a stream).
    if (body is ResponseBody) return body;
    return body is Uint8List
        ? ResponseBody.fromBytes(body, status, headers: headers)
        : ResponseBody.fromString(
            status == 204 ? '' : jsonEncode(body),
            status,
            headers: headers,
          );
  }

  @override
  void close({bool force = false}) {}
}

Future<(RaftClient, _Adapter)> _client(
  (int, Object?) Function(RequestOptions) answer,
) async {
  final store = MemorySessionStore();
  await store.write(
    'https://example.invalid',
    Session(accessToken: 'a', refreshToken: 'r'),
  );
  final adapter = _Adapter(answer);
  final client = RaftClient(
    origin: 'https://example.invalid',
    sessionStore: store,
    transport: Dio()..httpClientAdapter = adapter,
  );
  addTearDown(client.dispose);
  return (client, adapter);
}

Object _refusal(String code, {Map<String, Object?> extra = const {}}) => {
  'error': 'Refused.',
  'code': code,
  ...extra,
};

const _ready = {
  'id': '44444444-4444-4444-8444-444444444444',
  'kind': 'personal',
  'status': 'ready',
  'createdAt': '2026-11-10T10:00:00.000Z',
  'expiresAt': '2026-11-17T10:00:00.000Z',
  'sizeBytes': 2048,
  'volumes': [
    {'index': 1, 'sizeBytes': 2048},
  ],
  'errorCode': null,
};

void main() {
  const personal = DataExportMount.personal();
  final server = DataExportMount.server(
    id: '99999999-9999-4999-8999-999999999999',
    slug: 'raft team',
  );

  group('the list', () {
    test(
      'the person\'s own: no server attached, and junk rows dropped',
      () async {
        final (client, adapter) = await _client(
          (_) => (
            200,
            {
              'exports': [
                _ready,
                {'id': 'x', 'status': 'nonsense', 'createdAt': '2026-11-10'},
                {'status': 'ready', 'createdAt': '2026-11-10'},
              ],
              'available': true,
              'nextAllowedAt': '2026-11-17T10:00:00.000Z',
              'contextServerIds': ['66666666-6666-4666-8666-666666666666', 7],
            },
          ),
        );
        final list = (await client.listDataExports(personal))!;
        expect(adapter.calls.single.method, 'GET');
        expect(adapter.calls.single.path, '/me/data-exports');
        expect(
          adapter.calls.single.headers.containsKey('X-Server-Id'),
          isFalse,
        );
        expect(list.available, isTrue);
        expect(list.exports.single.id, _ready['id']);
        expect(list.exports.single.status, DataExportStatus.ready);
        expect(list.exports.single.sizeBytes, 2048);
        expect(list.exports.single.volumes.single.index, 1);
        expect(
          list.exports.single.expiresAt!.toUtc(),
          DateTime.utc(2026, 11, 17, 10),
        );
        expect(list.nextAllowedAt!.toUtc(), DateTime.utc(2026, 11, 17, 10));
        expect(list.contextServerIds, ['66666666-6666-4666-8666-666666666666']);
        expect(list.closed, isFalse);
      },
    );

    test('data export off here (404): no list at all', () async {
      final (client, _) = await _client((_) => (404, _refusal('not_found')));
      expect(await client.listDataExports(personal), isNull);
    });

    test('another failure is not "off": it throws', () async {
      final (client, _) = await _client((_) => (500, {'error': 'nope'}));
      await expectLater(
        client.listDataExports(personal),
        throwsA(isA<RaftApiException>()),
      );
    });

    test(
      'a server\'s: its mount, its id attached, and closed read back',
      () async {
        final (client, adapter) = await _client(
          (_) => (200, {'exports': [], 'available': true, 'closed': true}),
        );
        final list = (await client.listDataExports(server))!;
        expect(
          adapter.calls.single.path,
          '/servers/${server.serverId}/data-exports',
        );
        expect(adapter.calls.single.headers['X-Server-Id'], server.serverId);
        expect(list.closed, isTrue);
        expect(list.exports, isEmpty);
        expect(list.nextAllowedAt, isNull);
      },
    );
  });

  group('asking for one', () {
    test('a personal scope: all servers, or the chosen ones sorted', () async {
      final (client, adapter) = await _client((_) => (202, {'export': _ready}));
      await client.requestDataExport(
        personal,
        const PersonalDataExportScope(includeFiles: true),
      );
      expect(adapter.calls.single.method, 'POST');
      expect(adapter.calls.single.path, '/me/data-exports');
      expect(adapter.calls.single.data, {
        'scope': {
          'serverIds': 'all',
          'includeContext': false,
          'includeFiles': true,
        },
      });
      await client.requestDataExport(
        personal,
        const PersonalDataExportScope(
          serverIds: ['b-id', 'a-id'],
          includeContext: true,
        ),
      );
      expect(adapter.calls.last.data, {
        'scope': {
          'serverIds': ['a-id', 'b-id'],
          'includeContext': true,
          'includeFiles': false,
        },
      });
    });

    test('the proof travels with the scope', () async {
      final (client, adapter) = await _client((_) => (202, {'export': _ready}));
      await client.requestDataExport(
        personal,
        const PersonalDataExportScope(),
        proof: const DataExportProof.password('hunter2'),
      );
      expect(adapter.calls.single.data, {
        'scope': {
          'serverIds': 'all',
          'includeContext': false,
          'includeFiles': false,
        },
        'password': 'hunter2',
      });
      await client.requestDataExport(
        personal,
        const PersonalDataExportScope(),
        proof: const DataExportProof.emailCode('123456'),
      );
      expect((adapter.calls.last.data as Map)['emailCode'], '123456');
      final created = await client.requestDataExport(
        personal,
        const PersonalDataExportScope(),
      );
      expect(created!.status, DataExportStatus.ready);
    });

    test('a server scope, on the server\'s mount', () async {
      final (client, adapter) = await _client((_) => (202, {'export': _ready}));
      await client.requestDataExport(
        server,
        const ServerDataExportScope(
          includeFiles: true,
          fullHistoryAfterClose: true,
        ),
      );
      expect(
        adapter.calls.single.path,
        '/servers/${server.serverId}/data-exports',
      );
      expect(adapter.calls.single.headers['X-Server-Id'], server.serverId);
      expect(adapter.calls.single.data, {
        'scope': {'includeFiles': true, 'fullHistoryAfterClose': true},
      });
    });

    test('the emailed code is asked for on the mount', () async {
      final (client, adapter) = await _client((_) => (200, {'sent': true}));
      await client.sendDataExportEmailCode(server);
      expect(adapter.calls.single.method, 'POST');
      expect(
        adapter.calls.single.path,
        '/servers/${server.serverId}/data-exports/email-code',
      );
    });

    test('delete goes to the export on its own mount', () async {
      final (client, adapter) = await _client((_) => (200, {'deleted': true}));
      await client.deleteDataExport(personal, 'a b/c');
      expect(adapter.calls.single.method, 'DELETE');
      expect(adapter.calls.single.path, '/me/data-exports/a%20b%2Fc');
    });
  });

  group('what a refusal means to the dialog', () {
    Future<DataExportRefusal> refusalOf(
      int status,
      String code, {
      Map<String, Object?> extra = const {},
    }) async {
      final (client, _) = await _client(
        (_) => (status, _refusal(code, extra: extra)),
      );
      try {
        await client.requestDataExport(
          const DataExportMount.personal(),
          const PersonalDataExportScope(),
        );
        fail('the request should have been refused');
      } catch (error) {
        return DataExportRefusal.of(error);
      }
    }

    test('re-authentication: the method the server listed', () async {
      expect(
        (await refusalOf(
          403,
          'reauth_required',
          extra: {
            'details': {
              'methods': ['password', 'email_code'],
            },
          },
        )).kind,
        DataExportRefusalKind.reauthPassword,
      );
      expect(
        (await refusalOf(
          409,
          'email_code_not_available',
          extra: {
            'details': {
              'methods': ['email_code'],
            },
          },
        )).kind,
        DataExportRefusalKind.reauthEmailCode,
      );
      expect(
        (await refusalOf(403, 'reauth_required')).kind,
        DataExportRefusalKind.failed,
      );
    });

    test('the refusals each have their own word', () async {
      expect(
        (await refusalOf(403, 'data_export_session_too_new')).kind,
        DataExportRefusalKind.sessionTooNew,
      );
      expect(
        (await refusalOf(403, 'session_family_required')).kind,
        DataExportRefusalKind.signInAgain,
      );
      expect(
        (await refusalOf(409, 'data_export_in_flight')).kind,
        DataExportRefusalKind.inFlight,
      );
      expect(
        (await refusalOf(404, 'data_export_server_not_found')).kind,
        DataExportRefusalKind.serverNotFound,
      );
      expect(
        (await refusalOf(403, 'data_export_owner_only')).kind,
        DataExportRefusalKind.ownerOnly,
      );
      expect(
        (await refusalOf(409, 'data_export_window_over')).kind,
        DataExportRefusalKind.windowOver,
      );
      expect(
        (await refusalOf(400, 'email_code_invalid')).kind,
        DataExportRefusalKind.emailCodeInvalid,
      );
      expect(
        (await refusalOf(500, 'something_else')).kind,
        DataExportRefusalKind.failed,
      );
      expect(
        DataExportRefusal.of('not an error').kind,
        DataExportRefusalKind.failed,
      );
    });

    test('the wait says when, from the seconds the server sent', () async {
      final now = DateTime.utc(2026, 11, 10, 10);
      final (client, _) = await _client(
        (_) => (
          429,
          _refusal('data_export_cooldown', extra: {'retryAfterSeconds': 3600}),
        ),
      );
      try {
        await client.requestDataExport(
          const DataExportMount.personal(),
          const PersonalDataExportScope(),
        );
        fail('the request should have been refused');
      } catch (error) {
        final refusal = DataExportRefusal.of(error, now: now);
        expect(refusal.kind, DataExportRefusalKind.cooldown);
        expect(refusal.retryAt!.toUtc(), DateTime.utc(2026, 11, 10, 11));
      }
    });

    test(
      'a wait the server did not name leaves the day out, as Web does',
      () async {
        final refusal = await refusalOf(429, 'data_export_cooldown');
        expect(refusal.kind, DataExportRefusalKind.cooldown);
        expect(
          refusal.retryAt,
          isNull,
          reason: 'the 429 default is the client\'s, not the server\'s word',
        );
      },
    );

    test('the methods beside the details are read too', () async {
      final refusal = await refusalOf(
        401,
        'reauth_required',
        extra: {
          'details': {'reason': 'fresh'},
          'methods': ['password'],
        },
      );
      expect(refusal.kind, DataExportRefusalKind.reauthPassword);
    });

    test(
      'a refusal is shown at once, not waited out and asked again',
      () async {
        // The server answers these with 429 and repeats the wait in
        // `Retry-After`; the client's pacing would sleep it out and send the
        // same proof twice more, while Web asks once and shows the refusal.
        for (final answer in [
          _refusal('data_export_cooldown', extra: {'retryAfterSeconds': 20}),
          _refusal('second_factor_locked'),
        ]) {
          final (client, adapter) = await _client((_) => (429, answer));
          await expectLater(
            client.requestDataExport(
              personal,
              const PersonalDataExportScope(),
              proof: const DataExportProof.password('hunter2'),
            ),
            throwsA(isA<RaftApiException>()),
          );
          expect(adapter.calls, hasLength(1), reason: 'asked once: $answer');
        }
      },
    );

    test('a code that went out a moment ago is not asked for twice', () async {
      final (client, adapter) = await _client(
        (_) => (429, _refusal('email_code_recently_sent')),
      );
      await expectLater(
        client.sendDataExportEmailCode(personal),
        throwsA(isA<RaftApiException>()),
      );
      expect(adapter.calls, hasLength(1));
    });
  });

  group('the download', () {
    test('a signed link comes back as a link', () async {
      final (client, adapter) = await _client(
        (_) =>
            (200, {'url': 'https://exports.example.invalid/one.zip?signed=1'}),
      );
      final answer = await client.downloadDataExportVolume(
        personal,
        _ready['id']! as String,
        1,
      );
      expect(adapter.calls.single.method, 'POST');
      expect(
        adapter.calls.single.path,
        '/me/data-exports/${_ready['id']}/download',
      );
      expect(adapter.calls.single.data, {'volume': 1});
      expect(
        answer,
        isA<DataExportDownloadLink>().having(
          (l) => l.url,
          'url',
          'https://exports.example.invalid/one.zip?signed=1',
        ),
      );
    });

    test('a server that streams the zip comes back as that stream', () async {
      final zip = Uint8List.fromList([0x50, 0x4b, 0x03, 0x04, 1, 2, 3]);
      final (client, adapter) = await _client((_) => (200, zip));
      adapter.contentType = 'application/zip';
      final answer = await client.downloadDataExportVolume(server, 'e1', 2);
      expect(adapter.calls.single.headers['X-Server-Id'], server.serverId);
      expect(adapter.calls.single.data, {'volume': 2});
      expect(answer, isA<DataExportDownloadStream>());
      final streamed = await (answer as DataExportDownloadStream).bytes
          .expand((chunk) => chunk)
          .toList();
      expect(streamed, zip);
    });

    test('stopped while the zip is coming: the stream ends there', () async {
      final body = StreamController<Uint8List>();
      addTearDown(body.close);
      body.add(Uint8List.fromList([0x50, 0x4b, 0x03, 0x04]));
      final (client, adapter) = await _client(
        (_) => (
          200,
          ResponseBody(
            body.stream,
            200,
            headers: {
              Headers.contentTypeHeader: ['application/zip'],
            },
          ),
        ),
      );
      final stop = UploadCancellation();
      final answer = await client.downloadDataExportVolume(
        personal,
        'e1',
        1,
        cancellation: stop,
      ) as DataExportDownloadStream;
      final read = answer.bytes.toList();
      await Future<void>.delayed(Duration.zero);
      stop.cancel();
      await expectLater(read, throwsA(isA<RaftApiException>()));
      expect(body.hasListener, isFalse);
    });

    test(
      'a link to this server, written without one, is read against it',
      () async {
        final (client, _) = await _client(
          (_) => (200, {'url': '/exports/one.zip?signed=1'}),
        );
        final answer = await client.downloadDataExportVolume(personal, 'e1', 1);
        expect(
          answer,
          isA<DataExportDownloadLink>().having(
            (l) => l.url,
            'url',
            'https://example.invalid/exports/one.zip?signed=1',
          ),
        );
      },
    );

    test('a link to anywhere else is refused, not opened', () async {
      for (final url in [
        'file:///etc/passwd',
        'javascript:alert(1)',
        'http://exports.example.invalid/one.zip',
        'ftp://exports.example.invalid/one.zip',
        42,
      ]) {
        final (client, _) = await _client((_) => (200, {'url': url}));
        await expectLater(
          client.downloadDataExportVolume(personal, 'e1', 1),
          throwsA(
            isA<RaftApiException>().having(
              (e) => e.message,
              'message',
              'That download link cannot be opened. Try again.',
            ),
          ),
          reason: 'the answer named $url',
        );
      }
    });

    test('a link with a space before it is still a link', () async {
      final (client, _) = await _client(
        (_) => (
          200,
          ResponseBody.fromString(
            ' {"url":"https://exports.example.invalid/one.zip"}',
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json; charset=utf-8'],
            },
          ),
        ),
      );
      final answer = await client.downloadDataExportVolume(personal, 'e1', 1);
      expect(
        answer,
        isA<DataExportDownloadLink>().having(
          (l) => l.url,
          'url',
          'https://exports.example.invalid/one.zip',
        ),
      );
    });

    test('a web page a proxy answered with is not a zip', () async {
      final (client, _) = await _client(
        (_) => (
          200,
          ResponseBody.fromString(
            '<html><body>Proxy Error</body></html>',
            200,
            headers: {
              Headers.contentTypeHeader: ['text/html'],
            },
          ),
        ),
      );
      await expectLater(
        client.downloadDataExportVolume(personal, 'e1', 1),
        throwsA(isA<RaftApiException>()),
      );
    });

    test('a link with no host, or with a name and password in it, is '
        'refused', () async {
      for (final url in [
        '',
        '   ',
        'https://',
        'https://user:pass@evil.example/a.zip',
      ]) {
        final (client, _) = await _client((_) => (200, {'url': url}));
        await expectLater(
          client.downloadDataExportVolume(personal, 'e1', 1),
          throwsA(isA<RaftApiException>()),
          reason: 'the answer named "$url"',
        );
      }
    });

    test(
      'a part that takes minutes to arrive is not cut off at 30 s',
      () async {
        final zip = Uint8List.fromList([0x50, 0x4b, 0x03, 0x04]);
        final (client, adapter) = await _client((_) => (200, zip));
        adapter.contentType = 'application/zip';
        await client.downloadDataExportVolume(personal, 'e1', 1);
        expect(adapter.calls.single.receiveTimeout, Duration.zero);
      },
    );

    test('too many wrong passwords: when the lock ends, from inside the '
        'details', () async {
      final (client, _) = await _client(
        (_) => (
          429,
          {
            'error': 'Too many wrong passwords.',
            'code': 'reauth_locked',
            'details': {'lockedUntil': '2026-11-10T10:30:00.000Z'},
          },
        ),
      );
      try {
        await client.requestDataExport(
          personal,
          const PersonalDataExportScope(),
          proof: const DataExportProof.password('x'),
        );
        fail('the request should have been refused');
      } catch (error) {
        expect(
          SecondFactorFailure.of(error).lockedUntil,
          DateTime.utc(2026, 11, 10, 10, 30),
        );
      }
    });

    test('a refusal sent to a file request still says why', () async {
      // Dio hands a refused bytes request its body as bytes: the client reads
      // the JSON back, so the row can say "this sign-in is under a day old"
      // instead of "try again" (Web `withJsonRefusal`).
      final (client, _) = await _client(
        (_) => (403, _refusal('data_export_session_too_new')),
      );
      try {
        await client.downloadDataExportVolume(personal, 'e1', 1);
        fail('the download should have been refused');
      } catch (error) {
        expect(
          DataExportRefusal.of(error).kind,
          DataExportRefusalKind.sessionTooNew,
        );
      }
    });
  });

  group('the server\'s own switches', () {
    test('what an export would hold now', () async {
      final (client, adapter) = await _client(
        (_) => (
          200,
          {
            'publicChannels': 3,
            'messages': 1200,
            'messagesCapped': true,
            'files': 40,
            'fileBytes': 5000,
            'filesCapped': false,
            'historyFrom': '2026-10-11T00:00:00.000Z',
          },
        ),
      );
      final summary = await client.serverDataExportSummary(server);
      expect(
        adapter.calls.single.path,
        '/servers/${server.serverId}/data-exports/summary',
      );
      expect(summary.publicChannels, 3);
      expect(summary.messages, 1200);
      expect(summary.messagesCapped, isTrue);
      expect(summary.files, 40);
      expect(summary.fileBytes, 5000);
      expect(summary.filesCapped, isFalse);
      expect(summary.historyFrom!.toUtc(), DateTime.utc(2026, 10, 11));
    });

    test('the owner\'s context switch is read and set', () async {
      final (client, adapter) = await _client(
        (options) => (
          200,
          {
            'memberContextExportEnabled': options.method == 'PATCH',
            'canManage': true,
          },
        ),
      );
      final read = (await client.serverDataExportSettings(server.serverId!))!;
      expect(
        adapter.calls.single.path,
        '/servers/${server.serverId}/data-export-settings',
      );
      expect(adapter.calls.single.headers['X-Server-Id'], server.serverId);
      expect(read.memberContextExportEnabled, isFalse);
      expect(read.canManage, isTrue);
      final saved = await client.setServerMemberContextExport(
        server.serverId!,
        true,
      );
      expect(adapter.calls.last.method, 'PATCH');
      expect(adapter.calls.last.data, {'memberContextExportEnabled': true});
      expect(saved.memberContextExportEnabled, isTrue);
    });

    test('off for this server (404): no switch to show', () async {
      final (client, _) = await _client((_) => (404, _refusal('not_found')));
      expect(await client.serverDataExportSettings(server.serverId!), isNull);
    });
  });

  group('the archive\'s file name', () {
    final item = DataExportItem.parse(_ready)!;
    test('one part: the day it was asked for', () {
      expect(
        dataExportFileName(personal, item, 1),
        'raft-export-me-2026-11-10.zip',
      );
    });

    test('several parts: the part in the name', () {
      final split = DataExportItem.parse({
        ..._ready,
        'volumes': [
          {'index': 1, 'sizeBytes': 1},
          {'index': 2, 'sizeBytes': 1},
        ],
      })!;
      expect(
        dataExportFileName(personal, split, 2),
        'raft-export-me-2026-11-10-2.zip',
      );
    });

    test('a server\'s: its slug, with anything odd in it replaced', () {
      expect(
        dataExportFileName(server, item, 1),
        'raft-export-raft-team-2026-11-10.zip',
      );
      // As Web: anything odd becomes a dash, and only an empty slug is
      // named "server".
      expect(DataExportMount.server(id: 'i', slug: '!!!').who, '---');
      expect(DataExportMount.server(id: 'i', slug: '').who, 'server');
    });
  });
}
