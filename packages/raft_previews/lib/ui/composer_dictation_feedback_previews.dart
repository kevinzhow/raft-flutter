import 'package:flutter/widgets.dart';
import 'package:raft_previews/previews.dart';
import 'package:raft_ui/raft_ui.dart';

@RaftPreviews('Composer dictation feedback', size: Size(390, 300))
Widget composerDictationFeedbackPreview() {
  var dismissed = false;
  return StatefulBuilder(
    builder: (context, setState) => Padding(
      padding: const EdgeInsets.all(RaftSpace.x4),
      child: Align(
        alignment: Alignment.topCenter,
        child: dismissed
            ? const SizedBox.shrink()
            : RaftComposerDictationFeedback<String>(
                tags: const {
                  'wrong_word': 'Wrong words',
                  'bad_refine': 'Over-edited',
                  'too_slow': 'Too slow',
                  'cut_off': 'Cut off',
                  'other': 'Other',
                },
                onDismiss: () => setState(() => dismissed = true),
                onSubmit: (_, _, _) async => true,
              ),
      ),
    ),
  );
}
