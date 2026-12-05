// Dumps every token map of raft_tokens.g.dart and the named token fields lib
// and tests read. Run from packages/raft_ui:
//   DUMP_OUT=/abs/out.json ../../tool/flutter test ../../tool/data_dumps/tokens_dump.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

Object? _v(Object? v) => switch (v) {
  Color c => [c.a, c.r, c.g, c.b, c.colorSpace.name, c.toARGB32()],
  RaftShadow s => [
    for (final l in s.layers)
      [l.inset, l.offset.dx, l.offset.dy, l.blur, l.spread, _v(l.color)],
  ],
  Duration d => d.inMicroseconds,
  Cubic c => [c.a, c.b, c.c, c.d],
  RaftTypeStyle s => [
    s.fontSize,
    s.lineHeight,
    s.fontWeight,
    s.letterSpacingEm,
  ],
  Map m => [
    for (final e in m.entries) [e.key, _v(e.value)],
  ],
  Iterable i => [for (final e in i) _v(e)],
  double d => d.toString(),
  _ => v,
};

void main() {
  test('dump', () {
    final out = {
      for (final (name, light, dark) in [
        ('colors', RaftLight.colors, RaftDark.colors),
        ('shadows', RaftLight.shadows, RaftDark.shadows),
        ('metrics', RaftLight.metrics, RaftDark.metrics),
        ('durations', RaftLight.durations, RaftDark.durations),
        ('easings', RaftLight.easings, RaftDark.easings),
      ]) ...{'RaftLight.$name': _v(light), 'RaftDark.$name': _v(dark)},
      'RaftDesktopMetrics.byCssName': _v(RaftDesktopMetrics.byCssName),
      'RaftRadius.byName': _v(RaftRadius.byName),
      'RaftTypeScale.byName': _v(RaftTypeScale.byName),
      'RaftDesktopTypeScale.byName': _v(RaftDesktopTypeScale.byName),
      'RaftDeprecatedTokenNames': _v([
        RaftDeprecatedTokenNames.byCssName,
        RaftDeprecatedTokenNames.removed,
      ]),
      'RaftEase.slide': _v(RaftEase.slide),
      'named': _v([
        RaftLight.attention400,
        RaftLight.barButtonRadius,
        RaftLight.barButtonSize,
        RaftLight.controlHeight,
        RaftLight.controlHeightSmall,
        RaftLight.controlRadius,
        RaftLight.danger,
        RaftLight.dangerForeground,
        RaftLight.elevationFloat,
        RaftLight.elevationSticker,
        RaftLight.fadeEdge,
        RaftLight.fillCellHover,
        RaftLight.fillCellSelected,
        RaftLight.focusRing,
        RaftLight.headerAir,
        RaftLight.headerHeight,
        RaftDark.elevationFloat,
        RaftDark.elevationSticker,
        RaftDark.fillCellHover,
        RaftDark.fillCellSelected,
        RaftDark.focusRing,
        RaftDark.lineHairline,
        RaftLight.layerCanvas,
        RaftDark.layerCanvas,
        RaftDark.layerCard,
      ]),
    };
    File(Platform.environment['DUMP_OUT']!).writeAsStringSync(jsonEncode(out));
  });
}
