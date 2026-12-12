import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'design_primitives.dart' show RaftInteractive;
import 'form_controls.dart';
import 'icons.dart';
import 'list_items.dart' show RaftAutoMarginWrap;
import 'localization.dart';
import 'panel_layout.dart';
import 'raft/raft.dart';
import 'recipe_surface.dart';
import 'recipes/button_variants.g.dart';
import 'recipes/recipe_router.dart';
import 'space.dart';
import 'text_scaling.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeStyle;

enum _FeedbackPhase { prompt, editing, submitting, failed, saved }

/// The inline report form for a finished dictation. Its host owns the target
/// and submits a report only from the explicit form action.
class RaftComposerDictationFeedback<T> extends StatefulWidget {
  const RaftComposerDictationFeedback({
    super.key,
    required this.tags,
    required this.onDismiss,
    required this.onSubmit,
  });

  final Map<T, String> tags;
  final VoidCallback onDismiss;
  final Future<bool> Function(List<T> tags, String note, bool consent) onSubmit;

  @override
  State<RaftComposerDictationFeedback<T>> createState() =>
      _RaftComposerDictationFeedbackState<T>();
}

class _RaftComposerDictationFeedbackState<T>
    extends State<RaftComposerDictationFeedback<T>> {
  static const _noteLimit = 300;
  // Text.Sans size=small in the Web feedback strip.
  static const _smallText = RaftTypeStyle(14, 20);
  final _selected = <T>{};
  final _note = TextEditingController();
  _FeedbackPhase _phase = _FeedbackPhase.prompt;
  bool _consent = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_phase == _FeedbackPhase.submitting) return;
    setState(() => _phase = _FeedbackPhase.submitting);
    var saved = false;
    try {
      saved = await widget.onSubmit(_selected.toList(), _note.text, _consent);
    } catch (_) {
      // A refused report keeps the form available for an explicit retry.
    }
    if (!mounted) return;
    setState(
      () => _phase = saved ? _FeedbackPhase.saved : _FeedbackPhase.failed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final tokens = t.recipeTokens;
    final style = resolveRecipeClasses(
      const [
        'rounded-control',
        'border',
        'border-line-hairline',
        'px-2.5',
        'py-1.5',
      ],
      t.recipeStates(),
      tokens,
    ).withCssUsedBorderWidths();
    final submitting = _phase == _FeedbackPhase.submitting;
    final prompt = _phase == _FeedbackPhase.prompt;
    final saved = _phase == _FeedbackPhase.saved;
    final expanded = !prompt && !saved;
    final heading = raftText(
      context,
      prompt
          ? 'How was voice dictation?'
          : saved
          ? 'Thanks for the feedback.'
          : 'Report dictation issue',
    );
    final noteHint = raftText(
      context,
      'Optional details (up to 300 characters)',
    );
    final dismiss = raftText(context, 'Dismiss feedback prompt');
    final consent = raftText(
      context,
      'Include this dictation sample (7-day retention) to help improve accuracy',
    );
    final title = RaftCssText(
      heading,
      style: t.scale(
        _smallText,
        weight: expanded ? FontWeight.w600 : FontWeight.w400,
        color: expanded ? t.ui.foreground : t.ui.foregroundHint,
      ),
    );
    final actions = [
      if (prompt)
        RaftButton(
          label: raftText(context, 'Report issue'),
          size: RaftButtonRecipeSize.xs,
          tone: RaftButtonRecipeVariant.outline,
          focusOnPointer: false,
          onPressed: () => setState(() => _phase = _FeedbackPhase.editing),
        ),
      RaftButton(
        glyph: RaftGlyph.x,
        tooltip: dismiss,
        semanticLabel: dismiss,
        size: RaftButtonRecipeSize.iconXs,
        tone: RaftButtonRecipeVariant.ghost,
        focusOnPointer: false,
        onPressed: widget.onDismiss,
      ),
    ];
    return RaftRecipeBox(
      style: style,
      tokens: tokens,
      declareSurface: true,
      applyText: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: RaftSpace.x2,
        children: [
          if (prompt && RaftScaled.grows(context))
            RaftAutoMarginWrap(
              spacing: RaftSpace.x1,
              runSpacing: RaftSpace.x1,
              children: [title, ...actions],
            )
          else
            Row(
              spacing: RaftSpace.x1,
              children: [
                Expanded(child: title),
                ...actions,
              ],
            ),
          if (expanded) ...[
            Wrap(
              spacing: RaftSpace.x1_5,
              runSpacing: RaftSpace.x1_5,
              children: [
                for (final entry in widget.tags.entries)
                  RaftButton(
                    label: raftText(context, entry.value),
                    size: RaftButtonRecipeSize.xs,
                    tone: _selected.contains(entry.key)
                        ? RaftButtonRecipeVariant.default_
                        : RaftButtonRecipeVariant.outline,
                    toggled: _selected.contains(entry.key),
                    focusOnPointer: false,
                    onPressed: submitting
                        ? null
                        : () => setState(() {
                            if (!_selected.remove(entry.key))
                              _selected.add(entry.key);
                          }),
                  ),
              ],
            ),
            RaftTextInput(
              controller: _note,
              fieldKey: const ValueKey('composer-dictation-feedback-note'),
              hintText: noteHint,
              semanticLabel: noteHint,
              enabled: !submitting,
              inputFormatters: [
                TextInputFormatter.withFunction(
                  (oldValue, newValue) =>
                      newValue.text.length <= _noteLimit ? newValue : oldValue,
                ),
              ],
            ),
            RaftInteractive(
              key: const ValueKey('composer-dictation-feedback-consent'),
              button: false,
              checked: _consent,
              semanticLabel: consent,
              onPressed: submitting
                  ? null
                  : () => setState(() => _consent = !_consent),
              builder: (context, interaction) => RaftRecipeBox(
                style: resolveRecipeClasses(
                  const ['rounded-control', 'focus-visible:shadow-focus'],
                  t.recipeStates(focusVisible: interaction.focusVisible),
                  tokens,
                ),
                tokens: tokens,
                applyText: false,
                child: Row(
                  spacing: RaftSpace.x2,
                  children: [
                    RaftCheckboxIndicator(
                      checked: _consent,
                      disabled: submitting,
                    ),
                    Expanded(
                      child: RaftCssText(
                        consent,
                        style: t.scale(_smallText, color: t.ui.foregroundHint),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_phase == _FeedbackPhase.failed)
              Semantics(
                liveRegion: true,
                child: RaftCssText(
                  raftText(context, "Couldn't send feedback. Try again."),
                  style: t.scale(_smallText, color: t.ui.dangerStrong),
                ),
              ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: RaftSpace.x1_5,
              runSpacing: RaftSpace.x1_5,
              children: [
                RaftButton(
                  label: raftText(context, 'Cancel'),
                  size: RaftButtonRecipeSize.xs,
                  tone: RaftButtonRecipeVariant.ghost,
                  focusOnPointer: false,
                  onPressed: submitting
                      ? null
                      : () => setState(() => _phase = _FeedbackPhase.prompt),
                ),
                RaftButton(
                  label: raftText(
                    context,
                    submitting ? 'Submitting…' : 'Submit',
                  ),
                  size: RaftButtonRecipeSize.xs,
                  tone: RaftButtonRecipeVariant.default_,
                  focusOnPointer: false,
                  onPressed: submitting ? null : _submit,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
