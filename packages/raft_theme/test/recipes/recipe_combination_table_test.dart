import 'package:flutter_test/flutter_test.dart';
import 'package:raft_theme/recipes.dart';
import 'package:raft_theme/recipes/recipe_combination_table.dart';

const _axes = [
  RaftRecipeAxis('empty', [], null, true),
  RaftRecipeAxis('side', ['start', 'end'], 'start', true),
  RaftRecipeAxis('size', ['small', 'large'], 'small', false),
];
const _classLists = [
  [0, 1],
  [1, 0],
  <int>[],
];
const _dense = [
  [0, 2],
  [0, 1],
  [1, 2],
  [1, 1],
  [2, 2],
  [2, 1],
];
const _projected = RaftRecipeCombinationTable(6, [
  RaftRecipeCombinationColumn([(stride: 2, options: 3)], [0, 1, 2]),
  RaftRecipeCombinationColumn([(stride: 1, options: 2)], [2, 1]),
]);
const _engine = RaftRecipeEngine([
  RaftUtility('first', 0, RaftUtilityStatus.marker, []),
  RaftUtility('second', 1, RaftUtilityStatus.marker, []),
], {});

List<List<String>> _resolve(List<List<int>> table, List<String?> values) => [
  for (final slot in raftResolveRecipe(
    _engine,
    _axes,
    _classLists,
    table,
    values,
    RaftRecipeStates.none,
    null,
  ))
    slot.classes,
];

void main() {
  test('projected slots preserve every combination and class ordering', () {
    expect([for (final row in _projected) row.toList()], _dense);
    for (final side in [null, 'start', 'end']) {
      for (final size in [null, 'small', 'large']) {
        final values = [null, side, size];
        expect(_resolve(_projected, values), _resolve(_dense, values));
      }
    }
  });

  test('the unset-only axis accepts omission and rejects explicit options', () {
    expect(_resolve(_projected, [null, null, null]), [
      ['first', 'second'],
      <String>[],
    ]);
    for (final values in [
      ['', null, null],
      ['unexpected', null, null],
      [null, 'top', null],
      [null, null, 'unknown'],
    ]) {
      expect(() => _resolve(_dense, values), throwsArgumentError);
      expect(() => _resolve(_projected, values), throwsArgumentError);
    }
  });
}
