import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

class RaftAccountSignInRecipe {
  const RaftAccountSignInRecipe(this.tokens);
  final RaftTokens tokens;
  static const gap = 12.0;
  static const rowInset = EdgeInsets.all(12);
  BoxDecoration get providerDecoration => BoxDecoration(
    color: RaftSettingsText(tokens).panel,
    border: Border.all(color: RaftSettingsText(tokens).softEdge, width: 1),
  );
  TextStyle get heading =>
      RaftTypography.body(tokens, size: 14, line: 20, weight: FontWeight.w700);
  TextStyle get providerTitle => RaftTypography.body(
    tokens,
    size: 12,
    line: 16,
    weight: FontWeight.w700,
    color: RaftSettingsText(tokens).strong,
  );
  TextStyle get detail => RaftTypography.body(
    tokens,
    size: 12,
    line: 16,
    color: RaftSettingsText(tokens).faint,
  );
  TextStyle get passwordDetail => RaftTypography.body(
    tokens,
    size: 12,
    line: 16,
    color: RaftSettingsText(tokens).muted,
  );
  Color get dividerColor => RaftSettingsText(tokens).edge;
  double get dividerWidth => 2;
}
