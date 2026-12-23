// Theme frame decor (Web themes.css `--theme-decor-top` / `-rail`, drawn by
// AppTopBar's `frame-decor-top` and AppRail's `::after frame-decor-rail`):
// the chosen theme's pixel art, only for a theme that has some and while the
// member has not turned the decorations off (serverThemeLook.decor).

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:raft_client/raft_client.dart' show RaftRecord;

import '../data/server_theme_look.dart';

/// The theme whose frame decor shows for [server], or null (Raft Yellow,
/// Boring Gray, or the member's Pixel art switch off).
String? serverThemeDecorId(RaftRecord? server) {
  final look = serverThemeLook(server);
  if (look == null || !look.decor || !raftThemeHasDecor(look.themeId)) {
    return null;
  }
  return look.themeId;
}

/// One decor strip of [themeId] at its Web size (`top` 190×48, `rail` 48×112),
/// from the generated raft_theme assets.
Widget themeDecorStrip(String themeId, String slot) {
  final isRail = slot == 'rail';
  return SvgPicture.asset(
    'assets/themes/decor/$themeId-$slot.svg',
    package: 'raft_theme',
    width: isRail ? 48 : 190,
    height: isRail ? 112 : 48,
    fit: BoxFit.fill,
  );
}
