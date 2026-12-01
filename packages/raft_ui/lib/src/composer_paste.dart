import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class RaftPasteAttachmentsIntent extends Intent {
  const RaftPasteAttachmentsIntent();
}

class RaftComposerPasteAction extends ContextAction<PasteTextIntent> {
  RaftComposerPasteAction(this.handler);

  final Future<bool> Function()? Function() handler;

  @override
  bool isEnabled(PasteTextIntent intent, [BuildContext? context]) =>
      callingAction?.isEnabled(intent) ?? true;

  @override
  Object? invoke(PasteTextIntent intent, [BuildContext? context]) {
    final take = handler();
    final editor = context?.findAncestorStateOfType<EditableTextState>();
    if (take == null || editor == null) return callingAction?.invoke(intent);
    return pasteComposerClipboard(editor, take, cause: intent.cause);
  }
}

Future<void> pasteComposerClipboard(
  EditableTextState editor,
  Future<bool> Function() takeAttachments, {
  required SelectionChangedCause cause,
}) async {
  final controller = editor.widget.controller;
  bool current() =>
      editor.mounted &&
      identical(editor.widget.controller, controller) &&
      !editor.widget.readOnly &&
      editor.widget.focusNode.hasFocus;
  ClipboardData? snapshot;
  try {
    snapshot = await Clipboard.getData(Clipboard.kTextPlain);
  } catch (_) {}
  if (!current()) return;
  var taken = false;
  try {
    taken = await takeAttachments();
  } catch (_) {}
  if (taken || snapshot?.text == null || !current()) {
    return;
  }
  final value = editor.textEditingValue,
      selection = editor.textEditingValue.selection;
  if (!selection.isValid) return;
  final end = selection.end;
  editor.userUpdateTextEditingValue(
    value
        .copyWith(selection: TextSelection.collapsed(offset: end))
        .replaced(selection, snapshot!.text!),
    cause,
  );
  if (cause == SelectionChangedCause.toolbar) {
    editor.bringIntoView(editor.textEditingValue.selection.extent);
    editor.hideToolbar();
  }
}
