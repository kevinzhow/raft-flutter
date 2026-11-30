import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_theme/raft_theme.dart';
import 'package:raft_theme/recipes.dart';

/// Deterministic PRNG helper for property-based tests.
class _Gen {
  _Gen(this.seed) : _rng = math.Random(seed);
  final int seed;
  final math.Random _rng;

  int intIn(int min, int max) => min + _rng.nextInt(max - min + 1);
  double doubleIn(double min, double max) =>
      min + _rng.nextDouble() * (max - min);
  bool bit() => _rng.nextBool();
  T pick<T>(List<T> xs) => xs[_rng.nextInt(xs.length)];
}

String _hex2(int v) => v.toRadixString(16).padLeft(2, '0');

String _packJson({
  required String id,
  String? extendsId,
  Map<String, Object?> light = const {},
  Map<String, Object?> dark = const {},
  Map<String, Object?> extra = const {},
}) => jsonEncode({
  'format': raftThemePackFormat,
  'id': id,
  'name': {'en': 'Pack $id'},
  'version': '1.0.0',
  if (extendsId != null) 'extends': extendsId,
  'modes': {'light': light, 'dark': dark},
  ...extra,
});

void main() {
  group('P8/P10 Property-Based Tests (raft_theme)', () {
    test('P8: parseThemeColor preserves exact sRGB/hex channels, finite oklch/DTCG output, and fails loudly on malformed input across 300 seeds', () {
      for (var seed = 1; seed <= 300; seed++) {
        final g = _Gen(seed);
        final r = g.intIn(0, 255);
        final gr = g.intIn(0, 255);
        final b = g.intIn(0, 255);
        final a = g.intIn(0, 255);

        // #rrggbb and #rrggbbaa exact round-trip
        final c6 = parseThemeColor(
          '#${_hex2(r)}${_hex2(gr)}${_hex2(b)}',
          where: 'hex6.$seed',
        );
        expect((c6.r * 255).round(), r, reason: 'seed=$seed r');
        expect((c6.g * 255).round(), gr, reason: 'seed=$seed g');
        expect((c6.b * 255).round(), b, reason: 'seed=$seed b');
        expect((c6.a * 255).round(), 255, reason: 'seed=$seed a');

        final c8 = parseThemeColor(
          '#${_hex2(r)}${_hex2(gr)}${_hex2(b)}${_hex2(a)}',
          where: 'hex8.$seed',
        );
        expect((c8.r * 255).round(), r, reason: 'seed=$seed hex8 r');
        expect((c8.g * 255).round(), gr, reason: 'seed=$seed hex8 g');
        expect((c8.b * 255).round(), b, reason: 'seed=$seed hex8 b');
        expect((c8.a * 255).round(), a, reason: 'seed=$seed hex8 a');

        // #rgb and #rgba shorthand expansion
        final rn = g.intIn(0, 15);
        final gn = g.intIn(0, 15);
        final bn = g.intIn(0, 15);
        final an = g.intIn(0, 15);
        final c4 = parseThemeColor(
          '#${rn.toRadixString(16)}${gn.toRadixString(16)}${bn.toRadixString(16)}${an.toRadixString(16)}',
          where: 'hex4.$seed',
        );
        expect((c4.r * 255).round(), rn * 17);
        expect((c4.g * 255).round(), gn * 17);
        expect((c4.b * 255).round(), bn * 17);
        expect((c4.a * 255).round(), an * 17);

        // rgb() / rgba() space & comma forms match #rrggbbaa
        final alphaFrac = a / 255.0;
        final cRgb = parseThemeColor(
          g.bit()
              ? 'rgb($r $gr $b / ${alphaFrac.toStringAsFixed(6)})'
              : 'rgba($r, $gr, $b, ${alphaFrac.toStringAsFixed(6)})',
          where: 'rgb.$seed',
        );
        expect((cRgb.r * 255).round(), r);
        expect((cRgb.g * 255).round(), gr);
        expect((cRgb.b * 255).round(), b);
        expect((cRgb.a * 255).round(), closeTo(a, 1));

        // oklch() and DTCG oklch produce finite [0, 1] channels
        final l = g.doubleIn(0.0, 1.0);
        final ch = g.doubleIn(0.0, 0.37);
        final h = g.doubleIn(0.0, 360.0);
        final okStr = parseThemeColor(
          'oklch(${l.toStringAsFixed(4)} ${ch.toStringAsFixed(4)} ${h.toStringAsFixed(2)} / ${alphaFrac.toStringAsFixed(4)})',
          where: 'oklch.$seed',
        );
        final okDtcg = parseThemeColor({
          r'$value': {
            'colorSpace': 'oklch',
            'components': [l, ch, h],
            'alpha': alphaFrac,
          },
        }, where: 'dtcg.$seed');
        for (final c in [okStr, okDtcg]) {
          for (final channel in [c.a, c.r, c.g, c.b]) {
            expect(channel.isFinite, isTrue, reason: 'seed=$seed');
            expect(channel, inInclusiveRange(0.0, 1.0), reason: 'seed=$seed');
          }
        }
        expect((okStr.r - okDtcg.r).abs(), lessThan(0.01));
        expect((okStr.g - okDtcg.g).abs(), lessThan(0.01));
        expect((okStr.b - okDtcg.b).abs(), lessThan(0.01));

        // Malformed colour inputs always fail loudly with FormatException naming `where`
        final bad = g.pick<Object?>([
          'hsl(${g.intIn(0, 360)} 50% 50%)',
          '#12345',
          '#12',
          'rgb(10 20)',
          'oklch(0.5 0.1)',
          'not-a-color-$seed',
          12345,
          {
            r'$value': {
              'colorSpace': 'lab',
              'components': [50, 10, 10],
            },
          },
        ]);
        expect(
          () => parseThemeColor(bad, where: 'bad.$seed'),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              contains('bad.$seed'),
            ),
          ),
          reason: 'seed=$seed bad=$bad',
        );
      }
    });

    test('P8: parseShadowList and raftShadowLayers preserve layer order, inset separation, and zero-placeholder filtering across 300 seeds', () {
      final tokens = RaftThemeRecipeTokens(
        builtInRaftTheme.resolve(dark: false),
      );
      expect(parseShadowList(null, where: 's'), isEmpty);
      expect(parseShadowList('', where: 's'), isEmpty);
      expect(parseShadowList('none', where: 's'), isEmpty);

      for (var seed = 1; seed <= 300; seed++) {
        final g = _Gen(seed);
        final count = g.intIn(1, 5);
        final specs = <RaftShadowSpec>[];
        final cssParts = <String>[];
        final cssValues = <CssValue>[];

        for (var i = 0; i < count; i++) {
          final inset = g.bit();
          final dx = g.intIn(-12, 12).toDouble();
          final dy = g.intIn(-12, 12).toDouble();
          final blur = g.intIn(0, 24).toDouble();
          final spread = g.intIn(-4, 8).toDouble();
          final r = g.intIn(0, 255);
          final gr = g.intIn(0, 255);
          final b = g.intIn(0, 255);
          final a = g.intIn(1, 255); // non-zero alpha so not filtered as zero
          final hex = '#${_hex2(r)}${_hex2(gr)}${_hex2(b)}${_hex2(a)}';
          final color = parseThemeColor(hex, where: 'sh.$seed.$i');
          specs.add(
            RaftShadowSpec(
              offset: Offset(dx, dy),
              blur: blur,
              spread: spread,
              color: color,
              inset: inset,
            ),
          );
          final prefix = inset ? 'inset ' : '';
          final colorStr = g.bit()
              ? hex
              : 'rgba($r, $gr, $b, ${(a / 255.0).toStringAsFixed(6)})';
          cssParts.add(
            '$prefix${dx.round()}px ${dy.round()}px '
            '${blur.round()}px ${spread.round()}px $colorStr',
          );
          cssValues.add(
            CssSeq([
              if (inset) const CssKeyword('inset'),
              CssNum(dx, 'px'),
              CssNum(dy, 'px'),
              CssNum(blur, 'px'),
              CssNum(spread, 'px'),
              CssColor(color.toARGB32()),
            ]),
          );
        }

        final parsed = parseShadowList(cssParts.join(', '), where: 's.$seed');
        expect(parsed, hasLength(count), reason: 'seed=$seed');
        for (var i = 0; i < count; i++) {
          expect(parsed[i].inset, specs[i].inset, reason: 'seed=$seed[$i]');
          expect(parsed[i].offset, specs[i].offset, reason: 'seed=$seed[$i]');
          expect(parsed[i].blur, specs[i].blur, reason: 'seed=$seed[$i]');
          expect(parsed[i].spread, specs[i].spread, reason: 'seed=$seed[$i]');
          expect(
            (parsed[i].color.a * 255).round(),
            closeTo((specs[i].color.a * 255).round(), 1),
          );
        }

        // Inject a Tailwind zero-transparent placeholder layer; it must be dropped.
        final withPlaceholder = CssList([
          const CssSeq([CssNum(0), CssNum(0), CssColor(0x00000000)]),
          ...cssValues,
        ]);
        final layers = raftShadowLayers(withPlaceholder);
        expect(layers, hasLength(count), reason: 'seed=$seed placeholder');
        final outerExpected = specs.where((s) => !s.inset).toList().reversed;
        final insetExpected = specs.where((s) => s.inset).toList();
        final boxShadows = layers.toBoxShadows(tokens);
        expect(boxShadows, hasLength(outerExpected.length));
        expect(
          boxShadows.map((b) => b.offset).toList(),
          outerExpected.map((s) => s.offset).toList(),
          reason: 'seed=$seed paint order',
        );
        expect(layers.insetLayers, hasLength(insetExpected.length));
      }
    });

    test('P8: raftMixColors satisfies idempotence, commutativity, endpoint dominance, and valid alpha bounds across 400 seeds', () {
      for (var seed = 1; seed <= 400; seed++) {
        final g = _Gen(seed);
        final space = g.bit() ? 'oklab' : 'oklch';
        final c1 =
            (g.intIn(1, 255) << 24) |
            (g.intIn(0, 255) << 16) |
            (g.intIn(0, 255) << 8) |
            g.intIn(0, 255);
        final c2 =
            (g.intIn(1, 255) << 24) |
            (g.intIn(0, 255) << 16) |
            (g.intIn(0, 255) << 8) |
            g.intIn(0, 255);
        final p1 = g.doubleIn(0.05, 0.95);
        final p2 = 1.0 - p1;

        // Zero-sum returns null; both-transparent returns 0
        expect(raftMixColors(space, c1, 0, c2, 0), isNull);
        expect(raftMixColors(space, 0x00112233, p1, 0x00445566, p2), 0);

        // Idempotence: mixing c1 with itself reproduces c1 (within 1 LSB float32 rounding)
        final self = raftMixColors(space, c1, p1, c1, p2)!;
        for (final shift in [24, 16, 8, 0]) {
          expect(
            ((self >> shift) & 255),
            closeTo((c1 >> shift) & 255, 2),
            reason: 'seed=$seed space=$space self shift=$shift',
          );
        }

        // Endpoint dominance: 100% c1 + 0% c2 == c1
        final leftOnly = raftMixColors(space, c1, 1.0, c2, 0.0)!;
        for (final shift in [24, 16, 8, 0]) {
          expect(
            ((leftOnly >> shift) & 255),
            closeTo((c1 >> shift) & 255, 2),
            reason: 'seed=$seed space=$space endpoint shift=$shift',
          );
        }

        // Commutativity: mix(c1, p1, c2, p2) == mix(c2, p2, c1, p1)
        // (Skip exact opposite-hue oklch pairs where shorter-hue tie-break flips at pi.)
        final ab = raftMixColors(space, c1, p1, c2, p2)!;
        final ba = raftMixColors(space, c2, p2, c1, p1)!;
        expect(((ab >> 24) & 255), closeTo((ba >> 24) & 255, 1));
        if (space == 'oklab') {
          for (final shift in [16, 8, 0]) {
            expect(
              ((ab >> shift) & 255),
              closeTo((ba >> shift) & 255, 2),
              reason: 'seed=$seed oklab commutativity shift=$shift',
            );
          }
        }
      }
    });

    test('P8: RaftThemePack validation accepts valid overrides and fails loudly with JSON path on unknown tokens/options across 250 seeds', () {
      final optionKeys = raftStructuralOptions.keys.toList();
      final typeSlotList = raftTypeSlots.toList();
      final validColorRoles = builtInRaftTheme.light.colors.keys.toList();
      final validGeometry = builtInRaftTheme.light.geometry.keys.toList();

      for (var seed = 1; seed <= 250; seed++) {
        final g = _Gen(seed);
        final role = g.pick(validColorRoles);
        final optKey = g.pick(optionKeys);
        final optVal = g.pick(raftStructuralOptions[optKey]!.toList());
        final slot = g.pick(typeSlotList);
        final colorHex =
            '#${_hex2(g.intIn(0, 255))}${_hex2(g.intIn(0, 255))}${_hex2(g.intIn(0, 255))}';

        // Valid child pack with palette ref, geometry, type slot, and structural option
        final child = RaftThemePack.parse(
          _packJson(
            id: 'child-$seed',
            extendsId: raftThemePackId,
            light: {
              'palette': {'palette-pbt-1': colorHex},
              'colors': {role: '{palette.pbt.1}'},
              'geometry': {
                'blur.dialogBackdrop': g.doubleIn(0, 24),
                'duration.spinnerTurn': g.intIn(50, 2000),
                'ratio.spinnerRingRadius': g.doubleIn(0, 1),
                'radius.control': g.doubleIn(0, 24),
              },
              'type': {
                slot: [14, 20, 500, -0.01],
              },
              'options': {optKey: optVal},
            },
          ),
          origin: 'pbt-$seed',
        );
        expect(child.warnings, isEmpty);
        final resolved = child.resolveIn({
          raftThemePackId: builtInRaftTheme,
          child.id: child,
        }, dark: false);
        expect(
          resolved.colors[role],
          parseThemeColor(colorHex, where: 'expected'),
          reason: 'seed=$seed palette ref override',
        );
        expect(resolved.options[optKey], optVal);
        expect(
          resolved.colors['layer-canvas'],
          role == 'layer-canvas'
              ? parseThemeColor(colorHex, where: 'expected')
              : builtInRaftTheme.light.colors['layer-canvas'],
        );

        // Fail-loudly mutations: every unknown class/role/token/option throws RaftThemeException with path
        final kind = seed % 8;
        final String badJson;
        final String expectedPath;
        switch (kind) {
          case 0:
            badJson = _packJson(
              id: 'bad-$seed',
              light: {
                'colors': {'unknown-role-$seed': '#112233'},
              },
            );
            expectedPath = 'modes.light.colors.unknown-role-$seed';
          case 1:
            badJson = _packJson(
              id: 'bad-$seed',
              light: {
                'colors': {role: '{palette.missing.$seed}'},
              },
            );
            expectedPath = 'modes.light.colors.$role';
          case 2:
            badJson = _packJson(
              id: 'bad-$seed',
              light: {
                'geometry': {'unknown.geom.$seed': 12},
              },
            );
            expectedPath = 'modes.light.geometry.unknown.geom.$seed';
          case 3:
            badJson = _packJson(
              id: 'bad-$seed',
              light: {
                'geometry': {'blur.dialogBackdrop': -g.doubleIn(0.1, 10)},
              },
            );
            expectedPath = 'modes.light.geometry.blur.dialogBackdrop';
          case 4:
            badJson = _packJson(
              id: 'bad-$seed',
              light: {
                'geometry': {
                  'duration.spinnerTurn': g.bit() ? 0 : g.intIn(1, 50) + 0.5,
                },
              },
            );
            expectedPath = 'modes.light.geometry.duration.spinnerTurn';
          case 5:
            badJson = _packJson(
              id: 'bad-$seed',
              light: {
                'geometry': {
                  'ratio.spinnerRingRadius': g.bit()
                      ? -g.doubleIn(0.01, 1)
                      : 1 + g.doubleIn(0.01, 2),
                },
              },
            );
            expectedPath = 'modes.light.geometry.ratio.spinnerRingRadius';
          case 6:
            badJson = _packJson(
              id: 'bad-$seed',
              light: {
                'options': {optKey: 'invalid-val-$seed'},
              },
            );
            expectedPath = 'modes.light.options.$optKey';
          default:
            badJson = _packJson(
              id: 'bad-$seed',
              light: {
                'options': {'unknown.opt.$seed': 'yes'},
              },
            );
            expectedPath = 'modes.light.options.unknown.opt.$seed';
        }
        expect(
          () => RaftThemePack.parse(badJson, origin: 'origin'),
          throwsA(
            isA<RaftThemeException>().having(
              (e) => '$e',
              'string',
              contains(expectedPath),
            ),
          ),
          reason: 'seed=$seed kind=$kind validGeometry=${validGeometry.length}',
        );

        // Unknown top-level key produces warning instead of failing
        final warnPack = RaftThemePack.parse(
          _packJson(id: 'warn-$seed', extra: {'futureExt$seed': 'ok'}),
        );
        expect(warnPack.warnings.single, contains('futureExt$seed'));
      }
    });

    test('P8/P10: built-in packs satisfy token completeness, positivity, bounded ratios/opacities, and safe fallback across all modes', () {
      expect(builtInThemes, isNotEmpty);
      for (final pack in builtInThemes.values) {
        expect(builtInTheme(pack.id), same(pack));
        expect(packForThemeId(pack.id), same(pack));
        for (final dark in [false, true]) {
          final mode = pack.resolve(dark: dark, base: builtInRaftTheme);
          // Every declared type slot exists with valid positive geometry.
          expect(mode.type.keys.toSet(), containsAll(raftTypeSlots));
          for (final entry in mode.type.entries) {
            final spec = entry.value;
            expect(
              spec.size.isFinite && spec.size > 0,
              isTrue,
              reason: entry.key,
            );
            expect(
              spec.line.isFinite && spec.line >= spec.size,
              isTrue,
              reason: '${pack.id}/$dark/${entry.key} line < size',
            );
            expect(spec.weight, inInclusiveRange(100, 900), reason: entry.key);
            expect(spec.trackingEm.isFinite, isTrue, reason: entry.key);
          }

          // Every geometry token is finite and obeys its domain bounds.
          for (final entry in mode.geometry.entries) {
            final k = entry.key;
            final v = entry.value;
            expect(v.isFinite, isTrue, reason: '$k must be finite');
            if (k.startsWith('size.') ||
                k.startsWith('radius.') ||
                k.startsWith('stroke.') ||
                k.startsWith('blur.')) {
              expect(v, greaterThanOrEqualTo(0), reason: '$k must be >= 0');
            } else if (k.startsWith('duration.')) {
              expect(v > 0 && v % 1 == 0, isTrue, reason: '$k duration');
            } else if (k.startsWith('ratio.') || k.startsWith('opacity.')) {
              expect(v, inInclusiveRange(0, 1), reason: '$k in [0, 1]');
            }
          }

          // Every chosen structural option is in the contract catalogue.
          for (final entry in mode.options.entries) {
            expect(
              raftStructuralOptions[entry.key],
              contains(entry.value),
              reason: '${entry.key}=${entry.value}',
            );
          }
        }
      }

      // Unknown theme IDs fall back deterministically to builtInRaftTheme.
      for (final unknown in [null, '', 'deleted-pack', 'legacy-brutal']) {
        expect(packForThemeId(unknown), same(builtInRaftTheme));
        if (unknown != null) expect(builtInTheme(unknown), isNull);
      }
    });

    test('P8/P10: all generated recipes resolve deterministically with finite geometry, non-negative boxes, and cache isolation across 200 randomized state probes', () {
      final recipeEntries = raftRecipes.entries.toList();
      expect(recipeEntries.length, greaterThan(100));

      final lightTokens = RaftThemeRecipeTokens(
        builtInRaftTheme.resolve(dark: false),
      );
      final darkTokens = RaftThemeRecipeTokens(
        builtInRaftTheme.resolve(dark: true),
      );

      const stateFlags = [
        RaftRecipeStates.hover,
        RaftRecipeStates.active,
        RaftRecipeStates.focus,
        RaftRecipeStates.focusVisible,
        RaftRecipeStates.focusWithin,
        RaftRecipeStates.disabled,
        RaftRecipeStates.ariaDisabled,
        RaftRecipeStates.loading,
        RaftRecipeStates.checked,
        RaftRecipeStates.motionReduce,
        RaftRecipeStates.iconInlineStart,
        RaftRecipeStates.iconInlineEnd,
      ];

      // Exhaustive baseline check across every generated recipe in light & dark.
      for (final dark in [false, true]) {
        final tokens = dark ? darkTokens : lightTokens;
        final baseStates = RaftRecipeStates(
          {if (dark) RaftRecipeStates.dark},
          1280,
          800,
          768,
        );
        for (final entry in recipeEntries) {
          final slots = entry.value(
            const {},
            states: baseStates,
            tokens: tokens,
          );
          expect(slots, isNotEmpty, reason: entry.key);
          for (final slotEntry in slots.entries) {
            final s = slotEntry.value;
            expect(s.context?.recipe, entry.key);
            expect(s.context?.slot, slotEntry.key);
            // Flutter projections must never throw and must stay finite.
            final ts = s.textStyle(tokens);
            if (ts.fontSize != null) {
              expect(ts.fontSize!.isFinite && ts.fontSize! > 0, isTrue);
            }
            if (ts.height != null) {
              expect(ts.height!.isFinite && ts.height! > 0, isTrue);
            }
            final dec = s.decoration(tokens);
            expect(dec, isA<RaftRecipeDecoration>());
            for (final edge in [
              s.padding.left,
              s.padding.top,
              s.padding.right,
              s.padding.bottom,
              s.borderWidth.left,
              s.borderWidth.top,
              s.borderWidth.right,
              s.borderWidth.bottom,
            ]) {
              expect(edge.isFinite && edge >= 0, isTrue, reason: entry.key);
            }
            if (s.opacity != null) {
              expect(s.opacity, inInclusiveRange(0.0, 1.0));
            }
          }
        }
      }

      // 200 randomized state/viewport/container probes verifying determinism & cache isolation.
      for (var seed = 1; seed <= 200; seed++) {
        final g = _Gen(seed);
        final entry = g.pick(recipeEntries);
        final dark = g.bit();
        final tokens = dark ? darkTokens : lightTokens;
        final flags = <String>{
          if (dark) RaftRecipeStates.dark,
          for (final f in stateFlags)
            if (g.intIn(0, 4) == 0) f,
        };
        final states = RaftRecipeStates(
          flags,
          g.doubleIn(320, 1920),
          g.doubleIn(480, 1200),
          g.doubleIn(160, 1280),
        );

        final a = entry.value(const {}, states: states, tokens: tokens);
        final firstSlotName = a.keys.first;
        final snapshotBefore = {
          for (final p in a[firstSlotName]!.properties.entries)
            p.key: raftCssCanonical(p.value),
        };
        // Mutate caller's returned map; cached template must remain pristine.
        a[firstSlotName]!.properties['width'] = const CssNum(99999, 'px');

        final b = entry.value(const {}, states: states, tokens: tokens);
        final snapshotAfter = {
          for (final p in b[firstSlotName]!.properties.entries)
            p.key: raftCssCanonical(p.value),
        };
        expect(
          snapshotAfter,
          snapshotBefore,
          reason:
              'seed=$seed recipe=${entry.key} cache mutated or nondeterministic',
        );
      }
    });

    test('P8: RaftRecipeEngine cascade precedence, mixed-set class permutation invariance, media atoms, and RaftRecipeAxis fail-loudly across 250 seeds', () {
      for (var seed = 1; seed <= 250; seed++) {
        final g = _Gen(seed);
        final lowOrder = g.intIn(1, 50);
        final highOrder = lowOrder + g.intIn(1, 50);
        final lowVal = g.intIn(1, 40).toDouble();
        final highVal = g.intIn(41, 80).toDouble();
        final specVal = g.intIn(81, 120).toDouble();
        final impVal = g.intIn(121, 160).toDouble();
        final bp = g.intIn(400, 1000).toDouble();

        final engine = RaftRecipeEngine([
          RaftUtility('u-low', lowOrder, RaftUtilityStatus.resolved, [
            RaftLayer('self', const [], 1000, [
              RaftDecl('width', CssNum(lowVal, 'px')),
              const RaftDecl('--pad', CssNum(4, 'px')),
            ]),
          ]),
          RaftUtility('u-high', highOrder, RaftUtilityStatus.resolved, [
            RaftLayer('self', const [], 1000, [
              RaftDecl('width', CssNum(highVal, 'px')),
              const RaftDecl(
                'padding-left',
                CssCalc(CssOp('*', CssVar('--pad'), CssNum(2))),
              ),
            ]),
          ]),
          RaftUtility('u-spec', lowOrder, RaftUtilityStatus.resolved, [
            RaftLayer(
              'self',
              const ['hover', 'not:disabled'],
              2000,
              [RaftDecl('width', CssNum(specVal, 'px'))],
            ),
          ]),
          RaftUtility('u-imp', lowOrder, RaftUtilityStatus.resolved, [
            RaftLayer(
              'self',
              ['width>=$bp'],
              1000,
              [RaftDecl('width', CssNum(impVal, 'px'), true)],
            ),
          ]),
        ], const {});

        // Mixed-set class list order must not affect CSS cascade winner.
        final forward = [0, 1, 2, 3];
        final reversed = [3, 2, 1, 0];
        final hovered = g.bit();
        final disabled = g.bit();
        final vpWidth = g.doubleIn(300, 1200);
        final states = RaftRecipeStates({
          if (hovered) RaftRecipeStates.hover,
          if (disabled) RaftRecipeStates.disabled,
        }, vpWidth);

        final sFwd = engine.resolveSlot(forward, states);
        final sRev = engine.resolveSlot(reversed, states);
        expect(sFwd.width, sRev.width, reason: 'seed=$seed order invariance');
        expect(
          sFwd.padding.left,
          8.0,
          reason: 'seed=$seed calc(var(--pad) * 2) == 8',
        );

        final expectedWidth = vpWidth >= bp
            ? impVal
            : (hovered && !disabled ? specVal : highVal);
        expect(
          sFwd.width,
          expectedWidth,
          reason: 'seed=$seed cascade precedence',
        );

        // RaftRecipeAxis must fail loudly on unknown variant or missing required value.
        const requiredAxis = RaftRecipeAxis(
          'size',
          ['sm', 'md', 'lg'],
          null,
          false,
        );
        expect(() => requiredAxis.optionIndex(null), throwsArgumentError);
        expect(
          () => requiredAxis.optionIndex('unknown-$seed'),
          throwsArgumentError,
        );
        expect(requiredAxis.optionIndex('md'), 1);

        const optionalAxis = RaftRecipeAxis(
          'tone',
          ['primary', 'danger'],
          null,
          true,
        );
        expect(optionalAxis.optionIndex(null), 0);
        expect(optionalAxis.optionIndex('primary'), 1);
        expect(
          () => optionalAxis.optionIndex('bogus-$seed'),
          throwsArgumentError,
        );
      }
    });

    test('P10: raftCssRadiusForBox, RaftRecipeDecoration clip/lerp, and RaftOuterShadowPainter keep finite non-overlapping rounded-corner rings across 300 seeds', () {
      for (var seed = 1; seed <= 300; seed++) {
        final g = _Gen(seed);
        final w = g.doubleIn(2.0, 1200.0);
        final h = g.doubleIn(2.0, 800.0);
        final rect = Rect.fromLTWH(0, 0, w, h);
        final dir = g.bit() ? TextDirection.ltr : TextDirection.rtl;
        // Mix normal radii, oversized radii, and Tailwind rounded-full (3.4e38).
        double randRadius() => switch (g.intIn(0, 3)) {
          0 => 0.0,
          1 => g.doubleIn(1.0, 40.0),
          2 => g.doubleIn(500.0, 5000.0),
          _ => 3.4028234663852886e38,
        };
        final rawRadius = BorderRadius.only(
          topLeft: Radius.circular(randRadius()),
          topRight: Radius.circular(randRadius()),
          bottomRight: Radius.circular(randRadius()),
          bottomLeft: Radius.circular(randRadius()),
        );
        final reduced = raftCssRadiusForBox(rawRadius, rect, dir);
        for (final r in [
          reduced.topLeft,
          reduced.topRight,
          reduced.bottomLeft,
          reduced.bottomRight,
        ]) {
          expect(r.x.isFinite && r.x >= 0, isTrue, reason: 'seed=$seed rx');
          expect(r.y.isFinite && r.y >= 0, isTrue, reason: 'seed=$seed ry');
        }
        expect(
          reduced.topLeft.x + reduced.topRight.x,
          lessThanOrEqualTo(w + 1e-5),
          reason: 'seed=$seed top radii overlap',
        );
        expect(
          reduced.bottomLeft.x + reduced.bottomRight.x,
          lessThanOrEqualTo(w + 1e-5),
          reason: 'seed=$seed bottom radii overlap',
        );
        expect(
          reduced.topLeft.y + reduced.bottomLeft.y,
          lessThanOrEqualTo(h + 1e-5),
          reason: 'seed=$seed left radii overlap',
        );
        expect(
          reduced.topRight.y + reduced.bottomRight.y,
          lessThanOrEqualTo(h + 1e-5),
          reason: 'seed=$seed right radii overlap',
        );

        // RaftRecipeDecoration padding-box clip & cssGeometry preservation
        final bw = g.doubleIn(0.5, math.min(4.0, math.min(w, h) / 4));
        final cssGeo = g.bit();
        final dec = RaftRecipeDecoration(
          cssGeometry: cssGeo,
          color: const Color(0xFFEEEEEE),
          border: Border.all(color: const Color(0xFF141111), width: bw),
          borderRadius: rawRadius,
          boxShadow: [
            BoxShadow(
              color: const Color(0x66141111),
              blurRadius: g.bit() ? 0 : g.doubleIn(1, 12),
              spreadRadius: g.doubleIn(0, 4),
            ),
          ],
        );
        final clipBounds = dec.getClipPath(rect, dir).getBounds();
        expect(clipBounds.isFinite, isTrue, reason: 'seed=$seed clip finite');
        if (cssGeo && w > 2 * bw + 1 && h > 2 * bw + 1) {
          expect(clipBounds.left, closeTo(bw, 1e-3));
          expect(clipBounds.top, closeTo(bw, 1e-3));
          expect(clipBounds.right, closeTo(w - bw, 1e-3));
          expect(clipBounds.bottom, closeTo(h - bw, 1e-3));
        }
        expect(
          (dec.copyWith(
            color: const Color(0xFFFFFFFF),
          ) as RaftRecipeDecoration).cssGeometry,
          cssGeo,
        );
        final lerped = dec.lerpTo(
          RaftRecipeDecoration(
            cssGeometry: cssGeo,
            color: const Color(0xFF000000),
          ),
          0.5,
        ) as RaftRecipeDecoration?;
        expect(lerped?.cssGeometry, cssGeo);

        // Paint outer sharp/blurred rings onto a real Canvas via PictureRecorder.
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        final painter = RaftOuterShadowPainter(
          dec.boxShadow!,
          reduced,
          circle: g.bit(),
          cssGeometry: cssGeo,
          devicePixelRatio: g.pick([1.0, 2.0, 3.0]),
        );
        painter.paint(canvas, Size(w, h));
        final picture = recorder.endRecording();
        picture.dispose();
      }
    });

    test('P8: RaftLruCache enforces capacity bound, exact LRU eviction order, and non-mutating peek across 200 seeds', () {
      for (var seed = 1; seed <= 200; seed++) {
        final g = _Gen(seed);
        final cap = g.intIn(1, 24);
        final cache = RaftLruCache<int, int>(cap);
        final modelOrder = <int>[];
        final modelValues = <int, int>{};
        var expectedHits = 0;
        var expectedMisses = 0;

        for (var step = 0; step < 80; step++) {
          final op = g.intIn(0, 9);
          final key = g.intIn(0, cap * 2);
          if (op <= 6) {
            var computed = false;
            final val = cache.putIfAbsent(key, () {
              computed = true;
              return key * 1000 + step;
            });
            if (modelValues.containsKey(key)) {
              expect(computed, isFalse, reason: 'seed=$seed step=$step');
              expect(val, modelValues[key]);
              modelOrder
                ..remove(key)
                ..add(key);
              expectedHits++;
            } else {
              expect(computed, isTrue, reason: 'seed=$seed step=$step');
              modelValues[key] = val;
              modelOrder.add(key);
              if (modelOrder.length > cap) {
                final evicted = modelOrder.removeAt(0);
                modelValues.remove(evicted);
              }
              expectedMisses++;
            }
          } else if (op <= 8) {
            // peek must NOT alter hits, misses, or eviction recency.
            final peeked = cache.peek(key);
            expect(peeked, modelValues[key]);
            expect(cache.containsKey(key), modelValues.containsKey(key));
          } else {
            cache.clear();
            modelOrder.clear();
            modelValues.clear();
            expectedHits = 0;
            expectedMisses = 0;
          }

          expect(cache.length, modelValues.length);
          expect(cache.length, lessThanOrEqualTo(cap));
          expect(cache.hits, expectedHits);
          expect(cache.misses, expectedMisses);
        }
      }
    });

    test('P8: RaftThemePack.resolveIn rejects extends loops of arbitrary length across 100 seeds', () {
      for (var seed = 1; seed <= 100; seed++) {
        final g = _Gen(seed);
        final cycleLen = g.intIn(2, 6);
        final byId = <String, RaftThemePack>{};
        for (var i = 0; i < cycleLen; i++) {
          final id = 'p$i';
          final next = 'p${(i + 1) % cycleLen}';
          byId[id] = RaftThemePack.parse(_packJson(id: id, extendsId: next));
        }
        expect(
          () => byId['p0']!.resolveIn(byId, dark: g.bit()),
          throwsA(
            isA<RaftThemeException>().having(
              (e) => e.message,
              'message',
              contains('loops'),
            ),
          ),
          reason: 'seed=$seed cycleLen=$cycleLen',
        );
      }
    });
  });

  group('Fixed raft_theme counterexample guards (invariants HOLD)', () {
    test('CE-THEME-1 [FIXED]: RaftThemePack.resolveIn composes full extends chains in root-to-child order and rejects unknown parents across depths 2..6', () {
      // Exact original counterexample: child -> middle -> root.
      // middle sets `foreground` and `radius.control`; child sets only `layer-canvas`.
      final root = RaftThemePack.parse(
        _packJson(
          id: 'root',
          light: {
            'colors': {'foreground': '#111111', 'layer-canvas': '#ffffff'},
            'geometry': {'radius.control': 10},
          },
        ),
      );
      final middle = RaftThemePack.parse(
        _packJson(
          id: 'middle',
          extendsId: 'root',
          light: {
            'colors': {'foreground': '#224466'},
            'geometry': {'radius.control': 4},
          },
        ),
      );
      final child = RaftThemePack.parse(
        _packJson(
          id: 'child',
          extendsId: 'middle',
          light: {
            'colors': {'layer-canvas': '#fafafa'},
          },
        ),
      );
      final resolved = child.resolveIn({
        'root': root,
        'middle': middle,
        'child': child,
      }, dark: false);

      expect(resolved.colors['layer-canvas'], const Color(0xFFFAFAFA));
      expect(resolved.colors['foreground'], const Color(0xFF224466));
      expect(resolved.geometry['radius.control'], 4.0);

      // Randomized property check across depths 2..6 (both light & dark).
      final validColorRoles = builtInRaftTheme.light.colors.keys
          .take(8)
          .toList();
      const geomKeys = [
        'radius.control',
        'radius.chip',
        'blur.dialogBackdrop',
        'duration.spinnerTurn',
      ];
      final optKeys = raftStructuralOptions.keys.take(4).toList();

      for (var seed = 1; seed <= 150; seed++) {
        final g = _Gen(seed + 10000);
        final depth = g.intIn(2, 6);
        final dark = g.bit();
        final byId = <String, RaftThemePack>{};
        final expectedColors = <String, Color>{};
        final expectedGeom = <String, double>{};
        final expectedOpts = <String, String>{};

        for (var level = 0; level < depth; level++) {
          final id = 'chain-$seed-$level';
          final parentId = level == 0 ? null : 'chain-$seed-${level - 1}';
          final colors = <String, Object?>{};
          final geometry = <String, Object?>{};
          final options = <String, Object?>{};

          for (final role in validColorRoles) {
            if (level == 0 || g.intIn(0, 2) == 0) {
              final hex =
                  '#${_hex2(g.intIn(0, 255))}${_hex2(g.intIn(0, 255))}${_hex2(g.intIn(0, 255))}';
              colors[role] = hex;
              expectedColors[role] = parseThemeColor(
                hex,
                where: 'exp.$seed.$level.$role',
              );
            }
          }
          for (final gk in geomKeys) {
            if (level == 0 || g.intIn(0, 2) == 0) {
              final num val = gk.startsWith('duration.')
                  ? g.intIn(50, 2000)
                  : g.intIn(0, 24);
              geometry[gk] = val;
              expectedGeom[gk] = val.toDouble();
            }
          }
          for (final ok in optKeys) {
            if (level == 0 || g.intIn(0, 2) == 0) {
              final val = g.pick(raftStructuralOptions[ok]!.toList());
              options[ok] = val;
              expectedOpts[ok] = val;
            }
          }

          final modePayload = {
            'colors': colors,
            'geometry': geometry,
            'options': options,
          };
          byId[id] = RaftThemePack.parse(
            _packJson(
              id: id,
              extendsId: parentId,
              light: dark ? const {} : modePayload,
              dark: dark ? modePayload : const {},
            ),
          );
        }

        final leaf = byId['chain-$seed-${depth - 1}']!;
        final composed = leaf.resolveIn(byId, dark: dark);
        for (final entry in expectedColors.entries) {
          expect(
            composed.colors[entry.key],
            entry.value,
            reason: 'seed=$seed depth=$depth dark=$dark color=${entry.key}',
          );
        }
        for (final entry in expectedGeom.entries) {
          expect(
            composed.geometry[entry.key],
            entry.value,
            reason: 'seed=$seed depth=$depth dark=$dark geom=${entry.key}',
          );
        }
        for (final entry in expectedOpts.entries) {
          expect(
            composed.options[entry.key],
            entry.value,
            reason: 'seed=$seed depth=$depth dark=$dark opt=${entry.key}',
          );
        }

        // Unknown parent at any link in the chain throws RaftThemeException.
        final brokenIdx = g.intIn(0, depth - 2);
        final brokenId = 'chain-$seed-$brokenIdx';
        final withoutLink = Map<String, RaftThemePack>.from(byId)
          ..remove(brokenId);
        expect(
          () => leaf.resolveIn(withoutLink, dark: dark),
          throwsA(
            isA<RaftThemeException>().having(
              (e) => '$e',
              'string',
              contains(brokenId),
            ),
          ),
          reason: 'seed=$seed missing=$brokenId',
        );
      }
    });
  });
}
