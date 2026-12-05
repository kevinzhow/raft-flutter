import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/draft_attachment_discard.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/composer_attachments_view.dart';

// Web `features/composer/discardDraftAttachment.ts` over the Flutter composer:
// removing an attachment whose upload already committed a reservation frees
// the server-side quota, and the chip stays until the server answers.

class _Delete {
  _Delete(this.path);
  final String path;
  final answer = Completer<dynamic>();
}

class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://discard-draft.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'alice'});
    selectServer('s1');
  }

  final stream = StreamController<RaftEvent>.broadcast(sync: true);
  final deletes = <_Delete>[];
  final receiveTimeouts = <Duration?>[];
  final held = <Completer<List<Map<String, dynamic>>>>[];
  int uploads = 0;
  bool autoComplete = true;
  Future<void>? closing;

  static final channelRows = [
    for (final id in ['c1', 'c2'])
      RaftChannel({'id': id, 'name': id, 'joined': true, 'type': 'channel'}),
  ];

  @override
  Stream<RaftEvent> get events => stream.stream;
  @override
  void connect() {}

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    if (path == '/channels') return channelRows.map((c) => c.json).toList();
    if (path == '/channels/unread') return {'channels': <String, int>{}};
    if (path == '/attachments/upload-capabilities') return {'maxBytes': 4096};
    if (path.endsWith('/sidebar-order')) {
      return {'pinned': [], 'customSections': [], 'sectionPlacements': []};
    }
    if (path.endsWith('/setup-projection')) {
      return {'phase': 'complete', 'surface': 'complete', 'blocksChat': false};
    }
    if (path.startsWith('/messages/channel/')) {
      return {'messages': [], 'hasMore': false, 'hasNewer': false};
    }
    return [];
  }

  @override
  Future<dynamic> post(String path, {dynamic data}) async {
    if (path == '/feature-flags/evaluate') return {'evaluations': []};
    return {};
  }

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
  }) {
    if (method != 'DELETE') {
      return super.request(method, path, data: data, query: query);
    }
    receiveTimeouts.add(receiveTimeout);
    final call = _Delete(path);
    deletes.add(call);
    return call.answer.future;
  }

  @override
  Future<List<Map<String, dynamic>>> upload(
    String channelId,
    Uint8List bytes,
    String filename, {
    UploadCancellation? cancellation,
    void Function(int, int)? onProgress,
    String? mimeType,
  }) {
    final id = 'file-${++uploads}';
    if (autoComplete) {
      return Future.value([
        {'id': id},
      ]);
    }
    final answer = Completer<List<Map<String, dynamic>>>();
    held.add(answer);
    return answer.future;
  }

  @override
  Future<void> dispose() => closing ??= close();

  Future<void> close() async {
    await stream.close();
    await super.dispose();
  }
}

WorkspaceController _workspace(_Client client) {
  final w = WorkspaceController(client)
    ..server = RaftRecord({'id': 's1', 'role': 'owner', 'slug': 'lab'})
    ..channels = [..._Client.channelRows]
    ..channel = _Client.channelRows.first
    ..loading = false
    ..messageDomain.state.channelLoading = false;
  w.messageDomain.ledger.switchServer('s1');
  return w;
}

Future<({_Client client, WorkspaceController w, UploadDraft draft})>
_committed() async {
  final client = _Client();
  final w = _workspace(client);
  await w.attachUpload('notes.pdf', Uint8List.fromList([1, 2, 3]));
  final draft = w.uploads().single;
  expect(draft.id, 'file-1', reason: 'the upload committed a reservation');
  return (client: client, w: w, draft: draft);
}

RaftApiException _refusal(int status, String code) => RaftApiException.response(
  'refused',
  status: status,
  body: {'error': 'refused', 'code': code},
);

void main() {
  test(
    'removing a committed attachment frees its server reservation',
    () async {
      final (client: client, w: w, draft: draft) = await _committed();
      try {
        final removal = w.removeUpload(draft);
        expect(
          client.deletes.single.path,
          '/attachments/file-1/draft',
          reason: 'Web DELETE /attachments/:id/draft',
        );
        expect(client.receiveTimeouts.single, draftAttachmentDiscardTimeout);
        client.deletes.single.answer.complete(null);
        await removal;
        expect(w.uploads(), isEmpty);
      } finally {
        w.dispose();
        await client.dispose();
      }
    },
  );

  test(
    'the attachment stays and blocks Send until the server answers',
    () async {
      final (client: client, w: w, draft: draft) = await _committed();
      try {
        final removal = w.removeUpload(draft);
        await Future<void>.delayed(Duration.zero);
        expect(w.uploads(), [draft], reason: 'the reservation is still held');
        expect(draft.error, 'Removing attachment…');
        expect(draft.canRetry, isFalse);
        expect(draft.progress, 0);
        expect(composerSendBlockOf(w.uploads()), ComposerSendBlock.failed);
        expect(w.uploadsReady(), isFalse, reason: 'Send waits for the answer');
        expect(await w.send('hi'), isFalse, reason: 'nothing names it');
        // A second Remove retries nothing while the first is unresolved.
        await w.removeUpload(draft);
        expect(client.deletes, hasLength(1));
        client.deletes.single.answer.complete(null);
        await removal;
        expect(w.uploads(), isEmpty);
      } finally {
        w.dispose();
        await client.dispose();
      }
    },
  );

  test('a failed removal keeps the attachment for another Remove', () async {
    final (client: client, w: w, draft: draft) = await _committed();
    try {
      final removal = w.removeUpload(draft);
      await Future<void>.delayed(Duration.zero);
      client.deletes.single.answer.completeError(
        const RaftApiException('Server error', status: 500),
      );
      await removal;
      expect(w.uploads(), [draft]);
      expect(draft.error, 'Removal failed. Choose Remove to try again.');
      expect(draft.canRetry, isFalse);
      expect(composerSendBlockOf(w.uploads()), ComposerSendBlock.failed);
      expect(w.uploadsReady(), isFalse);
      expect(await w.send('hi'), isFalse);

      final again = w.removeUpload(draft);
      expect(client.deletes, hasLength(2));
      expect(client.deletes.last.path, '/attachments/file-1/draft');
      client.deletes.last.answer.complete(null);
      await again;
      expect(w.uploads(), isEmpty);
    } finally {
      w.dispose();
      await client.dispose();
    }
  });

  for (final (status, code) in [
    (404, 'attachment_not_found'),
    (409, 'attachment_already_consumed'),
  ]) {
    test('a $status $code answer finishes the removal', () async {
      final (client: client, w: w, draft: draft) = await _committed();
      try {
        final removal = w.removeUpload(draft);
        await Future<void>.delayed(Duration.zero);
        client.deletes.single.answer.completeError(_refusal(status, code));
        await removal;
        expect(w.uploads(), isEmpty);
      } finally {
        w.dispose();
        await client.dispose();
      }
    });
  }

  test('an unfinished upload is removed without a draft delete', () async {
    final client = _Client()..autoComplete = false;
    final w = _workspace(client);
    try {
      final attaching = w.attachUpload('big.bin', Uint8List.fromList([1]));
      final draft = w.uploads().single;
      expect(draft.id, isNull);
      await w.removeUpload(draft);
      expect(w.uploads(), isEmpty);
      expect(client.deletes, isEmpty, reason: 'no reservation was committed');
      expect(draft.cancel.cancelled, isTrue);
      for (final answer in client.held) {
        answer.completeError(const RaftApiException('cancelled'));
      }
      await attaching;
    } finally {
      w.dispose();
      await client.dispose();
    }
  });

  test('a failed removal is kept for the conversation left behind', () async {
    final (client: client, w: w, draft: draft) = await _committed();
    try {
      final removal = w.removeUpload(draft);
      await Future<void>.delayed(Duration.zero);
      await w.selectChannel(_Client.channelRows.last);
      expect(w.uploads(), isEmpty, reason: 'another conversation is shown');
      client.deletes.single.answer.completeError(
        const RaftApiException('Server error', status: 500),
      );
      await removal;
      await w.selectChannel(_Client.channelRows.first);
      expect(w.uploads(), [draft]);
      expect(draft.error, 'Removal failed. Choose Remove to try again.');
    } finally {
      w.dispose();
      await client.dispose();
    }
  });

  test('a late removal answer cannot return a revoked attachment', () async {
    final (client: client, w: w, draft: draft) = await _committed();
    try {
      final removal = w.removeUpload(draft);
      await Future<void>.delayed(Duration.zero);
      client.stream.add(
        const RaftEvent('channel:removed', {'channelId': 'c1'}),
      );
      await w.selectChannel(_Client.channelRows.last);
      client.deletes.single.answer.completeError(
        const RaftApiException('Server error', status: 500),
      );
      await removal;
      expect(
        w.composer.uploads.byScope.values.expand((files) => files),
        isEmpty,
        reason: 'the revoked draft row cannot be rewritten',
      );
      expect(draft.error, 'Removing attachment…');
    } finally {
      w.dispose();
      await client.dispose();
    }
  });
}
