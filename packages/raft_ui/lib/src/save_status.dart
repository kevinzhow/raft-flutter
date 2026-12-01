import 'package:flutter/material.dart';

import 'localization.dart';
import 'recipe_surface.dart';
import 'recipes/save_status.g.dart';
import 'theme.dart';

@immutable
class RaftImmediateSaveState {
  const RaftImmediateSaveState({this.saving = false, this.failure});
  static const idle = RaftImmediateSaveState();
  final bool saving;

  final String? failure;

  @override
  bool operator ==(Object other) =>
      other is RaftImmediateSaveState &&
      other.saving == saving &&
      other.failure == failure;
  @override
  int get hashCode => Object.hash(saving, failure);
}

class RaftSaveStatus extends StatelessWidget {
  const RaftSaveStatus(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = RaftSaveStatusRecipe.resolve(
      states: t.recipeStates(),
      tokens: t.recipeTokens,
    );
    final base = DefaultTextStyle.of(context).style;
    final root = style.root.text(t.recipeTokens, base: base);
    final error = style.error.text(t.recipeTokens, base: root);
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: Text(raftText(context, message), style: error),
      ),
    );
  }
}
