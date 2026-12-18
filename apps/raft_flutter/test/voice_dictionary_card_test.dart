import 'dart:async';
import 'dart:ui' show PointerDeviceKind;
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:raft_client/raft_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_flutter/features/settings_page.dart';
import 'package:raft_flutter/features/settings_search.dart';
import 'package:raft_flutter/features/settings_anchor.dart';
import 'package:raft_ui/raft_ui.dart';

import 'package:raft_flutter/data/voice_dictionary_store.dart';
import 'package:raft_flutter/features/voice_dictionary_card.dart';
import 'package:raft_flutter/features/voice_dictionary_settings.dart' as app;
import 'package:raft_flutter/data/workspace_controller.dart';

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
  for (final late in [false, true]) {
    testWidgets(
      'dictionary search keyboard jump late=$late and retained Back',
      (t) async {
        final client = RaftClient(
          origin: 'https://example.invalid',
          sessionStore: MemorySessionStore(),
          transport: Dio()
            ..httpClientAdapter = _Adapter(
              (_) => (
                200,
                {
                  'settings': {'enabled': true, 'autoLearnEnabled': true},
                  'entries': [],
                },
              ),
            ),
        );
        final store = VoiceDictionaryStore(client);
        final visible = ValueNotifier(!late);
        addTearDown(() async {
          await t.pumpWidget(const SizedBox());
          visible.dispose();
          store.dispose();
          await client.dispose();
        });
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(
              body: RaftSettingsPage(
                mobileRoot: true,
                search: SettingsSearchHost(
                  open: (_, _, {required fromKeyboard}) {},
                  searchEverywhere: (_) {},
                ),
                destinations: [
                  RaftSettingsDestination(
                    'voice-dictation',
                    'Voice dictation',
                    RaftGlyph.mic,
                    (_) => ValueListenableBuilder<bool>(
                      valueListenable: visible,
                      builder: (_, show, _) => Column(
                        children: [
                          const SizedBox(height: 1500),
                          if (show)
                            VoiceDictionaryCard(
                              store: store,
                              flagEnabled: true,
                            ),
                          const SizedBox(height: 1500),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final field = find.byKey(SettingsSearchField.fieldKey);
        await t.enterText(field, 'dictionary');
        await t.pumpAndSettle();
        expect(
          find.byKey(
            SettingsSearchResults.rowKey('voice-dictation-personal-dictionary'),
          ),
          findsOneWidget,
        );
        await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await t.pump();
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await t.pumpAndSettle();
        if (late) {
          expect(find.byType(VoiceDictionaryCard), findsNothing);
          await t.pump(const Duration(seconds: 1));
          visible.value = true;
          await t.pumpAndSettle();
        }
        final anchor = find.byWidgetPredicate(
          (w) =>
              w is RaftSettingsAnchor &&
              w.id == 'voice-dictation-personal-dictionary',
        );
        expect(anchor, findsOneWidget);
        expect(t.getTopLeft(anchor).dy, lessThan(200));
        expect(
          FocusManager.instance.primaryFocus?.debugLabel,
          'settings-anchor',
        );
        await t.tap(find.byKey(const Key('mobile-settings-back')));
        await t.pumpAndSettle();
        expect(t.widget<TextField>(field).controller!.text, 'dictionary');
        expect(
          find.byKey(
            SettingsSearchResults.rowKey('voice-dictation-personal-dictionary'),
          ),
          findsOneWidget,
        );
      },
    );
  }
  for (final scenario in [
    'sibling',
    'revisit',
    'semantics',
    'clear',
    'session',
    'input',
  ]) {
    testWidgets('R1 $scenario', (t) async {
      var count = 0;
      final adapter = _Adapter((r) {
        if (scenario == 'semantics' || r.method == 'DELETE') {
          return (500, {'error': 'failed'});
        }
        if (r.method == 'POST') {
          return (
            201,
            {
              'entry': {
                'id': 'added',
                'term': (r.data as Map)['term'],
                'source': 'manual',
                'createdAt': 'now',
                'updatedAt': 'now',
              },
              'created': true,
            },
          );
        }
        count++;
        return (
          200,
          {
            'settings': {'enabled': true, 'autoLearnEnabled': true},
            'entries': [
              {
                'id': 'e',
                'term': count == 1 ? 'Old' : 'New',
                'source': 'manual',
                'createdAt': 'now',
                'updatedAt': 'now',
              },
            ],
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
      final store = VoiceDictionaryStore.of(client);
      final controller = WorkspaceController(client);
      addTearDown(controller.dispose);
      addTearDown(() async {
        await t.pumpWidget(const SizedBox());
        store.dispose();
        await client.dispose();
      });
      Widget page() => MaterialApp(
        theme: raftTheme(dark: false),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                if (scenario == 'sibling')
                  ListenableBuilder(
                    listenable: store,
                    builder: (_, _) => Text('${store.loading}'),
                  ),
                if (scenario == 'sibling')
                  ListenableBuilder(
                    listenable: store,
                    builder: (_, _) =>
                        VoiceDictionaryCard(store: store, flagEnabled: true),
                  )
                else
                  VoiceDictionaryCard(store: store, flagEnabled: true),
              ],
            ),
          ),
        ),
      );
      if (scenario == 'sibling') {
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(dark: false),
            home: Scaffold(
              body: ListenableBuilder(
                listenable: store,
                builder: (_, _) => Text('${store.loading}'),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
      }
      await t.pumpWidget(page());
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      if (scenario == 'session') {
        Widget settings() => MaterialApp(
          theme: raftTheme(dark: false),
          home: Scaffold(
            body: app.VoiceDictionarySettingsSection(controller: controller),
          ),
        );
        await t.pumpWidget(settings());
        await t.pumpAndSettle();
        await client.logout();
        client.serverId = 'next';
        await t.pumpWidget(settings());
        await t.pumpAndSettle();
        final card = t.widget<VoiceDictionaryCard>(
          find.byType(VoiceDictionaryCard),
        );
        expect(card.store, isNot(same(store)));
        expect(t.takeException(), isNull);
      }
      if (scenario == 'input') {
        RaftButton addButton() => t.widget<RaftButton>(
          find.byWidgetPredicate((w) => w is RaftButton && w.label == 'Add'),
        );
        expect(addButton().onPressed, isNull);
        await t.enterText(find.byType(RaftTextInput), '  ');
        expect(addButton().onPressed, isNull);
        store.error = const VoiceDictionaryRefusal(
          VoiceDictionaryRefusalKind.full,
        );
        await t.enterText(find.byType(RaftTextInput), 'New term');
        await t.pump();
        expect(store.error, isNull);
        expect(addButton().onPressed, isNotNull);
        await t.testTextInput.receiveAction(TextInputAction.done);
        await t.pumpAndSettle();
        expect(adapter.calls.any((r) => r.method == 'POST'), true);
        expect(
          t.widget<RaftTextInput>(find.byType(RaftTextInput)).controller!.text,
          isEmpty,
        );
      }
      if (scenario == 'revisit') {
        await t.pumpWidget(const SizedBox());
        store.error = const VoiceDictionaryRefusal(
          VoiceDictionaryRefusalKind.full,
        );
        await t.pumpWidget(page());
        await t.pumpAndSettle();
        expect(count, 2);
        expect(find.text('New'), findsOneWidget);
        expect(store.error, isNull);
      }
      if (scenario == 'semantics') {
        final text = t.widget<Text>(
          find.text('Couldn’t load your personal dictionary. Try again.'),
        );
        expect(text.semanticsLabel ?? text.data, text.data);
      }
      if (scenario == 'clear') {
        Future<void> press(String label) async {
          await t.pump();
          final f = find.byWidgetPredicate(
            (w) => w is RaftButton && w.label == label,
          );
          await t.ensureVisible(f);
          await t.tap(f);
          await t.pumpAndSettle();
        }

        await press('Clear dictionary');
        final dialog = t.widget<RaftConfirmDialog>(
          find.byType(RaftConfirmDialog),
        );
        expect(dialog.confirmVariant, RaftButtonRecipeVariant.danger);
        await press('Clear all terms');
        expect(
          find.text('Couldn’t remove this term. Try again.'),
          findsOneWidget,
        );
        await press('Cancel');
        expect(store.error, isNull);
      }
    });
  }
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
          await t.pump();
          final button = find.byWidgetPredicate(
            (w) =>
                w is RaftButton &&
                (w.label == label || w.semanticLabel == label),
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

  group('B5-03 immediate save, error isolation, and recovery', () {
    testWidgets(
      'toggle failure shows per-row SaveStatus, reverts value, leaves other controls usable, and clears on retry',
      (t) async {
        var failNextPatch = true;
        var enabled = true, autoLearn = true;
        final adapter = _Adapter((r) {
          if (r.method == 'PATCH') {
            if (failNextPatch) return (500, {'error': 'patch failed'});
            final patch = r.data as Map;
            enabled = patch['enabled'] as bool? ?? enabled;
            autoLearn = patch['autoLearnEnabled'] as bool? ?? autoLearn;
            return (
              200,
              {
                'settings': {'enabled': enabled, 'autoLearnEnabled': autoLearn},
              },
            );
          }
          return (
            200,
            {
              'settings': {'enabled': enabled, 'autoLearnEnabled': autoLearn},
              'entries': [],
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
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: VoiceDictionaryCard(store: store, flagEnabled: true),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();

        final enabledSwitch = find.byKey(
          const ValueKey('voice-dictation-dictionary-enabled-switch'),
        );
        final autoLearnSwitch = find.byKey(
          const ValueKey('voice-dictation-dictionary-autolearn-switch'),
        );

        // Toggle enabled fails -> inline SaveStatus on enabled row only; switch reverts to true.
        await t.tap(enabledSwitch);
        await t.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey('voice-dictation-dictionary-enabled-status'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey('voice-dictation-dictionary-autolearn-status'),
          ),
          findsNothing,
        );
        expect(find.text('Couldn’t save changes. Try again.'), findsOneWidget);
        expect(t.widget<RaftSwitch>(enabledSwitch).value, isTrue);

        // Retry succeeds -> SaveStatus clears and value updates.
        failNextPatch = false;
        await t.tap(enabledSwitch);
        await t.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey('voice-dictation-dictionary-enabled-status'),
          ),
          findsNothing,
        );
        expect(t.widget<RaftSwitch>(enabledSwitch).value, isFalse);

        // Auto-learn toggle fails independently without affecting enabled row.
        failNextPatch = true;
        await t.tap(autoLearnSwitch);
        await t.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey('voice-dictation-dictionary-autolearn-status'),
          ),
          findsOneWidget,
        );
        expect(t.widget<RaftSwitch>(autoLearnSwitch).value, isTrue);

        // Workspace switch clears local SaveStatus immediately.
        client.serverId = 'other-server';
        await t.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey('voice-dictation-dictionary-autolearn-status'),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'delete failure shows deleteFailed, full limit blocks non-duplicate add, and load retry recovers',
      (t) async {
        var failLoad = true;
        var failDelete = true;
        var posts = 0;
        final adapter = _Adapter((r) {
          if (r.method == 'GET') {
            if (failLoad) return (500, {'error': 'down'});
            return (
              200,
              {
                'settings': {'enabled': true, 'autoLearnEnabled': true},
                'entries': [
                  {
                    'id': 'e1',
                    'term': 'Raft',
                    'source': 'manual',
                    'createdAt': 'now',
                    'updatedAt': 'now',
                  },
                ],
                'limits': {
                  'maxEntries': 1,
                  'maxTermCodePoints': 12,
                  'hotwordMaxCodePoints': 8,
                  'maxInjectedHot': 3,
                  'maxInjectedTerms': 5,
                },
              },
            );
          }
          if (r.method == 'DELETE') {
            if (failDelete) return (500, {'error': 'cannot delete'});
            return (200, {'deletedCount': 1});
          }
          if (r.method == 'POST') {
            posts++;
            return (
              201,
              {
                'entry': {
                  'id': 'e1',
                  'term': (r.data as Map)['term'],
                  'source': 'manual',
                  'createdAt': 'now',
                  'updatedAt': 'now',
                },
                'created': false,
              },
            );
          }
          return (200, {});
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
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: VoiceDictionaryCard(store: store, flagEnabled: true),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();

        // Load failure shows warning banner with Retry action.
        expect(
          find.byKey(const ValueKey('voice-dictation-dictionary-load-error')),
          findsOneWidget,
        );
        failLoad = false;
        await t.tap(
          find.byKey(const ValueKey('voice-dictation-dictionary-retry-button')),
        );
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('voice-dictation-dictionary-load-error')),
          findsNothing,
        );
        expect(find.text('Raft'), findsOneWidget);

        // Full limit (1/1): adding a new distinct term fails locally without POST.
        await t.enterText(find.byType(RaftTextInput), 'Other');
        await t.pump();
        await t.tap(
          find.byKey(const ValueKey('voice-dictation-dictionary-add-button')),
        );
        await t.pumpAndSettle();
        expect(posts, 0);
        expect(
          find.text(
            'Your dictionary is full (1 terms). Remove some to add more.',
          ),
          findsOneWidget,
        );

        // Duplicate term at full limit is still allowed to upsert.
        await t.enterText(find.byType(RaftTextInput), 'raft');
        await t.pump();
        await t.tap(
          find.byKey(const ValueKey('voice-dictation-dictionary-add-button')),
        );
        await t.pumpAndSettle();
        expect(posts, 1);

        // Delete failure shows deleteFailed message specifically.
        await t.tap(
          find.byKey(const ValueKey('voice-dictation-dictionary-remove-e1')),
        );
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('voice-dictation-dictionary-action-error')),
          findsOneWidget,
        );
        expect(
          find.text('Couldn’t remove this term. Try again.'),
          findsOneWidget,
        );

        // Successful delete clears action error and removes chip.
        failDelete = false;
        await t.tap(
          find.byKey(const ValueKey('voice-dictation-dictionary-remove-e1')),
        );
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('voice-dictation-dictionary-action-error')),
          findsNothing,
        );
        expect(store.entries, isEmpty);
      },
    );

    testWidgets('flag-off with saved terms retains remove and clear only', (
      t,
    ) async {
      final adapter = _Adapter((r) {
        if (r.method == 'DELETE') return (200, {'deletedCount': 1});
        return (
          200,
          {
            'settings': {'enabled': true, 'autoLearnEnabled': true},
            'entries': [
              {
                'id': 'e1',
                'term': 'LegacyTerm',
                'source': 'manual',
                'createdAt': 'now',
                'updatedAt': 'now',
              },
            ],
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
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: VoiceDictionaryCard(store: store, flagEnabled: false),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(RaftSwitch), findsNothing);
      expect(find.byType(RaftTextInput), findsNothing);
      expect(find.text('LegacyTerm'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('voice-dictation-dictionary-clear-button')),
        findsOneWidget,
      );
      await t.tap(
        find.byKey(const ValueKey('voice-dictation-dictionary-remove-e1')),
      );
      await t.pumpAndSettle();
      expect(store.entries, isEmpty);
      expect(
        find.text('The personal dictionary is turned off for now.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'first frame shows Loading instead of flashing No terms yet, and desktop Clear dictionary stays in header without narrowing input',
      (t) async {
        final entries = <Map<String, dynamic>>[];
        final adapter = _Adapter((r) {
          if (r.method == 'POST') {
            final entry = {
              'id': 'e${entries.length + 1}',
              'term': (r.data as Map)['term'],
              'source': 'manual',
              'createdAt': 'now',
              'updatedAt': 'now',
            };
            entries.add(entry);
            return (201, {'entry': entry, 'created': true});
          }
          return (
            200,
            {
              'settings': {'enabled': true, 'autoLearnEnabled': true},
              'entries': [...entries],
              'limits': {
                'maxEntries': 7,
                'maxTermCodePoints': 64,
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
          ..physicalSize = const Size(1280, 800)
          ..devicePixelRatio = 1;
        addTearDown(t.view.reset);

        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: VoiceDictionaryCard(store: store, flagEnabled: true),
              ),
            ),
          ),
        );
        // Very first frame before post-frame load() runs: shows Loading, not empty text.
        expect(find.text('Loading…'), findsOneWidget);
        expect(find.text('No terms yet.'), findsNothing);

        await t.pumpAndSettle();
        expect(find.text('No terms yet.'), findsOneWidget);
        final inputWidthBefore = t.getSize(find.byType(RaftTextInput)).width;

        // Add a 60-char term -> Clear dictionary appears on top header row, input keeps full width.
        final longTerm = List.filled(6, 'abcdefghij').join('');
        await t.enterText(find.byType(RaftTextInput), longTerm);
        await t.pump();
        await t.tap(
          find.byKey(const ValueKey('voice-dictation-dictionary-add-button')),
        );
        await t.pumpAndSettle();

        final inputWidthAfter = t.getSize(find.byType(RaftTextInput)).width;
        expect(inputWidthAfter, closeTo(inputWidthBefore, 0.5));
        final clearTop = t
            .getTopLeft(
              find.byKey(
                const ValueKey('voice-dictation-dictionary-clear-button'),
              ),
            )
            .dy;
        final inputTop = t.getTopLeft(find.byType(RaftTextInput)).dy;
        expect(clearTop, lessThan(inputTop));
        expect(find.text(longTerm), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );

    testWidgets(
      'swapping store mid-flight clears draft and drops stale in-flight add/remove results',
      (t) async {
        final addCompleter = Completer<(int, Map<String, dynamic>)>();
        final adapterA = _AsyncAdapter((r) async {
          if (r.method == 'POST') return addCompleter.future;
          return (
            200,
            {
              'settings': {'enabled': true, 'autoLearnEnabled': true},
              'entries': [],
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
        final adapterB = _Adapter((r) {
          return (
            200,
            {
              'settings': {'enabled': true, 'autoLearnEnabled': true},
              'entries': [
                {
                  'id': 'b1',
                  'term': 'StoreB',
                  'source': 'manual',
                  'createdAt': 'now',
                  'updatedAt': 'now',
                },
              ],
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
        final clientA = RaftClient(
          origin: 'https://a.invalid',
          sessionStore: MemorySessionStore(),
          transport: Dio()..httpClientAdapter = adapterA,
        );
        final clientB = RaftClient(
          origin: 'https://b.invalid',
          sessionStore: MemorySessionStore(),
          transport: Dio()..httpClientAdapter = adapterB,
        );
        final storeA = VoiceDictionaryStore(clientA);
        final storeB = VoiceDictionaryStore(clientB);
        final activeStore = ValueNotifier<VoiceDictionaryStore>(storeA);
        addTearDown(() async {
          await t.pumpWidget(const SizedBox());
          activeStore.dispose();
          storeA.dispose();
          storeB.dispose();
          await clientA.dispose();
          await clientB.dispose();
        });

        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ValueListenableBuilder<VoiceDictionaryStore>(
                  valueListenable: activeStore,
                  builder: (_, s, _) =>
                      VoiceDictionaryCard(store: s, flagEnabled: true),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();

        await t.enterText(find.byType(RaftTextInput), 'OldDraft');
        await t.pump();
        await t.tap(
          find.byKey(const ValueKey('voice-dictation-dictionary-add-button')),
        );
        await t.pump();

        // Swap to storeB while storeA's POST is still in flight.
        activeStore.value = storeB;
        await t.pumpAndSettle();
        expect(find.text('StoreB'), findsOneWidget);
        expect(
          t.widget<RaftTextInput>(find.byType(RaftTextInput)).controller!.text,
          isEmpty,
        );

        // User starts typing into storeB, then storeA's POST finishes with an error.
        await t.enterText(find.byType(RaftTextInput), 'NewDraft');
        await t.pump();
        addCompleter.complete((500, {'error': 'late failure'}));
        await t.pumpAndSettle();

        // storeB keeps NewDraft and shows no error from storeA.
        expect(
          t.widget<RaftTextInput>(find.byType(RaftTextInput)).controller!.text,
          'NewDraft',
        );
        expect(
          find.byKey(const ValueKey('voice-dictation-dictionary-add-error')),
          findsNothing,
        );
      },
    );

    testWidgets('concurrent delete of two terms removes both independently', (
      t,
    ) async {
      final del1 = Completer<void>();
      final del2 = Completer<void>();
      final deleted = <String>[];
      final adapter = _AsyncAdapter((r) async {
        if (r.method == 'DELETE') {
          if (r.path.endsWith('/e1')) {
            await del1.future;
            deleted.add('e1');
          } else if (r.path.endsWith('/e2')) {
            await del2.future;
            deleted.add('e2');
          }
          return (200, {'deletedCount': 1});
        }
        return (
          200,
          {
            'settings': {'enabled': true, 'autoLearnEnabled': true},
            'entries': [
              {
                'id': 'e1',
                'term': 'First',
                'source': 'manual',
                'createdAt': 'now',
                'updatedAt': 'now',
              },
              {
                'id': 'e2',
                'term': 'Second',
                'source': 'manual',
                'createdAt': 'now',
                'updatedAt': 'now',
              },
            ],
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
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: VoiceDictionaryCard(store: store, flagEnabled: true),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();

      await t.tap(
        find.byKey(const ValueKey('voice-dictation-dictionary-remove-e1')),
      );
      await t.pump();
      // While e1 is deleting, e2's remove button is still enabled.
      final btn1 = t.widget<RaftButton>(
        find.byKey(const ValueKey('voice-dictation-dictionary-remove-e1')),
      );
      final btn2 = t.widget<RaftButton>(
        find.byKey(const ValueKey('voice-dictation-dictionary-remove-e2')),
      );
      expect(btn1.onPressed, isNull);
      expect(btn2.onPressed, isNotNull);

      await t.tap(
        find.byKey(const ValueKey('voice-dictation-dictionary-remove-e2')),
      );
      await t.pump();
      del1.complete();
      del2.complete();
      await t.pumpAndSettle();
      expect(deleted, ['e1', 'e2']);
      expect(store.entries, isEmpty);
    });
  });
}

class _AsyncAdapter implements HttpClientAdapter {
  _AsyncAdapter(this.respond);
  final Future<(int, Map<String, dynamic>)> Function(RequestOptions) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    final (status, body) = await respond(options);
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
