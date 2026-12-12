part of 'components.dart';

/// An edit held for one selection. Readiness can change while a microphone
/// prompt is open or while the speech service sends the last transcript.
final class RaftComposerDictationEdit {
  RaftComposerDictationEdit._(
    this._isCurrent,
    this._target,
    this._format,
    this.close,
  );

  final bool Function() _isCurrent;
  final TextEditingController _target;
  final _DictationInsertion? Function(String) _format;

  /// Retires the selection and removes its editing-value listener.
  final VoidCallback close;
  bool _applied = false;
  VoidCallback? _onRevoked;

  bool get isCurrent => !_applied && _isCurrent();

  /// Stops projecting when the person edits or moves the held selection.
  /// The owner calls the returned function when it stops receiving snapshots.
  VoidCallback cancelOnEdit(VoidCallback cancel) {
    _onRevoked = cancel;
    return () {
      if (identical(_onRevoked, cancel)) _onRevoked = null;
    };
  }

  void _recheck() {
    if (isCurrent) return;
    final cancel = _onRevoked;
    _onRevoked = null;
    cancel?.call();
  }

  /// Inserts once at the held selection or the caret owned by its initial IME.
  /// Empty text leaves the current draft and selection alone.
  bool insert(String transcript) {
    if (!isCurrent) return false;
    final insertion = _format(transcript);
    if (insertion == null) return false;
    _applied = true;
    close();
    _target.value = TextEditingValue(
      text: insertion.value,
      selection: TextSelection.collapsed(offset: insertion.end),
    );
    return true;
  }

  /// Projects a whole-session snapshot into this selection for display.
  RaftComposerDictationPreview? preview(
    String transcript,
    int stableLength, {
    required VoidCallback cancel,
  }) {
    if (!isCurrent) return null;
    final insertion = _format(transcript);
    if (insertion == null) return null;
    final stable = raftSafeEditingOffset(
      insertion.spoken,
      stableLength - insertion.leadingWhitespace,
      forward: true,
    );
    final pending = insertion.spoken.substring(stable);
    final underlined = pending.trim();
    final start =
        insertion.before.length +
        stable +
        pending.length -
        pending.trimLeft().length;
    return RaftComposerDictationPreview._(
      this,
      insertion.value,
      TextRange(start: start, end: start + underlined.length),
      cancel,
    );
  }
}

/// Displayed in the composer while the recorder still owns the edit.
final class RaftComposerDictationPreview {
  const RaftComposerDictationPreview._(
    this._edit,
    this._text,
    this._provisional,
    this._cancel,
  );

  final RaftComposerDictationEdit _edit;
  final String _text;
  final TextRange _provisional;
  final VoidCallback _cancel;

  bool _belongsTo(TextEditingController controller) =>
      identical(_edit._target, controller) && _edit.isCurrent;

  TextSpan _span(Color underline) => TextSpan(
    children: [
      TextSpan(text: _provisional.textBefore(_text)),
      if (!_provisional.isCollapsed)
        TextSpan(
          text: _provisional.textInside(_text),
          style: TextStyle(
            decoration: TextDecoration.underline,
            decorationColor: underline,
            decorationStyle: TextDecorationStyle.dotted,
          ),
        ),
      TextSpan(text: _provisional.textAfter(_text)),
    ],
  );
}

typedef _DictationInsertion = ({
  String before,
  String spoken,
  String after,
  int leadingWhitespace,
});

extension on _DictationInsertion {
  String get value => '$before$spoken$after';
  int get end => before.length + spoken.length;
}

/// Holds the current selection for one dictation in a plain text field.
/// [enabled] must still identify the same writable draft when called later.
/// Close the edit when abandoning the session or disposing the controller.
RaftComposerDictationEdit? beginRaftTextDictation(
  TextEditingController controller,
  bool Function() enabled,
) => enabled() ? controller._holdDictation(enabled) : null;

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
    final revision = widget.draftRevision;
    final handle = widget.handle;
    return target._holdDictation(
      () =>
          enabled() &&
          identical(widget.handle, handle) &&
          identical(controller, target) &&
          widget.draftRevision == revision,
      owner: this,
    );
  }

  RaftComposerDictationPreview? dictationPreviewFor(
    BuildContext context,
    TextEditingController fieldController,
  ) => fieldController._dictationPreview(context, widget.dictation);

  Widget buildDictationField(
    BuildContext context,
    RaftComposerRecipe recipe,
    RaftMarkdownEditingController fieldController,
    FocusNode fieldFocus,
    Widget field,
  ) {
    if (widget.dictation == null ||
        Theme.of(context).platform != TargetPlatform.android) {
      return field;
    }
    return RaftDictationTextField._project(
      context,
      field,
      dictationPreviewFor(context, fieldController),
      recipe.editorText,
      recipe.tokens,
      () => focusEditor(editorFocus: fieldFocus),
    );
  }
}

extension on TextEditingController {
  RaftComposerDictationEdit? _holdDictation(
    bool Function() enabled, {
    _RaftComposerState? owner,
  }) {
    final target = this;
    final original = target.value;
    final range = original.composing;
    final composingAtStart = range.isValid && !range.isCollapsed;
    if (composingAtStart && !original.isComposingRangeValid) return null;
    final anchor = _DictationDraftAnchor(original, composingAtStart);
    var open = true;
    late final VoidCallback checkDraft;

    void close() {
      if (!open) return;
      open = false;
      target.removeListener(checkDraft);
      if (owner != null && identical(owner.checkHeldDictation, checkDraft)) {
        owner.checkHeldDictation = null;
      }
    }

    bool isCurrent() {
      if (!open) return false;
      if (enabled() && anchor.accepts(target.value)) return true;
      close();
      return false;
    }

    final edit = RaftComposerDictationEdit._(isCurrent, target, (transcript) {
      final anchored = anchor.value;
      if (anchored == null) return null;
      final normalized = raftProgrammaticEditingText(transcript);
      final trimmedLeft = normalized.trimLeft();
      final text = trimmedLeft.trimRight();
      if (text.isEmpty) return null;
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
      return (
        before: _dictationNeedsSpace(prefix, text) ? '$prefix ' : prefix,
        spoken: text,
        after: _dictationNeedsSpace(text, suffix) ? ' $suffix' : suffix,
        leadingWhitespace: normalized.length - trimmedLeft.length,
      );
    }, close);
    checkDraft = edit._recheck;
    target.addListener(checkDraft);
    owner?.checkHeldDictation = checkDraft;
    return edit;
  }

  RaftComposerDictationPreview? _dictationPreview(
    BuildContext context,
    RaftComposerDictation? dictation,
  ) {
    final project = dictation?.preview;
    if (project == null ||
        Theme.of(context).platform != TargetPlatform.android) {
      return null;
    }
    // Reanchor the latest snapshot if the initial native composition ended.
    final preview = project();
    return preview != null && preview._belongsTo(this) ? preview : null;
  }
}

/// Displays the recorder's provisional text over a plain input, keeping the
/// native field mounted and its controller untouched until the final edit.
class RaftDictationTextField extends StatelessWidget {
  const RaftDictationTextField({
    super.key,
    required this.controller,
    required this.dictation,
    required this.child,
    this.style,
    this.focusNode,
  });

  final TextEditingController controller;
  final RaftComposerDictation? dictation;
  final Widget child;
  final TextStyle? style;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).platform != TargetPlatform.android) return child;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      child: child,
      builder: (context, _, field) {
        final preview = controller._dictationPreview(context, dictation);
        return _project(
          context,
          field!,
          preview,
          style ?? DefaultTextStyle.of(context).style,
          RaftTokens.of(context),
          () {
            if (preview == null || !preview._belongsTo(controller)) return;
            preview._cancel();
            final focus = focusNode;
            if (focus == null || !context.mounted) return;
            if (focus.hasFocus) {
              SystemChannels.textInput.invokeMethod<void>('TextInput.show');
            } else {
              focus.requestFocus();
            }
          },
        );
      },
    );
  }

  static Widget _project(
    BuildContext context,
    Widget field,
    RaftComposerDictationPreview? preview,
    TextStyle style,
    RaftTokens tokens,
    VoidCallback onTap,
  ) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Visibility(
          visible: preview == null,
          maintainState: true,
          maintainAnimation: true,
          maintainSize: true,
          maintainFocusability: true,
          child: field,
        ),
        if (preview != null)
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: SingleChildScrollView(
                primary: false,
                child: RaftCssLineBox(
                  style: style,
                  textScaler: MediaQuery.textScalerOf(context),
                  child: Text.rich(
                    preview._span(tokens.colors['foreground-hint']!),
                    style: style,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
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
