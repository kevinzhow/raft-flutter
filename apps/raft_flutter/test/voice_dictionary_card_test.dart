import 'dart:ui' show PointerDeviceKind;
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:raft_client/raft_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import 'package:raft_flutter/data/voice_dictionary_store.dart';
import 'package:raft_flutter/features/voice_dictionary_card.dart';

/// Answers each request from a script and records what was asked.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final (int, Map<String, dynamic>) Function(RequestOptions) respond;
  final calls = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    calls.add(options);
    final (status, body) = respond(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  for (final size in [const Size(390, 844), const Size(1280, 800)]) {
    for (final dark in [false, true]) {
      testWidgets('dictionary card $size dark=$dark scale=2', (t) async {
        var enabled = true, autoLearn = true;
        final entries = <Map<String, dynamic>>[];
        var fail = false;
        final adapter = _Adapter((r) {
          if (fail) {
            return (
              400,
              {
                'error': 'invalid',
                'code': 'invalid_term',
                'details': {'reason': 'not_useful'},
              },
            );
          }
          if (r.method == 'POST') {
            final entry = {
              'id': 'e',
              'term': (r.data as Map)['term'],
              'source': 'manual',
              'createdAt': 'now',
              'updatedAt': 'now',
            };
            entries.add(entry);
            return (201, {'entry': entry, 'created': true});
          }
          if (r.method == 'DELETE') {
            entries.clear();
            return (200, {'deletedCount': 1});
          }
          if (r.method == 'PATCH') {
            final patch = r.data as Map;
            enabled = patch['enabled'] as bool? ?? enabled;
            autoLearn = patch['autoLearnEnabled'] as bool? ?? autoLearn;
          }
          return (
            200,
            {
              'settings': {'enabled': enabled, 'autoLearnEnabled': autoLearn},
              'entries': [...entries],
              'limits': {
                'maxEntries': 7,
                'maxTermCodePoints': 12,
                'hotwordMaxCodePoints': 8,
                'maxInjectedHot': 3,
                'maxInjectedTerms': 5,
              },
            },
          );
        });
        final client = RaftClient(
          origin: 'https://example.invalid',
          sessionStore: MemorySessionStore(),
          transport: Dio()..httpClientAdapter = adapter,
        );
        final store = VoiceDictionaryStore(client);
        addTearDown(() async {
          await t.pumpWidget(const SizedBox());
          store.dispose();
          await client.dispose();
        });
        t.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(
              dark: dark,
              platform: size.width < 600
                  ? TargetPlatform.android
                  : TargetPlatform.linux,
            ),
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(2),
              ),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: VoiceDictionaryCard(store: store, flagEnabled: true),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('No terms yet.'), findsOneWidget);
        expect(find.text('0 / 7'), findsOneWidget);
        Future<void> press(String label) async {
          final button = find.byWidgetPredicate(
            (w) => w is RaftButton && w.label == label,
          );
          await t.ensureVisible(button);
          await t.tap(
            button,
            kind: size.width < 600
                ? PointerDeviceKind.touch
                : PointerDeviceKind.mouse,
          );
          await t.pumpAndSettle();
        }

        await t.enterText(find.byType(RaftTextInput), 'Raft');
        await press('Add');
        expect(store.entries.single.term, 'Raft');
        await press('Remove Raft');
        expect(store.entries, isEmpty);
        fail = true;
        await t.enterText(find.byType(RaftTextInput), '!');
        await press('Add');
        expect(store.error?.reason, VoiceDictionaryInvalidReason.notUseful);
        fail = false;
        await t.enterText(find.byType(RaftTextInput), 'Raft');
        await press('Add');
        await press('Clear dictionary');
        expect(
          find.byKey(const ValueKey('voice-dictionary-clear-dialog')),
          findsOneWidget,
        );
        await press('Clear all terms');
        expect(store.entries, isEmpty);
        for (var i = 0; i < 2; i++) {
          final toggle = find.byType(RaftSwitch).at(i);
          await t.ensureVisible(toggle);
          await t.tap(
            toggle,
            kind: size.width < 600
                ? PointerDeviceKind.touch
                : PointerDeviceKind.mouse,
          );
          await t.pumpAndSettle();
        }
        expect(store.settings!.enabled, false);
        expect(store.settings!.autoLearnEnabled, false);
        expect(t.takeException(), isNull);
      });
    }
  }
}
