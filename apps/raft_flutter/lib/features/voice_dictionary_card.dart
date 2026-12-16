import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/voice_dictionary_store.dart';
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
  bool busy = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.store.load(force: true));
    });
  }

  @override
  void dispose() {
    draft.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    setState(() => busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> clear() async {
    final failure = raftText(context, 'Couldn’t remove this term. Try again.');
    await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        surfaceKey: const ValueKey('voice-dictionary-clear-dialog'),
        title: 'Clear your personal dictionary?',
        message: raftFormat(
          context,
          'This deletes all {count} terms on all your devices. You can’t undo this.',
          {'count': widget.store.entries.length},
        ),
        confirmLabel: 'Clear all terms',
        initialFocusCancel: true,
        confirmVariant: RaftButtonRecipeVariant.danger,
        onConfirm: () async {
          await widget.store.clear();
          if (widget.store.error != null) {
            throw RaftUserError(failure);
          }
        },
      ),
    );
    widget.store.clearError();
  }

  Future<void> add() => run(() async {
    if (draft.text.trim().isEmpty) return;
    await widget.store.add(draft.text);
    if (mounted && widget.store.error == null) {
      draft.clear();
      setState(() {});
    }
  });

  String problem(
    BuildContext context,
    VoiceDictionaryRefusal e,
  ) => switch (e.kind) {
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
    _ => raftText(context, 'Couldn’t save changes. Try again.'),
  };
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final s = widget.store;
      if (!widget.flagEnabled && s.entries.isEmpty) {
        return RaftSettingsAnchor(
          id: 'voice-dictation-personal-dictionary',
          child: Text(
            raftText(context, 'The personal dictionary is turned off for now.'),
          ),
        );
      }
      final disabled = busy || !s.ready;
      return RaftSettingsAnchor(
        id: 'voice-dictation-personal-dictionary',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const RaftSettingsSectionHeader(label: 'Personal dictionary'),
            Text(
              raftText(
                context,
                widget.flagEnabled
                    ? 'Add names, projects and terms you say often, and dictation will get them right.'
                    : 'The personal dictionary is turned off for now. You can still remove saved terms.',
              ),
            ),
            RaftSettingsRowGroup(
              rows: [
                if (widget.flagEnabled) ...[
                  RaftSettingsRowSpec(
                    title: 'Use personal dictionary',
                    control: RaftSwitch(
                      value: s.settings?.enabled ?? false,
                      onChanged: disabled
                          ? null
                          : (value) => run(() => s.update(enabled: value)),
                    ),
                  ),
                  RaftSettingsRowSpec(
                    title: 'Learn automatically',
                    description: 'Gets more accurate the more you use it.',
                    control: RaftSwitch(
                      value: s.settings?.autoLearnEnabled ?? false,
                      onChanged: disabled
                          ? null
                          : (value) =>
                                run(() => s.update(autoLearnEnabled: value)),
                    ),
                  ),
                ],
                RaftSettingsRowSpec(
                  title: 'Saved terms',
                  body: [
                    if (s.limits != null)
                      Text(
                        raftFormat(context, '{count} / {limit}', {
                          'count': s.entries.length,
                          'limit': s.limits!.maxEntries,
                        }),
                      ),
                    if (widget.flagEnabled) ...[
                      RaftTextInput(
                        controller: draft,
                        semanticLabel: raftText(context, 'Add a term'),
                        hintText: 'Name, project or term',
                        onChanged: (_) {
                          s.clearError();
                          setState(() {});
                        },
                        onSubmitted: (_) {
                          if (!disabled && draft.text.trim().isNotEmpty) {
                            unawaited(add());
                          }
                        },
                      ),
                      RaftButton(
                        label: 'Add',
                        onPressed: disabled || draft.text.trim().isEmpty
                            ? null
                            : add,
                      ),
                    ],
                    if (s.loading) Text(raftText(context, 'Loading…')),
                    if (s.ready && s.entries.isEmpty)
                      Text(raftText(context, 'No terms yet.')),
                    if (s.entries.isNotEmpty)
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxHeight: _termsViewportHeight,
                        ),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: s.entries.length,
                          itemBuilder: (context, i) {
                            final e = s.entries[i];
                            return Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(e.term),
                                RaftButton(
                                  label: raftFormat(context, 'Remove {term}', {
                                    'term': e.term,
                                  }),
                                  onPressed: busy
                                      ? null
                                      : () => run(() => s.remove(e.id)),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    if (s.entries.isNotEmpty)
                      RaftButton(
                        label: 'Clear dictionary',
                        onPressed: busy ? null : clear,
                      ),
                    if (s.error != null)
                      Text(
                        !s.ready
                            ? raftText(
                                context,
                                'Couldn’t load your personal dictionary. Try again.',
                              )
                            : problem(context, s.error!),
                      ),
                    if (!s.ready && !s.loading)
                      RaftButton(
                        label: 'Retry',
                        onPressed: () => s.load(force: true),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
