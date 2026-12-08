// Entry point for the Flutter `android` provider. Driven by tool/parity; a
// plain `flutter test` (no PARITY_SHARED_DIR) skips it.
//
// Env:
//   PARITY_SHARED_DIR   raft-source packages/visual-testing/shared
//   PARITY_RESULT_ROOT  <out>/visual-testing-results (writes android/)
//   PARITY_CASES        optional comma list of ids / globs (`components.ui.*`)
//   PARITY_RUN_INFO     optional JSON merged into metadata.flutter
//   PARITY_MANIFEST     optional case manifest (default: the official
//                       sharedCases.json); tool/parity-ext points it at the
//                       extension suite manifest it generates (build/parity-ext/cases.sampled.json)
//   PARITY_EXT_FIXTURES optional dir of extension fixture JSON, loaded by stem
//                       (tool/parity-ext/fixtures)
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_updater/raft_updater.dart';

import '../flutter_test_config.dart' show RaftTestBinding;
import 'case_map.dart';
import 'parity_harness.dart';

void main() {
  // flutter_test's automated binding hides shadow blur (`debugDisableShadows`);
  // a device renders blurred shadows, so captures must too.
  RaftTestBinding.showShadows();
  final env = Platform.environment;
  final sharedDir = env['PARITY_SHARED_DIR'];
  final resultRoot = env['PARITY_RESULT_ROOT'];
  if (sharedDir == null || resultRoot == null) {
    test(
      'parity capture (set PARITY_SHARED_DIR/PARITY_RESULT_ROOT)',
      () {},
      skip: true,
    );
    return;
  }
  final missingFonts = missingParityFontReason();
  if (missingFonts != null) {
    test(
      'parity capture requires system test fonts',
      () {},
      skip: missingFonts,
    );
    return;
  }
  final manifest = json.decode(
    File(env['PARITY_MANIFEST'] ?? '$sharedDir/sharedCases.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  // tool/parity captures the official cases in the Web Playwright projects;
  // the other drivers set the project scale to each case's own density.
  final projectDeviceScaleFactor = env['PARITY_MANIFEST'] == null
      ? officialProjectDeviceScaleFactor
      : null;
  final fixtures = <String, dynamic>{};
  for (final file in Directory(sharedDir).listSync().whereType<File>()) {
    final name = file.uri.pathSegments.last;
    if (!name.endsWith('.json')) continue;
    fixtures[name.substring(0, name.length - 5)] = json.decode(
      file.readAsStringSync(),
    );
  }
  final extFixtures = env['PARITY_EXT_FIXTURES'];
  if (extFixtures != null) {
    for (final file in Directory(extFixtures).listSync().whereType<File>()) {
      final name = file.uri.pathSegments.last;
      if (!name.endsWith('.json')) continue;
      fixtures['ext:${name.substring(0, name.length - 5)}'] = json.decode(
        file.readAsStringSync(),
      );
    }
  }
  // Owner-authorized complete task projection shared with the generated
  // React fixture host. Message content and official manifest stay pinned.
  fixtures['markdownTasksFixture'] = json.decode(
    File('../../tool/reference-patches/markdown-tasks.json').readAsStringSync(),
  );
  fixtures['markdownSyntheticSlice1Fixture'] = json.decode(
    File('../../tool/reference-patches/markdown-synthetic-slice1.json')
        .readAsStringSync(),
  );
  fixtures['notificationCenterFixture'] = json.decode(
    File('../../tool/reference-patches/notification-center.json')
        .readAsStringSync(),
  );
  final patterns = (env['PARITY_CASES'] ?? '')
      .split(',')
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .map((p) => RegExp('^${RegExp.escape(p).replaceAll(r'\*', '.*')}\$'))
      .toList();
  bool skipped(Map c) {
    final s = c['skip'];
    return s == true || (s is Map && s['enabled'] != false);
  }

  final selected = (manifest['cases'] as List)
      .cast<Map<String, dynamic>>()
      .where((c) => !skipped(c) && c['baselineStatus'] != 'pending')
      .where(
        (c) =>
            patterns.isEmpty ||
            patterns.any((p) => p.hasMatch(c['id'] as String)),
      )
      .toList();
  final runInfo = env['PARITY_RUN_INFO'] == null
      ? <String, dynamic>{}
      : json.decode(env['PARITY_RUN_INFO']!) as Map<String, dynamic>;
  final outputDir = Directory('$resultRoot/android')
    ..createSync(recursive: true);
  final captured = <String, Map<String, dynamic>>{};
  final shardIndex = int.tryParse(env['PARITY_SHARD_INDEX'] ?? '') ?? 0;
  final shardTotal = int.tryParse(env['PARITY_SHARD_TOTAL'] ?? '') ?? 1;

  setUpAll(() async {
    // The process-owned updater outlives captures. Initialize its availability
    // notifier with the suite, rather than charging it to the first About case.
    final _ = AppUpdater.instance;
    await loadParityFonts();
  });
  tearDownAll(() {
    if (shardIndex == 0) {
      // Full explicit coverage map for every case in the manifest.
      File('$resultRoot/android-case-map.json').writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert({
          for (final c in (manifest['cases'] as List).cast<Map>())
            c['id']: switch ((parityCases[c['id']], parityUncovered[c['id']])) {
              (final ParityCase m?, _) => {
                'status': 'mapped',
                'widgets': m.widgets,
                if (m.notes.isNotEmpty) 'notes': m.notes,
              },
              (_, final ParityUncovered u?) => {
                'status': u.gap.name,
                'reason': u.reason,
              },
              _ => {
                'status': ParityGap.harnessTodo.name,
                'reason': 'No Flutter builder mapped yet.',
              },
            },
        }),
      );
    }
    File('${outputDir.path}/../android-coverage.shard$shardIndex.json')
        .writeAsStringSync(
          const JsonEncoder.withIndent('  ').convert({
            'generatedAt': DateTime.now().toUtc().toIso8601String(),
            'shard': '$shardIndex/$shardTotal',
            'selected': [
              for (final (i, c) in selected.indexed)
                if (i % shardTotal == shardIndex) c['id'],
            ],
            'captured': captured.keys.toList(),
          }),
        );
  });

  for (final (i, visualCase) in selected.indexed) {
    if (i % shardTotal != shardIndex) continue;
    final id = visualCase['id'] as String;
    final mapping = parityCases[id];
    if (mapping == null) continue;
    testWidgets(
      'parity $id',
      (t) async {
        final meta = await captureParityCase(
          t,
          visualCase: visualCase,
          mapping: mapping,
          fixtures: fixtures,
          outputDir: outputDir,
          runInfo: runInfo,
          projectDeviceScaleFactor: projectDeviceScaleFactor,
        );
        captured[id] = meta;
        // Extension desktop cases render with desktop (pointer) density, like
        // the Linux/macOS/Windows app; every official case is Android.
      },
      variant: TargetPlatformVariant.only(
        ((visualCase['variants'] as List).first as Map)['props']?['platform'] ==
                'desktop'
            ? TargetPlatform.linux
            : TargetPlatform.android,
      ),
    );
  }
}
