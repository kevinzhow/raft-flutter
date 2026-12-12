import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart'
    show LogicalKeyboardKey, MethodCall, MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_client/system_proxy.dart';
import 'package:raft_flutter/data/source_time_formatter.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_comment_composer.dart';
import 'package:raft_flutter/features/artifacts/artifact_comment_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_comment_store.dart';
import 'package:raft_flutter/features/composer_slot.dart';
import 'package:raft_ui/raft_ui.dart';

import '../../../packages/raft_client/test/support/dictation_loopback_tls.dart';

const _held = ValueKey('composer-voice-dictation-hold-popover');
const _mic = ValueKey('composer-dictation');
const _bridge = MethodChannel('app.raft/dictation-capture');
const _channel = 'ca637c27-17b7-4363-8b55-5129588e474c';

class _Trust extends HttpOverrides {
  final SecurityContext trust = SecurityContext(withTrustedRoots: false)
    ..setTrustedCertificatesBytes(utf8.encode(dictationTestCertificate));

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(trust);
}

class _Client extends RaftClient {
  _Client(this.wire)
    : super(
        origin: 'https://fixture.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = _PermitApi(wire),
      );

  final _Wire wire;

  final sentComments = <Object?>[];

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    expect(path, '/artifacts/fixture/comments');
    return {'comments': []};
  }

  @override
  Future<dynamic> post(String path, {dynamic data}) async {
    if (path == '/artifacts/fixture/comments') {
      sentComments.add(data['body']);
      return {
        'comment': {'id': 'sent', 'version': 1, 'body': data['body']},
      };
    }
    expect(path, '/feature-flags/evaluate');
    return {
      'evaluations': [
        {'key': 'voice_dictation_v1', 'enabled': true},
        {'key': 'voice_feedback_sample_v0', 'enabled': wire.feedbackEnabled},
      ],
    };
  }
}

enum _DictationRestriction {
  readOnly,
  paused,
  shared,
  offline,
  busy,
  uploadPending,
}

class _RestrictedWorkspace extends WorkspaceController {
  _RestrictedWorkspace(super.client) : super(ownsClient: false);

  _DictationRestriction? restriction;

  @override
  bool conversationPausedFor({required bool thread}) =>
      restriction == _DictationRestriction.paused;

  @override
  bool sharedBlocked({bool thread = false}) =>
      restriction == _DictationRestriction.shared;
}

class _PermitApi implements HttpClientAdapter {
  _PermitApi(this.wire);
  final _Wire wire;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final Map<String, Object> body;
    var status = HttpStatus.ok;
    switch (options.uri.path) {
      case '/api/public/client-config':
        wire.configReads++;
        await wire.holdConfig;
        body = {if (wire.privacyMode) 'privacyMode': true};
      case '/api/auth/login':
        body = {
          'accessToken': 'fixture',
          'refreshToken': 'fixture',
          'user': {'id': 'viewer'},
        };
      case '/api/voice/dictation/permits':
        wire.permits++;
        wire.permitChannels.add((options.data as Map)['channelId'] as String?);
        await wire.releasePermit.future;
        if (wire.dropPermitConnection) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'Fixture disconnected before the response.',
          );
        }
        if (wire.plainPermitStatus case final status?) {
          return ResponseBody.fromString(
            'Fixture permit refused',
            status,
            headers: {
              Headers.contentTypeHeader: ['text/plain'],
            },
          );
        }
        if (wire.denyQuota) {
          status = HttpStatus.tooManyRequests;
          body = {
            'code': 'dictation_quota_exceeded',
            'error': 'Daily voice dictation limit reached.',
            'retryAfterSeconds': 6,
            'details': {
              'usedSeconds': 60,
              'limitSeconds': 60,
              'resetsAt': wire.quotaReset,
            },
          };
        } else {
          body = {
            'permit': 'fixture-permit',
            'sessionId': 'fixture-feedback-session',
            'url': wire.peerUrl,
            'expiresAt': '2030-01-01T00:00:00Z',
            'maxDurationSeconds': 30,
            'quota': {
              'usedSeconds': 0,
              'limitSeconds': 60,
              'remainingSeconds': 60,
              'resetsAt': wire.quotaReset,
            },
          };
        }
      case '/api/voice/dictation/feedback':
        expect(options.headers['X-Server-Id'], 'server');
        wire.feedbackReports.add(
          Map<String, Object?>.from(options.data as Map),
        );
        if (wire.feedbackFailures > 0) {
          wire.feedbackFailures--;
          return ResponseBody.fromString(
            '{"code":"voice_feedback_unavailable","error":"Try again."}',
            HttpStatus.serviceUnavailable,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString('', HttpStatus.noContent);
      default:
        return ResponseBody.fromString('{}', HttpStatus.notFound);
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Wire {
  _Wire(this._server);

  final HttpServer _server;
  final releasePermit = Completer<void>();
  final controls = <Map<String, dynamic>>[];
  final pcm = <int>[];
  final sockets = <WebSocket>[];
  final feedbackReports = <Map<String, Object?>>[];
  final permitChannels = <String?>[];
  var permits = 0;
  int? plainPermitStatus;
  bool dropPermitConnection = false;
  var configReads = 0;
  var feedbackFailures = 0;
  bool feedbackEnabled = false;
  bool privacyMode = false;
  Future<void>? holdConfig;
  bool finishOnStop = true;
  bool denyQuota = false;
  String quotaReset = '2030-01-02T00:00:00Z';

  String get peerUrl => 'wss://127.0.0.1:${_server.port}/peer';

  static Future<_Wire> start() async {
    final tls = SecurityContext()
      ..useCertificateChainBytes(utf8.encode(dictationTestCertificate))
      ..usePrivateKeyBytes(utf8.encode(dictationTestKey));
    final server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      tls,
    );
    final wire = _Wire(server);
    server.listen(wire._handle);
    return wire;
  }

  Future<void> _handle(HttpRequest request) async {
    final socket = await WebSocketTransformer.upgrade(request);
    sockets.add(socket);
    await for (final frame in socket) {
      if (frame is List<int>) {
        pcm.addAll(frame);
        continue;
      }
      final control = jsonDecode(frame as String) as Map<String, dynamic>;
      controls.add(control);
      if (control['deck'] == 'start') socket.add('{"deck":"ready"}');
      if (control['deck'] == 'stop' && finishOnStop) {
        socket.add(
          '{"deck":"text","text":"fixture words","stable_len":13,"refined":true}',
        );
        socket.add('{"deck":"done"}');
      }
    }
  }

  Future<void> close() async {
    if (!releasePermit.isCompleted) releasePermit.complete();
    await _server.close(force: true);
    await Future.wait([for (final socket in sockets) socket.close()]);
  }
}

class _Recorder {
  final calls = <String>[];
  final permission = Completer<bool>();
  Future<void>? holdCancellation;
  bool denyNextRequest = false;
  Completer<Uint8List?>? _reading;

  void emit(Uint8List frame) => _reading!.complete(frame);

  Future<Object?> handle(MethodCall call) async {
    calls.add(call.method);
    switch (call.method) {
      case 'available':
        return true;
      case 'requestPermission':
        if (denyNextRequest) {
          denyNextRequest = false;
          return false;
        }
        return permission.future;
      case 'start':
        return 'recording';
      case 'read':
        return (_reading = Completer<Uint8List?>()).future;
      case 'flush':
        _reading?.complete(Uint8List.fromList([1, 0]));
        return Uint8List.fromList([2, 0]);
      case 'cancel':
        await holdCancellation;
        if (_reading?.isCompleted == false) _reading!.complete(null);
        return null;
      default:
        throw StateError('Unexpected capture request ${call.method}');
    }
  }
}

Future<void> _until(
  WidgetTester tester,
  bool Function() satisfied, {
  String Function()? reason,
}) async {
  for (var attempt = 0; attempt < 200 && !satisfied(); attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 10));
  }
  expect(satisfied(), isTrue, reason: reason?.call());
}

Future<void> _withComposer(
  WidgetTester tester,
  Future<void> Function(_Wire, _Client, _Recorder) body, {
  Size size = const Size(856, 944),
  void Function(_Wire)? configure,
  String initialDraft = 'Keep',
  bool thread = false,
  bool comment = false,
  void Function(WorkspaceController)? conversation,
  bool structuredQuotes = false,
  bool nestedRoute = false,
  ValueNotifier<_DictationRestriction?>? restriction,
  ValueChanged<String>? onDraftChanged,
  Future<bool> Function(String)? onSend,
}) async {
  final overrides = HttpOverrides.current;
  final proxy = SystemProxy.instance;
  final direct = SystemProxy()
    ..configure(const ProxySettings(mode: ProxyMode.direct));
  HttpOverrides.global = _Trust();
  SystemProxy.instance = direct;
  addTearDown(() async {
    HttpOverrides.global = overrides;
    SystemProxy.instance = proxy;
    await direct.dispose();
  });
  final (wire, client) = (await tester.runAsync(() async {
    final wire = await _Wire.start();
    configure?.call(wire);
    final client = _Client(wire);
    await client
        .login('test@localhost.invalid', 'test')
        .timeout(const Duration(seconds: 3));
    client.selectServer('server');
    return (wire, client);
  }))!;
  final recorder = _Recorder();
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_bridge, recorder.handle);
  final workspace = _RestrictedWorkspace(client)
    ..server = RaftRecord({'id': 'server', 'role': 'member'})
    ..channel = RaftChannel({'id': _channel, 'joined': true});
  final handle = RaftComposerHandle();
  final comments = comment ? ArtifactCommentStore(workspace, 'fixture') : null;

  Widget composer(_DictationRestriction? blocked) {
    workspace.restriction = blocked;
    client.restoredOffline = blocked == _DictationRestriction.offline;
    workspace.channel = RaftChannel({
      'id': _channel,
      'joined': true,
      if (blocked == _DictationRestriction.readOnly)
        'readOnlyReason': 'fixture-read-only',
    });
    conversation?.call(workspace);
    if (comments != null) {
      return ArtifactCommentComposer(
        store: comments,
        version: 1,
        place: const ArtifactCommentPlace(),
      );
    }
    return ComposerSlot(
      controller: workspace,
      thread: thread,
      handoff: (handle: handle, active: () => true),
      builder: (context, voice) => RaftComposer(
        handle: handle,
        initialDraft: initialDraft,
        structuredQuotes: structuredQuotes,
        enabled: blocked != _DictationRestriction.offline,
        canSend: blocked != _DictationRestriction.uploadPending,
        submitBusy: blocked == _DictationRestriction.busy,
        dictation: voice,
        onDraftChanged: onDraftChanged,
        onSend: onSend ?? (draft) async => false,
      ),
    );
  }

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  try {
    final home = Scaffold(
      body: restriction == null
          ? composer(null)
          : ValueListenableBuilder(
              valueListenable: restriction,
              builder: (_, value, _) => composer(value),
            ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: nestedRoute
            ? Navigator(
                onGenerateRoute: (_) =>
                    MaterialPageRoute<void>(builder: (_) => home),
              )
            : home,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(_mic), findsOneWidget);
    expect(recorder.calls, ['available']);
    await body(wire, client, recorder);
  } finally {
    await tester.pumpWidget(const SizedBox());
    comments?.dispose();
    workspace.dispose();
    if (!wire.releasePermit.isCompleted) wire.releasePermit.complete();
    var disposed = false;
    unawaited(client.dispose().then((_) => disposed = true));
    await _until(tester, () => disposed);
    await tester.runAsync(
      () => wire.close().timeout(const Duration(seconds: 2)),
    );
    // The client websocket close handshake can leave a fake-clock deadline
    // even after the real peer and capture have both shut down.
    await tester.pump(const Duration(seconds: 6));
    messenger.setMockMethodCallHandler(_bridge, null);
  }
}

Future<void> _imeInput(
  WidgetTester tester,
  String text,
  int end, {
  bool composing = true,
}) async {
  tester.testTextInput.updateEditingValue(
    TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: end),
      composing: composing ? TextRange(start: 5, end: end) : TextRange.empty,
    ),
  );
  await tester.pump();
}

bool _dictationIdle(WidgetTester tester) =>
    tester.widget<RaftComposerAction>(find.byKey(_mic)).tooltip ==
    'Start voice dictation';

Finder _recordingHalo(Finder mic) => find.descendant(
  of: mic,
  matching: find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.size == const Size.square(44),
    skipOffstage: false,
  ),
  skipOffstage: false,
);

void main() {
  final android = TargetPlatformVariant.only(TargetPlatform.android);
  const replies = 'd4b5dbce-878b-446e-91a7-2bceaeac4680';
  for (final kind in ['dm', 'lounge', 'thread', 'first reply']) {
    final thread = kind == 'thread' || kind == 'first reply';
    testWidgets('dictation targets the writable $kind composer', (
      tester,
    ) async {
      await _withComposer(
        tester,
        (wire, _, recorder) async {
          wire.releasePermit.complete();
          recorder.permission.complete(true);
          await tester.runAsync(() => tester.tap(find.byKey(_mic)));
          await _until(tester, () => wire.controls.isNotEmpty);
          expect(wire.permitChannels, [
            thread ? (kind == 'thread' ? replies : null) : _channel,
          ]);
          await tester.runAsync(() => tester.tap(find.byKey(_mic)));
          await _until(
            tester,
            () => find.text('Keep fixture words').evaluate().isNotEmpty,
          );
        },
        thread: thread,
        conversation: (workspace) {
          if (!thread) {
            workspace.channel = RaftChannel({
              'id': _channel,
              if (kind == 'dm') 'type': 'dm',
              if (kind == 'lounge') 'loungeAgentId': 'agent',
            });
            return;
          }
          // A discussion can be open beside an unrelated, read-only channel.
          workspace.dms = [
            RaftChannel({'id': 'source', 'type': 'dm'}),
          ];
          workspace.channel = RaftChannel({
            'id': _channel,
            'readOnlyReason': 'other',
          });
          workspace.messageDomain.state.threadParent = RaftMessage({
            'id': 'parent',
            'channelId': 'source',
          });
          workspace.threadChannelId = kind == 'thread' ? replies : null;
        },
      );
    }, variant: android);
  }

  testWidgets('switching first replies retires pending microphone permission', (
    tester,
  ) async {
    late WorkspaceController owner;
    await _withComposer(
      tester,
      (wire, _, recorder) async {
        await tester.tap(find.byKey(_mic));
        await tester.pump();
        expect(recorder.calls, ['available', 'requestPermission']);
        // Neither thread has a server ID yet. A null ID alone cannot own the edit.
        owner.messageDomain.state.threadParent = RaftMessage({
          'id': 'another-parent',
          'channelId': _channel,
        });
        recorder.permission.complete(true);
        await tester.pumpAndSettle();
        expect(wire.permits, 0);
        expect(recorder.calls, isNot(contains('start')));
        expect(find.text('Keep'), findsOneWidget);
      },
      thread: true,
      conversation: (workspace) {
        owner = workspace;
        workspace.messageDomain.state.threadParent = RaftMessage({
          'id': 'first-parent',
          'channelId': _channel,
        });
      },
    );
  }, variant: android);

  testWidgets(
    'standalone Artifact waits for final words without borrowing the open chat',
    (tester) async {
      await _withComposer(
        tester,
        (wire, client, recorder) async {
          wire.releasePermit.complete();
          recorder.permission.complete(true);
          await tester.runAsync(() => tester.tap(find.byKey(_mic)));
          await _until(tester, () => wire.controls.isNotEmpty);
          expect(wire.permitChannels, [null]);
          await tester.runAsync(() async {
            wire.sockets.single.add(
              '{"deck":"text","text":"temporary","stable_len":0}',
            );
          });
          await _until(
            tester,
            () => find
                .text('temporary', findRichText: true)
                .evaluate()
                .isNotEmpty,
          );
          expect(
            tester
                .widget<EditableText>(find.byType(EditableText))
                .controller
                .text,
            isEmpty,
          );
          expect(client.sentComments, isEmpty);
          await tester.runAsync(
            () =>
                tester.tap(find.byKey(const ValueKey('artifact-comment-send'))),
          );
          await _until(tester, () => client.sentComments.isNotEmpty);
          expect(client.sentComments, [
            [
              {'type': 'text', 'text': 'fixture words'},
            ],
          ]);
        },
        comment: true,
        size: const Size(390, 844),
      );
    },
    variant: android,
  );

  for (final consent in [false, true]) {
    testWidgets(
      'dictation feedback sends only on Submit (consent=$consent)',
      (tester) => _withComposer(
        tester,
        (wire, _, recorder) async {
          wire.releasePermit.complete();
          recorder.permission.complete(true);
          expect(find.text('Report issue'), findsNothing);
          await tester.runAsync(() => tester.tap(find.byKey(_mic)));
          await _until(tester, () => wire.controls.isNotEmpty);
          await tester.runAsync(() async {
            wire.sockets.single.add(
              '{"deck":"text","text":"raw fixture","stable_len":11}',
            );
          });
          await _until(
            tester,
            () => find
                .text('Keep raw fixture', findRichText: true)
                .evaluate()
                .isNotEmpty,
          );
          expect(find.text('Report issue'), findsNothing);
          await tester.runAsync(() => tester.tap(find.byKey(_mic)));
          await _until(
            tester,
            () => find.text('Keep fixture words').evaluate().isNotEmpty,
          );

          expect(find.text('Report issue'), findsOneWidget);
          expect(wire.feedbackReports, isEmpty);
          await tester.tap(find.text('Report issue'));
          await tester.pump();
          final checkbox = find.byKey(
            const ValueKey('composer-dictation-feedback-consent'),
          );
          final semantics = tester.ensureSemantics();
          try {
            await tester.pump();
            final data = tester.getSemantics(checkbox).getSemanticsData();
            expect(data.flagsCollection.isChecked.name, 'isFalse');
          } finally {
            semantics.dispose();
          }
          if (consent) {
            await tester.tap(checkbox);
            await tester.pump();
          }
          await tester.tap(find.text('Wrong words'));
          await tester.enterText(
            find.byKey(const ValueKey('composer-dictation-feedback-note')),
            '  report note  ',
          );
          expect(wire.feedbackReports, isEmpty);
          await tester.runAsync(() => tester.tap(find.text('Submit')));
          if (!consent) {
            await _until(
              tester,
              () => find
                  .text("Couldn't send feedback. Try again.")
                  .evaluate()
                  .isNotEmpty,
            );
            expect(wire.feedbackReports, hasLength(1));
            await tester.runAsync(() => tester.tap(find.text('Submit')));
          }
          await _until(
            tester,
            () => find.text('Thanks for the feedback.').evaluate().isNotEmpty,
          );
          final report = {
            'sessionId': 'fixture-feedback-session',
            'rating': 'bad',
            'tags': ['wrong_word'],
            'note': 'report note',
            if (consent)
              'sample': {
                'consent': true,
                'raw': 'raw fixture',
                'refined': 'fixture words',
              },
          };
          expect(wire.feedbackReports, [report, if (!consent) report]);
          await tester.tap(find.bySemanticsLabel('Dismiss feedback prompt'));
          await tester.pumpAndSettle();
          expect(find.text('Report issue'), findsNothing);
          expect(find.text('Thanks for the feedback.'), findsNothing);
          expect(find.text('Keep fixture words'), findsOneWidget);
        },
        configure: (wire) {
          wire.feedbackEnabled = true;
          wire.feedbackFailures = consent ? 0 : 1;
        },
        size: const Size(390, 844),
      ),
      variant: android,
    );
  }

  testWidgets(
    'dictation feedback can submit from the owned expanded phone editor',
    (tester) {
      const draft = 'First line\nSecond line\nThird line';
      return _withComposer(
        tester,
        (wire, _, recorder) async {
          wire.releasePermit.complete();
          recorder.permission.complete(true);
          await tester.runAsync(() => tester.tap(find.byKey(_mic)));
          await _until(tester, () => wire.controls.isNotEmpty);
          await tester.runAsync(() => tester.tap(find.byKey(_mic)));
          await _until(
            tester,
            () => find.text('Report issue').evaluate().isNotEmpty,
          );

          await tester.tap(find.byKey(const ValueKey('composer-expand')));
          await tester.pumpAndSettle();
          final sheet = find.byType(RaftComposerExpandedView);
          expect(
            tester.widget<RaftComposerExpandedView>(sheet).form,
            RaftSurfaceForm.sheet,
          );
          final editor = find.descendant(
            of: sheet,
            matching: find.byType(EditableText),
          );
          final controller = tester.widget<EditableText>(editor).controller;
          final draftBeforeReport = controller.value;
          expect(draftBeforeReport.text, '$draft fixture words');
          await tester.showKeyboard(editor);
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          await tester.pumpAndSettle();

          final report = find.descendant(
            of: sheet,
            matching: find.text('Report issue'),
          );
          expect(report.hitTestable(), findsOneWidget);
          expect(
            find.text('Report issue', skipOffstage: false),
            findsOneWidget,
          );
          await tester.tap(report);
          await tester.pumpAndSettle();
          final note = find.byKey(
            const ValueKey('composer-dictation-feedback-note'),
          );
          expect(note.hitTestable(), findsOneWidget);
          await tester.enterText(note, 'Report from expanded editor');
          await tester.pumpAndSettle();
          expect(tester.testTextInput.isVisible, isTrue);
          expect(wire.feedbackReports, isEmpty);

          final submit = find.descendant(
            of: sheet,
            matching: find.text('Submit'),
          );
          expect(submit.hitTestable(), findsOneWidget);
          expect(tester.getRect(submit).bottom, lessThanOrEqualTo(544));
          await tester.runAsync(() => tester.tap(submit));
          await _until(
            tester,
            () => find.text('Thanks for the feedback.').evaluate().isNotEmpty,
          );
          expect(wire.feedbackReports, [
            {
              'sessionId': 'fixture-feedback-session',
              'rating': 'bad',
              'note': 'Report from expanded editor',
            },
          ]);
          expect(controller.value, draftBeforeReport);
          expect(tester.takeException(), isNull);
        },
        configure: (wire) => wire.feedbackEnabled = true,
        size: const Size(390, 844),
        initialDraft: draft,
      );
    },
    variant: android,
  );

  testWidgets(
    'dictation feedback stays hidden while privacy is unknown or on',
    (tester) {
      final release = Completer<void>();
      return _withComposer(
        tester,
        (wire, _, recorder) async {
          try {
            wire.releasePermit.complete();
            recorder.permission.complete(true);
            await tester.runAsync(() => tester.tap(find.byKey(_mic)));
            await _until(tester, () => wire.controls.isNotEmpty);
            await tester.runAsync(() => tester.tap(find.byKey(_mic)));
            await _until(
              tester,
              () => find.text('Keep fixture words').evaluate().isNotEmpty,
            );
            expect(wire.configReads, 1);
            expect(find.text('Report issue'), findsNothing);
            expect(wire.feedbackReports, isEmpty);
          } finally {
            release.complete();
          }
          await tester.pumpAndSettle();
          expect(find.text('Report issue'), findsNothing);

          await tester.runAsync(() => tester.tap(find.byKey(_mic)));
          await _until(
            tester,
            () =>
                wire.controls
                    .where((frame) => frame['deck'] == 'start')
                    .length ==
                2,
          );
          await tester.runAsync(() => tester.tap(find.byKey(_mic)));
          await _until(
            tester,
            () => find
                .text('Keep fixture words fixture words')
                .evaluate()
                .isNotEmpty,
          );
          expect(find.text('Report issue'), findsNothing);
          expect(wire.feedbackReports, isEmpty);
        },
        configure: (wire) {
          wire.feedbackEnabled = true;
          wire.privacyMode = true;
          wire.holdConfig = release.future;
        },
      );
    },
    variant: android,
  );

  testWidgets(
    'dictation feedback retires when a route covers its composer',
    (tester) => _withComposer(tester, (wire, _, recorder) async {
      wire.releasePermit.complete();
      recorder.permission.complete(true);
      await tester.runAsync(() => tester.tap(find.byKey(_mic)));
      await _until(tester, () => wire.controls.isNotEmpty);
      await tester.runAsync(() => tester.tap(find.byKey(_mic)));
      await _until(
        tester,
        () => find.text('Keep fixture words').evaluate().isNotEmpty,
      );
      await tester.tap(find.text('Report issue'));
      await tester.pump();
      expect(find.text('Submit'), findsOneWidget);
      final navigator = Navigator.of(tester.element(find.byType(RaftComposer)));
      unawaited(
        navigator.push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('Covered')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Covered'), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(find.text('Report issue'), findsNothing);
      expect(find.text('Submit'), findsNothing);
      expect(find.text('Keep fixture words'), findsOneWidget);
      expect(wire.feedbackReports, isEmpty);
    }, configure: (wire) => wire.feedbackEnabled = true),
    variant: android,
  );

  testWidgets('cancelled projection stays retired while the recorder drains', (
    tester,
  ) async {
    final sent = <String>[];
    await _withComposer(
      tester,
      (wire, _, recorder) async {
        final release = Completer<void>();
        recorder.holdCancellation = release.future;
        try {
          wire.releasePermit.complete();
          recorder.permission.complete(true);
          final field = find.byType(EditableText);
          await tester.showKeyboard(field);
          final original = tester.widget<EditableText>(field).controller.value;
          await tester.runAsync(() => tester.tap(find.byKey(_mic)));
          await _until(tester, () => wire.controls.isNotEmpty);
          final preview = find.text('Keep partial', findRichText: true);
          await tester.runAsync(() async {
            wire.sockets.single.add(
              '{"deck":"text","text":"partial","stable_len":0}',
            );
          });
          await _until(tester, () => preview.evaluate().isNotEmpty);

          tester.testTextInput.enterText('Changed');
          tester.testTextInput.updateEditingValue(original);
          await _until(tester, () => recorder.calls.contains('cancel'));
          await tester.pump();
          final voice = tester
              .widget<RaftComposer>(find.byType(RaftComposer))
              .dictation!;
          final mic = tester.widget<RaftComposerAction>(find.byKey(_mic));
          expect(preview, findsNothing);
          expect(voice.pending, isFalse);
          expect(mic.glyph, RaftGlyph.mic);
          expect(mic.tooltip, 'Start voice dictation');
          expect(mic.onPressed, isNull);
          expect(release.isCompleted, isFalse);
          await tester.tap(find.byKey(_mic), warnIfMissed: false);
          await tester.tap(find.byKey(const ValueKey('composer-submit')));
          await tester.pump();
          expect(sent, ['Keep']);
          expect(wire.permits, 1);
          expect(wire.controls.map((frame) => frame['deck']), ['start']);
        } finally {
          release.complete();
          await _until(
            tester,
            () =>
                tester.widget<RaftComposerAction>(find.byKey(_mic)).onPressed !=
                null,
          );
        }
      },
      onSend: (draft) async {
        sent.add(draft);
        return false;
      },
    );
  }, variant: android);

  for (final remove in [true, false]) {
    testWidgets(
      'quote editor revokes live capture on ${remove ? 'removal' : 'field switch'}',
      (tester) => _withComposer(
        tester,
        (wire, _, recorder) async {
          wire.releasePermit.complete();
          recorder.permission.complete(true);
          final reply = find.byWidgetPredicate(
            (widget) =>
                widget is EditableText && widget.controller.text == 'Reply',
          );
          final intro = find.byWidgetPredicate(
            (widget) =>
                widget is EditableText && widget.controller.text == 'Intro',
          );
          await tester.showKeyboard(reply);
          final editor = tester.widget<EditableText>(reply);
          final original = editor.controller.value;
          await tester.runAsync(() => tester.tap(find.byKey(_mic)));
          await _until(tester, () => wire.controls.isNotEmpty);
          expect(editor.focusNode.hasFocus, isTrue);

          if (remove) {
            await tester.tap(find.bySemanticsLabel('Remove quote'));
            await tester.pump();
            expect(find.byType(RaftComposerQuoteChip), findsNothing);
          } else {
            await tester.tap(intro);
            await tester.pump();
            expect(
              tester.widget<EditableText>(intro).focusNode.hasFocus,
              isTrue,
            );
          }
          expect(editor.controller.value, original);
          await _until(tester, () => recorder.calls.contains('cancel'));
          expect(
            recorder.calls.where((call) => call == 'cancel'),
            hasLength(1),
          );
          expect(wire.controls.map((frame) => frame['deck']), ['start']);
        },
        initialDraft: 'Intro\n\n> Quote\n> msg=1234abcd\n\nReply',
        structuredQuotes: true,
        size: const Size(390, 844),
      ),
      variant: android,
    );
  }

  for (final reducedMotion in [false, true]) {
    testWidgets(
      'the mic halo follows PCM without changing the action: reduced motion $reducedMotion',
      (tester) {
        if (reducedMotion) {
          tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(
            tester
                .binding
                .platformDispatcher
                .clearAccessibilityFeaturesTestValue,
          );
        }
        final restriction = ValueNotifier<_DictationRestriction?>(null);
        addTearDown(restriction.dispose);
        return _withComposer(tester, (wire, _, recorder) async {
          final mic = find.byKey(_mic);
          final action = tester.renderObject(mic);
          final bounds = tester.getRect(mic);
          expect(bounds.size, const Size.square(32));
          final hitLocations = [
            bounds.center,
            bounds.centerLeft.translate(-.5, 0),
            bounds.centerRight.translate(.5, 0),
          ];
          List<bool> hits() => [
            for (final point in hitLocations)
              tester
                  .hitTestOnBinding(point)
                  .path
                  .any((hit) => identical(hit.target, action)),
          ];
          final idleHits = hits();
          expect(idleHits.first, isTrue);
          final halo = _recordingHalo(mic);
          final ink = RaftTokens.of(tester.element(mic));
          final selected = ink.colors['selected']!;
          void expectHalo(
            double radius,
            double opacity, {
            required bool started,
          }) {
            if (!started) return;
            expect(halo, findsOneWidget);
            expect(
              halo,
              paints
                ..circle(
                  radius: reducedMotion ? 17 : radius,
                  color: selected.withValues(
                    alpha: reducedMotion ? .35 : opacity,
                  ),
                )
                ..circle(radius: 14, color: selected),
            );
          }

          expect(halo, findsNothing);
          recorder.permission.complete(true);
          TestGesture? hold;
          if (reducedMotion) {
            hold = (await tester.runAsync(
              () => tester.startGesture(bounds.center),
            ))!;
            await tester.pump(const Duration(milliseconds: 350));
          } else {
            hold = null;
            await tester.runAsync(() => tester.tap(mic));
          }
          try {
            await _until(tester, () => wire.permits == 1);
            final haloStarted = halo.evaluate().isNotEmpty;
            expectHalo(16, .25, started: haloStarted);
            final glyph = tester.widget<RaftIcon>(
              find.descendant(of: mic, matching: find.byType(RaftIcon)),
            );
            expect(tester.getRect(mic), bounds);
            expect(tester.renderObject(mic), same(action));
            expect(hits(), idleHits);
            wire.releasePermit.complete();
            await _until(tester, () => wire.controls.isNotEmpty);
            expect(wire.controls.first['mode'], hold == null ? 'tap' : 'hold');

            // Alternating +2048 and -2048 for 100 ms yields 0.0625 normalized RMS.
            final voice = Uint8List(3200);
            final samples = ByteData.sublistView(voice);
            for (var i = 0; i < voice.length; i += 2) {
              samples.setInt16(i, i % 4 == 0 ? 2048 : -2048, Endian.little);
            }
            final quiet = Uint8List(3200);
            final composer = tester.widget<RaftComposer>(
              find.byType(RaftComposer),
            );
            await tester.runAsync(() async => recorder.emit(voice));
            await _until(tester, () => wire.pcm.length == voice.length);
            expectHalo(16 + 6 * .3927, .25 + .35 * .3927, started: haloStarted);
            expect(
              tester.widget<RaftComposer>(find.byType(RaftComposer)),
              same(composer),
            );
            await tester.runAsync(() async => recorder.emit(quiet));
            await _until(
              tester,
              () => wire.pcm.length == voice.length + quiet.length,
            );
            expectHalo(16 + 6 * .2632, .25 + .35 * .2632, started: haloStarted);
            expect(wire.pcm, orderedEquals([...voice, ...quiet]));
            expect(hits(), idleHits);

            if (hold == null) {
              await tester.runAsync(() => tester.tap(mic));
              await _until(tester, () => _dictationIdle(tester));
              expect(wire.controls.map((frame) => frame['deck']), [
                'start',
                'stop',
              ]);
              expect(
                recorder.calls.where((call) => call == 'flush'),
                hasLength(1),
              );
              expect(tester.renderObject(mic), same(action));
            } else {
              restriction.value = _DictationRestriction.readOnly;
              await tester.pump();
              expect(mic, findsNothing);
              await _until(
                tester,
                () => recorder.calls.contains('cancel'),
                reason: () => 'capture calls: ${recorder.calls}',
              );
              expect(wire.controls.map((frame) => frame['deck']), ['start']);
              expect(recorder.calls, isNot(contains('flush')));
              await hold.cancel();
              hold = null;
              restriction.value = null;
              await tester.pump();
              await _until(tester, () => _dictationIdle(tester));
            }
            expect(halo, findsNothing);
            expect(tester.getRect(mic), bounds);
            expect(
              haloStarted,
              isTrue,
              reason: 'The recording face never painted a halo',
            );
            expect(glyph.glyph, RaftGlyph.mic);
            expect(glyph.size, 18);
            expect(glyph.color, ink.ui.stickerInk);
          } finally {
            await hold?.cancel();
          }
        }, restriction: restriction);
      },
      variant: android,
    );
  }

  testWidgets(
    'the single PCM halo follows a recording into the expanded composer',
    (tester) => _withComposer(
      tester,
      (wire, _, recorder) async {
        final inline = find.byKey(_mic);
        final selected = RaftTokens.of(tester.element(inline))
            .colors['selected']!;
        final voice = Uint8List(3200);
        for (var i = 1; i < voice.length; i += 2) {
          voice[i] = 8; // 16-bit little-endian samples of +2048.
        }
        wire.releasePermit.complete();
        recorder.permission.complete(true);
        await tester.runAsync(() => tester.tap(inline));
        await _until(tester, () => wire.controls.isNotEmpty);
        await tester.runAsync(() async => recorder.emit(voice));
        await _until(tester, () => wire.pcm.length == voice.length);
        expect(_recordingHalo(inline), paints..circle(radius: 16 + 6 * .3927));

        await tester.tap(find.byKey(const ValueKey('composer-expand')));
        await tester.pumpAndSettle();
        final expanded = find.byType(RaftComposerExpandedView);
        final mic = find.descendant(of: expanded, matching: find.byKey(_mic));
        expect(mic.hitTestable(), findsOneWidget);
        expect(tester.getSize(mic), const Size.square(32));
        expect(
          _recordingHalo(find.byKey(_mic, skipOffstage: false)),
          findsOneWidget,
        );
        expect(_recordingHalo(mic), paints..circle(radius: 16 + 6 * .3927));
        expect(wire.permits, 1);
        expect(recorder.calls.where((call) => call == 'start'), hasLength(1));

        final silence = Uint8List(3200);
        await tester.runAsync(() async => recorder.emit(silence));
        await _until(
          tester,
          () => wire.pcm.length == voice.length + silence.length,
        );
        expect(
          _recordingHalo(mic),
          paints..circle(
            radius: 16 + 6 * .2632,
            color: selected.withValues(alpha: .25 + .35 * .2632),
          ),
        );
        expect(wire.pcm, orderedEquals([...voice, ...silence]));
        await tester.runAsync(() => tester.tap(mic));
        await _until(tester, () => _dictationIdle(tester));
        expect(_recordingHalo(mic), findsNothing);
        expect(wire.controls.map((frame) => frame['deck']), ['start', 'stop']);
        expect(recorder.calls.where((call) => call == 'flush'), hasLength(1));
      },
      size: const Size(390, 844),
      initialDraft: 'First line\nSecond line\nThird line',
    ),
    variant: android,
  );

  testWidgets('a route covering chat cancels a live microphone', (tester) {
    return _withComposer(tester, (wire, _, recorder) async {
      wire.releasePermit.complete();
      recorder.permission.complete(true);
      await tester.runAsync(() => tester.tap(find.byKey(_mic)));
      await _until(tester, () => wire.controls.isNotEmpty);
      final editor = tester.widget<EditableText>(find.byType(EditableText));
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('Covering route')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Covering route'), findsOneWidget);
      await _until(tester, () => recorder.calls.contains('cancel'));
      expect(recorder.calls.where((call) => call == 'cancel'), hasLength(1));
      expect(recorder.calls, isNot(contains('flush')));
      navigator.pop();
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller,
        same(editor.controller),
      );
      expect(editor.controller.text, 'Keep');
      expect(find.byKey(_mic), findsOneWidget);
    }, size: const Size(390, 844));
  }, variant: android);

  for (final (recording, nestedRoute) in [
    (false, false),
    (true, false),
    (true, true),
  ]) {
    testWidgets('ordinary composer expansion preserves the '
        '${recording ? 'recording' : 'idle microphone'}'
        '${nestedRoute ? ' in a nested navigator' : ''}', (tester) async {
      const draft = 'First line\nSecond line\nThird line';
      await _withComposer(
        tester,
        (wire, _, recorder) async {
          final editor = tester.widget<EditableText>(find.byType(EditableText));
          if (recording) {
            wire.releasePermit.complete();
            recorder.permission.complete(true);
            await tester.runAsync(() => tester.tap(find.byKey(_mic)));
            await _until(
              tester,
              () =>
                  recorder.calls.contains('read') &&
                  wire.controls.any((control) => control['deck'] == 'start'),
            );
            expect(wire.permits, 1);
          }

          final expand = find.byKey(const ValueKey('composer-expand'));
          expect(expand.hitTestable(), findsOneWidget);
          await tester.tap(expand.hitTestable());
          await tester.pumpAndSettle();

          final expanded = find.byType(RaftComposerExpandedView);
          expect(expanded, findsOneWidget);
          final expandedEditor = find.descendant(
            of: expanded,
            matching: find.byType(EditableText),
          );
          expect(
            tester.widget<EditableText>(expandedEditor).controller,
            same(editor.controller),
          );
          expect(editor.controller.text, draft);
          final expandedMic = find.descendant(
            of: expanded,
            matching: find.byKey(_mic),
          );
          expect(
            expandedMic.hitTestable(),
            findsOneWidget,
            reason: 'the active composer route owns the same microphone',
          );
          expect(
            tester.widget<RaftComposerAction>(expandedMic).tooltip,
            recording ? 'Stop voice dictation' : 'Start voice dictation',
          );
          expect(
            recorder.calls.where((call) => call == 'start'),
            hasLength(recording ? 1 : 0),
          );
          expect(recorder.calls, isNot(contains('cancel')));
          if (recording) {
            const spoken = 'expanded provisional phrase';
            await tester.runAsync(() async {
              wire.sockets.single.add(
                jsonEncode({'deck': 'text', 'text': spoken, 'stable_len': 8}),
              );
            });
            final preview = find.descendant(
              of: expanded,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is RichText &&
                    widget.text.toPlainText().contains(spoken),
              ),
            );
            await _until(tester, () => preview.evaluate().isNotEmpty);
            expect(preview, findsOneWidget);
            expect(editor.controller.text, draft);
            unawaited(
              showDialog<void>(
                context: tester.element(expandedEditor),
                builder: (_) =>
                    const AlertDialog(content: Text('Another route')),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.text('Another route'), findsOneWidget);
            await _until(tester, () => recorder.calls.contains('cancel'));
            expect(
              recorder.calls.where((call) => call == 'cancel'),
              hasLength(1),
            );
            expect(recorder.calls, isNot(contains('flush')));
            expect(editor.controller.text, draft);
            tester.state<NavigatorState>(find.byType(Navigator).first).pop();
            await _until(
              tester,
              () =>
                  expandedMic.hitTestable().evaluate().isNotEmpty &&
                  tester.widget<RaftComposerAction>(expandedMic).tooltip ==
                      'Start voice dictation',
            );
            expect(wire.permits, 1);
            expect(wire.controls.map((control) => control['deck']), ['start']);
          }
        },
        size: const Size(390, 844),
        initialDraft: draft,
        nestedRoute: nestedRoute,
      );
    }, variant: android);
  }

  testWidgets('upload readiness gates the mic before permission', (
    tester,
  ) async {
    final restriction = ValueNotifier<_DictationRestriction?>(null);
    addTearDown(restriction.dispose);
    await _withComposer(tester, (wire, _, recorder) async {
      restriction.value = _DictationRestriction.uploadPending;
      await tester.pump();
      final composer = tester.widget<RaftComposer>(find.byType(RaftComposer));
      expect(composer.enabled, isTrue);
      expect(composer.submitBusy, isFalse);
      expect(composer.canSend, isFalse);
      expect(recorder.calls, ['available']);
      expect(wire.permits, 0);
      expect(find.byKey(_mic), findsNothing);
    }, restriction: restriction);
  }, variant: android);

  for (final blocked in _DictationRestriction.values) {
    testWidgets('${blocked.name} cancels an active microphone', (tester) async {
      final restriction = ValueNotifier<_DictationRestriction?>(null);
      addTearDown(restriction.dispose);
      await _withComposer(tester, (wire, _, recorder) async {
        wire.releasePermit.complete();
        recorder.permission.complete(true);
        await tester.runAsync(() => tester.tap(find.byKey(_mic)));
        await _until(tester, () => wire.controls.isNotEmpty);
        await tester.runAsync(
          () async => recorder.emit(Uint8List.fromList([1, 0])),
        );
        await _until(tester, () => wire.pcm.isNotEmpty);
        final editor = tester.widget<EditableText>(find.byType(EditableText));
        restriction.value = blocked;
        await tester.pump();
        await _until(
          tester,
          () => recorder.calls.contains('cancel'),
          reason: () => '${blocked.name} capture calls: ${recorder.calls}',
        );
        expect(find.byKey(_mic), findsNothing);
        expect(recorder.calls.where((call) => call == 'cancel'), hasLength(1));
        expect(recorder.calls, isNot(contains('flush')));
        expect(
          tester.widget<EditableText>(find.byType(EditableText)).controller,
          same(editor.controller),
        );
        expect(editor.controller.text, 'Keep');
        restriction.value = null;
        await tester.pumpAndSettle();
        expect(find.byKey(_mic), findsOneWidget);
      }, restriction: restriction);
    }, variant: android);
  }

  testWidgets('dictation and a held gesture survive the initial Android IME', (
    tester,
  ) async {
    final drafts = <String>[];
    await _withComposer(tester, (wire, _, recorder) async {
      wire.releasePermit.complete();
      recorder.permission.complete(true);
      final field = find.byType(EditableText);
      await tester.showKeyboard(field);
      await _imeInput(tester, 'Keep ni tail', 7);
      final editor = tester.widget<EditableText>(field);
      final original = editor.controller.value;
      expect(original.composing, const TextRange(start: 5, end: 7));
      drafts.clear();

      final gesture = (await tester.runAsync(
        () => tester.startGesture(tester.getCenter(find.byKey(_mic))),
      ))!;
      await tester.pump(const Duration(milliseconds: 350));
      await _until(tester, () => wire.controls.isNotEmpty);
      expect(wire.controls.single['mode'], 'hold');
      expect(recorder.calls, contains('start'));
      await tester.runAsync(() async {
        wire.sockets.single.add(
          '{"deck":"text","text":"heard","stable_len":0}',
        );
      });
      await _until(
        tester,
        () =>
            tester
                .widget<RaftComposer>(find.byType(RaftComposer))
                .dictation
                ?.pending ==
            true,
      );
      expect(editor.controller.value, original);
      expect(drafts, isEmpty);
      expect(
        find.text('Keep ni heard tail', findRichText: true),
        findsOneWidget,
      );

      await _imeInput(tester, 'Keep niho tail', 9);
      await _imeInput(tester, 'Keep 日本 tail', 7, composing: false);
      expect(
        find.text('Keep 日本heard tail', findRichText: true),
        findsOneWidget,
      );
      expect(editor.controller.text, 'Keep 日本 tail');
      expect(drafts.last, 'Keep 日本 tail');
      expect(editor.focusNode.hasFocus, isTrue);

      await tester.runAsync(
        () => gesture.up(timeStamp: const Duration(milliseconds: 350)),
      );
      await _until(tester, () => _dictationIdle(tester));
      expect(wire.controls.map((frame) => frame['deck']), ['start', 'stop']);
      expect(editor.controller.text, 'Keep 日本fixture words tail');
      expect(drafts.last, 'Keep 日本fixture words tail');
      expect(drafts, isNot(contains('Keep 日本heard tail')));
    }, onDraftChanged: drafts.add);
  }, variant: android);

  testWidgets('Done commits the unchanged Android IME draft once', (
    tester,
  ) async {
    final sent = <String>[];
    await _withComposer(
      tester,
      (wire, _, recorder) async {
        wire.releasePermit.complete();
        recorder.permission.complete(true);
        final field = find.byType(EditableText);
        await tester.showKeyboard(field);
        const initial = TextEditingValue(
          text: 'hello',
          selection: TextSelection.collapsed(offset: 5),
          composing: TextRange(start: 0, end: 5),
        );
        tester.testTextInput.updateEditingValue(initial);
        await tester.pump();
        final editor = tester.widget<EditableText>(field);
        expect(editor.controller.value, initial);

        await tester.runAsync(() => tester.tap(find.byKey(_mic)));
        await _until(tester, () => wire.controls.isNotEmpty);
        await tester.runAsync(() async {
          wire.sockets.single.add(
            '{"deck":"text","text":"heard words","stable_len":5}',
          );
        });
        final projection = find.text('hello heard words', findRichText: true);
        await _until(tester, () => projection.evaluate().isNotEmpty);
        expect(editor.controller.value, initial);
        await tester.runAsync(() => tester.tap(find.byKey(_mic)));
        await _until(tester, () => _dictationIdle(tester));
        expect(wire.controls.map((frame) => frame['deck']), ['start', 'stop']);
        expect(
          editor.controller.value,
          const TextEditingValue(
            text: 'hello fixture words',
            selection: TextSelection.collapsed(offset: 19),
          ),
        );

        await tester.tap(find.byKey(const ValueKey('composer-submit')));
        await tester.pumpAndSettle();
        expect(sent, ['hello fixture words']);
      },
      onSend: (draft) async {
        sent.add(draft);
        return true;
      },
    );
  }, variant: android);

  testWidgets(
    'a separate edit revokes the initial Android IME anchor',
    (tester) => _withComposer(tester, (wire, _, recorder) async {
      wire.releasePermit.complete();
      recorder.permission.complete(true);
      final field = find.byType(EditableText);
      await tester.showKeyboard(field);
      await _imeInput(tester, 'Keep ni tail', 7);
      await tester.runAsync(() => tester.tap(find.byKey(_mic)));
      await _until(tester, () => wire.controls.isNotEmpty);

      await _imeInput(tester, 'User ni tail', 7);
      await _imeInput(tester, 'Keep ni tail', 7);
      await _imeInput(tester, 'Keep 日本 tail', 7, composing: false);
      await tester.runAsync(() async {
        final socket = wire.sockets.single;
        if (socket.readyState == WebSocket.open) {
          socket.add('{"deck":"text","text":"stale","stable_len":5}');
          socket.add('{"deck":"done"}');
        }
      });
      await _until(tester, () => _dictationIdle(tester));
      expect(recorder.calls, contains('cancel'));
      expect(
        tester.widget<EditableText>(field).controller.text,
        'Keep 日本 tail',
      );
      expect(wire.controls.map((frame) => frame['deck']), ['start']);
    }),
    variant: android,
  );

  const notice = ValueKey('composer-dictation-notice');
  for (final (midstream, zone) in [
    (false, 'UTC'),
    (true, 'UTC'),
    (false, 'Mars/Olympus_Mons'),
  ]) {
    testWidgets(
      '${zone != 'UTC'
          ? 'unknown timezone'
          : midstream
          ? 'stream'
          : 'v2 permit'} quota keeps Send usable and restores mic at reset',
      (tester) async {
        final oldClock = sourceTimeNow;
        addTearDown(() => sourceTimeNow = oldClock);
        final sent = <String>[];
        await _withComposer(
          tester,
          (wire, client, recorder) async {
            client.user = RaftRecord({
              ...client.user!.json,
              'preferredTimezone': zone,
              'preferredTimeFormat': '24h',
            });
            // The real socket delivers callbacks in the runAsync zone, where
            // deadline timers run on the wall clock even in a widget test.
            final start = DateTime.now();
            final now = midstream
                ? DateTime.utc(2030, 1, 1, 23, 59, 56)
                : DateTime.utc(2030, 1, 1, 10);
            sourceTimeNow = () => now.add(DateTime.now().difference(start));
            final reset = now.add(const Duration(seconds: 6));
            wire.quotaReset = reset.toIso8601String();
            wire.denyQuota = !midstream;
            wire.releasePermit.complete();
            recorder.permission.complete(true);
            final banner = find.byKey(notice);
            final mic = find.byKey(_mic);
            final field = find.byType(EditableText);
            await tester.runAsync(() => tester.tap(mic));
            if (midstream) {
              await _until(tester, () => wire.controls.isNotEmpty);
              await tester.runAsync(() async {
                wire.sockets.single.add(
                  '{"deck":"text","text":"unsent words","stable_len":0}',
                );
                wire.sockets.single.add('{"deck":"error","code":"E_QUOTA"}');
              });
            }
            await _until(tester, () => banner.evaluate().isNotEmpty);
            final resetCopy = zone != 'UTC'
                ? 'Try again tomorrow.'
                : midstream
                ? 'Back tomorrow at 00:00.'
                : 'Back at 10:00.';
            expect(
              tester.widget<RaftBanner>(banner).description,
              "Today's voice dictation limit is reached. $resetCopy",
            );
            expect(tester.widget<RaftComposerAction>(mic).onPressed, isNull);
            expect(tester.widget<RaftComposerAction>(mic).tooltip, resetCopy);
            expect(tester.widget<EditableText>(field).controller.text, 'Keep');
            if (!midstream) {
              await tester.tap(
                find.bySemanticsLabel('Dismiss dictation notice'),
              );
              await tester.pump();
              expect(banner, findsNothing);
              expect(tester.widget<RaftComposerAction>(mic).onPressed, isNull);
            }
            await tester.tap(mic, warnIfMissed: false);
            await tester.tap(find.byKey(const ValueKey('composer-submit')));
            await tester.pump();
            expect(sent, ['Keep']);
            expect(wire.permits, 1);
            expect(
              recorder.calls.where((call) => call == 'requestPermission'),
              hasLength(1),
            );

            await tester.runAsync(
              () => Future<void>.delayed(reset.difference(sourceTimeNow())),
            );
            await _until(
              tester,
              () => tester.widget<RaftComposerAction>(mic).onPressed != null,
            );
            expect(banner, findsNothing);
            expect(tester.widget<RaftComposerAction>(mic).onPressed, isNotNull);
            wire.denyQuota = false;
            await tester.runAsync(() => tester.tap(mic));
            await _until(
              tester,
              () => wire.controls.length == (midstream ? 2 : 1),
            );
            expect(wire.permits, 2);
            expect(tester.widget<EditableText>(field).controller.text, 'Keep');
          },
          size: const Size(390, 844),
          onSend: (draft) async {
            sent.add(draft);
            return false;
          },
        );
      },
      variant: android,
    );
  }

  for (final transition in [
    'pause with reset',
    'pause without reset',
    'expand and collapse',
    'submit busy',
  ]) {
    testWidgets('v2 quota survives $transition', (tester) async {
      const draft = 'First line\nSecond line\nThird line';
      final restriction = ValueNotifier<_DictationRestriction?>(null);
      addTearDown(restriction.dispose);
      final oldClock = sourceTimeNow;
      sourceTimeNow = () => DateTime.utc(2030, 1, 1, 10);
      addTearDown(() => sourceTimeNow = oldClock);
      await _withComposer(
        tester,
        (wire, _, recorder) async {
          wire.denyQuota = true;
          wire.quotaReset = transition == 'pause without reset'
              ? ''
              : '2030-01-01T11:00:00Z';
          wire.releasePermit.complete();
          recorder.permission.complete(true);
          final banner = find.byKey(notice);
          final mic = find.byKey(_mic);
          await tester.runAsync(() => tester.tap(mic));
          await _until(tester, () => banner.evaluate().isNotEmpty);
          final message = tester.widget<RaftBanner>(banner).description;
          expect(tester.widget<RaftComposerAction>(mic).onPressed, isNull);

          switch (transition) {
            case 'expand and collapse':
              await tester.tap(find.byKey(const ValueKey('composer-expand')));
              await tester.pumpAndSettle();
              expect(find.byType(RaftComposerExpandedView), findsOneWidget);
              tester.state<NavigatorState>(find.byType(Navigator)).pop();
              await tester.pumpAndSettle();
            case 'submit busy':
              restriction.value = _DictationRestriction.busy;
              await tester.pump();
              await tester.pump();
              expect(
                tester
                    .widget<RaftComposer>(find.byType(RaftComposer))
                    .submitBusy,
                isTrue,
              );
              restriction.value = null;
              await tester.pump();
              await tester.pump();
            default:
              for (final state in [
                AppLifecycleState.inactive,
                AppLifecycleState.hidden,
                AppLifecycleState.paused,
                AppLifecycleState.hidden,
                AppLifecycleState.inactive,
                AppLifecycleState.resumed,
              ]) {
                tester.binding.handleAppLifecycleStateChanged(state);
                await tester.pump();
              }
          }

          expect(banner, findsOneWidget);
          expect(tester.widget<RaftBanner>(banner).description, message);
          expect(tester.widget<RaftComposerAction>(mic).onPressed, isNull);
          expect(
            tester
                .widget<EditableText>(find.byType(EditableText))
                .controller
                .text,
            draft,
          );
          expect(wire.permits, 1);
        },
        size: const Size(390, 844),
        restriction: restriction,
        initialDraft: draft,
      );
    }, variant: android);
  }

  testWidgets(
    'denied microphone notice is dismissible in the expanded phone editor',
    (tester) => _withComposer(
      tester,
      (wire, _, recorder) async {
        await tester.tap(find.byKey(const ValueKey('composer-expand')));
        await tester.pumpAndSettle();
        final sheet = find.byType(RaftComposerExpandedView);
        expect(
          tester.widget<RaftComposerExpandedView>(sheet).form,
          RaftSurfaceForm.sheet,
        );
        final field = find.descendant(
          of: sheet,
          matching: find.byType(EditableText),
        );
        await tester.showKeyboard(field);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        final editor = tester.widget<EditableText>(field);
        final draft = editor.controller.value;
        expect(tester.testTextInput.isVisible, isTrue);
        expect(editor.focusNode.hasFocus, isTrue);

        final mic = find.descendant(of: sheet, matching: find.byKey(_mic));
        expect(mic.hitTestable(), findsOneWidget);
        recorder.denyNextRequest = true;
        await tester.tap(mic);
        await tester.pumpAndSettle();

        final banner = find.descendant(of: sheet, matching: find.byKey(notice));
        expect(banner, findsOneWidget);
        expect(find.byKey(notice, skipOffstage: false), findsOneWidget);
        expect(
          tester.widget<RaftBanner>(banner).description,
          "Raft can't use your microphone. Allow microphone access in your system settings, then try again.",
        );
        expect(tester.getRect(banner).bottom, lessThanOrEqualTo(544));
        final dismiss = find.bySemanticsLabel('Dismiss dictation notice');
        expect(dismiss.hitTestable(), findsOneWidget);
        await tester.tap(dismiss);
        await tester.pumpAndSettle();

        expect(find.byKey(notice, skipOffstage: false), findsNothing);
        expect(sheet, findsOneWidget);
        expect(mic.hitTestable(), findsOneWidget);
        final current = tester.widget<EditableText>(field);
        expect(current.controller, same(editor.controller));
        expect(current.controller.value, draft);
        expect(current.focusNode.hasFocus, isTrue);
        expect(tester.testTextInput.isVisible, isTrue);
        expect(recorder.calls, ['available', 'requestPermission']);
        expect(wire.permits, 0);
      },
      size: const Size(390, 844),
      initialDraft: 'First line\nSecond line\nThird line',
    ),
    variant: android,
  );
  testWidgets(
    'denied microphone notice dismisses and a new attempt can record',
    (tester) => _withComposer(tester, (wire, _, recorder) async {
      final banner = find.byKey(notice);
      final field = find.byType(EditableText);
      await tester.tap(field);
      await tester.pump();
      final original = tester.widget<EditableText>(field);
      final selection = original.controller.selection;
      expect(original.focusNode.hasFocus, isTrue);
      expect(banner, findsNothing);
      recorder.denyNextRequest = true;
      await tester.tap(find.byKey(_mic));
      await tester.pumpAndSettle();

      expect(banner, findsOneWidget);
      expect(
        tester.widget<RaftBanner>(banner).description,
        "Raft can't use your microphone. Allow microphone access in your system settings, then try again.",
      );
      expect(wire.permits, 0);
      expect(recorder.calls, ['available', 'requestPermission']);
      expect(find.text('Keep'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Dismiss dictation notice'));
      await tester.pumpAndSettle();
      expect(banner, findsNothing);
      final current = tester.widget<EditableText>(field);
      expect(current.controller, same(original.controller));
      expect(current.focusNode, same(original.focusNode));
      expect(current.focusNode.hasFocus, isTrue);
      expect(current.controller.selection, selection);

      recorder.permission.complete(true);
      wire.releasePermit.complete();
      await tester.runAsync(() => tester.tap(find.byKey(_mic)));
      await _until(tester, () => wire.controls.isNotEmpty);
      expect(wire.controls.single['deck'], 'start');
      expect(banner, findsNothing);
      expect(
        recorder.calls.where((call) => call == 'requestPermission'),
        hasLength(2),
      );
    }, size: const Size(390, 844)),
    variant: android,
  );
  testWidgets(
    'a stream refusal is actionable until the mic retries',
    (tester) => _withComposer(tester, (wire, _, recorder) async {
      recorder.permission.complete(true);
      wire.releasePermit.complete();
      final banner = find.byKey(notice);
      await tester.runAsync(() => tester.tap(find.byKey(_mic)));
      await _until(tester, () => wire.controls.isNotEmpty);
      expect(banner, findsNothing);
      await tester.runAsync(() async {
        wire.sockets.single.add('{"deck":"error","code":"connection_lost"}');
      });
      await _until(
        tester,
        () => recorder.calls.contains('cancel') && _dictationIdle(tester),
      );

      expect(banner, findsOneWidget);
      expect(
        tester.widget<RaftBanner>(banner).description,
        'The dictation connection dropped. Tap the microphone to try again.',
      );
      expect(find.text('Keep'), findsOneWidget);
      await tester.runAsync(() => tester.tap(find.byKey(_mic)));
      await _until(tester, () => wire.controls.length == 2);
      expect(wire.controls.map((frame) => frame['deck']), ['start', 'start']);
      expect(banner, findsNothing);
      await tester.runAsync(() => tester.tap(find.byKey(_mic)));
      await _until(
        tester,
        () => find.text('Keep fixture words').evaluate().isNotEmpty,
      );
      expect(banner, findsNothing);
    }, size: const Size(390, 844)),
    variant: android,
  );

  testWidgets(
    'an actual peer close uses the connection notice and retires its draft',
    (tester) => _withComposer(tester, (wire, _, recorder) async {
      recorder.permission.complete(true);
      wire.releasePermit.complete();
      await tester.runAsync(() => tester.tap(find.byKey(_mic)));
      await _until(tester, () => wire.controls.isNotEmpty);
      await tester.runAsync(() async {
        wire.sockets.single.add(
          '{"deck":"text","text":"unconfirmed words","stable_len":17}',
        );
      });
      await _until(
        tester,
        () => find
            .text('Keep unconfirmed words', findRichText: true)
            .evaluate()
            .isNotEmpty,
      );
      await tester.runAsync(
        () => wire.sockets.single.close(WebSocketStatus.goingAway),
      );
      await _until(
        tester,
        () => recorder.calls.contains('cancel') && _dictationIdle(tester),
      );
      expect(
        tester.widget<RaftBanner>(find.byKey(notice)).description,
        'The dictation connection dropped. Tap the microphone to try again.',
      );
      expect(find.text('Keep'), findsOneWidget);
      expect(
        find.text('Keep unconfirmed words', findRichText: true),
        findsNothing,
      );
      expect(wire.controls.map((frame) => frame['deck']), ['start']);
    }),
    variant: android,
  );

  for (final (status, expected) in [
    (
      HttpStatus.tooManyRequests,
      'Too many dictation starts in a row. Wait a moment, then try again.',
    ),
    (HttpStatus.notFound, "Voice dictation isn't enabled for this server."),
  ]) {
    testWidgets(
      'plain permit $status gets its scoped warning without opening a socket',
      (tester) => _withComposer(tester, (wire, _, recorder) async {
        wire.plainPermitStatus = status;
        recorder.permission.complete(true);
        wire.releasePermit.complete();
        await tester.runAsync(() => tester.tap(find.byKey(_mic)));
        await _until(
          tester,
          () => recorder.calls.contains('cancel') && _dictationIdle(tester),
        );
        expect(
          tester.widget<RaftBanner>(find.byKey(notice)).description,
          expected,
        );
        expect(wire.permits, 1);
        expect(wire.sockets, isEmpty);
        expect(find.text('Keep'), findsOneWidget);
      }),
      variant: android,
    );
  }

  testWidgets(
    'a permit connection error gets the connection notice before WSS',
    (tester) => _withComposer(tester, (wire, _, recorder) async {
      wire.dropPermitConnection = true;
      recorder.permission.complete(true);
      wire.releasePermit.complete();
      await tester.runAsync(() => tester.tap(find.byKey(_mic)));
      await _until(
        tester,
        () => recorder.calls.contains('cancel') && _dictationIdle(tester),
      );
      expect(
        tester.widget<RaftBanner>(find.byKey(notice)).description,
        'The dictation connection dropped. Tap the microphone to try again.',
      );
      expect(wire.permits, 1);
      expect(wire.sockets, isEmpty);
      expect(find.text('Keep'), findsOneWidget);
    }),
    variant: android,
  );

  testWidgets(
    'invalid microphone PCM keeps the generic notice',
    (tester) => _withComposer(tester, (wire, _, recorder) async {
      recorder.permission.complete(true);
      wire.releasePermit.complete();
      await tester.runAsync(() => tester.tap(find.byKey(_mic)));
      await _until(
        tester,
        () => wire.controls.isNotEmpty && recorder._reading != null,
      );
      recorder._reading!.complete(Uint8List.fromList([1]));
      await _until(
        tester,
        () => recorder.calls.contains('cancel') && _dictationIdle(tester),
      );
      expect(
        tester.widget<RaftBanner>(find.byKey(notice)).description,
        "Voice dictation isn't available right now. Try again in a moment.",
      );
      expect(find.text('Keep'), findsOneWidget);
    }),
    variant: android,
  );

  testWidgets(
    'an idle warning is retired when the app returns from Settings',
    (tester) => _withComposer(tester, (wire, _, recorder) async {
      recorder.denyNextRequest = true;
      await tester.tap(find.byKey(_mic));
      await tester.pumpAndSettle();
      final banner = find.byKey(notice);
      expect(banner, findsOneWidget);
      expect(wire.permits, 0);

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
        await tester.pump();
      }
      expect(banner, findsNothing);
      expect(find.text('Keep'), findsOneWidget);
      expect(wire.permits, 0);
    }),
    variant: android,
  );

  testWidgets('an idle warning is retired while the composer is submit busy', (
    tester,
  ) async {
    final blocked = ValueNotifier<_DictationRestriction?>(null);
    addTearDown(blocked.dispose);
    await _withComposer(tester, (wire, _, recorder) async {
      recorder.denyNextRequest = true;
      await tester.tap(find.byKey(_mic));
      await tester.pumpAndSettle();
      final banner = find.byKey(notice);
      expect(banner, findsOneWidget);
      expect(wire.permits, 0);

      blocked.value = _DictationRestriction.busy;
      await tester.pump();
      await tester.pump();
      expect(
        tester.widget<RaftComposer>(find.byType(RaftComposer)).submitBusy,
        isTrue,
      );
      expect(banner, findsNothing);
      blocked.value = null;
      await tester.pumpAndSettle();
      expect(banner, findsNothing);
      expect(find.text('Keep'), findsOneWidget);
    }, restriction: blocked);
  }, variant: android);

  for (final next in [
    'tap to edit',
    'tap blank editor',
    'tap shell',
    'type',
    'send',
  ]) {
    testWidgets(
      'provisional dictation stays outside the draft until Done ($next)',
      (tester) async {
        final drafts = <String>[];
        final sent = <String>[];
        await _withComposer(
          tester,
          (wire, _, recorder) async {
            wire.finishOnStop = false;
            wire.releasePermit.complete();
            recorder.permission.complete(true);
            final field = find.byType(EditableText);
            if (next == 'type' || next == 'tap to edit') {
              await tester.tap(field);
              await tester.pump();
            }
            await tester.runAsync(() => tester.tap(find.byKey(_mic)));
            await _until(tester, () => wire.controls.isNotEmpty);
            drafts.clear();
            final editor = tester.widget<EditableText>(field);
            final original = editor.controller.value;
            final shortPreview =
                next == 'tap blank editor' || next == 'tap shell';
            final spoken = shortPreview ? 'Hi' : 'provisional phrase';
            final provisional = 'Keep $spoken';
            await tester.runAsync(() async {
              wire.sockets.single.add(
                jsonEncode({
                  'deck': 'text',
                  'text': spoken,
                  'stable_len': shortPreview ? 0 : 11,
                }),
              );
            });
            final preview = find.text(provisional, findRichText: true);
            await _until(tester, () => preview.evaluate().isNotEmpty);
            TextStyle? phraseStyle;
            tester.widget<RichText>(preview).text.visitChildren((span) {
              if (span is TextSpan &&
                  span.text == (shortPreview ? 'Hi' : 'phrase')) {
                phraseStyle = span.style;
              }
              return true;
            });
            expect(phraseStyle?.decoration, TextDecoration.underline);
            expect(phraseStyle?.decorationStyle, TextDecorationStyle.dotted);
            expect(editor.controller.value, original);
            expect(drafts, isEmpty);
            expect(sent, isEmpty);
            final labels = <String>[];
            void visit(SemanticsNode node) {
              final data = node.getSemanticsData();
              expect(data.flagsCollection.isTextField, isFalse);
              expect(data.hasAction(SemanticsAction.setText), isFalse);
              labels.add(data.label);
              node.visitChildren((child) {
                visit(child);
                return true;
              });
            }

            visit(
              tester
                  .binding
                  .renderViews
                  .first
                  .owner!
                  .semanticsOwner!
                  .rootSemanticsNode!,
            );
            expect(
              labels.where((label) => label.contains(provisional)),
              hasLength(1),
            );

            if (next.startsWith('tap')) {
              final slot = tester.getRect(
                find.byKey(const ValueKey('composer-editor-slot')),
              );
              final text = tester.getRect(preview);
              final point = switch (next) {
                'tap blank editor' => Offset(slot.right - 16, slot.center.dy),
                'tap shell' => Offset(slot.center.dx, slot.bottom + 1),
                _ => Offset(text.left + 8, text.center.dy),
              };
              final previewTapArea = tester.getRect(
                find.ancestor(
                  of: preview,
                  matching: find.byWidgetPredicate(
                    (widget) =>
                        widget is GestureDetector &&
                        widget.child is SingleChildScrollView,
                  ),
                ),
              );
              int cancels() =>
                  recorder.calls.where((call) => call == 'cancel').length;
              if (next == 'tap to edit') {
                expect(editor.focusNode.hasFocus, isTrue);
                tester.testTextInput.hide();
                expect(tester.testTextInput.isVisible, isFalse);
              }
              await tester.runAsync(() => tester.tapAt(point));
              await _until(
                tester,
                () => preview.evaluate().isEmpty && cancels() > 0,
                reason: () =>
                    'Tap at $point, preview visible: ${preview.evaluate().isNotEmpty}, '
                    'editor focus: ${editor.focusNode.hasFocus}, cancels: ${cancels()}',
              );
              expect(previewTapArea.contains(point), next != 'tap shell');
              final revealed = find.byType(EditableText).hitTestable();
              expect(revealed, findsOneWidget);
              expect(
                tester.widget<EditableText>(revealed).controller,
                same(editor.controller),
              );
              expect(editor.focusNode.hasFocus, isTrue);
              if (next == 'tap to edit') {
                expect(tester.testTextInput.isVisible, isTrue);
              }
              expect(editor.controller.text, 'Keep');
              expect(cancels(), 1);
              expect(drafts, everyElement('Keep'));
              expect(sent, isEmpty);
              return;
            }
            if (next == 'type') {
              expect(editor.focusNode.hasFocus, isTrue);
              await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
              await _until(tester, () => preview.evaluate().isEmpty);
              expect(editor.controller.text, 'Kee');
              expect(drafts, ['Kee']);
              tester.testTextInput.enterText('Typed draft');
              await tester.pump();
              expect(editor.controller.text, 'Typed draft');
              expect(drafts.last, 'Typed draft');
              expect(sent, isEmpty);
              expect(wire.controls.map((frame) => frame['deck']), ['start']);
              return;
            }

            await tester.runAsync(() async {
              wire.sockets.single.add(
                '{"deck":"text","text":"confirmed words","stable_len":15}',
              );
            });
            final finalPreview = find.text(
              'Keep confirmed words',
              findRichText: true,
            );
            await _until(tester, () => finalPreview.evaluate().isNotEmpty);
            expect(editor.controller.value, original);
            expect(drafts, isEmpty);
            expect(sent, isEmpty);

            await tester.runAsync(
              () => tester.tap(find.byKey(const ValueKey('composer-submit'))),
            );
            await _until(tester, () => wire.controls.length == 2);
            expect(editor.controller.value, original);
            expect(sent, isEmpty);
            await tester.runAsync(
              () async => wire.sockets.single.add('{"deck":"done"}'),
            );
            await _until(tester, () => sent.isNotEmpty);
            expect(sent, ['Keep confirmed words']);
            expect(drafts, ['Keep confirmed words', '']);
          },
          size: const Size(390, 844),
          onDraftChanged: drafts.add,
          onSend: (draft) async {
            sent.add(draft);
            return true;
          },
        );
      },
      variant: android,
    );
  }

  for (final preReady in [true, false]) {
    testWidgets(
      'hold sends one start and stop, release before ready: $preReady',
      (tester) => _withComposer(tester, (wire, _, recorder) async {
        if (!preReady) wire.releasePermit.complete();
        recorder.permission.complete(true);
        final editor = tester.widget<EditableText>(find.byType(EditableText));
        expect(editor.focusNode.hasFocus, isFalse);
        final position = tester.getCenter(find.byKey(_mic));
        final gesture = (await tester.runAsync(
          () => tester.startGesture(position),
        ))!;
        await tester.pump();
        await _until(
          tester,
          () => wire.permits == 1,
          reason: () => 'capture calls: ${recorder.calls}',
        );
        await tester.pump(const Duration(milliseconds: 350));
        if (!preReady) {
          await _until(
            tester,
            () => wire.controls.isNotEmpty,
            reason: () =>
                'upgrades: ${wire.sockets.length}, capture: ${recorder.calls}',
          );
        }
        // runAsync starts the gesture on the real timer used by the socket.
        await _until(tester, () => find.byKey(_held).evaluate().isNotEmpty);
        expect(recorder.calls, isNot(contains('flush')));

        await tester.runAsync(
          () => gesture.up(timeStamp: const Duration(milliseconds: 350)),
        );
        await tester.pump();
        expect(find.byKey(_held), findsNothing);
        expect(editor.focusNode.hasFocus, isFalse);
        expect(recorder.calls.where((call) => call == 'flush'), hasLength(1));
        if (preReady) {
          expect(wire.controls, isEmpty);
          wire.releasePermit.complete();
        }
        await _until(
          tester,
          () => find.text('Keep fixture words').evaluate().isNotEmpty,
          reason: () =>
              'upgrades: ${wire.sockets.length}, control: ${wire.controls}, capture: ${recorder.calls}',
        );
        expect(wire.permits, 1);
        expect(wire.controls.map((frame) => frame['deck']), ['start', 'stop']);
        expect(wire.controls.first['mode'], 'hold');
        expect(wire.pcm, [1, 0, 2, 0]);
      }, size: preReady ? const Size(856, 944) : const Size(944, 856)),
      variant: android,
    );
  }

  testWidgets('short press locks until accessibility activation', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await _withComposer(tester, (wire, _, recorder) async {
        wire.releasePermit.complete();
        recorder.permission.complete(true);
        await tester.runAsync(() => tester.tap(find.byKey(_mic)));
        await _until(
          tester,
          () => wire.controls.isNotEmpty,
          reason: () =>
              'upgrades: ${wire.sockets.length}, capture: ${recorder.calls}',
        );
        expect(wire.controls.single['mode'], 'tap');
        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(_held), findsNothing);
        expect(find.bySemanticsLabel('Listening'), findsOneWidget);
        expect(recorder.calls, isNot(contains('flush')));
        final node = tester.getSemantics(
          find.bySemanticsLabel('Stop voice dictation'),
        );
        expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
        await tester.runAsync(() async {
          tester.binding.performSemanticsAction(
            SemanticsActionEvent(
              viewId: tester.view.viewId,
              nodeId: node.id,
              type: SemanticsAction.tap,
            ),
          );
        });
        await _until(
          tester,
          () => wire.controls.length == 2,
          reason: () => 'control: ${wire.controls}, capture: ${recorder.calls}',
        );
        expect(wire.controls.last['deck'], 'stop');
        expect(
          recorder.calls.where((call) => call == 'requestPermission'),
          hasLength(1),
        );
        expect(recorder.calls.where((call) => call == 'flush'), hasLength(1));
        await _until(
          tester,
          () => find.text('Keep fixture words').evaluate().isNotEmpty,
        );
      });
    } finally {
      semantics.dispose();
    }
  }, variant: android);

  testWidgets(
    'cancelled held press cannot open capture after permission',
    (tester) => _withComposer(tester, (wire, _, recorder) async {
      final oldClock = sourceTimeNow;
      addTearDown(() => sourceTimeNow = oldClock);
      sourceTimeNow = tester.binding.clock.now;
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(_mic)),
      );
      final initial = tester.getRect(find.byKey(_mic));
      await tester.pump(const Duration(milliseconds: 349));
      expect(find.byKey(_held), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.byKey(_held), findsOneWidget);
      expect(find.text('0:00'), findsOneWidget);
      expect(tester.getRect(find.byKey(_mic)), initial);
      final announcement = find.bySemanticsLabel('Release to stop');
      expect(
        tester
            .getSemantics(announcement)
            .getSemanticsData()
            .flagsCollection
            .isLiveRegion,
        isTrue,
      );
      await tester.pump(const Duration(milliseconds: 650));
      expect(find.text('0:01'), findsOneWidget);
      expect(find.bySemanticsLabel('0:01'), findsNothing);
      expect(announcement, findsOneWidget);
      expect(recorder.calls, ['available', 'requestPermission']);
      await gesture.cancel();
      await tester.pump();
      expect(find.byKey(_held), findsNothing);
      expect(announcement, findsNothing);
      expect(find.bySemanticsLabel('Listening'), findsNothing);
      recorder.permission.complete(true);
      await tester.pumpAndSettle();
      expect(recorder.calls, ['available', 'requestPermission']);
      expect(wire.permits, 0);
    }),
    variant: android,
  );

  testWidgets(
    'permission from a retired workspace cannot start recording',
    (tester) => _withComposer(tester, (wire, client, recorder) async {
      await tester.tap(find.byKey(_mic));
      await tester.pump();
      client.selectServer('different');
      client.selectServer('server');
      recorder.permission.complete(true);
      await tester.pumpAndSettle();
      expect(recorder.calls, ['available', 'requestPermission']);
      expect(wire.permits, 0);
    }),
    variant: android,
  );
}
