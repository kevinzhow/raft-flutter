// GENERATED from published raft-ui 0.95.3 Steps CSS; do not edit.
// Source SHA256 ca0646f66ae2de37737aad6309af3d22a14130a2e55359a4e922639b76c6fb49
// Regenerate with tool/recipes/run. No tv recipe or global utility indices.
// ignore_for_file: type=lint
import 'recipe_runtime.dart';

enum RaftStepsCssStatus { wait, process, finish, error }

enum RaftStepsCssOrientation { horizontal, vertical }

abstract final class RaftStepsCssRecipe {
  // Registry metadata describes CSS model axes, not a tailwind-variants recipe.
  static const String recipeName = 'stepsCss';
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'orientation',
      ['horizontal', 'vertical'],
      'horizontal',
      false,
    ),
    RaftRecipeAxis(
      'status',
      ['wait', 'process', 'finish', 'error'],
      'process',
      false,
    ),
    RaftRecipeAxis('last', ['false', 'true'], 'false', false),
    RaftRecipeAxis('clickable', ['false', 'true'], 'false', false),
    RaftRecipeAxis('disabled', ['false', 'true'], 'false', false),
  ];
  static const sourceSha256 =
      'ca0646f66ae2de37737aad6309af3d22a14130a2e55359a4e922639b76c6fb49';
  static const slotNames = [
    'root',
    'item',
    'main',
    'indicator',
    'icon',
    'content',
    'title',
    'description',
    'connector',
    'status',
    'buttonAfter',
  ];
  static Map<String, RaftSlotStyle> resolve({
    RaftStepsCssStatus status = RaftStepsCssStatus.process,
    RaftStepsCssOrientation orientation = RaftStepsCssOrientation.horizontal,
    bool last = false,
    bool clickable = false,
    bool disabled = false,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final index =
        ((((orientation.index * 4 + status.index) * 2 + (last ? 1 : 0)) * 2 +
                (clickable ? 1 : 0)) *
            2 +
        (disabled ? 1 : 0));
    final list = _lists[index];
    return {
      for (var i = 0; i < slotNames.length; i++)
        slotNames[i]: _engine.resolveSlot([list[i]], states, tokens),
    };
  }
}

final _engine = raftDecodeUtilityTable(_utilData).engine;
final _lists = raftDecodeMatrix(_listData, 11);
const _utilData =
    'uGdSkQEEc2VsZgJweARub25lAA1tb3Rpb24tcmVkdWNlE2NvbnRhaW5lci13aWR0aDw2NDANZm'
    '9jdXMtdmlzaWJsZQt3aGl0ZS1zcGFjZQp0cmFuc2mIPwoJbm90OmhvdmVyEogJsA0ALYhkABGI'
    'Dg1pbnB1dC1wb2ludGVyBZAcBwZub3JtYWwO0AAtygBzAA3KADsEDW91dGyAogQtY29sb7gNAn'
    'N0eYApqA2QvZBJygDfABeIEdAA4wAFkEsHDGN1cnJlbnSQDBoGbWVkaXVtBXNvbGlkDC0tZm9y'
    'ZWdyb3VuZAq4Cg4LbWFyZ2luLWxlZnQNLS2giARyb25nCogLAFOQCgcIYW55d2hlcoCdgOMJZm'
    'xvdy13cmFwC5AtC2hlaWdodAhlYXNlLYC8BAJtcwlmgJ8FLXNpemULkAkFZmFtaWx5mAsAd5At'
    'AwstLXOBeICSAm50CpAJBXNlcmlmCIgKAEaAExEJc3lzdGVtLXVpB2Rpc3BsYXmAMZibCGVhbQ'
    'RmbGV4CJCegA0BBmOA8AZlchBiYWNrmNOZVwQTYm9yZIEiBWJvdHRvbZgTABGgE4jtmBEAEqAR'
    'AHKIlpgSABCgEgJ0b3CYEIHliO4CCHBvmirMAFmRt8wAE5m9yQBtkCXKABGQI8sAf5AkywASkC'
    'XJAJKQI8kAEJAhAwtncmmQ+Al1bW4Fc3RhcnQFkBeB0wRzdGlja4ArA2luawaZrAAKoBIOSW5r'
    'CmJveC1zaGFkb3cMogqQdw0KdGV4dC1hbGlnbghhYoJCAXV0gHS5YgVpbWFnZRnLAPSQ1QFyYY'
    'J0AXMaywAZmMqYGgAWyAC6yAAxABfIABbJAC4ACJDYA3JvdwqgnoAgABHJAswBLWiDVAYFYmxv'
    'Y2sOuBUASIAUBwtwYWRkaW5niDIHBmhpZGRlbg2oEpBiAAygc5uHoF+YsgAOqCiYDgAMqA6IsY'
    'KLA21vbm+SvQAUktUEdmFyaWGABwJudW2CxwFjCIgekseICJRpBgx0YWJ1bGGEIAV1bXMMdWmQ'
    'QZAZABLKAMwAbYFnAWQPuBAATYgPABXKACKDEQBhhFMBZAuRnQAthMwCbXMKmAuNGIHRoXoBeA'
    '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'
    'uxP/4gIIJckY3ACMyAVk/wUQlqU+AAA=';
const _listData =
    'jQQIQCAAICkEAQQVygADAioEOckAAwggAiArAgMBDgOAAwwBAwgXCCAIKAIsATQDgAMNASwIOw'
    'hBCEYIBAgYCCGAA6AHCyAFIC0BBgELAQ8BErAHABmABwAdyAAHACKABwAlyAAHzQAfBi4BMgE1'
    'ATewBwA8gAcAP8gABwBCgAcARMgAB8wAHwMIBwgakAMCLwg9iAMDBAgEFsoAAwIwBDrJAAMHAQ'
    'kBDAEQAROwBwAbgAcAHsgABwAjgAcAJsgAB80AH/0APwYKAQ0BEQEUsAcAHIAHAB/IAAcAJIAH'
    'ACfIAAfNAB8GMQEzATYBOLAHAD6ABwBAyAAHAEOABwBFyAAHzAAf';
