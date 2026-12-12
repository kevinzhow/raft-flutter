import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/attachment_view.dart';
import 'package:raft_flutter/platform/attachment_files.dart';
import 'package:raft_ui/raft_ui.dart';

final png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAIAAACQkWg2AAAAGUlEQVR4nGP8V7uCgRTARJLqUQ2jGoaUBgC7qgJDBU0aZAAAAABJRU5ErkJggg==',
);

/// The server signs an attachment only once a message carries it: before
/// that, `GET/POST /attachments/.../url` answers 404 (the readable-authority
/// check needs the canonical message).
class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
      );

  bool accepted = false;
  int signs = 0;

  Never notYet(String path) => throw DioException(
    requestOptions: RequestOptions(path: path),
    response: Response(
      requestOptions: RequestOptions(path: path),
      statusCode: 404,
    ),
    type: DioExceptionType.badResponse,
  );

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    signs++;
    if (!accepted) notYet(path);
    return {
      'url': 'https://storage.example.invalid/one',
      'expiresAt': DateTime.now()
          .add(const Duration(seconds: 300))
          .toIso8601String(),
    };
  }

  @override
  Future<dynamic> post(String path, {dynamic data}) async {
    signs++;
    if (!accepted) notYet(path);
    return {
      'urls': [
        for (final id in data['attachmentIds'] as List)
          {'id': id, 'url': 'https://storage.example.invalid/b/$id'},
      ],
    };
  }
}

class _Files extends AttachmentFiles {
  @override
  Future<Uint8List> image(
    String url, {
    required CancelToken cancel,
    void Function(int, int)? onProgress,
  }) async => png;
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

typedef _Harness = ({
  _Client client,
  Widget Function(String? messageId, {bool pending}) row,
});

_Harness _harness(WidgetTester tester) {
  final client = _Client()..user = RaftRecord({'id': 'alice'});
  client.selectServer('server');
  final w = WorkspaceController(client)
    ..server = RaftRecord({'id': 'server', 'role': 'owner'})
    ..channel = RaftChannel({'id': 'channel', 'joined': true});
  w.channels = [w.channel!];
  w.messageDomain.ledger.switchServer('server');
  w.messageDomain.ledger.ingest([
    {'id': 'host', 'channelId': 'channel', 'seq': '1', 'content': 'x'},
  ], expectedGeneration: w.messageDomain.ledger.generation);
  w.messageDomain.visibleIds['channel'] = {'host'};
  final files = _Files();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    w.dispose();
    await client.dispose();
  });
  // The upload record the optimistic row presents (no thumbnail yet).
  const metadata = {
    'id': 'image',
    'filename': 'image.png',
    'mimeType': 'image/png',
    'sizeBytes': 120,
  };
  Widget row(String? messageId, {bool pending = false}) => MaterialApp(
    theme: raftTheme().copyWith(platform: TargetPlatform.linux),
    home: Scaffold(
      body: AttachmentView(
        controller: w,
        files: files,
        messageId: messageId,
        pending: pending,
        metadata: metadata,
      ),
    ),
  );
  return (client: client, row: row);
}

void main() {
  testWidgets('a sending image asks for no address and loads once accepted', (
    tester,
  ) async {
    final (:client, :row) = _harness(tester);
    await tester.pumpWidget(row(null, pending: true));
    await settle(tester);
    expect(client.signs, 0, reason: 'the server cannot sign it yet');
    expect(find.byType(RaftTransferPlaceholder), findsOneWidget);
    expect(find.byType(RaftAttachmentUnavailableThumbnail), findsNothing);

    client.accepted = true;
    await tester.pumpWidget(row('host'));
    await settle(tester);
    expect(client.signs, 1);
    expect(find.byType(RaftAttachmentUnavailableThumbnail), findsNothing);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets(
    'a sent image whose optimistic load failed loads once its message is accepted',
    (tester) async {
      final (:client, :row) = _harness(tester);
      await tester.pumpWidget(row(null));
      await settle(tester);
      expect(client.signs, greaterThan(0));
      expect(find.byType(RaftAttachmentUnavailableThumbnail), findsOneWidget);

      // The send is accepted: same attachment, now carried by a message.
      client.accepted = true;
      await tester.pumpWidget(row('host'));
      await settle(tester);

      expect(
        find.byType(RaftAttachmentUnavailableThumbnail),
        findsNothing,
        reason: 'the accepted row must not keep the optimistic failure',
      );
      expect(find.byType(Image), findsOneWidget);
    },
  );
}
