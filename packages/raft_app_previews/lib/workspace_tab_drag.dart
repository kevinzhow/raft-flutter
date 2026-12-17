import 'package:flutter/material.dart';
import 'package:raft_previews/previews.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';
import 'package:raft_flutter/workspace/workspace_drag.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/open_object.dart';
import 'package:raft_flutter/workspace/object_modules.dart';

@RaftPreviews('Workspace tab drag 1x', size: Size(1280, 800))
Widget workspaceTabDragPreview() => const _DragPreview(scale: 1);
@RaftPreviews('Workspace tab drag 1.3x', size: Size(1280, 800))
Widget workspaceTabDragMediumPreview() => const _DragPreview(scale: 1.3);
@RaftPreviews('Workspace tab drag 2x', size: Size(1280, 800))
Widget workspaceTabDragLargePreview() => const _DragPreview(scale: 2);
@RaftPreviews('Workspace tab drag 3.1x', size: Size(1920, 1080))
Widget workspaceTabDragLargestPreview() => const _DragPreview(scale: 3.1);

class _DragPreview extends StatefulWidget {
  const _DragPreview({required this.scale});
  final double scale;
  @override
  State<_DragPreview> createState() => _DragPreviewState();
}

class _DragPreviewState extends State<_DragPreview> {
  late final router = _router();
  OpenObjectRouter _router() {
    final model = WorkspacePanes(workspaceObjectModules());
    final a = model.open('preview', ObjectRef('task', {'taskId': 'A'}));
    model.open('preview', ObjectRef('task', {'taskId': 'B'}));
    final c = model.open('preview', ObjectRef('task', {'taskId': 'C'}));
    model.move(c, PaneDrop.split('right', of: model.paneOf(a)!.id));
    return OpenObjectRouter(model)
      ..anchor = 'preview'
      ..enabled = true;
  }

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQueryData.fromView(View.of(context))
        .copyWith(textScaler: TextScaler.linear(widget.scale)),
    child: WorkspaceShell(
      router: router,
      enabled: true,
      keepConversation: true,
      label: (tab) => tab.ref.fields['taskId']?.toString() ?? '',
      content: (_, state) =>
          Center(child: Text('Task ${state.tab.ref.fields['taskId']}')),
      child: WorkspaceDragRegion(
        object: ObjectRef('task', {'taskId': 'Message task'}),
        child: const Center(child: Text('Message task')),
      ),
    ),
  );
}
