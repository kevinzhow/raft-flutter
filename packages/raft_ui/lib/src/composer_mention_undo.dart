import 'package:flutter/services.dart';

class RaftMentionUndoSnapshot {
  RaftMentionUndoSnapshot({
    required this.beforeText,
    required this.beforeCursor,
    required Map<String, Map<String, dynamic>> beforeMentions,
    required this.afterText,
  }) : beforeMentions = {
         for (final entry in beforeMentions.entries) entry.key: entry.value,
       };
  final String beforeText, afterText;
  final int beforeCursor;
  final Map<String, Map<String, dynamic>> beforeMentions;
}

bool raftIsMentionUndoKey(KeyEvent event) {
  final keyboard = HardwareKeyboard.instance;
  return event is KeyDownEvent &&
      event.logicalKey == LogicalKeyboardKey.keyZ &&
      (keyboard.isMetaPressed || keyboard.isControlPressed) &&
      !keyboard.isShiftPressed &&
      !keyboard.isAltPressed;
}

TextEditingValue raftMentionUndoValue(RaftMentionUndoSnapshot snapshot) =>
    TextEditingValue(
      text: snapshot.beforeText,
      selection: TextSelection.collapsed(
        offset: snapshot.beforeCursor.clamp(0, snapshot.beforeText.length),
      ),
    );
