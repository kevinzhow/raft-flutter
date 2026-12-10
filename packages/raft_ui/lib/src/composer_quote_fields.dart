part of 'components.dart';

/// Controllers and focus for one editable stretch between quote chips. The
/// inline and expanded editor share the text but own separate focus nodes.
class _RaftComposerQuoteField {
  _RaftComposerQuoteField(this.index, String text, {required bool styled})
    : controller = RaftMarkdownEditingController(text: text)..styled = styled;

  int index;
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
      field.controller.styled = styled && widget.liveMarkdownFlag == null;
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

  bool handleQuoteKey(KeyEvent event) {
    final draft = quoteDraft;
    if (draft == null || event is KeyUpEvent || event.synthesized) return false;
    final value = controller.value;
    final selection = value.selection;
    final keyboard = HardwareKeyboard.instance;
    if (!widget.enabled ||
        !presentationActive ||
        composing ||
        !selection.isValid ||
        !selection.isCollapsed ||
        keyboard.isShiftPressed ||
        keyboard.isAltPressed ||
        keyboard.isControlPressed ||
        keyboard.isMetaPressed) {
      setArmedQuote(null);
      return false;
    }

    final index = activeQuoteIndex;
    final offset = selection.baseOffset;
    if (event.logicalKey == LogicalKeyboardKey.backspace && offset == 0) {
      if (value.text.isEmpty && index < draft.parts.length - 1) {
        if (event is KeyDownEvent) {
          final collapsed = draft.collapseEmptyText(index);
          installQuoteDraft(
            collapsed.draft,
            index: collapsed.partIndex,
            caret: collapsed.offset,
            restoreFocus: true,
          );
          changed();
        }
        return true;
      }
      final previous = index == 0 ? null : draft.parts[index - 1];
      if (previous is RaftQuoteReference) {
        if (event is KeyDownEvent) {
          if (identical(armedQuote, previous)) {
            removeMessageQuote(index - 1);
          } else {
            setArmedQuote(previous);
          }
        }
        return true;
      }
    }
    setArmedQuote(null);

    if (event.logicalKey == LogicalKeyboardKey.arrowUp && offset == 0) {
      final previous = draft.adjacentTextPart(index, forward: false);
      if (previous != null) {
        focusQuotePart(previous, atEnd: true);
        return true;
      }
      if (index > 0 && draft.parts.first is RaftQuoteReference) {
        installQuoteDraft(
          draft.insertIntro(),
          index: 0,
          caret: 0,
          restoreFocus: true,
        );
        return true;
      }
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown &&
        offset == value.text.length) {
      final next = draft.adjacentTextPart(index, forward: true);
      if (next != null) {
        focusQuotePart(next, atEnd: false);
        return true;
      }
    }
    return false;
  }

  void setArmedQuote(RaftQuoteReference? quote) {
    if (identical(armedQuote, quote)) return;
    armedQuote = quote;
    rebuild();
    if (expanded) queueExpandedRefresh();
    if (quote == null) return;
    final focus = activeFocus;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !presentationActive ||
          !identical(armedQuote, quote) ||
          !identical(activeFocus, focus) ||
          !focus.hasFocus) {
        return;
      }
      // A wrapped hint can grow above the caret after layout. Use the
      // caret rect so this also preserves the start of a multiline reply.
      final context = focus.context;
      if (context?.mounted == true) {
        context!.findAncestorStateOfType<EditableTextState>()?.bringIntoView(
          const TextPosition(offset: 0),
        );
      }
    });
  }

  void focusQuotePart(int index, {required bool atEnd}) {
    final origin = activeFocus;
    final original = controller.value;
    final field = quoteFields[index]!;
    final target = expanded ? field.expandedFocus : field.focus;
    field.controller.selection = TextSelection.collapsed(
      offset: atEnd ? field.controller.text.length : 0,
    );
    requestQuoteFocus(
      target,
      quoteScrollOf(origin),
      towardStart: atEnd,
      stillCurrent: () =>
          identical(activeFocus, origin) &&
          origin.hasFocus &&
          controller.value == original &&
          identical(quoteFields[index], field),
    );
  }

  ScrollableState? quoteScrollOf(FocusNode focus) {
    final context = focus.context;
    return context == null || !context.mounted
        ? null
        : Scrollable.maybeOf(context);
  }

  /// Advance the lazy viewport until the target field mounts. The next frame
  /// knows the revised scroll extent, which can change with wrapped text.
  void requestQuoteFocus(
    FocusNode target,
    ScrollableState? scroll, {
    required bool towardStart,
    required bool Function() stillCurrent,
    bool mayReverse = true,
  }) {
    if (!mounted || !presentationActive || !widget.enabled || !stillCurrent()) {
      return;
    }
    // A recycled field's FocusNode can still refer to its former context.
    if (target.context?.mounted == true && target.parent != null ||
        scroll?.mounted != true) {
      target.requestFocus();
      return;
    }
    final position = scroll!.position;
    if (!position.hasContentDimensions) {
      target.requestFocus();
      return;
    }
    final next =
        (position.pixels + position.viewportDimension * (towardStart ? -1 : 1))
            .clamp(position.minScrollExtent, position.maxScrollExtent)
            .toDouble();
    if (next == position.pixels) {
      // A click may remove a quote at the opposite end of the viewport
      // from the old focused field. Its old index cannot locate the scroll.
      if (mayReverse && position.minScrollExtent < position.maxScrollExtent) {
        requestQuoteFocus(
          target,
          scroll,
          towardStart: !towardStart,
          stillCurrent: stillCurrent,
          mayReverse: false,
        );
        return;
      }
      target.requestFocus();
      return;
    }
    position.jumpTo(next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      requestQuoteFocus(
        target,
        scroll,
        towardStart: towardStart,
        stillCurrent: stillCurrent,
        mayReverse: mayReverse,
      );
    });
  }

  /// Rebuilds the field list on structural edits, retaining ordinary editor
  /// input connections between keystrokes.
  void installQuoteDraft(
    RaftQuoteDraft draft, {
    int? index,
    int? caret,
    bool restoreFocus = false,
  }) {
    final previousIndex = activeQuoteIndex;
    final scroll = restoreFocus && quoteDraft != null
        ? quoteScrollOf(activeFocus)
        : null;
    final alreadyRestoring = restoringDraft;
    restoringDraft = true;
    final retired = quoteFields.values.toList();
    quoteFields.clear();
    armedQuote = null;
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
      for (final (partIndex, part) in draft.parts.indexed) {
        if (part is! RaftQuoteText) continue;
        final field = _RaftComposerQuoteField(
          partIndex,
          part.text,
          styled: expanded && widget.liveMarkdownFlag == null,
        );
        quoteFields[partIndex] = field;
        field.controller.addListener(() => quoteFieldChanged(field));
        field.focus.addListener(() => adoptQuoteFocus(field));
        field.expandedFocus.addListener(() => adoptQuoteFocus(field));
      }
      activeQuoteIndex = index ?? quoteFields.keys.last;
      final text = controller.text;
      controller.selection = TextSelection.collapsed(
        offset: raftSafeEditingOffset(text, caret ?? text.length),
      );
    }
    restoringDraft = alreadyRestoring;
    checkHeldDictation?.call();
    if (retired.isNotEmpty || restoreFocus) {
      final target = activeFocus;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final field in retired) {
          field.dispose();
        }
        if (restoreFocus) {
          requestQuoteFocus(
            target,
            scroll,
            towardStart: activeQuoteIndex <= previousIndex,
            stillCurrent: () => identical(activeFocus, target),
          );
        }
      });
    }
    rebuild();
    if (expanded) queueExpandedRefresh();
  }

  void adoptQuoteFocus(_RaftComposerQuoteField field) {
    final index = field.index;
    final fieldFocus = expanded ? field.expandedFocus : field.focus;
    if (!identical(quoteFields[index], field)) return;
    if (!fieldFocus.hasFocus) {
      if (activeQuoteIndex == index) setArmedQuote(null);
      if (field.controller.text.isEmpty &&
          index < quoteDraft!.parts.length - 1) {
        final wasExpanded = expanded;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && expanded == wasExpanded && !fieldFocus.hasFocus) {
            collapseBlurredQuoteField(field);
          }
        });
      }
      return;
    }
    if (activeQuoteIndex == index) return;
    activeQuoteIndex = index;
    checkHeldDictation?.call();
    dismissedValue = null;
    mentionUndo = null;
    changed();
  }

  void collapseBlurredQuoteField(_RaftComposerQuoteField field) {
    final index = field.index;
    final draft = quoteDraft;
    if (draft == null ||
        !identical(quoteFields[index], field) ||
        index == draft.parts.length - 1 ||
        field.controller.text.isNotEmpty) {
      return;
    }
    final collapsed = draft.collapseEmptyText(index);
    quoteDraft = collapsed.draft;
    quoteFields.remove(index);
    final retained = quoteFields.values.toList();
    quoteFields.clear();
    for (final retainedField in retained) {
      if (retainedField.index > index) retainedField.index--;
      quoteFields[retainedField.index] = retainedField;
    }
    if (activeQuoteIndex == index) {
      activeQuoteIndex = collapsed.partIndex;
    } else if (activeQuoteIndex > index) {
      activeQuoteIndex--;
    }
    checkHeldDictation?.call();
    WidgetsBinding.instance.addPostFrameCallback((_) => field.dispose());
    changed();
  }

  void quoteFieldChanged(_RaftComposerQuoteField field) {
    final index = field.index;
    if (!identical(quoteFields[index], field)) return;
    final text = quoteDraft!.parts[index] as RaftQuoteText;
    final value = field.controller.value;
    if (index == activeQuoteIndex &&
        (text.text != value.text ||
            !value.selection.isCollapsed ||
            value.selection.baseOffset != 0 ||
            composing)) {
      setArmedQuote(null);
    }
    if (text.text != value.text)
      quoteDraft = quoteDraft!.replaceText(index, value.text);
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
    return ListView.separated(
      primary: false,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      itemCount: parts.length,
      findItemIndexCallback: (key) {
        if (key is! ObjectKey) return null;
        final value = key.value;
        if (value is _RaftComposerQuoteField) {
          return identical(quoteFields[value.index], value)
              ? value.index
              : null;
        }
        if (value is! RaftQuoteReference) return null;
        final index = parts.indexOf(value);
        return index < 0 ? null : index;
      },
      separatorBuilder: (_, _) => const SizedBox(height: RaftSpace.x1_5),
      itemBuilder: (context, index) {
        final part = parts[index];
        if (part is RaftQuoteReference) {
          return Align(
            key: ObjectKey(part),
            alignment: AlignmentDirectional.centerStart,
            child: _quoteChip(part, index),
          );
        }
        final field = quoteFields[index];
        if (field == null) return const SizedBox.shrink();
        return ConstrainedBox(
          key: ObjectKey(field),
          constraints: BoxConstraints(minHeight: recipe.editorMinimum),
          child: Padding(
            // RenderEditable reserves the trailing caret gap itself.
            padding: const EdgeInsetsDirectional.only(start: RaftSpace.half),
            child: buildTextEditorField(
              context,
              recipe,
              fieldController: field.controller,
              fieldFocus: expanded ? field.expandedFocus : field.focus,
              fieldUndo: field.undo,
              autofocus: expanded && index == activeQuoteIndex,
              expanded: expanded,
              fillsHeight: false,
              hint: index == parts.length - 1 ? widget.hint : null,
            ),
          ),
        );
      },
    );
  }

  Widget _quoteChip(RaftQuoteReference part, int index) {
    final sender = widget.quoteSender?.call(part.messageId, part.excerpt);
    return RaftComposerQuoteChip(
      excerpt: part.excerpt,
      author: sender?.author,
      avatar: sender?.avatar,
      partial: sender?.partial ?? false,
      armedForRemoval: identical(armedQuote, part),
      onRemove: () => removeMessageQuote(index),
      onFocusBelow: quoteDraft!.parts[index + 1] is RaftQuoteReference
          ? () => insertReplyBetweenQuotes(index)
          : null,
    );
  }
}
