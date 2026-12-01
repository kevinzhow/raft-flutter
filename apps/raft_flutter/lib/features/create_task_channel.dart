import '../data/workspace_controller.dart';

List<({String id, String label})> createTaskChannelOptions(
  WorkspaceController w,
) {
  final channels = [
    for (final c in w.channels)
      if (const {'channel', 'private', 'joint'}.contains(c.type) &&
          c.joined &&
          !c.archived &&
          c.json['canPost'] != false)
        c,
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return [for (final c in channels) (id: c.id, label: '#${c.name}')];
}

String? createTaskInitialChannel(WorkspaceController w, String? preferred) =>
    createTaskChannelOptions(w).any((o) => o.id == preferred)
    ? preferred
    : null;
