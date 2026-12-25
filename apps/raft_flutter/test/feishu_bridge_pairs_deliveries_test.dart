import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/feishu_bridge_provisioning.dart';
import 'package:raft_flutter/features/feishu_bridge_deliveries.dart';
import 'package:raft_flutter/features/feishu_bridge_pairs.dart';
import 'package:raft_ui/raft_ui.dart';

const _path = '/im-bridges/feishu/provisioning';
const _binding = '00000000-0000-4000-8000-000000000002';
const _channel = '00000000-0000-4000-8000-000000000003';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);
  final (int, Object?) Function(RequestOptions options) handler;
  final requests =
      <(String method, String path, Object? data, Object? query)>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add((
      options.method,
      options.path,
      options.data,
      options.queryParameters,
    ));
    final (status, body) = handler(options);
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<(FeishuBridgeProvisioningApi, _Adapter)> _api(
  (int, Object?) Function(RequestOptions options) handler,
) async {
  final adapter = _Adapter(handler);
  final client = RaftClient(
    origin: 'https://raft.example.invalid',
    transport: Dio()..httpClientAdapter = adapter,
    sessionStore: MemorySessionStore(),
  );
  addTearDown(client.dispose);
  return (FeishuBridgeProvisioningApi(client), adapter);
}

FeishuBridgeChannelPair _pair({
  String state = 'active',
  String? stateReason,
  int epoch = 3,
  String bindingId = _binding,
}) => FeishuBridgeChannelPair.parse({
  'bindingId': bindingId,
  'bindingEpoch': epoch,
  'raftChannelId': _channel,
  'feishuChatId': 'oc_1',
  'state': state,
  'stateReason': stateReason,
}, 'pair');

Map<String, dynamic> _delivery({
  String kind = 'failed',
  String id = '00000000-0000-4000-8000-000000000010',
  bool retryRequested = false,
}) => {
  'deliveryId': id,
  'bindingId': _binding,
  'bindingEpoch': 3,
  'raftChannelId': _channel,
  'kind': kind,
  'since': '2026-12-24T00:00:00Z',
  'providerAttempts': 2,
  'leaseGeneration': 1,
  'reason': null,
  'retryRequested': retryRequested,
  'skipRequested': false,
};

Widget _host(Widget child) => MaterialApp(
  theme: raftTheme(),
  home: Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: child,
    ),
  ),
);

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets(
    'pairs: enable step confirms the statement, and the pairing form pairs',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final (api, _) = await _api((options) {
        if (options.path == '$_path/chats') {
          return (
            200,
            {
              'chats': [
                {'chatId': 'oc_1', 'name': 'Design', 'paired': true},
                {'chatId': 'oc_2', 'name': 'Random', 'paired': false},
              ],
            },
          );
        }
        return (404, {'error': 'not found'});
      });
      final enabled =
          <List<FeishuBridgePairRef>>[]; // ignore: prefer_collection_literals
      final paired = <(String, String)>[];
      await tester.pumpWidget(
        _host(
          FeishuBridgePairs(
            api: api,
            pairs: [
              _pair(
                state: 'paused',
                stateReason: 'provisioning_preflight_pending',
              ),
            ],
            managing: true,
            busy: false,
            outboundReady: true,
            channels: [(id: _channel, name: 'design')],
            notes: const {},
            externalAt: const {},
            canAddPairs: true,
            enableBlockedMinutes: null,
            onPair: ({required raftChannelId, required feishuChatId}) async {
              paired.add((raftChannelId, feishuChatId));
              return true;
            },
            onChangePair: (change, pair) async => true,
            onEnable: (pairs) async {
              enabled.add(pairs);
              return true;
            },
          ),
        ),
      );
      await _settle(tester);
      // The pair row names the channel and the group (its read chats).
      expect(find.text('#design ↔ Design'), findsNWidgets(2));
      expect(find.text('Waiting to enable'), findsOneWidget);
      // Enable step: the pending pair is chosen by default, the confirm
      // needs the statement.
      expect(
        find.byKey(const ValueKey('feishu-bridge-enable')),
        findsOneWidget,
      );
      expect(find.text('Enable 1 pair'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('feishu-bridge-enable-open')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Enable 1 pair?'), findsOneWidget);
      expect(
        find.text(
          'I approved im:message.group_msg in the Feishu admin console',
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('feishu-bridge-enable-approved')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey('feishu-bridge-enable-confirm')),
      );
      await _settle(tester);
      expect(enabled, [
        [(bindingId: _binding, bindingEpoch: 3)],
      ]);
      // The pairing form: pick the channel and the unpaired group, then Pair.
      expect(
        find.byKey(const ValueKey('feishu-bridge-pair-form')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('feishu-bridge-pair-channel')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('#design').last);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('feishu-bridge-pair-chat')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // The paired group (oc_1) is not offered again.
      expect(find.text('Design'), findsNothing);
      await tester.tap(find.text('Random').last);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('feishu-bridge-pair-submit')));
      await _settle(tester);
      expect(paired, [(_channel, 'oc_2')]);
    },
  );

  testWidgets('a pair row pauses, resumes and unpairs after confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final (api, _) = await _api(
      (options) => (options.path == '$_path/chats')
          ? (200, {'chats': const []})
          : (404, {'error': 'not found'}),
    );
    final calls = <(String, String, int)>[];
    await tester.pumpWidget(
      _host(
        FeishuBridgePairs(
          api: api,
          pairs: [
            _pair(),
            _pair(
              state: 'paused',
              stateReason: 'manager_paused',
              epoch: 4,
              bindingId: '00000000-0000-4000-8000-000000000004',
            ),
          ],
          managing: true,
          busy: false,
          outboundReady: false,
          channels: [(id: _channel, name: 'design')],
          notes: const {_binding: 'This pair changed. Check it and try again.'},
          externalAt: const {},
          canAddPairs: true,
          enableBlockedMinutes: null,
          onPair: ({required raftChannelId, required feishuChatId}) async =>
              true,
          onChangePair: (change, pair) async {
            calls.add((change, pair.bindingId, pair.bindingEpoch));
            return true;
          },
          onEnable: (pairs) async => true,
        ),
      ),
    );
    await _settle(tester);
    expect(find.text('Sync paused'), findsOneWidget);
    expect(find.text('Paused by an owner or admin.'), findsOneWidget);
    expect(find.byKey(const ValueKey('feishu-bridge-enable')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('feishu-bridge-pair-pause')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('feishu-bridge-pair-resume')));
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey('feishu-bridge-pair-unpair')).first,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Unpair #design?'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('feishu-bridge-unpair-confirm')),
    );
    await _settle(tester);
    expect(calls, [
      ('pause', _binding, 3),
      ('resume', '00000000-0000-4000-8000-000000000004', 4),
      ('unpair', _binding, 3),
    ]);
  });

  testWidgets('deliveries list their groups and confirm a retry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final (api, adapter) = await _api((options) {
      if (options.path == '$_path/deliveries' && options.method == 'GET') {
        return (
          200,
          {
            'deliveries': [
              _delivery(kind: 'failed'),
              _delivery(
                kind: 'awaiting_authorization',
                id: '00000000-0000-4000-8000-000000000011',
              ),
            ],
            'nextAfter': null,
          },
        );
      }
      if (options.path == '$_path/deliveries/retry') return (200, null);
      return (404, {'error': 'not found'});
    });
    await tester.pumpWidget(
      _host(
        FeishuBridgeDeliveriesSection(
          client: api,
          channelNames: {_channel: 'design'},
          revision: 1,
          onAuthorityLost: () {},
        ),
      ),
    );
    await _settle(tester);
    expect(
      find.byKey(const ValueKey('feishu-bridge-deliveries')),
      findsOneWidget,
    );
    expect(find.text('Failed (1)'), findsOneWidget);
    expect(find.text('Not sent, awaiting authorization (1)'), findsOneWidget);
    expect(find.text('#design'), findsNWidgets(2));
    // An awaiting-authorization head can be skipped, not retried.
    final skipButtons = find.byKey(
      const ValueKey('feishu-bridge-delivery-skip'),
    );
    expect(skipButtons, findsNWidgets(2));
    expect(
      find.byKey(const ValueKey('feishu-bridge-delivery-retry')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('feishu-bridge-delivery-retry')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.text('Send this message in #design to Feishu again?'),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('feishu-bridge-delivery-confirm')),
    );
    await _settle(tester);
    final post = adapter.requests
        .where((r) => r.$1 == 'POST' && r.$2 == '$_path/deliveries/retry')
        .single;
    expect(post.$3, {
      'deliveryId': '00000000-0000-4000-8000-000000000010',
      'bindingId': _binding,
      'bindingEpoch': 3,
      'expectedProviderAttempts': 2,
      'expectedKind': 'failed',
      'expectedLeaseGeneration': 1,
      'duplicateRiskAcknowledged': true,
    });
  });

  testWidgets('an external pair is not offered again for enabling', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final (api, _) = await _api(
      (options) => (options.path == '$_path/chats')
          ? (200, {'chats': const []})
          : (404, {'error': 'not found'}),
    );
    await tester.pumpWidget(
      _host(
        FeishuBridgePairs(
          api: api,
          pairs: [
            _pair(
              state: 'paused',
              stateReason: 'provisioning_preflight_pending',
            ),
          ],
          managing: true,
          busy: false,
          outboundReady: true,
          channels: [(id: _channel, name: 'design')],
          notes: const {},
          externalAt: const {_binding: 3},
          canAddPairs: true,
          enableBlockedMinutes: null,
          onPair: ({required raftChannelId, required feishuChatId}) async =>
              true,
          onChangePair: (change, pair) async => true,
          onEnable: (pairs) async => true,
        ),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const ValueKey('feishu-bridge-enable')), findsNothing);
    expect(find.text("External group: can't enable"), findsOneWidget);
  });
}
