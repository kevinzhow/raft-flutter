import 'workspace_panes.dart';
import 'page_object.dart';

/// Identity-only adapters. Bodies and live availability belong to module hosts.
class ObjectModule extends WorkspaceTabModule {
  ObjectModule(this.kind, {this.pages});
  final PageObjects? pages;
  @override
  final String kind;
  @override
  bool restores(ObjectRef ref) =>
      (kind != 'page' || (pages?.desktop ?? false)) && super.restores(ref);
  @override
  String? key(ObjectRef ref) {
    String? value(String field) {
      final v = ref.fields[field];
      return v is String && v.isNotEmpty ? v : null;
    }

    switch (kind) {
      case 'task':
        return value('taskId');
      case 'artifact':
        return value('artifactId')?.trim();
      case 'thread':
        return value('parentMessageId');
      case 'file':
        return value('fileId');
      case 'newTab':
        return value('id');
      case 'panel':
        final channel = value('channelId'), panel = value('panel');
        if (channel == null || panel == null) return null;
        if (panel == 'memberDetails') {
          final type = value('memberType'), id = value('memberId');
          return type == null || id == null
              ? null
              : '$channel:$panel:$type:$id';
        }
        return ['tasks', 'files', 'channelDetails'].contains(panel)
            ? '$channel:$panel'
            : null;
      case 'page':
        return (pages ?? PageObjects()).key(ref);
      default:
        return null;
    }
  }
}

ModuleRegistry workspaceObjectModules({PageObjects? pages}) => ModuleRegistry([
  for (final kind in [
    'page',
    'artifact',
    'task',
    'thread',
    'file',
    'panel',
    'newTab',
  ])
    ObjectModule(kind, pages: pages),
]);
