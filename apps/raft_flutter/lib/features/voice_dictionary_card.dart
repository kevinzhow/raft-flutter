import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/voice_dictionary_store.dart';
import 'immediate_save.dart';
import 'settings_anchor.dart';

// Web PersonalDictionaryVoiceDictationCard ScrollArea max-h-[216px].
// This bounds only the scrolling terms viewport; rows remain free to grow.
const _termsViewportHeight = 216.0;

/// PersonalDictionaryVoiceDictationCard.tsx: flag-off retains cleanup rights.
class VoiceDictionaryCard extends StatefulWidget {
  const VoiceDictionaryCard({
    super.key,
    required this.store,
    required this.flagEnabled,
  });
  final VoiceDictionaryStore store;
  final bool flagEnabled;
  @override
  State<VoiceDictionaryCard> createState() => _VoiceDictionaryCardState();
}

class _VoiceDictionaryCardState extends State<VoiceDictionaryCard> {
  final draft = TextEditingController();
  late final ImmediateSave<bool> enabledSave = ImmediateSave<bool>(_refresh);
  late final ImmediateSave<bool> autoLearnSave = ImmediateSave<bool>(_refresh);
  int _stateGeneration = 0;
  bool _adding = false;
  final Set<String> _deletingIds = {};
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared on draft edit, successful remove/clear, store swap, and workspace reset.
  String? _addError;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared on the next add, remove, clear, store swap, and workspace reset.
  String? _actionError;
  late int _lastResetCount = widget.store.resetCount;

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_onStoreChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.store.load(force: true));
    });
  }

  @override
  void didUpdateWidget(VoiceDictionaryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.store != oldWidget.store) {
      oldWidget.store.removeListener(_onStoreChanged);
      _resetLocalState();
      _lastResetCount = widget.store.resetCount;
      widget.store.addListener(_onStoreChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(widget.store.load(force: true));
      });
    }
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStoreChanged);
    draft.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  bool _stillCurrent(int gen, VoiceDictionaryStore s, int resetAtStart) =>
      mounted &&
      gen == _stateGeneration &&
      identical(widget.store, s) &&
      s.resetCount == resetAtStart;

  void _resetLocalState() {
    _stateGeneration++;
    draft.clear();
    enabledSave.reset();
    autoLearnSave.reset();
    _adding = false;
    _deletingIds.clear();
    _addError = null;
    _actionError = null;
  }

  void _onStoreChanged() {
    if (widget.store.resetCount != _lastResetCount) {
      _lastResetCount = widget.store.resetCount;
      _resetLocalState();
    }
    _refresh();
  }

  /// Raw English catalog key for [RaftSaveStatus] so live locale changes
  /// re-localize toggle failures without double-translating.
  String _toggleFailureKey(Object error) => switch (error) {
    VoiceDictionaryRefusal(kind: VoiceDictionaryRefusalKind.rateLimited) =>
      'Too many requests. Try again in a moment.',
    VoiceDictionaryRefusal(kind: VoiceDictionaryRefusalKind.disabled) =>
      'The personal dictionary is turned off for now.',
    _ => 'Couldn’t save changes. Try again.',
  };

  Future<void> _toggleEnabled(bool value) async {
    final gen = _stateGeneration;
    final s = widget.store;
    final resetAtStart = s.resetCount;
    await enabledSave.run(value, () async {
      final refusal = await s.update(enabled: value);
      if (refusal != null && _stillCurrent(gen, s, resetAtStart)) {
        throw refusal;
      }
    }, _toggleFailureKey);
  }

  Future<void> _toggleAutoLearn(bool value) async {
    final gen = _stateGeneration;
    final s = widget.store;
    final resetAtStart = s.resetCount;
    await autoLearnSave.run(value, () async {
      final refusal = await s.update(autoLearnEnabled: value);
      if (refusal != null && _stillCurrent(gen, s, resetAtStart)) {
        throw refusal;
      }
    }, _toggleFailureKey);
  }

  Future<void> clear() async {
    final gen = _stateGeneration;
    final s = widget.store;
    final resetAtStart = s.resetCount;
    setState(() => _actionError = null);
    final failure = raftText(context, 'Couldn’t remove this term. Try again.');
    await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        surfaceKey: const ValueKey('voice-dictionary-clear-dialog'),
        title: 'Clear your personal dictionary?',
        message: raftFormat(
          context,
          'This deletes all {count} terms on all your devices. You can’t undo this.',
          {'count': s.entries.length},
        ),
        confirmLabel: 'Clear all terms',
        initialFocusCancel: true,
        confirmVariant: RaftButtonRecipeVariant.danger,
        onConfirm: () async {
          final refusal = await s.clear();
          if (refusal != null) throw RaftUserError(failure);
          if (_stillCurrent(gen, s, resetAtStart)) {
            setState(() {
              _addError = null;
              _actionError = null;
            });
          }
        },
      ),
    );
    s.clearError();
  }

  Future<void> _add() async {
    if (_adding) return;
    final raw = draft.text;
    if (raw.trim().isEmpty) {
      setState(() {
        _actionError = null;
        _addError = raftText(context, 'Enter a term to add.');
      });
      return;
    }
    final gen = _stateGeneration;
    final s = widget.store;
    final limit = s.limits?.maxEntries;
    if (limit != null && !s.containsTerm(raw) && s.entries.length >= limit) {
      setState(() {
        _actionError = null;
        _addError = raftFormat(
          context,
          'Your dictionary is full ({limit} terms). Remove some to add more.',
          {'limit': limit},
        );
      });
      return;
    }
    final resetAtStart = s.resetCount;
    setState(() {
      _adding = true;
      _actionError = null;
      _addError = null;
    });
    final refusal = await s.add(raw);
    if (!_stillCurrent(gen, s, resetAtStart)) return;
    setState(() {
      _adding = false;
      if (refusal != null) {
        _addError = _problem(
          context,
          refusal,
          fallback: 'Couldn’t add this term. Try again.',
        );
      } else {
        draft.clear();
      }
    });
  }

  Future<void> _remove(String id) async {
    if (_deletingIds.contains(id)) return;
    final gen = _stateGeneration;
    final s = widget.store;
    final resetAtStart = s.resetCount;
    setState(() {
      _actionError = null;
      _deletingIds.add(id);
    });
    final refusal = await s.remove(id);
    if (!_stillCurrent(gen, s, resetAtStart)) return;
    setState(() {
      _deletingIds.remove(id);
      if (refusal != null) {
        _actionError = raftText(
          context,
          'Couldn’t remove this term. Try again.',
        );
      } else {
        _addError = null;
      }
    });
  }

  String _problem(
    BuildContext context,
    VoiceDictionaryRefusal e, {
    required String fallback,
  }) => switch (e.kind) {
    VoiceDictionaryRefusalKind.invalidTerm => switch (e.reason) {
      VoiceDictionaryInvalidReason.empty => raftText(
        context,
        'Enter a term to add.',
      ),
      VoiceDictionaryInvalidReason.tooLong => raftFormat(
        context,
        'Terms can be up to {maxChars} characters.',
        {'maxChars': widget.store.limits?.maxTermCodePoints ?? ''},
      ),
      VoiceDictionaryInvalidReason.controlChars => raftText(
        context,
        'Terms can’t include line breaks or control characters.',
      ),
      VoiceDictionaryInvalidReason.forbiddenChars => raftText(
        context,
        'Terms can’t include <, >, `, or commas.',
      ),
      VoiceDictionaryInvalidReason.tooManyWords => raftText(
        context,
        'Terms can be up to 6 words.',
      ),
      _ => raftText(
        context,
        'Enter a word with letters or numbers, not a single letter or symbol.',
      ),
    },
    VoiceDictionaryRefusalKind.full => raftFormat(
      context,
      'Your dictionary is full ({limit} terms). Remove some to add more.',
      {'limit': e.maxEntries ?? widget.store.limits?.maxEntries ?? ''},
    ),
    VoiceDictionaryRefusalKind.rateLimited => raftText(
      context,
      'Too many requests. Try again in a moment.',
    ),
    VoiceDictionaryRefusalKind.disabled => raftText(
      context,
      'The personal dictionary is turned off for now.',
    ),
    _ => raftText(context, fallback),
  };

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final t = RaftTokens.of(context);
    if (!widget.flagEnabled && s.entries.isEmpty) {
      return Text(
        raftText(context, 'The personal dictionary is turned off for now.'),
      );
    }
    final loadingInitial =
        (s.loading || (!s.ready && s.loadError == null)) && s.entries.isEmpty;
    final loadFailed =
        !s.ready && !s.loading && s.loadError != null && s.entries.isEmpty;
    final noteStyle = t.scale(
      RaftTypeScale.footnote,
      color: t.ui.foregroundMuted,
    );
    final dangerStyle = t.scale(
      RaftTypeScale.footnote,
      color: t.colors['danger-strong'] ?? t.strong,
    );
    return RaftSettingsAnchor(
      id: 'voice-dictation-personal-dictionary',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x3,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x1,
            children: [
              const RaftSettingsSectionHeader(label: 'Personal dictionary'),
              Text(
                raftText(
                  context,
                  widget.flagEnabled
                      ? 'Add names, projects and terms you say often, and dictation will get them right.'
                      : 'The personal dictionary is turned off for now. You can still remove saved terms.',
                ),
                style: noteStyle,
              ),
            ],
          ),
          RaftSettingsRowGroup(
            rows: [
              if (widget.flagEnabled) ...[
                RaftSettingsRowSpec(
                  title: 'Use personal dictionary',
                  wrapNarrow: false,
                  status: enabledSave.state.failure == null
                      ? null
                      : RaftSaveStatus(
                          enabledSave.state.failure!,
                          key: const ValueKey(
                            'voice-dictation-dictionary-enabled-status',
                          ),
                        ),
                  control: RaftSwitch(
                    key: const ValueKey(
                      'voice-dictation-dictionary-enabled-switch',
                    ),
                    value: enabledSave.pending ?? s.settings?.enabled ?? false,
                    onChanged:
                        loadingInitial || !s.ready || enabledSave.state.saving
                        ? null
                        : _toggleEnabled,
                  ),
                ),
                RaftSettingsRowSpec(
                  title: 'Learn automatically',
                  description: 'Gets more accurate the more you use it.',
                  wrapNarrow: false,
                  status: autoLearnSave.state.failure == null
                      ? null
                      : RaftSaveStatus(
                          autoLearnSave.state.failure!,
                          key: const ValueKey(
                            'voice-dictation-dictionary-autolearn-status',
                          ),
                        ),
                  control: RaftSwitch(
                    key: const ValueKey(
                      'voice-dictation-dictionary-autolearn-switch',
                    ),
                    value:
                        autoLearnSave.pending ??
                        s.settings?.autoLearnEnabled ??
                        false,
                    onChanged:
                        loadingInitial || !s.ready || autoLearnSave.state.saving
                        ? null
                        : _toggleAutoLearn,
                  ),
                ),
              ],
              RaftSettingsRowSpec(
                body: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: RaftSpace.x2,
                      runSpacing: RaftSpace.x1,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: RaftSpace.x2,
                          runSpacing: RaftSpace.x1,
                          children: [
                            const RaftListRowTitle('Saved terms'),
                            if (s.limits != null)
                              Text(
                                raftFormat(context, '{count} / {limit}', {
                                  'count': s.entries.length,
                                  'limit': s.limits!.maxEntries,
                                }),
                                key: const ValueKey(
                                  'voice-dictation-dictionary-count',
                                ),
                                style: noteStyle.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        if (s.entries.isNotEmpty)
                          RaftButton(
                            key: const ValueKey(
                              'voice-dictation-dictionary-clear-button',
                            ),
                            label: 'Clear dictionary',
                            uiVariant: RaftButtonVariant.ghost,
                            uiSize: RaftButtonSize.sm,
                            onPressed: clear,
                          ),
                      ],
                    ),
                  ),
                  if (widget.flagEnabled)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: RaftSpace.x1_5,
                      children: [
                        Row(
                          spacing: RaftSpace.x2,
                          children: [
                            Expanded(
                              child: RaftTextInput(
                                controller: draft,
                                enabled: !_adding,
                                invalid: _addError != null,
                                semanticLabel: raftText(context, 'Add a term'),
                                hintText: 'Name, project or term',
                                onChanged: (_) {
                                  s.clearError();
                                  if (_addError != null) {
                                    setState(() => _addError = null);
                                  } else {
                                    setState(() {});
                                  }
                                },
                                onSubmitted: (_) {
                                  if (!loadingInitial &&
                                      s.ready &&
                                      !_adding &&
                                      draft.text.trim().isNotEmpty) {
                                    unawaited(_add());
                                  }
                                },
                              ),
                            ),
                            RaftButton(
                              key: const ValueKey(
                                'voice-dictation-dictionary-add-button',
                              ),
                              label: 'Add',
                              uiVariant: RaftButtonVariant.outline,
                              uiSize: RaftButtonSize.md,
                              leading: _adding
                                  ? const RaftSpinner(
                                      recipeSize: RaftSpinnerRecipeSize.xs,
                                    )
                                  : null,
                              onPressed:
                                  loadingInitial ||
                                      !s.ready ||
                                      _adding ||
                                      draft.text.trim().isEmpty
                                  ? null
                                  : _add,
                            ),
                          ],
                        ),
                        if (_addError case final err?)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              err,
                              key: const ValueKey(
                                'voice-dictation-dictionary-add-error',
                              ),
                              style: dangerStyle,
                            ),
                          ),
                      ],
                    ),
                  if (_actionError case final err?)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        err,
                        key: const ValueKey(
                          'voice-dictation-dictionary-action-error',
                        ),
                        style: dangerStyle,
                      ),
                    ),
                  if (loadingInitial)
                    Text(raftText(context, 'Loading…'), style: noteStyle)
                  else if (s.entries.isEmpty)
                    Text(raftText(context, 'No terms yet.'), style: noteStyle)
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxHeight: _termsViewportHeight,
                      ),
                      child: SingleChildScrollView(
                        child: Wrap(
                          key: const ValueKey(
                            'voice-dictation-dictionary-list',
                          ),
                          spacing: RaftSpace.x1_5,
                          runSpacing: RaftSpace.x1_5,
                          children: [
                            for (final e in s.entries)
                              RaftBadge(
                                key: ValueKey(
                                  'voice-dictation-dictionary-chip-${e.id}',
                                ),
                                label: e.term,
                                appearance: RaftBadgeRecipeAppearance.outline,
                                variant: RaftBadgeRecipeVariant.default_,
                                wrap: true,
                                trailing: RaftButton(
                                  key: ValueKey(
                                    'voice-dictation-dictionary-remove-${e.id}',
                                  ),
                                  glyph: RaftGlyph.x,
                                  uiVariant: RaftButtonVariant.ghost,
                                  uiSize: RaftButtonSize.iconXs,
                                  semanticLabel: raftFormat(
                                    context,
                                    'Remove {term}',
                                    {'term': e.term},
                                  ),
                                  onPressed: _deletingIds.contains(e.id)
                                      ? null
                                      : () => unawaited(_remove(e.id)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (loadFailed)
            RaftBanner(
              key: const ValueKey('voice-dictation-dictionary-load-error'),
              status: RaftBannerRecipeStatus.warning,
              size: RaftBannerRecipeSize.sm,
              glyph: RaftGlyph.alertTriangle,
              description: 'Couldn’t load your personal dictionary. Try again.',
              action: RaftButton(
                key: const ValueKey('voice-dictation-dictionary-retry-button'),
                label: raftTextKeyed(
                  context,
                  'Retry',
                  'settings.voiceDictation.dictionary.retryAction',
                  simplifiedChinese: '重试',
                ),
                uiVariant: RaftButtonVariant.outline,
                uiSize: RaftButtonSize.md,
                onPressed: () => unawaited(s.load(force: true)),
              ),
            ),
        ],
      ),
    );
  }
}
