part of 'components.dart';

/// Controllers and focus for one editable stretch between quote chips. The
/// inline and expanded editor share the text but own separate focus nodes.
class _RaftComposerQuoteField {
  _RaftComposerQuoteField(String text, {required bool styled})
    : controller = RaftMarkdownEditingController(text: text)..styled = styled;

  final RaftMarkdownEditingController controller;
  final focus = FocusNode();
  final expandedFocus = FocusNode();
  final undo = UndoHistoryController();

  void dispose() {
    controller.dispose();
    focus.dispose();
    expandedFocus.dispose();
    undo.dispose();
  }
}

extension _RaftComposerQuoteFields on _RaftComposerState {
  RaftQuoteDraft get editableQuoteDraft =>
      quoteDraft ?? RaftQuoteDraft.text(plainController.text);

  String get draftText => quoteDraft?.serialize() ?? plainController.text;

  String get replyText =>
      quoteDraft?.parts
          .whereType<RaftQuoteText>()
          .map((part) => part.text)
          .join('\n\n') ??
      plainController.text;

  bool get hasReplyText =>
      quoteDraft?.hasReplyText ?? plainController.text.trim().isNotEmpty;

  bool applyStructuredDraft(String text) {
    if (!widget.structuredQuotes && quoteDraft == null) return false;
    final parsed = widget.structuredQuotes
        ? RaftQuoteDraft.parse(text)
        : RaftQuoteDraft.text(text);
    if (quoteDraft == null && parsed.quoteCount == 0) return false;
    installQuoteDraft(parsed, restoreFocus: activeFocus.hasFocus);
    return true;
  }

  void clearDraft() {
    if (applyStructuredDraft('')) {
      changed();
    } else {
      controller.clear();
    }
  }

  void styleEditor(bool styled) {
    plainController.styled = styled;
    for (final field in quoteFields.values) {
      field.controller.styled = styled;
    }
  }

  bool insertMessageQuote(RaftQuoteReference quote) {
    if (!widget.structuredQuotes ||
        !presentationActive ||
        composing ||
        sending ||
        widget.submitBusy ||
        !widget.enabled ||
        raftQuoteShortId(quote.messageId) == null ||
        !raftHasQuotableSelection(quote.excerpt)) {
      return false;
    }
    final selection = controller.selection;
    final inserted = editableQuoteDraft.insertQuote(
      quote,
      partIndex: activeQuoteIndex,
      offset: selection.isValid ? selection.start : controller.text.length,
    );
    if (inserted.status != RaftQuoteInsertion.inserted) return false;
    installQuoteDraft(
      inserted.draft,
      index: inserted.partIndex,
      caret: inserted.offset,
      restoreFocus: true,
    );
    changed();
    return true;
  }

  void removeMessageQuote(int index) {
    if (!widget.enabled || composing) return;
    final removed = editableQuoteDraft.removeQuote(index);
    installQuoteDraft(
      removed.draft,
      index: removed.partIndex,
      caret: removed.offset,
      restoreFocus: true,
    );
    changed();
  }

  /// Rebuilds the field list on structural edits, retaining ordinary editor
  /// input connections between keystrokes.
  void installQuoteDraft(
    RaftQuoteDraft draft, {
    int? index,
    int? caret,
    bool restoreFocus = false,
  }) {
    final alreadyRestoring = restoringDraft;
    restoringDraft = true;
    final retired = quoteFields.values.toList();
    quoteFields.clear();
    quoteDraft = draft.quoteCount == 0 ? null : draft;
    activeQuoteIndex = 0;
    if (quoteDraft == null) {
      final text = draft.parts.whereType<RaftQuoteText>().single.text;
      plainController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(
          offset: raftSafeEditingOffset(text, caret ?? text.length),
        ),
      );
    } else {
      for (final (index, part) in draft.parts.indexed) {
        if (part is! RaftQuoteText) continue;
        final field = _RaftComposerQuoteField(part.text, styled: expanded);
        quoteFields[index] = field;
        field.controller.addListener(() => quoteFieldChanged(index, field));
        field.focus.addListener(() => adoptQuoteFocus(index, field));
        field.expandedFocus.addListener(() => adoptQuoteFocus(index, field));
      }
      activeQuoteIndex = index ?? quoteFields.keys.last;
      final text = controller.text;
      controller.selection = TextSelection.collapsed(
        offset: raftSafeEditingOffset(text, caret ?? text.length),
      );
    }
    restoringDraft = alreadyRestoring;
    if (retired.isNotEmpty || restoreFocus) {
      final target = activeFocus;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final field in retired) {
          field.dispose();
        }
        if (restoreFocus &&
            mounted &&
            presentationActive &&
            widget.enabled &&
            identical(activeFocus, target)) {
          target.requestFocus();
        }
      });
    }
    rebuild();
  }

  void adoptQuoteFocus(int index, _RaftComposerQuoteField field) {
    final fieldFocus = expanded ? field.expandedFocus : field.focus;
    if (!identical(quoteFields[index], field) ||
        !fieldFocus.hasFocus ||
        activeQuoteIndex == index) {
      return;
    }
    activeQuoteIndex = index;
    dismissedValue = null;
    mentionUndo = null;
    changed();
  }

  void quoteFieldChanged(int index, _RaftComposerQuoteField field) {
    if (!identical(quoteFields[index], field)) return;
    final text = quoteDraft!.parts[index] as RaftQuoteText;
    if (text.text != field.controller.text) {
      quoteDraft = quoteDraft!.replaceText(index, field.controller.text);
    }
    if (index == activeQuoteIndex) {
      changed();
    } else if (!restoringDraft) {
      widget.onDraftChanged?.call(draftText);
    }
  }

  void insertReplyBetweenQuotes(int index) {
    if (!widget.enabled || composing) return;
    installQuoteDraft(
      editableQuoteDraft.insertReplyBetweenQuotes(index),
      index: index + 1,
      caret: 0,
      restoreFocus: true,
    );
  }

  double quoteEditorMaximum(BuildContext context, RaftComposerRecipe recipe) {
    // Web ComposerQuoteBlocks caps its scroll area at 34% of the phone
    // viewport and 38% at the desktop breakpoint.
    final viewport =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;
    final desktop =
        MediaQuery.sizeOf(context).width >= RaftLayoutMetrics.desktopBreakpoint;
    return (viewport * (desktop ? .38 : .34))
        .clamp(recipe.editorMinimum, double.infinity)
        .toDouble();
  }

  Widget buildQuoteFields(
    BuildContext context,
    RaftComposerRecipe recipe, {
    required bool expanded,
  }) {
    final parts = quoteDraft!.parts;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x1_5,
        children: [
          for (final (index, part) in parts.indexed)
            if (part is RaftQuoteReference)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _quoteChip(part, index),
              )
            else if (quoteFields[index] case final field?)
              buildTextEditorField(
                context,
                recipe,
                fieldController: field.controller,
                fieldFocus: expanded ? field.expandedFocus : field.focus,
                fieldUndo: field.undo,
                key: ObjectKey(field),
                autofocus: expanded && index == activeQuoteIndex,
                expanded: expanded,
                fillsHeight: false,
                hint: index == parts.length - 1 ? widget.hint : null,
              ),
        ],
      ),
    );
  }

  Widget _quoteChip(RaftQuoteReference part, int index) {
    final sender = widget.quoteSender?.call(part.messageId);
    return RaftComposerQuoteChip(
      excerpt: part.excerpt,
      author: sender?.author,
      avatar: sender?.avatar,
      onRemove: () => removeMessageQuote(index),
      onFocusBelow: quoteDraft!.parts[index + 1] is RaftQuoteReference
          ? () => insertReplyBetweenQuotes(index)
          : null,
    );
  }
}
