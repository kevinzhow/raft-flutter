// The composer side of direct uploads: a draft owns its session across
// retries, removing it abandons the session, a non-retryable failure offers
// no retry, and unfinished uploads of the channel show in the banner.
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/attachment_direct_upload.dart';
import 'package:raft_flutter/data/attachment_photo_resize.dart';
import 'package:raft_flutter/data/shared_draft_attachment.dart';
import 'package:raft_flutter/data/upload_failure.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_upload_route.dart';
import 'package:raft_flutter/features/recoverable_uploads_banner.dart';
import 'package:raft_ui/raft_ui.dart';

const _id = '22222222-2222-4222-8222-222222222222';
const _session = '/attachments/upload-sessions/$_id';
const _photoBytes = 3 * 1024 * 1024;

class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://direct-upload.invalid',
        sessionStore: MemorySessionStore(),
      );
  final requests = <String>[];
  final bodies = <String, Object?>{};
  final answers = <String, List<Object? Function()>>{};
  Map<String, Object?> capabilities = {
    'directUploadEnabled': true,
    'directUploadThresholdBytes': 4,
    'maxBytes': 1 << 20,
  };

  void on(String key, Object? Function() answer) =>
      (answers[key] ??= []).add(answer);

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    requests.add('GET $path');
    if (path == '/attachments/upload-capabilities') return capabilities;
    return _answer('GET $path');
  }

  @override
  Future<dynamic> delete(String path, {dynamic data}) async {
    requests.add('DELETE $path');
    return _answer('DELETE $path');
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
  }) async {
    requests.add('$method $path');
    if (data != null) bodies['$method $path'] = data;
    return _answer('$method $path');
  }

  dynamic _answer(String key) {
    final queue = answers[key];
    if (queue == null || queue.isEmpty) return <String, Object?>{};
    return queue.length == 1 ? queue.single() : queue.removeAt(0)();
  }
}

Map<String, Object?> _created({String mime = 'text/plain'}) => {
  'uploadId': _id,
  'attachmentId': 'att',
  'state': 'pending',
  'expiresAt': '2026-10-24T00:00:00.000Z',
  'upload': {
    'method': 'PUT',
    'url': 'https://storage.invalid/key',
    'headers': {'Content-Type': mime, 'If-None-Match': '*'},
  },
};

Uint8List _jpegFixture({bool zeroDimensions = false}) {
  final encoded = image.encodeJpg(image.Image(width: 2800, height: 40));
  if (zeroDimensions) {
    // SOF0 has two-byte dimensions after its precision byte.
    var sof = 0;
    while (encoded[sof] != 0xff || encoded[sof + 1] != 0xc0) {
      sof++;
    }
    encoded.fillRange(sof + 5, sof + 9, 0);
  }
  return Uint8List(_photoBytes)..setAll(0, encoded);
}

Uint8List _largeWebp(image.Image fixture) {
  final encoded = image.encodeWebP(fixture);
  // A valid ignored RIFF chunk makes the fixture reach the on-wire size gate.
  final original = Uint8List(_photoBytes)
    ..setAll(0, encoded)
    ..setAll(encoded.length, 'JUNK'.codeUnits);
  ByteData.sublistView(original)
    ..setUint32(4, original.length - 8, Endian.little)
    ..setUint32(
      encoded.length + 4,
      original.length - encoded.length - 8,
      Endian.little,
    );
  return original;
}

UploadDraft _sharedPhoto(Stream<List<int>> Function() openRead) =>
    UploadDraft.shared(
      SharedDraftAttachment(
        reference: const {'token': 'fixture', 'file': 'photo'},
        filename: 'photo.jpg',
        mimeType: 'image/jpeg',
        sizeBytes: _photoBytes,
        openRead: openRead,
        release: () async {},
      ),
      key: 0,
    );

RaftApiException _missingObject() => RaftApiException.response(
  'x',
  status: 404,
  body: {
    'code': 'UPLOAD_OBJECT_NOT_FOUND',
    'message': 'x',
    'retryable': true,
    'error': 'x',
  },
);

Map<String, Object?> _completed() => {
  'uploadId': _id,
  'state': 'completed',
  'attachment': {'id': 'att', 'filename': 'big.txt', 'sizeBytes': 8},
};

void main() {
  late _Client client;
  late WorkspaceController w;
  var putStatus = 200;
  final puts = <String>[];
  final uploaded = <Uint8List>[];
  final putMetadata = <(int, String?)>[];

  setUp(() {
    putStatus = 200;
    puts.clear();
    uploaded.clear();
    putMetadata.clear();
    DirectAttachmentUploader.debugPut =
        ({
          required url,
          required headers,
          required body,
          required length,
          required cancellation,
          required onProgress,
        }) async {
          puts.add(url);
          putMetadata.add((length, headers['Content-Type']));
          final bytes = BytesBuilder(copy: false);
          await for (final chunk in body) {
            bytes.add(chunk);
          }
          uploaded.add(bytes.takeBytes());
          return putStatus;
        };
    client = _Client();
    w = WorkspaceController(client)
      ..channel = RaftChannel({'id': 'channel', 'name': 'general'});
  });
  tearDown(() async {
    DirectAttachmentUploader.debugPut = null;
    w.dispose();
    await client.dispose();
  });

  Uint8List bytes([int n = 8]) => Uint8List.fromList(List.filled(n, 1));

  test(
    'a large file is uploaded through a session and the chip is ready',
    () async {
      client
        ..on('POST /attachments/upload-sessions', _created)
        ..on('POST $_session/complete', _completed);
      await w.attachUpload('big.txt', bytes());
      final draft = w.uploads().single;
      expect(draft.id, 'att');
      expect(draft.error, isNull);
      expect(
        directUploadOf(draft).uploadId,
        isNull,
        reason: 'a finished session is no longer owned',
      );
      expect(puts, ['https://storage.invalid/key']);
      expect(
        client.requests,
        containsAllInOrder([
          'POST /attachments/upload-sessions',
          'POST $_session/complete',
        ]),
      );
      expect(
        client.requests.any((r) => r == 'POST /attachments/upload'),
        false,
      );
    },
  );

  test(
    'a refused attachment is uploaded with a fresh session before sending',
    () async {
      const newUpload = '33333333-3333-4333-8333-333333333333';
      const freshAttachment = 'replacement-attachment';
      const validAttachment = 'unaffected-attachment';
      const create = 'POST /attachments/upload-sessions';
      const send = 'POST /v2/messages';
      client
        ..on(create, _created)
        ..on(create, () => {..._created(), 'uploadId': newUpload})
        ..on('POST $_session/complete', _completed)
        ..on(
          'POST /attachments/upload-sessions/$newUpload/complete',
          () => {
            ..._completed(),
            'uploadId': newUpload,
            'attachment': {
              'id': freshAttachment,
              'filename': 'big.txt',
              'sizeBytes': 8,
            },
          },
        )
        ..on(
          'POST /attachments/upload',
          () => {
            'attachments': [
              {'id': validAttachment},
            ],
          },
        )
        ..on(
          send,
          () => throw RaftApiException.response(
            'Attachment att expired',
            status: 400,
            body: {
              'code': 'attachment_expired',
              'error': 'Attachment att expired',
            },
          ),
        )
        ..on(
          send,
          () => {'id': 'sent', 'channelId': 'channel', 'content': 'draft'},
        );

      await w.attachUpload('big.txt', bytes());
      await w.attachUpload('small.txt', bytes(2));
      final draft = w.uploads().first;
      final rejectedRequest = (client.bodies[create] as Map)['clientRequestId'];
      expect(rejectedRequest, isA<String>());
      expect(await w.send('draft'), isFalse);
      expect(w.drafts['channel'], 'draft');
      expect(draft.id, isNull);
      expect(draft.error, 'This file needs to be uploaded again.');
      expect(w.error, isNull);
      expect(
        w.composerErrorFor(),
        'An attachment is no longer available. Upload it again or remove it, then send.',
      );
      expect(w.uploads().last.id, validAttachment);
      expect(await w.send('draft'), isFalse);
      expect(client.requests.where((request) => request == send), hasLength(1));

      await w.retryUpload(draft);
      expect(draft.id, freshAttachment);
      expect(draft.error, isNull);
      expect(w.composerErrorFor(), isNull);
      expect(
        (client.bodies[create] as Map)['clientRequestId'],
        isNot(rejectedRequest),
      );
      expect(puts, hasLength(2));
      expect(await w.send('draft'), isTrue);
      expect((client.bodies[send] as Map)['attachmentIds'], [
        freshAttachment,
        validAttachment,
      ]);
    },
  );

  test('an unnamed refusal marks all and removal ends the notice', () async {
    const send = 'POST /v2/messages';
    client
      ..on('POST /attachments/upload-sessions', _created)
      ..on('POST $_session/complete', _completed)
      ..on(
        'POST /attachments/upload',
        () => {
          'attachments': [
            {'id': 'small-id'},
          ],
        },
      )
      ..on(
        send,
        () => throw const RaftApiException('Try again later.', status: 503),
      )
      ..on(
        send,
        () => throw RaftApiException.response(
          'Some files could not be linked.',
          status: 409,
          body: {
            'code': 'attachment_not_linked',
            'error': 'Some files could not be linked.',
          },
        ),
      )
      ..on(
        send,
        () => {'id': 'sent', 'channelId': 'channel', 'content': 'draft'},
      );

    await w.attachUpload('big.txt', bytes());
    await w.attachUpload('small.txt', bytes(2));
    expect(await w.send('draft'), isFalse);
    expect(w.uploads().map((file) => file.id), ['att', 'small-id']);
    expect(w.composerErrorFor(), isNull);
    expect(await w.send('draft'), isFalse);
    expect(w.uploads().map((file) => file.id), [null, null]);
    expect(w.error, isNull);
    await w.removeUpload(w.uploads().first);
    expect(w.composerErrorFor(), isNotNull);
    await w.removeUpload(w.uploads().single);
    expect(w.composerErrorFor(), isNull);
    expect(
      client.requests.where((request) => request.startsWith('DELETE ')),
      isEmpty,
    );
    expect(await w.send('draft'), isTrue);
  });

  test('a file under the threshold keeps using the multipart route', () async {
    client.capabilities = {
      ...client.capabilities,
      'directUploadThresholdBytes': 100,
    };
    client.on(
      'POST /attachments/upload',
      () => {
        'attachments': [
          {'id': 'multipart'},
        ],
      },
    );
    await w.attachUpload('small.txt', bytes());
    expect(w.uploads().single.id, 'multipart');
    expect(client.requests.any((r) => r.contains('upload-sessions')), false);
    expect(puts, isEmpty);
  });

  test(
    'a lost PUT answer keeps the session on the chip; retry resumes it',
    () async {
      putStatus = 503;
      client
        ..on('POST /attachments/upload-sessions', _created)
        ..on('GET $_session', () => {'uploadId': _id, 'state': 'pending'})
        ..answers['POST $_session/complete'] = [
          () => throw RaftApiException.response(
            'x',
            status: 404,
            body: {
              'code': 'UPLOAD_OBJECT_NOT_FOUND',
              'message': 'x',
              'retryable': true,
              'error': 'x',
            },
          ),
          () => throw RaftApiException.response(
            'x',
            status: 404,
            body: {
              'code': 'UPLOAD_OBJECT_NOT_FOUND',
              'message': 'x',
              'retryable': true,
              'error': 'x',
            },
          ),
          () => throw RaftApiException.response(
            'x',
            status: 404,
            body: {
              'code': 'UPLOAD_OBJECT_NOT_FOUND',
              'message': 'x',
              'retryable': true,
              'error': 'x',
            },
          ),
          // The retry's recovery finds the object.
          () => _completed(),
        ];
      await w.attachUpload('big.txt', bytes());
      final draft = w.uploads().single;
      expect(
        draft.error,
        'The upload response was lost. Retry to safely resume this upload.',
      );
      expect(draft.canRetry, true);
      expect(directUploadOf(draft).uploadId, _id);
      final requestId = directUploadOf(draft).clientRequestId;
      expect(requestId, isNotNull);

      client.requests.clear();
      await w.retryUpload(draft);
      expect(draft.id, 'att');
      expect(draft.error, isNull);
      expect(
        client.requests,
        containsAllInOrder(['GET $_session', 'POST $_session/complete']),
      );
      expect(
        client.requests.where((r) => r == 'POST /attachments/upload-sessions'),
        isEmpty,
        reason: 'the retry resumes the owned session',
      );
      expect(directUploadOf(draft).clientRequestId, requestId);
    },
  );

  test(
    'large JPEG is resized and oriented before the upload is opened',
    () async {
      client.capabilities['maxBytes'] = 8 << 20;
      final photo = image.Image(width: 2800, height: 40);
      photo.exif.imageIfd.orientation = 6;
      final original = Uint8List(3 * 1024 * 1024)
        ..setAll(0, image.encodeJpg(photo));
      client
        ..on('POST /attachments/upload-sessions', _created)
        ..on('POST $_session/complete', _completed);

      await w.attachUpload('photo.jpg', original);

      final sent = uploaded.single;
      expect(sent.length, lessThan(original.length * .7));
      final session = client.bodies['POST /attachments/upload-sessions'] as Map;
      expect(session['sizeBytes'], sent.length);
      final decoded = image.decodeJpg(sent)!;
      expect(decoded.height, 2560);
      expect(decoded.width, 37);
      expect(decoded.exif.imageIfd.orientation, isNull);
    },
  );

  test('a large still WebP keeps its media type after resizing', () async {
    client.capabilities['maxBytes'] = 8 << 20;
    final photo = image.Image(width: 2800, height: 40, numChannels: 4);
    for (final pixel in photo) {
      pixel.r = 255;
      pixel.a = pixel.x < 900
          ? 0
          : pixel.x < 1800
          ? 128
          : 255;
    }
    final original = _largeWebp(photo);
    client
      ..on('POST /attachments/upload-sessions', _created)
      ..on('POST $_session/complete', _completed);

    await w.attachUpload('photo.webp', original);

    final encodedUpload = uploaded.single;
    expect(encodedUpload.length, lessThan(original.length * .7));
    final decoded = image.decodeWebP(encodedUpload)!;
    expect(decoded.width, 2560);
    expect(decoded.getPixel(400, 0).a, 0);
    expect(decoded.getPixel(1200, 0).a, inInclusiveRange(120, 136));
    expect(decoded.getPixel(2400, 0).a, 255);
    final session = client.bodies['POST /attachments/upload-sessions'] as Map;
    expect(session['mimeType'], 'image/webp');
  });

  test('a large animated WebP uploads all original frames', () async {
    client.capabilities['maxBytes'] = 8 << 20;
    final animation = image.Image(width: 80, height: 40)..frameDuration = 80;
    animation.addFrame(image.Image(width: 80, height: 40)..frameDuration = 90);
    final original = _largeWebp(animation);
    final info = image.WebPDecoder().startDecode(original)!;
    expect(info.hasAnimation, isTrue);
    expect(info.numFrames, 2);
    client
      ..on(
        'POST /attachments/upload-sessions',
        () => _created(mime: 'image/webp'),
      )
      ..on('POST $_session/complete', _completed);

    await w.attachUpload('animated.webp', original);

    expect(uploaded.single, original);
    expect(putMetadata.single, (original.length, 'image/webp'));
  });

  test('a JPEG without sufficient savings uploads unchanged', () async {
    client.capabilities['maxBytes'] = 16 << 20;
    final random = Random(7);
    final photo = image.Image(width: 2500, height: 2200);
    for (final pixel in photo) {
      final rgb = random.nextInt(1 << 24);
      pixel
        ..r = rgb >> 16
        ..g = (rgb >> 8) & 255
        ..b = rgb & 255;
    }
    final original = image.encodeJpg(photo, quality: 85);
    expect(original.length, greaterThanOrEqualTo(_photoBytes));
    client
      ..on('POST /attachments/upload-sessions', _created)
      ..on('POST $_session/complete', _completed);

    await w.attachUpload('busy.jpg', original);

    expect(uploaded.single, original);
  });

  test('an undecodable large photo uploads the original bytes', () async {
    client.capabilities['maxBytes'] = 8 << 20;
    final original = bytes(3 * 1024 * 1024);
    client
      ..on('POST /attachments/upload-sessions', _created)
      ..on('POST $_session/complete', _completed);
    await w.attachUpload('bad.webp', original);
    expect(uploaded.single, original);
  });

  test('a zero-dimension JPEG uploads the original bytes', () async {
    client.capabilities['maxBytes'] = 8 << 20;
    final original = _jpegFixture(zeroDimensions: true);
    final info = image.JpegDecoder().startDecode(original)!;
    expect((info.width, info.height), (0, 0));
    client
      ..on('POST /attachments/upload-sessions', _created)
      ..on('POST $_session/complete', _completed);
    await w.attachUpload('photo.jpg', original);
    expect(uploaded.single.length, original.length);
    expect(uploaded.single, original);
  });

  test(
    'a canceled queued preparation skips capabilities and its timer',
    () async {
      final waitingTimers = <Timer>[];
      await runZoned(
        () async {
          final held = Completer<List<int>>();
          final reading = Completer<void>();
          final busy = _sharedPhoto(() {
            reading.complete();
            return Stream.fromFuture(held.future);
          });
          final busyPreparation = prepareAttachmentPhoto(busy, busy.mimeType)!;
          final queued = _sharedPhoto(
            () => throw StateError('unexpected read'),
          );
          await reading.future;
          final pending = uploadDraft(client, 'channel', queued, (_, _) {});
          queued.cancel.cancel();
          try {
            await expectLater(
              pending,
              throwsA(
                isA<AttachmentUploadClientError>().having(
                  (error) => error.code,
                  'code',
                  'UPLOAD_CANCELED',
                ),
              ),
            );
            expect(
              (
                client.requests.length,
                directUploadOf(queued).clientRequestId,
                waitingTimers.where((timer) => timer.isActive).length,
              ),
              (0, null, 0),
            );
          } finally {
            held.complete(const []);
            await busyPreparation;
          }
        },
        zoneSpecification: ZoneSpecification(
          createTimer: (_, parent, zone, delay, callback) {
            final timer = parent.createTimer(zone, delay, callback);
            if (delay == const Duration(seconds: 60)) waitingTimers.add(timer);
            return timer;
          },
        ),
      );
    },
  );

  for (final alreadyCanceled in [false, true]) {
    test(
      'a ${alreadyCanceled ? 'previously canceled' : 'canceled active'} photo can prepare again',
      () async {
        final original = _jpegFixture();
        final held = Completer<List<int>>();
        final reading = Completer<void>();
        var reads = 0;
        final draft = _sharedPhoto(() {
          reads++;
          if (!alreadyCanceled && reads == 1) {
            reading.complete();
            return Stream.fromFuture(held.future);
          }
          return Stream.value(original);
        });
        client
          ..capabilities['maxBytes'] = 8 << 20
          ..on('POST /attachments/upload-sessions', _created)
          ..on('POST $_session/complete', _completed);
        if (alreadyCanceled) draft.cancel.cancel();
        final canceled = expectLater(
          uploadDraft(client, 'channel', draft, (_, _) {}),
          throwsA(
            isA<AttachmentUploadClientError>().having(
              (error) => error.code,
              'code',
              'UPLOAD_CANCELED',
            ),
          ),
        );
        if (!alreadyCanceled) {
          await reading.future;
          draft.cancel.cancel();
          held.complete(original);
        }
        await canceled;
        draft.cancel = UploadCancellation();
        await uploadDraft(client, 'channel', draft, (_, _) {});

        expect(reads, alreadyCanceled ? 1 : 2);
        expect(uploaded.single.length, lessThan(original.length * .7));
        expect(image.decodeJpg(uploaded.single)!.width, 2560);
      },
    );
  }

  test('a failed PUT retry preserves prepared bytes and metadata', () async {
    client.capabilities['maxBytes'] = 8 << 20;
    final original = _jpegFixture();
    var reads = 0;
    final draft = _sharedPhoto(() {
      reads++;
      return Stream.value(original);
    });
    putStatus = 503;
    client
      ..on(
        'POST /attachments/upload-sessions',
        () => _created(mime: 'image/jpeg'),
      )
      ..on('GET $_session', () => {'uploadId': _id, 'state': 'pending'})
      ..on('POST $_session/complete', () {
        if (uploaded.length < 2) throw _missingObject();
        return _completed();
      });
    await expectLater(
      uploadDraft(client, 'channel', draft, (_, _) {}),
      throwsA(
        isA<AttachmentUploadClientError>().having(
          (error) => error.code,
          'code',
          'UPLOAD_OBJECT_PUT_UNCERTAIN',
        ),
      ),
    );
    final firstSession =
        client.bodies['POST /attachments/upload-sessions'] as Map;
    final sent = uploaded.single;
    expect(sent.length, lessThan(original.length * .7));

    draft.cancel.cancel();
    draft.cancel = UploadCancellation();
    putStatus = 200;
    await uploadDraft(client, 'channel', draft, (_, _) {});

    expect(reads, 1);
    expect(uploaded, [sent, sent]);
    expect(putMetadata, [
      (sent.length, 'image/jpeg'),
      (sent.length, 'image/jpeg'),
    ]);
    expect(client.bodies['POST /attachments/upload-sessions'], firstSession);
    expect(firstSession['filename'], 'photo.jpg');
    expect(firstSession['sizeBytes'], sent.length);
    expect(firstSession['mimeType'], 'image/jpeg');
  });

  test(
    'a rejected PUT is not retryable and names the storage status',
    () async {
      putStatus = 403;
      client.on('POST /attachments/upload-sessions', _created);
      await w.attachUpload('big.txt', bytes());
      final draft = w.uploads().single;
      expect(draft.error, 'Direct object upload failed with HTTP {status}.');
      expect(directUploadOf(draft).errorValues, {'status': '403'});
      expect(draft.canRetry, false);
      expect(client.requests, contains('DELETE $_session'));
    },
  );

  test('removing a chip that owns an unfinished session cancels it', () async {
    putStatus = 503;
    client
      ..on('POST /attachments/upload-sessions', _created)
      ..on('GET $_session', () => {'uploadId': _id, 'state': 'pending'})
      ..on(
        'POST $_session/complete',
        () => throw RaftApiException.response(
          'x',
          status: 404,
          body: {
            'code': 'UPLOAD_OBJECT_NOT_FOUND',
            'message': 'x',
            'retryable': true,
            'error': 'x',
          },
        ),
      );
    await w.attachUpload('big.txt', bytes());
    final draft = w.uploads().single;
    final events = <UploadSessionChange>[];
    final sub = UploadSessionEvents.changes.listen(events.add);
    client.requests.clear();
    w.removeUpload(draft);
    await Future<void>.delayed(Duration.zero);
    expect(client.requests, ['DELETE $_session']);
    expect(events.single.uploadId, _id);
    expect(events.single.canceled, true);
    await sub.cancel();
  });

  test('a channel asked for twice before its load starts is read once', () async {
    final model = RecoverableUploads.of(w);
    // The composer slot and the composer both read the accessory in one build.
    model.visible('channel', const {});
    model.visible('channel', const {});
    await pumpEventQueue();
    expect(
      client.requests.where(
        (r) => r == 'GET /attachments/upload-sessions/channel/active',
      ),
      hasLength(1),
    );
  });

  testWidgets(
    'unfinished uploads of the channel show in a banner with Cancel upload',
    (tester) async {
      client.on(
        'GET /attachments/upload-sessions/channel/active',
        () => {
          'uploads': [
            {
              'uploadId': _id,
              'filename': 'movie.mov',
              'mimeType': 'video/quicktime',
              'sizeBytes': 9,
              'state': 'pending',
              'expiresAt': '2026-10-24T00:00:00.000Z',
            },
            {'uploadId': 'other', 'filename': 'bad.bin', 'state': 'weird'},
          ],
        },
      );
      client.on('DELETE $_session', () => {});
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ListenableBuilder(
                listenable: w,
                builder: (context, _) =>
                    recoverableUploadsFor(context, w, thread: false) ??
                    const Text('none'),
              ),
            ),
          ),
        ),
      );
      expect(find.text('none'), findsOneWidget);
      await tester.pump();
      await tester.pump();
      expect(find.text('One unfinished upload'), findsOneWidget);
      expect(find.text('movie.mov'), findsOneWidget);
      expect(
        find.text('bad.bin'),
        findsNothing,
        reason: 'a row Web would refuse is dropped',
      );
      await tester.tap(find.text('Cancel upload'));
      await tester.pump();
      await tester.pump();
      expect(client.requests, contains('DELETE $_session'));
      expect(find.text('none'), findsOneWidget);
    },
  );
}
