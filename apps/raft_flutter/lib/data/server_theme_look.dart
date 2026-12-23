// The look a member sees for one server (Web v1.71.2 theme/serverTheme.ts):
// `GET /servers` rows carry this member's `theme` and `themeDecor` for the
// server; a Pro theme on a Free server shows as Raft (effectiveRaftTheme) and
// `themeDecor` missing reads as on.

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart' show RaftRecord;
import 'package:raft_ui/raft_ui.dart' show RaftAppearance, raftThemePackId;

/// The Raft Design System themes (shared/raftThemes.ts RAFT_THEME_IDS).
const raftThemePackIds = <String>{
  'raft',
  'boring',
  'bots',
  'critters',
  'space',
  'desk',
  'food',
  'quest',
  'weather',
  'plants',
  'spooky',
};

/// Only on a server whose plan is not Free; elsewhere it is kept but shown as
/// Raft (shared/raftThemes.ts PRO_RAFT_THEME_IDS).
const _proThemeIds = <String>{'boring'};

/// What the member sees on one server: the theme id (effective) and whether
/// the theme's frame decor is shown.
@immutable
class ServerThemeLook {
  const ServerThemeLook({required this.themeId, required this.decor});

  /// The effective theme id (`raft` when the record carries no theme).
  final String themeId;

  /// The frame's pixel art shows (Web `themeDecor !== false`).
  final bool decor;

  static const raft = ServerThemeLook(themeId: raftThemePackId, decor: true);

  @override
  bool operator ==(Object other) =>
      other is ServerThemeLook &&
      other.themeId == themeId &&
      other.decor == decor;

  @override
  int get hashCode => Object.hash(themeId, decor);
}

/// The themes whose series draws pixel art on the frame (Web
/// `raftThemeHasDecor`: every theme but Raft Yellow and Boring Gray).
bool raftThemeHasDecor(String themeId) =>
    themeId != raftThemePackId && themeId != 'boring';

/// Whether [plan] is a Free server plan (Web `isFreePlan`: missing or
/// `free`).
bool serverPlanIsFree(String? plan) =>
    plan == null || plan.isEmpty || plan == 'free';

/// The look a server record carries (Web `serverThemeLook`), or null while
/// the record does not carry `theme` (an older server, or a record built
/// locally): then the foundation (Raft Yellow) paints.
ServerThemeLook? serverThemeLook(RaftRecord? server, {String? plan}) {
  final json = server?.json;
  if (json == null || !json.containsKey('theme')) return null;
  final raw = json['theme'];
  final chosen = raw is String && raftThemePackIds.contains(raw)
      ? raw
      : raftThemePackId;
  final recordPlan = json['plan'];
  final free = serverPlanIsFree(
    plan ?? (recordPlan is String ? recordPlan : null),
  );
  final themeId = free && _proThemeIds.contains(chosen)
      ? raftThemePackId
      : chosen;
  return ServerThemeLook(themeId: themeId, decor: json['themeDecor'] != false);
}

/// The app appearance for [server]: the device's light/dark mode with the
/// server's theme pack, so `raftTheme(pack:)` paints that look.
RaftAppearance appearanceForServer(RaftAppearance base, RaftRecord? server) {
  final look = serverThemeLook(server);
  return look == null ? base : base.copyWith(themeId: look.themeId);
}
