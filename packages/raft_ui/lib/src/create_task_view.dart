import 'overlays/dialog.dart' show RaftDialog;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'form_presentation.dart';

import 'dialog_card.dart';
import 'icons.dart';
import 'error_presentation.dart';
import 'localization.dart';
import 'raft/button.dart';
import 'raft/css_box.dart' show raftControlBorderPx;
import 'form_controls.dart' show RaftField, RaftTextarea;
import 'raft/ui_tokens.dart';
import 'select_field.dart';
import 'task.dart' show raftTaskStatusLabel;
import 'tokens/tokens.dart' show RaftRadius, RaftTypeScale;
import 'recipes/button_variants.g.dart';
import 'space.dart';
import 'theme.dart';

class RaftCreateTaskDialogView extends StatelessWidget {
  const RaftCreateTaskDialogView({
    super.key,
    required this.titles,
    required this.filledCount,
    required this.onClose,
    required this.onSubmit,
    required this.onAddRow,
    required this.onRemoveRow,
    this.error,
    this.submitting = false,
    this.sourceSender,
    this.sourceText,
    this.status,
    this.onStatusChanged,
    this.channelField,
  });

  final Widget? channelField;

  final String? status;
  final ValueChanged<String>? onStatusChanged;

  final List<TextEditingController> titles;

  final int filledCount;
  final VoidCallback onClose, onAddRow;

  final FutureOr<void> Function() onSubmit;
  final ValueChanged<int> onRemoveRow;
  final String? error;
  final bool submitting;

  final String? sourceSender, sourceText;

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16); // form `space-y-4`
    final batch = titles.length > 1;
    return RaftModalBackdrop(
      child: RaftDialog.card(
        key: const ValueKey('create-task-dialog'),
        title: sourceText != null
            ? (batch ? 'Create tasks from message' : 'Create task from message')
            : batch
            ? 'Create tasks'
            : 'Create task',
        onClose: onClose,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (sourceText != null) ...[
              _SourceMessageQuote(
                sender: sourceSender ?? '',
                text: sourceText!,
              ),
              gap,
            ],
            if (error != null) ...[RaftErrorBanner(error!), gap],
            if (channelField != null) ...[channelField!, gap],
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < titles.length; i++)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i == titles.length - 1 ? 0 : 8,
                    ),
                    child: Row(
                      spacing: 4, // gap-1
                      children: [
                        Expanded(
                          child: RaftDialogTextInput(
                            fieldKey: ValueKey('create-task-title-$i'),
                            controller: titles[i],
                            placeholder: raftFormat(context, 'Task {n}', {
                              'n': i + 1,
                            }),
                            autofocus: i == 0,
                            enabled: !submitting,
                            onSubmitted: (_) {
                              if (!submitting) onSubmit();
                            },
                          ),
                        ),
                        if (batch)
                          RaftButton(
                            key: ValueKey('create-task-remove-$i'),
                            uiVariant: RaftButtonVariant.ghost,
                            uiSize: RaftButtonSize.iconSm,
                            glyph: RaftGlyph.trash2,
                            glyphSize: 16,
                            semanticLabel: 'Remove',
                            onPressed: () => onRemoveRow(i),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12), // mt-3
                Align(
                  alignment: Alignment.centerLeft,
                  child: RaftButton(
                    key: const ValueKey('create-task-add-row'),
                    label: 'Add another',
                    glyph: RaftGlyph.plus,
                    glyphSize: 16,
                    iconInlineStart: false,
                    uiVariant: RaftButtonVariant.outline,
                    uiSize: RaftButtonSize.sm,
                    onPressed: onAddRow,
                  ),
                ),
              ],
            ),
            if (status != null) ...[
              gap,
              RaftCreateTaskStatusField(
                status: status!,
                onChanged: submitting ? null : onStatusChanged,
                hint: filledCount > 1
                    ? raftFormat(
                        context,
                        'Status applies to all {count} tasks.',
                        {'count': filledCount},
                      )
                    : null,
              ),
            ],
          ],
        ),
        footer: Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            RaftRecipeButton(
              key: const ValueKey('create-task-cancel'),
              label: 'Cancel',
              variant: RaftButtonRecipeVariant.ghost,
              size: RaftButtonRecipeSize.lg,
              onPressed: raftExplicitClose(context, onClose),
            ),
            RaftRecipeButton(
              key: const ValueKey('create-task-submit'),
              label: submitting
                  ? 'Creating…'
                  : (batch ? filledCount : 1) == 1
                  ? 'Create'
                  : raftFormat(context, 'Create {count} tasks', {
                      'count': filledCount,
                    }),
              variant: RaftButtonRecipeVariant.accent,
              size: RaftButtonRecipeSize.lg,
              disabled: submitting,
              onPressed: onSubmit,
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceMessageQuote extends StatelessWidget {
  const _SourceMessageQuote({required this.sender, required this.text});
  final String sender, text;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    return DecoratedBox(
      key: const ValueKey('create-task-source-message'),
      decoration: BoxDecoration(
        color: ui.layerCard,
        borderRadius: BorderRadius.circular(
          t.size('radius.control', fallback: RaftRadius.control),
        ),
        border: Border.all(
          color: ui.lineHairline,
          width: raftControlBorderPx(context, RaftSpace.hairline),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RaftSpace.x3,
          vertical: RaftSpace.x2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sender,
              style: t.scale(
                RaftTypeScale.footnote,
                weight: FontWeight.w600,
                color: ui.foreground,
              ),
            ),
            Text(
              text,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: t.scale(RaftTypeScale.footnote, color: ui.foregroundMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class RaftCreateTaskChannelField extends StatelessWidget {
  const RaftCreateTaskChannelField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.error,
  });
  final String label;

  final List<({String id, String label})> options;
  final String? value;
  final ValueChanged<String>? onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final text = raftText(context, label);
    return RaftField(
      key: const ValueKey('create-task-channel-field'),
      label: text,
      error: error,
      child: RaftSelectField<String>(
        key: const ValueKey('create-task-channel'),
        label: text,
        value: value,
        invalid: error != null,
        placeholder: raftText(context, 'Choose a channel'),
        items: [
          for (final option in options)
            RaftSelectItem(
              value: option.id,
              label: option.label,
              labelKey: ValueKey('create-task-channel-${option.id}'),
            ),
        ],
        onChanged: onChanged == null
            ? null
            : (next) {
                if (next != null) onChanged!(next);
              },
      ),
    );
  }
}

class RaftCreateTaskStatusField extends StatelessWidget {
  const RaftCreateTaskStatusField({
    super.key,
    required this.status,
    required this.onChanged,
    this.hint,
  });
  final String status;
  final ValueChanged<String>? onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final label = raftText(context, 'Status');
    return RaftField(
      key: const ValueKey('create-task-status-field'),
      label: label,
      hint: hint,
      child: RaftSelectField<String>(
        key: const ValueKey('create-task-status'),
        label: label,
        value: status,
        items: [
          for (final value in const ['backlog', 'todo', 'in_progress'])
            RaftSelectItem(
              value: value,
              label: raftText(context, raftTaskStatusLabel(value)),
              labelKey: ValueKey('create-task-status-$value'),
            ),
        ],
        onChanged: onChanged == null
            ? null
            : (value) {
                if (value != null) onChanged!(value);
              },
      ),
    );
  }
}

class RaftCreateTaskMessageDialogView extends StatelessWidget {
  const RaftCreateTaskMessageDialogView({
    super.key,
    required this.text,
    required this.status,
    required this.onStatusChanged,
    required this.onClose,
    required this.onSubmit,
    required this.canSubmit,
    this.channelLabel,
    this.channelField,
    this.error,
    this.submitting = false,
  });
  final TextEditingController text;
  final String status;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onClose;
  final FutureOr<void> Function() onSubmit;

  final bool canSubmit;

  final String? channelLabel;

  final Widget? channelField;
  final String? error;
  final bool submitting;

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    final t = RaftTokens.of(context);
    final placeholder = raftText(context, 'What needs to be done?');
    return RaftModalBackdrop(
      child: RaftDialog.card(
        key: const ValueKey('create-task-message-dialog'),
        title: 'Create task',
        onClose: onClose,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (channelLabel != null) ...[
              Text(
                raftFormat(context, 'In {channel}', {'channel': channelLabel}),
                key: const ValueKey('create-task-posts-in'),
                style: t.scale(
                  RaftTypeScale.footnote,
                  color: t.ui.foregroundMuted,
                ),
              ),
              gap,
            ],
            if (error != null) ...[RaftErrorBanner(error!), gap],
            if (channelField != null) ...[channelField!, gap],
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                CallbackShortcuts(
                  bindings: {
                    const SingleActivator(
                      LogicalKeyboardKey.enter,
                      control: true,
                    ): () {
                      if (canSubmit && !submitting) onSubmit();
                    },
                    const SingleActivator(
                      LogicalKeyboardKey.enter,
                      meta: true,
                    ): () {
                      if (canSubmit && !submitting) onSubmit();
                    },
                  },
                  child: RaftTextarea(
                    controller: text,
                    fieldKey: const ValueKey('create-task-message'),
                    hintText: placeholder,
                    semanticLabel: placeholder,
                    rows: 4,
                    autofocus: true,
                    enabled: !submitting,
                    growsWithScale: true,
                  ),
                ),
                Text(
                  raftText(
                    context,
                    "The first line is the task's title; the rest is its description.",
                  ),
                  key: const ValueKey('create-task-message-hint'),
                  style: t.scale(
                    RaftTypeScale.footnote,
                    color: t.ui.foregroundMuted,
                  ),
                ),
              ],
            ),
            gap,
            RaftCreateTaskStatusField(
              status: status,
              onChanged: submitting ? null : onStatusChanged,
            ),
          ],
        ),
        footer: Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            RaftButton(
              key: const ValueKey('create-task-cancel'),
              label: 'Cancel',
              uiVariant: RaftButtonVariant.ghost,
              uiSize: RaftButtonSize.lg,
              onPressed: raftExplicitClose(context, onClose),
            ),
            RaftButton(
              key: const ValueKey('create-task-submit'),
              label: submitting ? 'Sending...' : 'Send and create task',
              uiVariant: RaftButtonVariant.accent,
              uiSize: RaftButtonSize.lg,
              disabled: submitting || !canSubmit,
              onPressed: onSubmit,
            ),
          ],
        ),
      ),
    );
  }
}
