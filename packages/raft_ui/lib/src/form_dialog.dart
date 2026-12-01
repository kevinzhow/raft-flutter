import 'text_selection_toolbar.dart';

import 'package:flutter/material.dart';

import 'localization.dart';

import 'components.dart';
import 'dismiss_scope.dart';
import 'form_controls.dart' show RaftField, RaftTextInput;
import 'form_presentation.dart';
import 'overlays/dialog.dart';
import 'settings_layout.dart' show RaftSpace;
import 'error_presentation.dart';
import 'theme.dart';
import 'design_primitives.dart';
import 'icons.dart';

class RaftFormField {
  const RaftFormField(
    this.id,
    this.label, {
    this.initial = '',
    this.required = false,
    this.multiline = false,
    this.obscure = false,
    this.trim = true,
    this.choices,
    this.localizeChoices = true,
    this.help,
    this.validator,
    this.keyboardType,
    this.autofillHints,
    this.autocorrect = true,
  }) : _code = false;

  const RaftFormField.oneTimeCode(
    this.id,
    this.label, {
    this.required = true,
    this.help,
    this.validator,
  }) : initial = '',
       multiline = false,
       obscure = false,
       trim = true,
       choices = null,
       localizeChoices = true,
       keyboardType = TextInputType.number,
       autofillHints = const [AutofillHints.oneTimeCode],
       autocorrect = false,
       _code = true;

  const RaftFormField.typedCode(
    this.id,
    this.label, {
    this.required = true,
    this.help,
    this.validator,
  }) : initial = '',
       multiline = false,
       obscure = false,
       trim = true,
       choices = null,
       localizeChoices = true,
       keyboardType = TextInputType.text,
       autofillHints = null,
       autocorrect = false,
       _code = true;

  final String id, label, initial;
  final bool required, multiline, obscure, trim, localizeChoices;
  final bool _code;
  final Map<String, String>? choices;
  final String? help;
  final String? Function(String)? validator;

  final TextInputType? keyboardType;

  final Iterable<String>? autofillHints;

  final bool autocorrect;
}

class RaftFieldError extends RaftUserError {
  const RaftFieldError(this.fieldId, super.message);
  final String fieldId;
}

class RaftFormDialog extends StatefulWidget {
  const RaftFormDialog({
    super.key,
    required this.title,
    required this.fields,
    required this.onSubmit,
    this.submitLabel = 'Save',
    this.cancelLabel = 'Cancel',
    this.description,
    this.introduction,
    this.dialogSize,
    this.destructive = false,
    this.extra,
    this.errorFallback,
    this.errorContent,
    this.submitEnabled = true,
    this.submitWhenFilled = false,
    this.busyLabel,
  });
  final String title, submitLabel;

  final bool submitEnabled;

  final bool submitWhenFilled;

  final String? busyLabel;

  final String cancelLabel;

  final Widget? Function(BuildContext context, Object error)? errorContent;

  final String? errorFallback;
  final String? description;
  final Widget? introduction;
  final RaftDialogSize? dialogSize;
  final bool destructive;
  final Widget? extra;
  final List<RaftFormField> fields;
  final Future<void> Function(Map<String, String>) onSubmit;
  @override
  State<RaftFormDialog> createState() => _RaftFormDialogState();
}

class _RaftFormDialogState extends State<RaftFormDialog> {
  final form = GlobalKey<FormState>();
  final editors = <String, TextEditingController>{};
  final choices = <String, String>{};
  bool busy = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when the next submit starts, validation included; the dialog state is dropped when it closes.
  String? error;
  // ignore: raft_lints/avoid_imperative_notice_state -- Same lifetime as [error]: cleared when the next submit starts.
  Widget? errorWidget;

  final fieldErrors = <String, String>{};

  bool get _canSubmit =>
      widget.submitEnabled &&
      (!widget.submitWhenFilled ||
          widget.fields.every(
            (f) =>
                !f.required ||
                f.choices != null ||
                editors[f.id]!.text.trim().isNotEmpty,
          ));

  void _sync() {
    final ids = {for (final f in widget.fields) f.id};
    for (final id in editors.keys.toList()) {
      if (!ids.contains(id)) editors.remove(id)!.dispose();
    }
    for (final id in choices.keys.toList()) {
      if (!ids.contains(id)) choices.remove(id);
    }
    fieldErrors.removeWhere((id, _) => !ids.contains(id));
    for (final field in widget.fields) {
      editors.putIfAbsent(
        field.id,
        () => TextEditingController(text: field.initial),
      );
      if (field.choices != null) {
        choices.putIfAbsent(
          field.id,
          () =>
              field.initial.isEmpty ? field.choices!.keys.first : field.initial,
        );
      }
    }
  }

  bool _choicesChanged() => widget.fields.any(
    (f) =>
        f.choices != null &&
        choices[f.id] !=
            (f.initial.isEmpty ? f.choices!.keys.first : f.initial),
  );

  RaftUnsavedGuardState? _guard;

  @override
  void initState() {
    super.initState();
    _sync();
    _guard = RaftUnsavedGuard.maybeOf(context)?..watch(_choicesChanged);
  }

  @override
  void didUpdateWidget(RaftFormDialog old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _guard?.unwatch(_choicesChanged);
    for (final editor in editors.values) {
      editor.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    if (error != null || errorWidget != null || fieldErrors.isNotEmpty) {
      setState(() {
        error = null;
        errorWidget = null;
        fieldErrors.clear();
      });
    }
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await widget.onSubmit({
        for (final field in widget.fields)
          field.id: field.choices == null
              ? (field.trim
                    ? editors[field.id]!.text.trim()
                    : editors[field.id]!.text)
              : choices[field.id]!,
      });
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, true);
      }
    } on RaftFieldError catch (e) {
      if (mounted) {
        final text = raftErrorMessage(context, e);
        setState(() {
          if (widget.fields.any((f) => f.id == e.fieldId)) {
            fieldErrors[e.fieldId] = text;
          } else {
            error = text;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        final custom = widget.errorContent?.call(context, e);
        setState(() {
          errorWidget = custom;
          error = custom == null
              ? raftErrorMessage(context, e, fallback: widget.errorFallback)
              : null;
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _field(RaftFormField field) {
    if (field._code) return _codeField(field);
    final t = RaftTokens.of(context);
    final label = raftText(context, field.label);
    final decoration = InputDecoration(
      helperText: field.help == null ? null : raftText(context, field.help!),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: label,
            child: ExcludeSemantics(
              child: Text(
                label,
                style: RaftTypography.heading(
                  t,
                  size: 14,
                  line: 20,
                  weight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Semantics(
            label: label,
            child: RaftFieldSurface(
              child: field.choices != null
                  ? DropdownButtonFormField<String>(
                      isExpanded: true,
                      key: ValueKey('field-${field.id}'),
                      initialValue: choices[field.id],
                      decoration: decoration,
                      style: t.fieldStyle,
                      icon: const RaftIcon(RaftGlyph.chevronDown, size: 14),
                      dropdownColor: t.popover,
                      borderRadius: RaftShapes.field(t),
                      items: [
                        for (final entry in field.choices!.entries)
                          DropdownMenuItem(
                            value: entry.key,
                            child: Text(
                              field.localizeChoices
                                  ? raftText(context, entry.value)
                                  : entry.value,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: busy
                          ? null
                          : (v) {
                              choices[field.id] = v!;
                              RaftUnsavedGuard.maybeOf(context)?.recheck();
                            },
                    )
                  : TextFormField(
                      contextMenuBuilder: RaftTextSelectionToolbar.editableText,
                      autofillHints: field.autofillHints,
                      keyboardType:
                          field.keyboardType ??
                          (field.multiline ? TextInputType.multiline : null),
                      autocorrect: field.autocorrect,
                      enableSuggestions: field.autocorrect,
                      key: ValueKey('field-${field.id}'),
                      controller: editors[field.id],
                      enabled: !busy,
                      obscureText: field.obscure,
                      forceErrorText: fieldErrors[field.id],
                      textInputAction: field.multiline
                          ? TextInputAction.newline
                          : TextInputAction.done,
                      onFieldSubmitted: field.multiline
                          ? null
                          : (_) {
                              if (_canSubmit) submit();
                            },
                      onChanged: (_) {
                        final cleared = fieldErrors.remove(field.id) != null;
                        if (cleared || widget.submitWhenFilled) {
                          setState(() {});
                        }
                      },
                      autofocus: field == widget.fields.first,
                      minLines: field.multiline ? 3 : 1,
                      maxLines: field.multiline ? 8 : 1,
                      style: t.fieldStyle,
                      decoration: decoration,
                      validator: (value) => _validate(field, value),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  String? _validate(RaftFormField field, String? value) {
    final text = field.trim ? value?.trim() ?? '' : value ?? '';
    if (field.required && text.isEmpty) {
      return Localizations.localeOf(context).languageCode == 'zh'
          ? '${raftText(context, field.label)}为必填项。'
          : '${field.label} is required.';
    }
    final problem = field.validator?.call(text);
    return problem == null ? null : raftText(context, problem);
  }

  Widget _codeField(RaftFormField field) => Padding(
    padding: const EdgeInsets.only(bottom: RaftSpace.x4),
    child: FormField<String>(
      validator: (_) => _validate(field, editors[field.id]?.text),
      builder: (state) => RaftField(
        label: raftText(context, field.label),
        hint: field.help,
        error: fieldErrors[field.id] ?? state.errorText,
        child: RaftTextInput(
          fieldKey: ValueKey('field-${field.id}'),
          semanticLabel: raftText(context, field.label),
          controller: editors[field.id],
          enabled: !busy,
          invalid: fieldErrors.containsKey(field.id) || state.hasError,
          autofocus: field == widget.fields.first,
          keyboardType: field.keyboardType,
          autofillHints: field.autofillHints,
          autocorrect: field.autocorrect,
          focusRingFollowsInputModality: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (_canSubmit) submit();
          },
          onChanged: (value) {
            state.didChange(value);
            if (fieldErrors.remove(field.id) != null ||
                widget.submitWhenFilled) {
              setState(() {});
            }
          },
        ),
      ),
    ),
  );

  Widget _form() => Form(
    key: form,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.introduction != null || widget.description != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: widget.introduction ?? Text(widget.description!),
          ),
        for (final field in widget.fields) _field(field),
        if (widget.extra != null)
          ExcludeFocus(
            excluding: busy,
            child: IgnorePointer(ignoring: busy, child: widget.extra!),
          ),
        ?errorWidget,
        if (error != null) RaftErrorBanner(error!),
      ],
    ),
  );

  Widget _commit() => RaftButton(
    label: busy && widget.busyLabel != null
        ? widget.busyLabel!
        : widget.submitLabel,
    uiSize: RaftButtonSize.md,
    busy: busy,
    onPressed: _canSubmit ? submit : null,
    destructive: widget.destructive,
  );

  List<Widget> _actions() {
    return [
      RaftButton(
        label: widget.cancelLabel,
        uiVariant: RaftButtonVariant.ghost,
        uiSize: RaftButtonSize.lg,
        onPressed: busy ? null : () => Navigator.pop(context, false),
      ),
      RaftButton(
        label: busy && widget.busyLabel != null
            ? widget.busyLabel!
            : widget.submitLabel,
        uiSize: RaftButtonSize.lg,
        busy: busy,
        onPressed: _canSubmit ? submit : null,
        destructive: widget.destructive,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: RaftDismissScope(
      child: RaftFormFrame.sheetOf(context)
          ? RaftFormSheet(
              title: raftText(context, widget.title),
              onClose: busy ? null : () => Navigator.pop(context, false),
              body: _form(),
              commit: _commit(),
              footer: OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: RaftSpace.x2,
                overflowSpacing: RaftSpace.x2,
                children: _actions(),
              ),
            )
          : widget.dialogSize != null
          ? RaftDialog(
              title: raftText(context, widget.title),
              size: widget.dialogSize!,
              onClose: () => Navigator.pop(context, false),
              closeEnabled: !busy,
              content: _form(),
              actions: _actions(),
            )
          : RaftDialog.card(
              title: widget.title,
              onClose: () => Navigator.pop(context, false),
              closeEnabled: !busy,
              pinFooterAtLargeText: true,
              footer: Wrap(
                alignment: WrapAlignment.end,
                spacing: RaftDialogSlots.of(context).footer.columnGap ?? 0,
                runSpacing: RaftDialogSlots.of(context).footer.columnGap ?? 0,
                children: _actions(),
              ),
              child: _form(),
            ),
    ),
  );
}
