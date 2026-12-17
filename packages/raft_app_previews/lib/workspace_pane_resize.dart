import 'package:flutter/material.dart';
import 'package:raft_previews/previews.dart';
import 'package:raft_flutter/workspace/workspace_pane_axis.dart';

@RaftPreviews('Workspace pane resize 1x', size: Size(1280, 800))
Widget workspacePaneResizePreview() => const _ResizePreview(scale: 1);
@RaftPreviews('Workspace pane resize 1.3x', size: Size(1280, 800))
Widget workspacePaneResizeMediumPreview() => const _ResizePreview(scale: 1.3);
@RaftPreviews('Workspace pane resize 2x', size: Size(1280, 800))
Widget workspacePaneResizeLargePreview() => const _ResizePreview(scale: 2);
@RaftPreviews('Workspace pane resize 3.1x', size: Size(1920, 1080))
Widget workspacePaneResizeLargestPreview() => const _ResizePreview(scale: 3.1);

class _ResizePreview extends StatefulWidget {
  const _ResizePreview({required this.scale});
  final double scale;
  @override
  State<_ResizePreview> createState() => _ResizePreviewState();
}

class _ResizePreviewState extends State<_ResizePreview> {
  Map<String, double> sizes = {};
  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(widget.scale)),
    child: WorkspacePaneAxis(
      axis: Axis.horizontal,
      ids: const ['a', 'b'],
      saved: sizes,
      label: 'Resize column',
      onResize: (value) => setState(() => sizes = value),
      onReset: (_) => setState(() => sizes = {}),
      children: const [
        Center(child: Text('Tasks')),
        Center(child: Text('Files')),
      ],
    ),
  );
}
