part of 'components.dart';

/// An edit held for one selection. Readiness can change while a microphone
/// prompt is open or while the speech service sends the last transcript.
final class RaftComposerDictationEdit {
  const RaftComposerDictationEdit._(this._isCurrent, this._insert, this.close);

  final bool Function() _isCurrent;
  final bool Function(String) _insert;

  /// Retires the selection and removes its editing-value listener.
  final VoidCallback close;

  bool get isCurrent => _isCurrent();

  /// Inserts once at the held selection or the caret owned by its initial IME.
  /// Empty text leaves the current draft and selection alone.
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
        deferredDraft == null;

    if (!enabled()) return null;
    final target = controller;
    final original = target.value;
    final composingAtStart = composing;
    if (composingAtStart && !original.isComposingRangeValid) return null;
    final anchor = _DictationDraftAnchor(original, composingAtStart);
    final revision = widget.draftRevision;
    final handle = widget.handle;
    var open = true;
    late final VoidCallback checkDraft;

    void close() {
      if (!open) return;
      open = false;
      target.removeListener(checkDraft);
    }

    bool isCurrent() {
      if (!open) return false;
      if (enabled() &&
          identical(widget.handle, handle) &&
          identical(controller, target) &&
          widget.draftRevision == revision &&
          anchor.accepts(target.value)) {
        return true;
      }
      close();
      return false;
    }

    checkDraft = () {
      isCurrent();
    };
    target.addListener(checkDraft);
    return RaftComposerDictationEdit._(isCurrent, (transcript) {
      if (!isCurrent()) return false;
      final anchored = anchor.value;
      if (anchored == null) return false;
      final text = raftProgrammaticEditingText(transcript).trim();
      if (text.isEmpty) return false;
      final source = anchored.text;
      final selection = anchored.selection;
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
      // A confirmed transcript commits the current value once. Retire the
      // draft listener before ending the owned composition and inserting text.
      close();
      target.value = TextEditingValue(
        text: '$prefix$before$text$after$suffix',
        selection: TextSelection.collapsed(
          offset: start + before.length + text.length,
        ),
      );
      return true;
    }, close);
  }
}

/// Allows the existing IME to change its own span until composition ends.
/// A text change outside that span invalidates the attempt permanently.
class _DictationDraftAnchor {
  _DictationDraftAnchor(TextEditingValue initial, bool composing)
    : _held = initial,
      _composing = composing,
      _before = composing ? initial.composing.textBefore(initial.text) : '',
      _after = composing ? initial.composing.textAfter(initial.text) : '';

  TextEditingValue _held;
  bool _composing;
  final String _before;
  final String _after;

  TextEditingValue? get value {
    if (!_composing) return _held;
    final cursor = _held.selection;
    final range = _held.composing;
    return cursor.isValid &&
            cursor.isCollapsed &&
            cursor.start >= range.start &&
            cursor.start <= range.end
        ? _held
        : null;
  }

  bool accepts(TextEditingValue candidate) {
    if (!_composing) {
      final held = _held;
      // An unfocused editor can normalize its invalid caret to the end.
      return candidate == held ||
          !held.selection.isValid &&
              candidate ==
                  held.copyWith(
                    selection: TextSelection.collapsed(
                      offset: held.text.length,
                    ),
                  );
    }
    final start = _before.length;
    final end = candidate.text.length - _after.length;
    if (end < start ||
        !candidate.text.startsWith(_before) ||
        !candidate.text.endsWith(_after)) {
      return false;
    }
    final range = candidate.composing;
    if (range.isValid && !range.isCollapsed) {
      if (!candidate.isComposingRangeValid ||
          range.start < start ||
          range.end > end) {
        return false;
      }
      _held = candidate;
      return true;
    }
    final caret = candidate.selection;
    if (!caret.isValid ||
        !caret.isCollapsed ||
        caret.start < start ||
        caret.start > end) {
      return false;
    }
    _held = candidate;
    _composing = false;
    return true;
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
