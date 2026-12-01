import 'package:raft_theme/recipes/authored_utilities.dart';
import 'package:raft_theme/recipes/recipe_runtime.dart';
import 'package:raft_theme/recipes/recipe_utilities.g.dart' as raft;

List<int> _indices(
  List<RaftUtility> utilities,
  Iterable<String> names,
  String table,
) {
  final out = <int>[];
  for (final name in names) {
    final i = utilities.indexWhere((u) => u.name == name);
    assert(i >= 0, 'Class "$name" is not in the $table utility table.');
    if (i >= 0) out.add(i);
  }
  return out;
}

RaftSlotStyle resolveRecipeClasses(
  Iterable<String> names,
  RaftRecipeStates states,
  RaftTokenResolver tokens,
) => raft.raftRecipeEngine.resolveSlot(
  _indices(raft.raftRecipeUtilities, names, 'Raft'),
  states,
  tokens,
);

RaftSlotStyle resolveAuthoredClasses(
  Iterable<String> names,
  RaftRecipeStates states,
  RaftTokenResolver tokens,
) => raftAuthoredEngine.resolveSlot(
  _indices(raftAuthoredUtilities, names, 'authored 0.5.52'),
  states,
  tokens,
);

List<String> raftPopoverSurfaceClasses(Iterable<String> cardClasses) => [
  ...cardClasses.where(
    (name) => !const {
      'border',
      'border-line-hairline',
      'bg-layer-card',
      'shadow-none',
    }.contains(name),
  ),
  'bg-layer-popover',
  'shadow-float',
  'ring-1',
  'ring-line-seam',
];
