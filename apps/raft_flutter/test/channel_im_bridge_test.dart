import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/feature_flag_client_facts.dart';
import 'package:raft_flutter/data/im_bridges.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/channel_im_bridge_row.dart';
import 'package:raft_flutter/features/management_support.dart'
    show pageIdentity, rememberServerFlag;
import 'package:raft_flutter/features/im_bridge_link_dialog.dart';
import 'package:raft_ui/raft_ui.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);
  final (int, Object?) Function(RequestOptions options) handler;
  final requests = <(String method, String path, Object? data)>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add((options.method, options.path, options.data));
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

Map<String, dynamic> _directions(bool a, bool b) => {'toIm': a, 'fromIm': b};

Map<String, dynamic> _caps({bool pausable = false}) => {
  'pausable': pausable,
  'deliveriesList': pausable,
  'reauthorize': !pausable,
  'replaceCredentials': pausable,
  'files': _directions(true, true),
  'reactions': _directions(true, true),
  'edits': _directions(false, true),
  'deletes': _directions(false, false),
  'threads': _directions(true, true),
  'mentions': _directions(true, true),
};

Map<String, dynamic> _link({
  String provider = 'slack',
  String remoteId = 'C1',
  String? remoteName = 'general',
  String status = 'syncing',
  String? reason,
  String bindingId = 'b1',
  int bindingEpoch = 2,
}) => {
  'provider': provider,
  'raftChannelId': 'c1',
  'remoteConversation': {'id': remoteId, 'name': remoteName},
  'status': status,
  'reason': reason,
  'bindingId': bindingId,
  'bindingEpoch': bindingEpoch,
};

Map<String, dynamic> _provider({
  String id = 'slack',
  bool usable = true,
  String? unusableReason,
  String? attentionReason,
  String? accountName = 'Acme',
  bool pausable = false,
}) => {
  'id': id,
  'displayName': id == 'slack' ? 'Slack' : 'Feishu',
  'usable': usable,
  'unusableReason': unusableReason,
  'attentionReason': attentionReason,
  'accountName': accountName,
  'conversationsPath': usable ? '/channels/c1/im-bridge/conversations' : null,
  'capabilities': _caps(pausable: pausable),
};

Map<String, dynamic> _state({
  Map<String, dynamic>? link,
  bool canManage = true,
  List<Map<String, dynamic>>? providers,
}) => {
  'channelId': 'c1',
  'canManage': canManage,
  'link': link,
  'providers': providers ?? [_provider()],
};

(int, Object?) _flags({bool slack = true}) => (
  200,
  {
    'evaluations': [
      {'key': 'slack_bridge_v0', 'enabled': slack, 'variant': 'flag'},
      {'key': 'feishu_bridge_v0', 'enabled': false, 'variant': 'flag'},
    ],
  },
);

Future<(WorkspaceController, _Adapter)> _fixture(
  WidgetTester tester,
  (int, Object?) Function(RequestOptions options) handler,
) async {
  final adapter = _Adapter(handler);
  final client = RaftClient(
    origin: 'https://raft.example.invalid',
    transport: Dio()..httpClientAdapter = adapter,
    sessionStore: MemorySessionStore(),
  );
  final w = WorkspaceController(client);
  addTearDown(() {
    w.dispose();
    client.dispose();
  });
  w.server = RaftRecord({
    'id': 's1',
    'name': 'Alpha',
    'slug': 'alpha',
    'role': 'owner',
  });
  rememberServerFlag(w, RaftFeatureFlags.slackBridge, true, pageIdentity(w));
  return (w, adapter);
}

Widget _host(Widget child) => MaterialApp(
  theme: raftTheme(),
  home: Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: child,
    ),
  ),
);

void main() {
  test('the offer and row visibility rules', () {
    final offer = channelImBridgeOffer(
      ImBridgeChannelState.parse(
        _state(
          providers: [
            _provider(usable: false, unusableReason: 'not_connected'),
          ],
        ),
      ).providers,
    );
    expect(offer.noneConnected, isTrue);
    expect(offer.offerable, isFalse);
    expect(offer.connectable.single.id, 'slack');
    expect(
      channelImBridgeRowShown(
        loading: false,
        failed: false,
        channel: null,
        canManageHint: true,
      ),
      isFalse,
    );
  });

  testWidgets('an unlinked channel offers Connect and links a conversation', (
    tester,
  ) async {
    var linked = false;
    final (w, adapter) = await _fixture(tester, (options) {
      if (options.path == '/feature-flags/evaluate') return _flags();
      if (options.path == '/channels/c1/im-bridge' && options.method == 'GET') {
        return (200, _state(link: linked ? _link() : null));
      }
      if (options.path == '/channels/c1/im-bridge' && options.method == 'PUT') {
        linked = true;
        return (
          200,
          {'outcome': 'linked', 'waitingReason': null, 'link': _link()},
        );
      }
      if (options.path == '/channels/c1/im-bridge/conversations') {
        return (
          200,
          {
            'provider': 'slack',
            'conversations': [
              {
                'id': 'C1',
                'name': 'general',
                'available': true,
                'unavailableReason': null,
                'current': false,
              },
            ],
          },
        );
      }
      return (404, {'error': 'not found'});
    });
    await tester.pumpWidget(
      _host(
        ChannelImBridgeRow(
          controller: w,
          channelId: 'c1',
          channelLabel: '#design',
          canManageHint: true,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('IM bridge'), findsOneWidget);
    expect(find.text('Not connected'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('channel-settings-im-bridge-open')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(
      find.byKey(const ValueKey('im-bridge-dialog-conversation-slack-C1')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('im-bridge-dialog-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final put = adapter.requests
        .where((r) => r.$1 == 'PUT' && r.$2 == '/channels/c1/im-bridge')
        .single;
    expect(put.$3, {'provider': 'slack', 'conversationId': 'C1'});
    expect(find.text('Slack · #general'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
  });

  testWidgets('a linked paused channel shows its badge, reason and step', (
    tester,
  ) async {
    final (w, _) = await _fixture(tester, (options) {
      if (options.path == '/feature-flags/evaluate') return _flags();
      if (options.path == '/channels/c1/im-bridge') {
        return (
          200,
          _state(
            link: _link(status: 'paused', reason: 'provider_bot_removed'),
          ),
        );
      }
      return (404, {'error': 'not found'});
    });
    await tester.pumpWidget(
      _host(
        ChannelImBridgeRow(
          controller: w,
          channelId: 'c1',
          channelLabel: '#design',
          canManageHint: true,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Sync paused'), findsOneWidget);
    expect(
      find.textContaining('removed from #general in Slack'),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey('channel-settings-im-bridge-step-openConnection'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('changing a link asks before replacing and names the seen link', (
    tester,
  ) async {
    final (w, adapter) = await _fixture(tester, (options) {
      if (options.path == '/channels/c1/im-bridge' && options.method == 'GET') {
        return (200, _state(link: _link()));
      }
      if (options.path == '/channels/c1/im-bridge' && options.method == 'PUT') {
        return (
          200,
          {
            'outcome': 'linked',
            'waitingReason': null,
            'link': _link(remoteId: 'C2', remoteName: 'random'),
          },
        );
      }
      if (options.path == '/channels/c1/im-bridge/conversations') {
        return (
          200,
          {
            'provider': 'slack',
            'conversations': [
              {
                'id': 'C1',
                'name': 'general',
                'available': true,
                'unavailableReason': null,
                'current': true,
              },
              {
                'id': 'C2',
                'name': 'random',
                'available': true,
                'unavailableReason': null,
                'current': false,
              },
            ],
          },
        );
      }
      return (404, {'error': 'not found'});
    });
    await tester.pumpWidget(
      _host(
        ImBridgeLinkDialog(
          controller: w,
          channelId: 'c1',
          channelLabel: '#design',
          onClose: () {},
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(
      find.byKey(const ValueKey('im-bridge-dialog-conversation-slack-C2')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('im-bridge-dialog-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.text('Disconnect “#general” and connect “#random”?'),
      findsOneWidget,
    );
    await tester.tap(find.text('Disconnect and connect'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final put = adapter.requests
        .where((r) => r.$1 == 'PUT' && r.$2 == '/channels/c1/im-bridge')
        .single;
    expect(put.$3, {
      'provider': 'slack',
      'conversationId': 'C2',
      'replaces': {'bindingId': 'b1', 'bindingEpoch': 2},
    });
  });

  testWidgets('a conversation taken elsewhere says so and keeps the dialog', (
    tester,
  ) async {
    final (w, _) = await _fixture(tester, (options) {
      if (options.path == '/channels/c1/im-bridge' && options.method == 'GET') {
        return (200, _state());
      }
      if (options.path == '/channels/c1/im-bridge' && options.method == 'PUT') {
        return (
          409,
          {
            'error': 'refused',
            'code': 'im_bridge_conversation_linked_elsewhere',
          },
        );
      }
      if (options.path == '/channels/c1/im-bridge/conversations') {
        return (
          200,
          {
            'provider': 'slack',
            'conversations': [
              {
                'id': 'C1',
                'name': 'general',
                'available': true,
                'unavailableReason': null,
                'current': false,
              },
            ],
          },
        );
      }
      return (404, {'error': 'not found'});
    });
    await tester.pumpWidget(
      _host(
        ImBridgeLinkDialog(
          controller: w,
          channelId: 'c1',
          channelLabel: '#design',
          onClose: () {},
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(
      find.byKey(const ValueKey('im-bridge-dialog-conversation-slack-C1')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('im-bridge-dialog-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.text(
        '“#general” is already connected to another channel. Choose another one.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('im-bridge-link-dialog')), findsOneWidget);
  });

  testWidgets('a connection needing attention opens its connection page', (
    tester,
  ) async {
    final (w, _) = await _fixture(tester, (options) {
      if (options.path == '/channels/c1/im-bridge') {
        return (
          200,
          _state(
            providers: [
              _provider(
                usable: false,
                unusableReason: 'needs_attention',
                attentionReason: 'reauth_required',
              ),
            ],
          ),
        );
      }
      return (404, {'error': 'not found'});
    });
    String? openedProvider;
    await tester.pumpWidget(
      _host(
        ImBridgeLinkDialog(
          controller: w,
          channelId: 'c1',
          channelLabel: '#design',
          onClose: () {},
          onChanged: (_) {},
          onOpenConnection: (provider, {section}) => openedProvider = provider,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey('im-bridge-dialog-needs-attention')),
      findsOneWidget,
    );
    expect(
      find.text('Fix the Slack connection to choose a channel.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Open Slack connection'));
    await tester.pump();
    expect(openedProvider, 'slack');
  });
}
