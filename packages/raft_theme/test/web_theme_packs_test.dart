import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_theme/raft_theme.dart';

void main() {
  test('the eleven Web themes ship as built-in packs extending raft', () {
    expect(builtInThemes.keys.toList(), ['raft', ...webThemePackIds]);
    expect(webThemePackIds, [
      'boring',
      'bots',
      'critters',
      'space',
      'desk',
      'food',
      'quest',
      'weather',
      'plants',
      'spooky',
    ]);
    for (final id in webThemePackIds) {
      final pack = builtInTheme(id);
      expect(pack, isNotNull, reason: id);
      expect(pack!.id, id);
      expect(pack.extendsId, 'raft', reason: id);
      expect(pack.builtIn, isTrue, reason: id);
      expect(pack.name['en'], isNotEmpty, reason: id);
      expect(pack.name['zh'], isNotEmpty, reason: id);
      expect(pack.warnings, isEmpty, reason: id);
    }
    expect(packForThemeId('bots').id, 'bots');
    expect(packForThemeId('unknown-theme').id, 'raft');
    expect(packForThemeId(null).id, 'raft');
  });

  test('theme colours resolve over the raft foundation, per mode', () {
    // themes.css: .light[data-theme="bots"] --layer-frame: oklch(0.82 0.04 240)
    // and .dark[data-theme="bots"] --layer-frame: oklch(0.31 0.04 240).
    final bots = builtInTheme('bots')!;
    expect(bots.light.colors['layer-frame'], const Color(0xFFAEC8DC));
    expect(bots.dark.colors['layer-frame'], const Color(0xFF1D3343));
    final light = bots.resolveIn(builtInThemes, dark: false);
    final dark = bots.resolveIn(builtInThemes, dark: true);
    // An override replaces the raft value; a colour the theme does not set
    // still comes from raft.
    final raftLight = builtInRaftTheme.resolve(dark: false);
    expect(light.colors['layer-frame'], isNot(raftLight.colors['layer-frame']));
    expect(light.colors.length, greaterThan(bots.light.colors.length));
    expect(light.colors['layer-canvas'], raftLight.colors['layer-canvas']);
    expect(
      dark.colors['layer-canvas'],
      isNot(raftLight.colors['layer-canvas']),
    );
    // Boring Gray grays the brand.
    final boring = builtInTheme('boring')!
        .resolveIn(builtInThemes, dark: false);
    expect(boring.colors['brand-400'], const Color(0xFFE6E6E6));
  });

  test('every theme with frame art ships its decor SVGs', () {
    // check-project runs tests from apps/raft_flutter; package tests run from
    // raft_theme's own directory.
    final decor = [
      Directory('assets/themes/decor'),
      Directory('packages/raft_theme/assets/themes/decor'),
      Directory('../../packages/raft_theme/assets/themes/decor'),
    ].firstWhere((d) => d.existsSync());
    for (final id in webThemePackIds) {
      final top = File('${decor.path}/$id-top.svg');
      final rail = File('${decor.path}/$id-rail.svg');
      if (id == 'boring') {
        expect(top.existsSync(), isFalse);
        expect(rail.existsSync(), isFalse);
        continue;
      }
      expect(top.existsSync(), isTrue, reason: id);
      expect(rail.existsSync(), isTrue, reason: id);
      expect(top.readAsStringSync(), startsWith('<svg'), reason: id);
      expect(rail.readAsStringSync(), startsWith('<svg'), reason: id);
    }
  });
}
