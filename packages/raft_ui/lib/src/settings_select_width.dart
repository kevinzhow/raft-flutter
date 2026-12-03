import 'package:flutter/widgets.dart';

import 'raft/ui_tokens.dart';
import 'space.dart';
import 'text_measure.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;

/// Web SelectTrigger `fit`: the widest label plus insets and the chevron.
/// The settings row constrains this width to 11–20 rem.
double settingsSelectWidth(BuildContext context, Iterable<String> labels) {
  final style = RaftTokens.of(context)
      .scale(RaftTypeScale.body, weight: FontWeight.w500);
  var widest = 0.0;
  for (final label in labels) {
    final width = raftTextWidth(
      TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    if (width > widest) widest = width;
  }
  return (widest +
          RaftSpace.x3 * 2 +
          RaftSpace.x4 +
          RaftSpace.x2 +
          RaftSpace.hairline * 2 +
          RaftSpace.x1)
      .clamp(176, 320)
      .toDouble();
}
