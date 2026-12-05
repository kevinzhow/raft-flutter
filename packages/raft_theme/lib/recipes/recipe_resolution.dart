import 'recipe_runtime.dart';

/// Immutable inputs shared by a generated recipe's typed and raw resolvers.
final class RaftGeneratedRecipe {
  const RaftGeneratedRecipe(
    this._engine,
    this._name,
    this._slotNames,
    this._axes,
    this._classLists,
    this._combinations, {
    List<RaftRecipePackBinding> bindings = const [],
  }) : _bindings = bindings;

  final RaftRecipeEngine _engine;
  final String _name;
  final List<String> _slotNames;
  final List<RaftRecipeAxis> _axes;
  final List<List<int>> _classLists;
  final List<List<int>> _combinations;
  final List<RaftRecipePackBinding> _bindings;

  List<RaftSlotStyle> resolveSlots(
    List<String?> values,
    RaftRecipeStates states,
    RaftTokenResolver? tokens,
  ) => raftResolveRecipe(
    _engine,
    _axes,
    _classLists,
    _combinations,
    values,
    states,
    tokens,
    recipeName: _name,
    slotNames: _slotNames,
    bindings: _bindings,
  );

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling
  /// and tests. Every generated recipe's `resolveProps` forwards here, and
  /// `raftRecipes` in recipes.g.dart holds one per published recipe.
  Map<String, RaftSlotStyle> resolveNamedSlots(
    Map<String, String?> props,
    RaftRecipeStates states,
    RaftTokenResolver? tokens,
  ) {
    final slots = resolveSlots(
      [for (final axis in _axes) props[axis.name]],
      states,
      tokens,
    );
    return {
      for (var i = 0; i < _slotNames.length; i++) _slotNames[i]: slots[i],
    };
  }
}
