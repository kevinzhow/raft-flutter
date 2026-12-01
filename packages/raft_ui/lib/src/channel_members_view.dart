import 'card.dart' show RaftCard;
import 'interaction.dart';
import 'hover_region.dart';

import 'package:flutter/material.dart';

import 'banner.dart';
import 'create_channel_view.dart';
import 'recipe_surface.dart';
import 'recipes/recipe_router.dart' show resolveRecipeClasses;
import 'design_primitives.dart';
import 'dialog_card.dart';
import 'icons.dart';
import 'indicators.dart';
import 'inline_badge_editor.dart' show RaftTouchTargetExpander;
import 'joint_server_badges.dart';
import 'localization.dart';
import 'recipe_min_height.dart' show RaftMinHeightBox;
import 'recipes/button_variants.g.dart';
import 'system_inset.dart';
import 'text_scaling.dart' show RaftScaled;
import 'status_bar.dart';
import 'error_presentation.dart' show RaftErrorBanner;
import 'theme.dart';
import 'tooltip.dart';

class RaftMembersTrigger extends StatelessWidget {
  const RaftMembersTrigger({super.key, required this.count, this.onPressed});
  final int? count;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final n = count;
    return RaftRecipeButton(
      size: RaftButtonRecipeSize.sm,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      gap: 4,
      tooltip: raftText(context, 'Members'),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          const RaftIcon(RaftGlyph.users, size: 14),
          n == null
              ? const RaftSpinner(size: 12)
              : Text(
                  n > 99 ? '99+' : '$n',
                  style: TextStyle(
                    fontFamily: t.monoFont,
                    fontSize: 11,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ],
      ),
    );
  }
}

@immutable
class RaftMemberRowData {
  const RaftMemberRowData({
    required this.label,
    required this.avatar,
    this.onRemove,
    this.secondary,
    this.secondaryMono = false,
    this.searchText,
    this.badge,
    this.roleLabel,
    this.guest = false,
    this.human = false,
    this.onTap,
    this.roleActionLabel,
    this.roleActionSemantics,
    this.onRoleAction,
    this.roleActionDisabled = false,
    this.serverBadges = const [],
    this.testId,
  });
  final String label;
  final String? searchText;

  final List<String> serverBadges;

  final String? testId;
  final Widget avatar;
  final Widget? badge;
  final VoidCallback? onRemove;

  final VoidCallback? onTap;

  final String? roleActionLabel, roleActionSemantics;
  final VoidCallback? onRoleAction;
  final bool roleActionDisabled;

  final String? secondary;
  final bool secondaryMono;

  final String? roleLabel;
  final bool guest;

  final bool human;
}

class RaftChannelMembersModal extends StatelessWidget {
  const RaftChannelMembersModal({
    super.key,
    required this.onClose,
    required this.search,
    required this.channelName,
    this.addView = false,
    this.loading = false,
    this.adding = false,
    this.error,
    this.humans = const [],
    this.agents = const [],
    this.onAdd,
    this.onBack,
    this.hasCandidates = false,
    this.candidateAgents = const [],
    this.candidateHumans = const [],
    this.matchedCandidateKeys,
    this.chips = const [],
    this.failedChoices = const {},
    required this.isChecked,
    required this.onToggle,
    this.canCreateAgent = false,
    this.onCreateAgent,
    this.createAgentName,
    this.joinFailedAgent,
    this.onRetryJoin,
    this.retryingJoin = false,
    this.onConfirm,
    this.page = false,
    this.afterRoster,
  });
  final Widget? afterRoster;
  final VoidCallback onClose;
  final TextEditingController search;
  final String channelName;
  final bool addView, loading, adding, hasCandidates, canCreateAgent;

  final VoidCallback? onCreateAgent;

  final String? createAgentName;

  final String? joinFailedAgent;
  final VoidCallback? onRetryJoin;
  final bool retryingJoin;
  final String? error;
  final List<RaftMemberRowData> humans, agents;

  final VoidCallback? onAdd;
  final VoidCallback? onBack;
  final List<RaftPickerItem> candidateAgents, candidateHumans;
  final List<String>? matchedCandidateKeys;

  final List<(String, String)> chips;
  final Set<String> failedChoices;
  final bool Function(String key) isChecked;
  final ValueChanged<String> onToggle;
  final VoidCallback? onConfirm;
  final bool page;

  @override
  Widget build(BuildContext context) {
    if (page) return _MembersPage(modal: this);
    final t = RaftTokens.of(context);
    final total = humans.length + agents.length;
    RaftRecipeButton headerAction({
      required String key,
      required RaftGlyph glyph,
      required String tooltip,
      bool disabled = false,
      VoidCallback? onPressed,
    }) => RaftRecipeButton(
      key: ValueKey(key),
      glyph: glyph,
      variant: RaftButtonRecipeVariant.outline,
      size: RaftButtonRecipeSize.sm,
      padding: const EdgeInsets.all(4),
      tooltip: raftText(context, tooltip),
      disabled: disabled,
      onPressed: onPressed,
    );
    final header = Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          if (addView) ...[
            headerAction(
              key: 'add-member-back',
              glyph: RaftGlyph.arrowLeft,
              tooltip: 'Back to Members',
              onPressed: onBack,
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              addView
                  ? raftText(context, 'Add member')
                  : loading
                  ? raftText(context, 'Members')
                  : '${raftText(context, 'Members')} ($total)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: raftCssTextStyle(
                family: t.headingFont,
                step: RaftTextSteps.lg,
                weight: FontWeight.w700,
                color: t.strong,
              ),
            ),
          ),
          if (!addView && !loading && onAdd != null) ...[
            headerAction(
              key: 'add-member-open',
              glyph: RaftGlyph.plus,
              tooltip: 'Add member',
              disabled: !hasCandidates,
              onPressed: onAdd,
            ),
            const SizedBox(width: 6),
          ],
          RaftCloseButton(
            onPressed: onClose,
            tooltip: 'Close Channel Settings',
          ),
        ],
      ),
    );
    return RaftModalBackdrop(
      child: RaftCard(
        dialog: true,
        maxWidth: 384,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            if (error case final err?) ...[
              RaftErrorBanner(err),
              const SizedBox(height: 12),
            ],
            if (addView) ..._addView(context, t) else _roster(context, t),
            if (addView) ?afterRoster,
          ],
        ),
      ),
    );
  }

  Widget _roster(BuildContext context, RaftTokens t) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: RaftSpinner()),
      );
    }
    final eyebrowFill = t.colors['fill-muted'];
    List<Widget> section(String title, List<RaftMemberRowData> list) => [
      if (list.isNotEmpty) ...[
        RaftDialogSectionEyebrow(
          title,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          background: eyebrowFill,
        ),
        for (final (i, member) in list.indexed)
          _MemberPageRow(row: member, topRule: i > 0),
      ],
    ];
    return RaftCard(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 288),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...section('Humans', humans),
              ...section('Agents', agents),
              ?afterRoster,
              if (humans.isEmpty && agents.isEmpty)
                _rosterNote(t, raftText(context, 'No members')),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _addView(
    BuildContext context,
    RaftTokens t, {
    bool fill = false,
  }) {
    final list = RaftMemberPickerContent(
      search: search,
      agents: candidateAgents,
      humans: candidateHumans,
      hasCandidates: hasCandidates,
      matchedKeys: matchedCandidateKeys,
      isSelected: isChecked,
      onToggle: adding ? null : onToggle,
      fill: fill,
      showDescriptions: true,
      rowKeyPrefix: 'add-candidate-',
      searchPlaceholder: 'Name',
      emptyLabel: 'All members added',
      footer: _createAgentEntry(context, t),
    );
    return [
      if (joinFailedAgent case final failedAgent?) ...[
        RaftBanner(
          key: const ValueKey('add-member-create-agent-join-failed'),
          status: RaftBannerRecipeStatus.warning,
          title: raftFormat(
            context,
            'Agent “{name}” was created but could not join {channel}',
            {'name': failedAgent, 'channel': '#$channelName'},
          ),
          description: raftText(
            context,
            'It already exists on this server — do not create another one with the same name. Retry joining instead.',
          ),
          footer: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: RaftRecipeButton(
                key: const ValueKey('add-member-create-agent-retry-join'),
                label: 'Retry joining this channel',
                variant: RaftButtonRecipeVariant.outline,
                size: RaftButtonRecipeSize.sm,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                textStep: RaftTextSteps.sm,
                disabled: retryingJoin || adding,
                onPressed: onRetryJoin,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (chips.isNotEmpty) ...[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (key, label) in chips)
              _selectedChip(
                context,
                label: label,
                failed: failedChoices.contains(key),
                onRemove: adding ? null : () => onToggle(key),
              ),
          ],
        ),
        const SizedBox(height: 12),
      ],
      if (fill) Expanded(child: list) else list,
      const SizedBox(height: 16),
      RaftRecipeButton(
        key: const ValueKey('add-member-confirm'),
        label: adding
            ? 'Adding…'
            : raftFormat(context, 'Add Selected ({count})', {
                'count': chips.length,
              }),
        glyph: RaftGlyph.plus,
        glyphSize: 14,
        variant: RaftButtonRecipeVariant.primary,
        expand: true,
        gap: 6,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        textStep: RaftTextSteps.sm,
        disabled: adding || chips.isEmpty,
        onPressed: onConfirm,
      ),
    ];
  }

  Widget _createAgentEntry(BuildContext context, RaftTokens t) {
    final ink = t.strong;
    final hint = t.colors['foreground-muted'];
    final promoted = createAgentName != null && createAgentName!.isNotEmpty;
    final titleText = promoted
        ? raftFormat(context, 'Create agent “{name}”', {
            'name': createAgentName,
          })
        : raftText(context, 'Create Agent');
    TextStyle heading(
      (double, double) step,
      Color? color, [
      FontWeight weight = FontWeight.w400,
    ]) => raftCssTextStyle(
      family: t.headingFont,
      step: step,
      weight: weight,
      color: color,
    );
    Widget plus(Color color) => SizedBox.square(
      dimension: 24,
      child: CustomPaint(
        painter: _DashedBoxPainter(color: color, width: 1.5),
        child: Center(child: RaftIcon(RaftGlyph.plus, size: 14, color: color)),
      ),
    );
    if (!canCreateAgent) {
      final disabledFg = t.colors['foreground-disabled']!;
      return Container(
        key: const ValueKey('add-member-create-agent-entry-disabled'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        color: t.panel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Row(
              spacing: 10,
              children: [
                plus(disabledFg),
                Text(
                  raftText(context, 'Create Agent'),
                  style: heading(RaftTextSteps.sm, disabledFg, FontWeight.w700),
                ),
              ],
            ),
            Text(
              raftText(
                context,
                'You can add members here, but creating Agents on this server needs an owner or admin. Ask one to grant the permission, or have them create the Agent so you can add it.',
              ),
              style: heading(RaftTextSteps.xs, hint),
            ),
          ],
        ),
      );
    }
    return RaftInteractive(
      onPressed: !adding ? onCreateAgent : null,
      semanticLabel: titleText,
      builder: (context, st) => Opacity(
        opacity: !adding ? 1 : .5,
        child: Container(
          key: const ValueKey('add-member-create-agent-entry'),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          color: promoted
              ? t.colors['primary-soft']
              : st.hovered
              ? t.colors['fill-pressed']
              : t.panel,
          child: Row(
            spacing: 10,
            children: [
              plus(promoted ? ink : (hint ?? ink)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titleText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: heading(RaftTextSteps.sm, ink, FontWeight.w700),
                    ),
                    Text(
                      raftFormat(
                        context,
                        'Joins {channel} automatically after creation',
                        {'channel': '#$channelName'},
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: heading(RaftTextSteps.xs, hint),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

TextStyle _rosterNoteStyle(RaftTokens t) => raftCssTextStyle(
  family: t.monoFont,
  step: RaftTextSteps.sm,
  color: t.colors['foreground-muted'],
);

Widget _rosterNote(RaftTokens t, String text) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
  child: Text(text, textAlign: TextAlign.center, style: _rosterNoteStyle(t)),
);

Widget _selectedChip(
  BuildContext context, {
  required String label,
  required bool failed,
  required VoidCallback? onRemove,
}) => RaftBadge(
  label: label,
  appearance: RaftBadgeRecipeAppearance.soft,
  variant: failed
      ? RaftBadgeRecipeVariant.warning
      : RaftBadgeRecipeVariant.default_,
  trailing: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (failed) ...[
        const RaftIcon(RaftGlyph.triangleAlert, size: 12),
        const SizedBox(width: 4),
        Text(
          raftText(context, 'Failed to add'),
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
      RaftRecipeButton(
        tooltip: raftFormat(context, 'Deselect {name}', {'name': label}),
        glyph: RaftGlyph.x,
        glyphSize: 14,
        variant: RaftButtonRecipeVariant.ghost,
        size: RaftButtonRecipeSize.iconXs,
        onPressed: onRemove,
      ),
    ],
  ),
);

class _DashedBoxPainter extends CustomPainter {
  _DashedBoxPainter({required this.color, required this.width});
  final Color color;
  final double width;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..style = PaintingStyle.stroke;
    final dash = width * 2;
    final inset = width / 2;
    void edge(Offset a, Offset b) {
      final length = (b - a).distance;
      final dir = (b - a) / length;
      for (double d = 0; d < length; d += dash * 2) {
        canvas.drawLine(
          a + dir * d,
          a + dir * (d + dash).clamp(0, length),
          paint,
        );
      }
    }

    final r = Rect.fromLTWH(
      inset,
      inset,
      size.width - width,
      size.height - width,
    );
    edge(r.topLeft, r.topRight);
    edge(r.topRight, r.bottomRight);
    edge(r.bottomRight, r.bottomLeft);
    edge(r.bottomLeft, r.topLeft);
  }

  @override
  bool shouldRepaint(_DashedBoxPainter old) =>
      old.color != color || old.width != width;
}

class _MembersPage extends StatefulWidget {
  const _MembersPage({required this.modal});
  final RaftChannelMembersModal modal;
  @override
  State<_MembersPage> createState() => _MembersPageState();
}

class _MembersPageState extends State<_MembersPage> {
  final rosterSearch = TextEditingController();

  @override
  void initState() {
    super.initState();
    rosterSearch.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    rosterSearch.dispose();
    super.dispose();
  }

  RaftChannelMembersModal get m => widget.modal;

  Widget _header(BuildContext context, RaftTokens t, int total) {
    final back = RaftTouchTargetExpander(
      minSize: const Size.square(RaftMetrics.touchTarget),
      child: RaftRecipeButton(
        key: m.addView
            ? const ValueKey('add-member-back')
            : const ValueKey('member-page-back'),
        glyph: RaftGlyph.arrowLeft,
        glyphSize: 16,
        variant: RaftButtonRecipeVariant.outline,
        size: RaftButtonRecipeSize.iconSm,
        tooltip: raftText(context, m.addView ? 'Back to Members' : 'Back'),
        onPressed: m.addView ? m.onBack : m.onClose,
      ),
    );
    final headerColor = t.colors['layer-member-header']!;
    return RaftStatusBarSource(
      color: headerColor,
      child: Container(
        height: RaftMetrics.brutalPanelHeader,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: headerColor,
          border: Border(
            bottom: BorderSide(color: t.colors['line-muted']!, width: 1),
          ),
        ),
        child: Row(
          spacing: 8,
          children: [
            back,
            Flexible(
              child: Semantics(
                header: true,
                child: Text(
                  m.addView
                      ? raftText(context, 'Add member')
                      : raftText(context, 'Members'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: raftCssTextStyle(
                    family: t.bodyFont,
                    step: RaftTextSteps.base,
                    weight: FontWeight.w700,
                    color: t.strong,
                  ),
                ),
              ),
            ),
            if (!m.addView)
              m.loading
                  ? const RaftSpinner(size: 14)
                  : RaftBadge(
                      key: const ValueKey('member-page-count'),
                      label: '$total',
                      appearance: RaftBadgeRecipeAppearance.soft,
                      variant: RaftBadgeRecipeVariant.muted,
                      fontFamily: t.monoFont,
                    ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final total = m.humans.length + m.agents.length;
    final paper = t.panel;
    final inset = raftBottomInset(context);
    return RaftNavigationBarStyle(
      background: paper,
      child: Material(
        color: paper,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: t.strong),
          child: Column(
            key: const ValueKey('member-page'),
            children: [
              _header(context, t, total),
              Expanded(
                child: m.addView
                    ? Padding(
                        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + inset),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (m.error != null) ...[
                              RaftErrorBanner(m.error!),
                              const SizedBox(height: 12),
                            ],
                            ...m._addView(context, t, fill: true),
                          ],
                        ),
                      )
                    : _roster(context, t, inset),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roster(BuildContext context, RaftTokens t, double bottomInset) {
    final query = rosterSearch.text.trim().toLowerCase();
    List<RaftMemberRowData> filter(List<RaftMemberRowData> list) =>
        query.isEmpty
        ? list
        : [
            for (final r in list)
              if ((r.searchText ?? r.label).toLowerCase().contains(query)) r,
          ];
    final humans = filter(m.humans);
    final agents = filter(m.agents);
    final total = m.humans.length + m.agents.length;
    final rule = BorderSide(color: t.colors['line-muted']!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (m.error case final err?)
          Padding(
            padding: const EdgeInsets.all(12),
            child: RaftErrorBanner(err),
          ),
        Container(
          key: const ValueKey('member-page-search'),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(border: Border(bottom: rule)),
          child: RaftDialogTextInput(
            controller: rosterSearch,
            placeholder: 'Search members…',
            leadingGlyph: RaftGlyph.search,
            enabled: !m.loading,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: !m.loading && m.onAdd != null ? 0 : bottomInset,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (m.loading)
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 128),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 8,
                        children: [
                          const RaftSpinner(size: 14),
                          Text(
                            raftText(context, 'Loading members…'),
                            style: _rosterNoteStyle(t),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  if (humans.isNotEmpty)
                    _MemberSection(
                      key: const ValueKey('member-page-section-humans'),
                      label: raftText(context, 'Humans'),
                      count: humans.length,
                      rows: humans,
                    ),
                  if (agents.isNotEmpty)
                    _MemberSection(
                      key: const ValueKey('member-page-section-agents'),
                      label: raftText(context, 'Agents'),
                      count: agents.length,
                      rows: agents,
                    ),
                ],
                ?m.afterRoster,
                if (!m.loading && total == 0)
                  _rosterNote(t, raftText(context, 'No members'))
                else if (!m.loading && humans.isEmpty && agents.isEmpty)
                  _rosterNote(
                    t,
                    raftFormat(context, 'No members match "{query}"', {
                      'query': rosterSearch.text.trim(),
                    }),
                  ),
              ],
            ),
          ),
        ),
        if (!m.loading && m.onAdd != null)
          Container(
            padding: EdgeInsets.fromLTRB(12, 12, 12, 12 + bottomInset),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: t.colors['line-muted']!, width: 2),
              ),
            ),
            child: RaftRecipeButton(
              key: const ValueKey('add-member-open'),
              label: raftText(context, 'Add member'),
              glyph: RaftGlyph.plus,
              glyphSize: 14,
              variant: RaftButtonRecipeVariant.outline,
              size: RaftButtonRecipeSize.md,
              expand: true,
              gap: 6,
              fontWeight: FontWeight.w700,
              disabled: !m.hasCandidates,
              onPressed: m.onAdd,
            ),
          ),
      ],
    );
  }
}

class _MemberSection extends StatefulWidget {
  const _MemberSection({
    super.key,
    required this.label,
    required this.count,
    required this.rows,
  });
  final String label;
  final int count;
  final List<RaftMemberRowData> rows;
  @override
  State<_MemberSection> createState() => _MemberSectionState();
}

class _MemberSectionState extends State<_MemberSection> {
  bool open = true;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final fg = t.colors['foreground-icon']!;
    TextStyle labelStyle(String family) => raftCssTextStyle(
      family: family,
      step: RaftTextSteps.xs,
      weight: FontWeight.w500,
      color: fg,
    );
    final reduce = MediaQuery.disableAnimationsOf(context);
    final grows = RaftScaled.grows(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: RaftMinHeightBox(
            height: 32,
            child: RaftHoverRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => open = !open),
                child: Semantics(
                  button: true,
                  expanded: open,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: t.border),
                    child: Row(
                      children: [
                        SizedBox.square(
                          dimension: 18,
                          child: Center(
                            child: Opacity(
                              opacity: .55,
                              child: AnimatedRotation(
                                turns: open ? .25 : 0,
                                duration: reduce
                                    ? Duration.zero
                                    : const Duration(milliseconds: 150),
                                child: RaftIcon(
                                  RaftGlyph.chevronRight,
                                  size: 12,
                                  color: fg,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            widget.label,
                            maxLines: grows ? null : 1,
                            overflow: grows
                                ? TextOverflow.clip
                                : TextOverflow.ellipsis,
                            style: labelStyle(t.headingFont)
                                .copyWith(letterSpacing: 0),
                          ),
                        ),
                        Text(
                          '· ${widget.count}',
                          style: labelStyle(t.bodyFont),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (open)
          for (final (i, row) in widget.rows.indexed)
            _MemberPageRow(row: row, topRule: i > 0),
      ],
    );
  }
}

class _MemberPageRow extends StatefulWidget {
  const _MemberPageRow({required this.row, this.topRule = false});
  final RaftMemberRowData row;
  final bool topRule;
  @override
  State<_MemberPageRow> createState() => _MemberPageRowState();
}

class _MemberPageRowState extends State<_MemberPageRow> {
  bool hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final r = widget.row;
    final touch = RaftInteraction.of(context).touch;
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= RaftLayoutMetrics.desktopBreakpoint;
    final short = size.height <= 600;
    ValueKey<String>? testKey([String suffix = '']) =>
        r.testId == null ? null : ValueKey('${r.testId}$suffix');
    final tag = r.roleLabel == null
        ? null
        : RaftBadge(
            label: r.roleLabel!,
            appearance: RaftBadgeRecipeAppearance.outline,
            fontFamily: t.monoFont,
          );
    final roleAction = r.onRoleAction == null || r.roleActionLabel == null
        ? null
        : SizedBox(
            key: testKey('-role'),
            height: 28,
            child: Semantics(
              label: r.roleActionSemantics,
              child: RaftRecipeButton(
                label: r.roleActionLabel!,
                variant: RaftButtonRecipeVariant.outline,
                size: RaftButtonRecipeSize.sm,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStep: RaftTextSteps.xs,
                disabled: r.roleActionDisabled,
                onPressed: r.onRoleAction!,
              ),
            ),
          );
    final remove = r.onRemove == null
        ? null
        : RaftTooltip(
            key: testKey('-remove'),
            message: 'Remove ${r.label}',
            child: Semantics(
              button: true,
              label: 'Remove ${r.label}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: r.onRemove!,
                child: Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.colors['danger-soft'],
                    border: Border.all(color: t.colors['line-muted']!),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: RaftIcon(
                    RaftGlyph.userMinus,
                    size: 14,
                    color: t.colors['danger-strong']!,
                  ),
                ),
              ),
            ),
          );
    final actions = roleAction == null && remove == null
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [?roleAction, ?remove],
          );
    Widget keepSize(bool visible, Widget child) => Visibility(
      visible: visible,
      maintainSize: true,
      maintainState: true,
      maintainAnimation: true,
      child: child,
    );
    Widget? trailing;
    if (tag != null || actions != null) {
      trailing = wide && !touch
          ? Stack(
              alignment: Alignment.centerRight,
              children: [
                if (tag != null) keepSize(!(hovered && actions != null), tag),
                if (actions != null) keepSize(hovered, actions),
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [?tag, ?actions],
            );
    }
    final grows = RaftScaled.grows(context);
    final stacked = grows ? trailing : null;
    if (grows) trailing = null;
    final rowStyle = resolveRecipeClasses(
      [
        'font-sans',
        'items-center',
        'gap-3',
        'px-4',
        short ? 'min-h-0' : 'min-h-16',
        short ? 'py-1.5' : 'py-2.5',
        if (!short && wide) 'pointer-coarse:min-h-14',
        'hover:bg-fill-subtle',
      ],
      t.recipeStates(hovered: hovered, responsive: true, pointerCoarse: touch),
      t.recipeTokens,
    );
    final baseStates = t.recipeStates();
    TextStyle recipeText(List<String> classes, String family) =>
        resolveRecipeClasses(
          classes,
          baseStates,
          t.recipeTokens,
        ).text(t.recipeTokens, base: TextStyle(fontFamily: family));
    Text line(String text, TextStyle style) => Text(
      text,
      maxLines: grows ? null : 1,
      overflow: grows ? TextOverflow.clip : TextOverflow.ellipsis,
      style: style,
    );
    final gap = rowStyle.columnGap ?? 0;
    final rowBody = Row(
      spacing: gap,
      children: [
        r.avatar,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                spacing: 6,
                children: [
                  Expanded(
                    child: RaftMemberNameLine(
                      labels: r.serverBadges,
                      name: line(
                        r.label,
                        recipeText(const [
                          'text-subhead',
                          'font-semibold',
                          'text-foreground',
                        ], t.headingFont),
                      ),
                    ),
                  ),
                  ?r.badge,
                ],
              ),
              if (r.secondary case final secondary? when secondary.isNotEmpty)
                line(
                  secondary,
                  recipeText(const [
                    'text-caption',
                    'text-foreground-hint',
                  ], r.secondaryMono ? t.monoFont : t.headingFont),
                ),
              if (stacked != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: stacked,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    return RaftHoverRegion(
      key: testKey(),
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: Stack(
        children: [
          RaftRecipeBox(
            style: rowStyle,
            tokens: t.recipeTokens,
            applyText: false,
            child: Row(
              spacing: gap,
              children: [
                Expanded(
                  child: r.onTap == null
                      ? KeyedSubtree(key: testKey('-open'), child: rowBody)
                      : RaftInteractive(
                          key: testKey('-open'),
                          onPressed: r.onTap,
                          builder: (_, _) => rowBody,
                        ),
                ),
                ?trailing,
              ],
            ),
          ),
          if (widget.topRule)
            Positioned(
              top: 0,
              left: 63,
              right: 0,
              height: 1,
              child: IgnorePointer(
                child: ColoredBox(
                  key: testKey('-rule'),
                  color: t.colors['line-hairline']!,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
