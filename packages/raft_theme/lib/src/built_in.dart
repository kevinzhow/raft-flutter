import 'raft_pack.g.dart';
import 'theme_pack.dart';

RaftThemePack? _raft;

RaftThemePack get builtInRaftTheme =>
    _raft ??= RaftThemePack.parse(raftThemePackJson, origin: 'raft');

final Map<String, RaftThemePack> builtInThemes = Map.unmodifiable({
  raftThemePackId: builtInRaftTheme,
});

RaftThemePack? builtInTheme(String id) => builtInThemes[id];

RaftThemePack packForThemeId(String? id) =>
    (id == null ? null : builtInThemes[id]) ?? builtInRaftTheme;
