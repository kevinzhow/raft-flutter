part of 'components.dart';

/// An edit held for one selection. Readiness can change while a microphone
/// prompt is open or while the speech service sends the last transcript.
final class RaftComposerDictationEdit {
  const RaftComposerDictationEdit._(this._isCurrent, this._insert);

  final bool Function() _isCurrent;
  final bool Function(String) _insert;

  bool get isCurrent => _isCurrent();

  /// Replaces the original selection once, while it still belongs to this
  /// editor. Empty text leaves the original draft and selection alone.
  bool insert(String transcript) => _insert(transcript);
}

extension on _RaftComposerState {
  RaftComposerDictationEdit? beginDictation() {
    bool enabled() =>
        mounted &&
        presentationActive &&
        widget.enabled &&
        widget.canSend &&
        !sending &&
        !widget.submitBusy &&
        !composing;

    if (!enabled()) return null;
    final target = controller;
    final original = target.value;
    // EditableText can establish the caret when an unfocused field first
    // presents it. An invalid selection already means append for dictation.
    final endCaret = original.selection.isValid
        ? original
        : original.copyWith(
            selection: TextSelection.collapsed(offset: original.text.length),
          );
    final revision = widget.draftRevision;
    final handle = widget.handle;
    var applied = false;

    bool isCurrent() =>
        !applied &&
        enabled() &&
        identical(widget.handle, handle) &&
        identical(controller, target) &&
        widget.draftRevision == revision &&
        (target.value == original || target.value == endCaret);

    return RaftComposerDictationEdit._(isCurrent, (transcript) {
      if (!isCurrent()) return false;
      final text = raftProgrammaticEditingText(transcript).trim();
      if (text.isEmpty) return false;
      final source = original.text;
      final selection = original.selection;
      final start = selection.isValid
          ? raftSafeEditingOffset(source, selection.start)
          : source.length;
      final end = selection.isValid
          ? raftSafeEditingOffset(source, selection.end, forward: true)
          : source.length;
      final prefix = source.substring(0, start);
      final suffix = source.substring(end);
      final before = _dictationNeedsSpace(prefix, text) ? ' ' : '';
      final after = _dictationNeedsSpace(text, suffix) ? ' ' : '';
      applied = true;
      target.value = TextEditingValue(
        text: '$prefix$before$text$after$suffix',
        selection: TextSelection.collapsed(
          offset: start + before.length + text.length,
        ),
      );
      return true;
    });
  }
}

final _dictationWordStart = RegExp(r'^[A-Za-z0-9]');
final _dictationLetterStart = RegExp(r'^[A-Za-z]');
final _dictationWordEnd = RegExp(r'[A-Za-z0-9]$');
final _dictationPunctuationEnd = RegExp(r'[.!?,;:]$');

bool _dictationNeedsSpace(String before, String after) =>
    _dictationWordEnd.hasMatch(before) && _dictationWordStart.hasMatch(after) ||
    _dictationPunctuationEnd.hasMatch(before) &&
        _dictationLetterStart.hasMatch(after);
