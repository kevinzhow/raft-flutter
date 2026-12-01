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
        children: [
          const RaftIcon(RaftGlyph.users, size: 14),
          const SizedBox(width: 4),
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
    final t = RaftTokens.of(context);
    final total = humans.length + agents.length;
    if (page) {
      return _MembersPage(modal: this);
    }
    final header = Padding(
      padding: const EdgeInsets.only(bottom: 16), // mb-4
      child: Row(
        children: [
          if (addView) ...[
            RaftRecipeButton(
              key: const ValueKey('add-member-back'),
              glyph: RaftGlyph.arrowLeft,
              variant: RaftButtonRecipeVariant.outline,
              size: RaftButtonRecipeSize.sm,
              padding: const EdgeInsets.all(4),
              tooltip: raftText(context, 'Back to Members'),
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
            RaftRecipeButton(
              key: const ValueKey('add-member-open'),
              glyph: RaftGlyph.plus,
              variant: RaftButtonRecipeVariant.outline,
              size: RaftButtonRecipeSize.sm,
              padding: const EdgeInsets.all(4),
              tooltip: raftText(context, 'Add member'),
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
        maxWidth: 384, // max-w-sm
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            if (error != null) ...[
              RaftErrorBanner(error!),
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
    Widget row(RaftMemberRowData member, int index) =>
        _MemberPageRow(row: member, topRule: index > 0);

    final eyebrowFill = t.colors['fill-muted'];
    return RaftCard(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 288),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (humans.isNotEmpty) ...[
                RaftDialogSectionEyebrow(
                  'Humans',
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  background: eyebrowFill,
                ),
                for (var i = 0; i < humans.length; i++) row(humans[i], i),
              ],
              if (agents.isNotEmpty) ...[
                RaftDialogSectionEyebrow(
                  'Agents',
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  background: eyebrowFill,
                ),
                for (var i = 0; i < agents.length; i++) row(agents[i], i),
              ],
              ?afterRoster,
              if (humans.isEmpty && agents.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 16,
                  ),
                  child: Text(
                    raftText(context, 'No members'),
                    textAlign: TextAlign.center,
                    style: raftCssTextStyle(
                      family: t.monoFont,
                      step: RaftTextSteps.sm,
                      color: t.colors['foreground-muted'],
                    ),
                  ),
                ),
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
      footer: _CreateAgentEntry(
        channelName: channelName,
        canCreate: canCreateAgent,
        enabled: !adding,
        promotedName: createAgentName,
        onTap: onCreateAgent,
      ),
    );
    return [
      if (joinFailedAgent != null) ...[
        RaftBanner(
          key: const ValueKey('add-member-create-agent-join-failed'),
          status: RaftBannerRecipeStatus.warning,
          title: raftFormat(
            context,
            'Agent “{name}” was created but could not join {channel}',
            {'name': joinFailedAgent, 'channel': '#$channelName'},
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
              _SelectedChip(
                label: label,
                failed: failedChoices.contains(key),
                onRemove: adding ? null : () => onToggle(key),
              ),
          ],
        ),
        const SizedBox(height: 12),
      ],
      if (fill) Expanded(child: list) else list,
      const SizedBox(height: 16), // mt-4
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
        foreground: null,
        onPressed: onConfirm,
      ),
    ];
  }
}

class _CreateAgentEntry extends StatelessWidget {
  const _CreateAgentEntry({
    required this.channelName,
    required this.canCreate,
    required this.enabled,
    this.promotedName,
    this.onTap,
  });
  final String channelName;

  final bool canCreate, enabled;
  final String? promotedName;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ink = t.strong;
    final hint = t.colors['foreground-muted'];
    final promoted = promotedName != null && promotedName!.isNotEmpty;
    Widget plus(Color color) => SizedBox.square(
      dimension: 24,
      child: CustomPaint(
        painter: _DashedBoxPainter(color: color, width: 1.5),
        child: Center(child: RaftIcon(RaftGlyph.plus, size: 14, color: color)),
      ),
    );
    if (!canCreate) {
      return Container(
        key: const ValueKey('add-member-create-agent-entry-disabled'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: t.panel),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                plus(t.colors['foreground-disabled']!),
                const SizedBox(width: 10),
                Text(
                  raftText(context, 'Create Agent'),
                  style: raftCssTextStyle(
                    family: t.headingFont,
                    step: RaftTextSteps.sm,
                    weight: FontWeight.w700,
                    color: t.colors['foreground-disabled'],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              raftText(
                context,
                'You can add members here, but creating Agents on this server needs an owner or admin. Ask one to grant the permission, or have them create the Agent so you can add it.',
              ),
              style: raftCssTextStyle(
                family: t.headingFont,
                step: RaftTextSteps.xs,
                color: hint,
              ),
            ),
          ],
        ),
      );
    }
    return RaftInteractive(
      onPressed: enabled ? onTap : null,
      semanticLabel: promoted
          ? raftFormat(context, 'Create agent “{name}”', {'name': promotedName})
          : raftText(context, 'Create Agent'),
      builder: (context, st) => Opacity(
        opacity: enabled ? 1 : .5,
        child: Container(
          key: const ValueKey('add-member-create-agent-entry'),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: promoted
                ? (t.colors['primary-soft'])
                : st.hovered
                ? t.colors['fill-pressed']
                : (t.panel),
          ),
          child: Row(
            children: [
              plus(promoted ? ink : (hint ?? ink)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      promoted
                          ? raftFormat(context, 'Create agent “{name}”', {
                              'name': promotedName,
                            })
                          : raftText(context, 'Create Agent'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: raftCssTextStyle(
                        family: t.headingFont,
                        step: RaftTextSteps.sm,
                        weight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    Text(
                      raftFormat(
                        context,
                        'Joins {channel} automatically after creation',
                        {'channel': '#$channelName'},
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: raftCssTextStyle(
                        family: t.headingFont,
                        step: RaftTextSteps.xs,
                        color: hint,
                      ),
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

class _SelectedChip extends StatelessWidget {
  const _SelectedChip({
    required this.label,
    required this.failed,
    required this.onRemove,
  });
  final String label;
  final bool failed;
  final VoidCallback? onRemove;
  @override
  Widget build(BuildContext context) {
    return RaftBadge(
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
  }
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
          children: [
            back,
            const SizedBox(width: 8),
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
            if (!m.addView && !m.loading) ...[
              const SizedBox(width: 8),
              RaftBadge(
                key: const ValueKey('member-page-count'),
                label: '$total',
                appearance: RaftBadgeRecipeAppearance.soft,
                variant: RaftBadgeRecipeVariant.muted,
                fontFamily: t.monoFont,
              ),
            ],
            if (!m.addView && m.loading) ...[
              const SizedBox(width: 8),
              const RaftSpinner(size: 14),
            ],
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
    bool matches(RaftMemberRowData r) =>
        query.isEmpty ||
        (r.searchText ?? r.label).toLowerCase().contains(query);
    final humans = [
      for (final h in m.humans)
        if (matches(h)) h,
    ];
    final agents = [
      for (final a in m.agents)
        if (matches(a)) a,
    ];
    final total = m.humans.length + m.agents.length;
    final muted = t.colors['foreground-muted'];
    TextStyle note() => raftCssTextStyle(
      family: t.monoFont,
      step: RaftTextSteps.sm,
      color: muted,
    );
    final rule = BorderSide(color: t.colors['line-muted']!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (m.error != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: RaftErrorBanner(m.error!),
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
                        children: [
                          const RaftSpinner(size: 14),
                          const SizedBox(width: 8),
                          Text(
                            raftText(context, 'Loading members…'),
                            style: note(),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (!m.loading && humans.isNotEmpty)
                  _MemberSection(
                    key: const ValueKey('member-page-section-humans'),
                    label: raftText(context, 'Humans'),
                    count: humans.length,
                    rows: humans,
                  ),
                if (!m.loading && agents.isNotEmpty)
                  _MemberSection(
                    key: const ValueKey('member-page-section-agents'),
                    label: raftText(context, 'Agents'),
                    count: agents.length,
                    rows: agents,
                  ),
                ?m.afterRoster,
                if (!m.loading && total == 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 16,
                    ),
                    child: Text(
                      raftText(context, 'No members'),
                      textAlign: TextAlign.center,
                      style: note(),
                    ),
                  ),
                if (!m.loading && total > 0 && humans.isEmpty && agents.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 16,
                    ),
                    child: Text(
                      raftFormat(context, 'No members match "{query}"', {
                        'query': rosterSearch.text.trim(),
                      }),
                      textAlign: TextAlign.center,
                      style: note(),
                    ),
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
    final title = raftCssTextStyle(
      family: t.headingFont,
      step: RaftTextSteps.xs,
      weight: FontWeight.w500,
      color: fg,
    ).copyWith(letterSpacing: 0);
    final count = raftCssTextStyle(
      family: t.bodyFont,
      step: RaftTextSteps.xs,
      weight: FontWeight.w500,
      color: fg,
    );
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 16, bottom: 0),
          child: RaftMinHeightBox(
            height: 32,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 0),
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
                              maxLines: RaftScaled.grows(context) ? null : 1,
                              overflow: RaftScaled.grows(context)
                                  ? TextOverflow.clip
                                  : TextOverflow.ellipsis,
                              style: title,
                            ),
                          ),
                          Text('· ${widget.count}', style: count),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (open)
          for (var i = 0; i < widget.rows.length; i++)
            _MemberPageRow(row: widget.rows[i], topRule: i > 0),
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
    final wide =
        MediaQuery.sizeOf(context).width >= RaftLayoutMetrics.desktopBreakpoint;
    final tag = r.roleLabel == null
        ? null
        : RaftBadge(
            label: r.roleLabel!,
            appearance: RaftBadgeRecipeAppearance.outline,
            fontFamily: t.monoFont,
          );
    final roleAction = r.onRoleAction == null || r.roleActionLabel == null
        ? null
        : _RoleActionButton(
            key: r.testId == null ? null : ValueKey('${r.testId}-role'),
            label: r.roleActionLabel!,
            semantics: r.roleActionSemantics,
            disabled: r.roleActionDisabled,
            onPressed: r.onRoleAction!,
          );
    final remove = r.onRemove == null
        ? null
        : _RemoveMemberButton(
            key: r.testId == null ? null : ValueKey('${r.testId}-remove'),
            label: r.label,
            onPressed: r.onRemove!,
          );
    final actions = roleAction == null && remove == null
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [?roleAction, ?remove],
          );
    Widget? trailing;
    if (wide &&
        !RaftInteraction.of(context).touch &&
        (tag != null || actions != null)) {
      trailing = Stack(
        alignment: Alignment.centerRight,
        children: [
          if (tag != null)
            Visibility(
              visible: !(hovered && actions != null),
              maintainSize: true,
              maintainState: true,
              maintainAnimation: true,
              child: tag,
            ),
          if (actions != null)
            Visibility(
              visible: hovered,
              maintainSize: true,
              maintainState: true,
              maintainAnimation: true,
              child: actions,
            ),
        ],
      );
    } else if (tag != null || actions != null) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tag != null) tag,
          if (tag != null && actions != null) const SizedBox(width: 8),
          if (actions != null) actions,
        ],
      );
    }
    final grows = RaftScaled.grows(context);
    final stacked = grows ? trailing : null;
    if (grows) trailing = null;
    final short = MediaQuery.sizeOf(context).height <= 600;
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
      t.recipeStates(
        hovered: hovered,
        responsive: true,
        pointerCoarse: RaftInteraction.of(context).touch,
      ),
      t.recipeTokens,
    );
    final titleStyle = resolveRecipeClasses(
      const ['text-subhead', 'font-semibold', 'text-foreground'],
      t.recipeStates(),
      t.recipeTokens,
    ).text(t.recipeTokens, base: TextStyle(fontFamily: t.headingFont));
    final subStyle =
        resolveRecipeClasses(
          const ['text-caption', 'text-foreground-hint'],
          t.recipeStates(),
          t.recipeTokens,
        ).text(
          t.recipeTokens,
          base: TextStyle(
            fontFamily: r.secondaryMono ? t.monoFont : t.headingFont,
          ),
        );
    return RaftHoverRegion(
      key: r.testId == null ? null : ValueKey<String>(r.testId!),
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: Stack(
        children: [
          RaftRecipeBox(
            style: rowStyle,
            tokens: t.recipeTokens,
            applyText: false,
            child: Row(
              children: [
                Expanded(
                  child: _RowTap(
                    key: r.testId == null ? null : ValueKey('${r.testId}-open'),
                    onTap: r.onTap,
                    child: Row(
                      children: [
                        r.avatar,
                        SizedBox(width: rowStyle.columnGap ?? 0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: RaftMemberNameLine(
                                      labels: r.serverBadges,
                                      name: Text(
                                        r.label,
                                        maxLines: grows ? null : 1,
                                        overflow: grows
                                            ? TextOverflow.clip
                                            : TextOverflow.ellipsis,
                                        style: titleStyle,
                                      ),
                                    ),
                                  ),
                                  if (r.badge case final badge?) ...[
                                    const SizedBox(width: 6),
                                    badge,
                                  ],
                                ],
                              ),
                              if (r.secondary case final secondary?
                                  when secondary.isNotEmpty)
                                Text(
                                  secondary,
                                  maxLines: grows ? null : 1,
                                  overflow: grows
                                      ? TextOverflow.clip
                                      : TextOverflow.ellipsis,
                                  style: subStyle,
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
                    ),
                  ),
                ),
                if (trailing != null) ...[
                  SizedBox(width: rowStyle.columnGap ?? 0),
                  trailing,
                ],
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
                  key: r.testId == null ? null : ValueKey('${r.testId}-rule'),
                  color: t.colors['line-hairline']!,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RemoveMemberButton extends StatelessWidget {
  const _RemoveMemberButton({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final fg = t.colors['danger-strong']!;
    return RaftTooltip(
      message: 'Remove $label',
      child: Semantics(
        button: true,
        label: 'Remove $label',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.colors['danger-soft'],
              border: Border.all(color: t.colors['line-muted']!),
              borderRadius: BorderRadius.circular(2),
            ),
            child: RaftIcon(RaftGlyph.userMinus, size: 14, color: fg),
          ),
        ),
      ),
    );
  }
}

class _RowTap extends StatelessWidget {
  const _RowTap({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => onTap == null
      ? child
      : RaftInteractive(onPressed: onTap, builder: (context, state) => child);
}

class _RoleActionButton extends StatelessWidget {
  const _RoleActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.semantics,
    this.disabled = false,
  });
  final String label;
  final String? semantics;
  final bool disabled;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 28,
    child: Semantics(
      label: semantics,
      child: RaftRecipeButton(
        label: label,
        variant: RaftButtonRecipeVariant.outline,
        size: RaftButtonRecipeSize.sm,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        textStep: RaftTextSteps.xs,
        disabled: disabled,
        onPressed: onPressed,
      ),
    ),
  );
}
