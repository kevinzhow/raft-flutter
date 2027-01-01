// Web `#proj-runtime:#99`: "Copy from an agent" beside "+ Add variable" in
// Advanced → Environment Variables (components/agent/CopyEnvVarsFromAgentMenu.tsx
// and copyAgentEnvVars.ts). The host supplies the candidates
// ([RaftEnvVarsCopySource]); this file owns the menu and the merge.
import 'package:flutter/material.dart';

import 'agent_profile.dart' show RaftAvatarSlot, RaftAvatarSlotContext;
import 'combobox_panel.dart';
import 'components.dart' show RaftButton;
import 'design_primitives.dart';
import 'icons.dart';
import 'interaction.dart';
import 'raft/ui_tokens.dart';
import 'localization.dart';
import 'popover_anchor.dart';
import 'recipes/button_variants.g.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;

/// One variable a candidate agent can give.
typedef RaftEnvVarEntry = MapEntry<String, String>;

/// A same-Computer agent whose env vars the viewer may copy.
class RaftEnvVarsCopyCandidate {
  const RaftEnvVarsCopyCandidate({
    required this.id,
    required this.name,
    this.avatarUrl,
    required this.entries,
  });

  /// The agent id (the menu row's id).
  final String id;

  /// `displayName` trimmed, else `name`.
  final String name;
  final String? avatarUrl;

  /// User-defined env vars valid for the target runtime, in order.
  final List<RaftEnvVarEntry> entries;
}

/// What the env-var list needs to offer "Copy from an agent".
class RaftEnvVarsCopySource {
  const RaftEnvVarsCopySource({
    required this.candidates,
    required this.computerName,
    required this.resetKey,
  });

  final List<RaftEnvVarsCopyCandidate> candidates;
  final String computerName;

  /// Changes when the target Computer or runtime changes; a copy status line
  /// from the previous target is dropped.
  final String resetKey;
}

/// The result of appending copied variables to the current ones.
class RaftMergedEnvVars {
  const RaftMergedEnvVars({
    required this.next,
    required this.addedCount,
    required this.keptKeys,
  });

  final List<RaftEnvVarEntry> next;
  final int addedCount;

  /// Current keys (in their own spelling) that already held a copied name.
  final List<String> keptKeys;
}

/// Web `mergeCopiedEnvVars`: append copied variables without overwriting
/// existing keys (case-insensitive). A completely blank placeholder row is
/// removed once something is added, so "+ Add variable" then copy leaves no
/// empty row above the copied ones.
RaftMergedEnvVars mergeRaftCopiedEnvVars(
  List<RaftEnvVarEntry> current,
  List<RaftEnvVarEntry> source,
) {
  final existing = <String, String>{};
  for (final entry in current) {
    final key = entry.key.trim();
    if (key.isEmpty) continue;
    existing.putIfAbsent(key.toUpperCase(), () => key);
  }
  final add = <RaftEnvVarEntry>[];
  final kept = <String>[];
  final seen = <String>{};
  for (final entry in source) {
    final key = entry.key.trim();
    if (key.isEmpty) continue;
    final upper = key.toUpperCase();
    if (!seen.add(upper)) continue;
    final held = existing[upper];
    if (held != null) {
      kept.add(held);
      continue;
    }
    add.add(MapEntry(key, entry.value));
  }
  if (add.isEmpty) {
    return RaftMergedEnvVars(next: [...current], addedCount: 0, keptKeys: kept);
  }
  final base = [
    for (final entry in current)
      if (entry.key.trim().isNotEmpty || entry.value.isNotEmpty) entry,
  ];
  return RaftMergedEnvVars(
    next: [...base, ...add],
    addedCount: add.length,
    keptKeys: kept,
  );
}

/// Web `SEARCHABLE_CANDIDATE_THRESHOLD` (Kirby #proj-runtime:#99): past this
/// many candidates the menu becomes a searchable list.
const int kRaftEnvVarsCopySearchThreshold = 8;

String raftEnvVarsCopySummary(
  BuildContext context,
  RaftEnvVarsCopyCandidate candidate,
) {
  final names = candidate.entries.map((entry) => entry.key.trim()).join(', ');
  return candidate.entries.length == 1
      ? raftFormat(context, '1 variable: {names}', {'names': names})
      : raftFormat(context, '{count} variables: {names}', {
          'count': '${candidate.entries.length}',
          'names': names,
        });
}

/// [text] with the [names] substring in the mono face (Web wraps the variable
/// names in `font-mono`).
Widget raftEnvVarsCopyNamesSpan(
  String text,
  String names, {
  required TextStyle base,
  required TextStyle mono,
  int? maxLines,
}) {
  // The names come last in every catalog sentence (zh and en); lastIndexOf
  // keeps an agent name that happens to contain a variable name unstyled.
  final at = names.isEmpty ? -1 : text.lastIndexOf(names);
  if (at < 0) {
    return Text(
      text,
      style: base,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
  return Text.rich(
    TextSpan(
      style: base,
      children: [
        if (at > 0) TextSpan(text: text.substring(0, at)),
        TextSpan(text: names, style: mono),
        if (at + names.length < text.length)
          TextSpan(text: text.substring(at + names.length)),
      ],
    ),
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
  );
}

Widget _candidateAvatar(RaftEnvVarsCopyCandidate candidate) => RaftAvatarSlot(
  name: candidate.name,
  slot: RaftAvatarSlotContext.compactList,
  sizeOverride: 19,
  avatarUrl: candidate.avatarUrl,
);

class _CandidateLabel extends StatelessWidget {
  const _CandidateLabel({required this.candidate});
  final RaftEnvVarsCopyCandidate candidate;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final base = t.scale(
      RaftTypeScale.footnote,
      color: t.colors['foreground-muted'] ?? t.muted,
    );
    final mono = t.scale(
      RaftTypeScale.footnote,
      mono: true,
      color: t.colors['foreground-muted'] ?? t.muted,
    );
    final names = candidate.entries.map((entry) => entry.key.trim()).join(', ');
    final summary = raftEnvVarsCopySummary(context, candidate);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(candidate.name),
        raftEnvVarsCopyNamesSpan(
          summary,
          names,
          base: base,
          mono: mono,
          maxLines: 2,
        ),
      ],
    );
  }
}

/// The "Copy from an agent" button and its menu (a DropdownMenu up to
/// [kRaftEnvVarsCopySearchThreshold] candidates, a searchable list past it).
/// Renders nothing when there is no candidate on this Computer.
class RaftEnvVarsCopyMenu extends StatefulWidget {
  const RaftEnvVarsCopyMenu({
    super.key,
    required this.source,
    required this.onPick,
    this.enabled = true,
  });

  final RaftEnvVarsCopySource source;
  final ValueChanged<RaftEnvVarsCopyCandidate> onPick;
  final bool enabled;

  @override
  State<RaftEnvVarsCopyMenu> createState() => _RaftEnvVarsCopyMenuState();
}

class _RaftEnvVarsCopyMenuState extends State<RaftEnvVarsCopyMenu> {
  final _menu = MenuController();
  final _anchor = GlobalKey();
  final _trigger = FocusNode();

  @override
  void dispose() {
    _trigger.dispose();
    super.dispose();
  }

  Widget _triggerButton(
    BuildContext context,
    FocusNode? focus,
    VoidCallback? onPressed,
  ) => RaftButton(
    key: const ValueKey('env-vars-copy-from-agent'),
    label: raftText(context, 'Copy from an agent'),
    glyph: RaftGlyph.copy,
    // Web `<Copy size={16}>` inside a ghost `md` button: its base rule sizes
    // an unsized svg at 16px (`size-4`).
    glyphSize: 16,
    tone: RaftButtonRecipeVariant.ghost,
    size: RaftButtonRecipeSize.md,
    focusNode: focus,
    onPressed: widget.enabled ? onPressed : null,
  );

  @override
  Widget build(BuildContext context) {
    final source = widget.source;
    if (source.candidates.isEmpty) return const SizedBox.shrink();
    final heading = raftFormat(context, 'Agents on {computer}', {
      'computer': source.computerName,
    });
    final menuName = raftText(
      context,
      'Copy environment variables from an agent',
    );
    if (source.candidates.length > kRaftEnvVarsCopySearchThreshold) {
      return RaftPopoverAnchor(
        controller: _menu,
        anchorKey: _anchor,
        childFocusNode: _trigger,
        alignRight: true,
        popup: Semantics(
          label: menuName,
          container: true,
          child: RaftComboboxPanel.items(
            key: const ValueKey('env-vars-copy-menu'),
            width: 288,
            label: heading,
            searchPlaceholder: raftText(context, 'Search agents'),
            emptyLabel: raftText(context, 'No matching agents'),
            autofocus: RaftInteraction.of(context).pointer,
            highlightFirst: true,
            highlightFirstOnOpen: false,
            onDismiss: _menu.close,
            onSelected: (id) {
              _menu.close();
              for (final c in source.candidates) {
                if (c.id == id) widget.onPick(c);
              }
            },
            items: [
              for (final c in source.candidates)
                RaftComboboxItem(
                  c.id,
                  c.name,
                  description: raftEnvVarsCopySummary(context, c),
                  leading: _candidateAvatar(c),
                  keywords: c.entries.map((e) => e.key).join(' '),
                ),
            ],
          ),
        ),
        builder: (context, controller, _) => KeyedSubtree(
          key: _anchor,
          child: _triggerButton(context, _trigger, () {
            controller.isOpen ? controller.close() : controller.open();
          }),
        ),
      );
    }
    return RaftDropdownMenu(
      label: raftText(context, 'Copy from an agent'),
      semanticLabel: menuName,
      enabled: widget.enabled,
      width: 288,
      align: RaftDropdownAlign.end,
      sideOffset: 4,
      triggerBuilder: (context, focus, onPressed) =>
          _triggerButton(context, focus, onPressed),
      entries: [
        RaftMenuEntry.heading(heading),
        for (final c in source.candidates)
          RaftMenuEntry(
            // Web reads the row as its name and its summary together.
            label: '${c.name}. ${raftEnvVarsCopySummary(context, c)}',
            leading: _candidateAvatar(c),
            labelChild: _CandidateLabel(candidate: c),
            onPressed: () => widget.onPick(c),
          ),
      ],
    );
  }
}
