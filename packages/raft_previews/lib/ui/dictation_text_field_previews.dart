import 'package:flutter/material.dart';
import 'package:raft_previews/previews.dart';
import 'package:raft_ui/raft_ui.dart';

@RaftPreviews('Comment dictation', size: Size(390, 160))
Widget commentDictationPreview() => const _CommentDictation();

class _CommentDictation extends StatefulWidget {
  const _CommentDictation();

  @override
  State<_CommentDictation> createState() => _CommentDictationState();
}

class _CommentDictationState extends State<_CommentDictation> {
  final controller = TextEditingController(text: 'Please check');
  final focus = FocusNode();
  late final edit = beginRaftTextDictation(controller, () => mounted)!;

  @override
  void dispose() {
    edit.close();
    controller.dispose();
    focus.dispose();
    super.dispose();
  }

  void cancel() => setState(edit.close);

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style;
    return Theme(
      data: Theme.of(context).copyWith(platform: TargetPlatform.android),
      child: Padding(
        padding: const EdgeInsets.all(RaftSpace.x4),
        child: RaftDictationTextField(
          controller: controller,
          focusNode: focus,
          style: style,
          dictation: (
            action: null,
            notice: null,
            pending: edit.isCurrent,
            prepare: null,
            cancel: cancel,
            preview: () =>
                edit.preview('the last paragraph', 8, cancel: cancel),
          ),
          child: RaftBareInput(
            controller: controller,
            focusNode: focus,
            style: style,
            hintStyle: style,
            multiline: true,
          ),
        ),
      ),
    );
  }
}
