import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_theme/raft_theme.dart';
import 'package:raft_theme/recipes.dart' show RaftThemeRecipeTokens;
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/recipes.dart';

// Every foundation token referenced by the generated recipes must resolve
// against the generated token set in all three themes.
const _colors = [
  'accent200',
  'accent400',
  'accent500',
  'accent700',
  'accent950',
  'accentHover',
  'accentSoft',
  'accentStrong',
  'colorBrutalLime100',
  'colorBrutalOrange100',
  'colorBrutalYellow100',
  'danger',
  'dangerForeground',
  'dangerHover',
  'dangerMuted',
  'dangerSoft',
  'dangerStrong',
  'fillMuted',
  'fillStrong',
  'foreground',
  'foregroundActive',
  'foregroundDisabled',
  'foregroundHint',
  'foregroundHover',
  'foregroundIcon',
  'foregroundInverse',
  'foregroundMuted',
  'foregroundPlaceholder',
  'foregroundStrong',
  'inactive',
  'inactiveForeground',
  'info',
  'infoHover',
  'infoMuted',
  'infoSoft',
  'infoStrong',
  'ink',
  'ink10',
  'ink16',
  'ink2',
  'ink20',
  'ink30',
  'ink4',
  'ink40',
  'ink6',
  'ink8',
  'layerBackdrop',
  'layerCanvasMuted',
  'layerCard',
  'layerHud',
  'layerHudForeground',
  'layerInset',
  'layerPanel',
  'layerPopover',
  'line',
  'lineField',
  'lineFieldHover',
  'lineHairline',
  'lineMuted',
  'lineStrong',
  'primary100',
  'primary200',
  'primary400',
  'primary50',
  'primary500',
  'primary600',
  'primary700',
  'primary800',
  'primary900',
  'primary950',
  'primaryActive',
  'primaryEdge',
  'primaryGlow',
  'primaryHover',
  'primarySoft',
  'primaryStrong',
  'secondary100',
  'secondary200',
  'secondary300',
  'secondary400',
  'secondary500',
  'secondary800',
  'secondary900',
  'secondary950',
  'success',
  'successForeground',
  'successMuted',
  'successSoft',
  'successStrong',
  'warning',
  'warningForeground',
  'warningHover',
  'warningMuted',
  'warningSoft',
  'warningStrong',
];
// Raft controls cast no shadow: xs/sm/md are empty, lg/xl are elevation-float.
const _shadows = ['themeShadowLg', 'themeShadowXl'];
const _noShadows = ['themeShadowMd', 'themeShadowSm', 'themeShadowXs'];
const _numbers = [
  'cardTitleFontSize',
  'cardTitleFontWeight',
  'cardTitleLineHeight',
  'fieldFontSize',
  'fieldFontWeight',
  'fieldLineHeight',
];
const _fonts = ['headingFont', 'monoFont', 'sansFont'];

// Full theme matrix on purpose (theme/token/recipe test): never sampled, see
// package:raft_ui/test_themes.dart.
void main() {
  test('CSS source metrics honor the active pack in both resolvers', () {
    final pack = RaftThemePack.parse(
      jsonEncode({
        'format': 'raft-theme/1',
        'id': 'css-metrics',
        'name': {'en': 'CSS metrics'},
        'version': '1.0.0',
        'extends': 'raft',
        'modes': {
          'light': {
            'geometry': {'css.control-height': 58},
          },
          'dark': {},
        },
      }),
    );
    final engine = RaftThemeRecipeTokens(
      pack.resolve(dark: false, base: builtInRaftTheme),
    );
    final ui = RaftRecipeTokens(RaftTokens.theme(pack: pack));
    expect(engine.number('controlHeight'), 58);
    expect(ui.number('controlHeight'), engine.number('controlHeight'));
  });
  test('bar icon metric follows desktop input and honors a pack override', () {
    final source = RaftTokens.theme();
    expect(RaftRecipeTokens(source).number('barIconSize'), 22);
    expect(
      RaftRecipeTokens(source.withDesktop(1280)).number('barIconSize'),
      18,
    );

    final pack = RaftThemePack.parse(
      jsonEncode({
        'format': 'raft-theme/1',
        'id': 'bar-metric',
        'name': {'en': 'Bar metric'},
        'version': '1.0.0',
        'extends': 'raft',
        'modes': {
          'light': {
            'geometry': {'css.bar-icon-size': 24},
          },
          'dark': {},
        },
      }),
    );
    final custom = RaftTokens.theme(pack: pack).withDesktop(1280);
    expect(RaftRecipeTokens(custom).number('barIconSize'), 24);
  });
  final themes = {
    'light': RaftTokens.theme(),
    'dark': RaftTokens.theme(dark: true),
  };
  for (final MapEntry(key: id, value: tokens) in themes.entries) {
    test('recipe tokens resolve in $id', () {
      final r = RaftRecipeTokens(tokens);
      for (final n in _colors) {
        expect(() => r.color(n), returnsNormally, reason: n);
      }
      for (final n in _shadows) {
        expect(r.shadow(n), isNotEmpty, reason: n);
      }
      for (final n in _noShadows) {
        expect(r.shadow(n), isEmpty, reason: n);
      }
      for (final n in _numbers) {
        expect(r.number(n), isNotNull, reason: n);
      }
      for (final n in _fonts) {
        expect(r.fontFamily(n), isNotNull, reason: n);
      }
    });
  }
}
