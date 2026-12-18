// Web v1.71.2 Members › Agents › Usage phone layout
// (features/members/MembersAgentUsagePhone.tsx): under the summary card, a
// header line with the agent count and sort menu, then phone sidebar rows
// showing each agent's tokens, a share bar and period change.
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/agent_token_usage.dart';
import 'icu_message.dart';
import 'members_page_entries.dart';
import 'members_usage_table.dart';

const _phoneSortKeys = <MembersUsageColumn>[
  MembersUsageColumn.tokens,
  MembersUsageColumn.perTurn,
  MembersUsageColumn.change,
  MembersUsageColumn.agent,
];

String _sortKeyLabel(BuildContext context, MembersUsageColumn column) =>
    switch (column) {
      MembersUsageColumn.tokens => raftText(context, 'Tokens'),
      MembersUsageColumn.perTurn => raftText(context, 'Per turn'),
      MembersUsageColumn.change => raftText(context, 'Change in tokens'),
      MembersUsageColumn.agent => raftText(context, 'Name'),
      MembersUsageColumn.share => raftText(context, 'Share of total'),
      MembersUsageColumn.context => raftText(context, 'Context'),
    };

String _directionLabel(
  BuildContext context,
  MembersUsageColumn column,
  bool ascending,
) => column == MembersUsageColumn.agent
    ? raftText(context, ascending ? 'A to Z' : 'Z to A')
    : raftText(context, ascending ? 'Lowest first' : 'Highest first');

class MembersUsagePhoneList extends StatefulWidget {
  const MembersUsagePhoneList({
    super.key,
    required this.groups,
    required this.report,
    required this.period,
    required this.selectedDay,
    required this.withCacheReads,
    required this.total,
    required this.visibleCount,
    required this.origin,
    required this.onOpen,
  });

  final List<(String, List<MemberPageEntry>)> groups;
  final AgentUsageReport report;
  final AgentUsagePeriod period;
  final String? selectedDay;
  final bool withCacheReads;
  final int? total;
  final int visibleCount;
  final String origin;
  final ValueChanged<String> onOpen;

  @override
  State<MembersUsagePhoneList> createState() => _MembersUsagePhoneListState();
}

class _MembersUsagePhoneListState extends State<MembersUsagePhoneList> {
  static const _changeWidth = 72.0;
  static const _shareBarHeight = RaftSpace.x1_5;

  MembersUsageColumn _sort = MembersUsageColumn.tokens;
  var _ascending = false;
  late List<(String, List<(MemberPageEntry, AgentUsageFigures)>)> _groups;

  @override
  void initState() {
    super.initState();
    _project();
  }

  @override
  void didUpdateWidget(MembersUsagePhoneList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.report != widget.report ||
        oldWidget.period != widget.period ||
        oldWidget.selectedDay != widget.selectedDay ||
        oldWidget.withCacheReads != widget.withCacheReads ||
        oldWidget.total != widget.total ||
        !_sameGroups(oldWidget.groups)) {
      _project();
    }
  }

  bool _sameGroups(List<(String, List<MemberPageEntry>)> previous) {
    final groups = widget.groups;
    if (groups.length != previous.length) return false;
    for (final (index, (heading, entries)) in groups.indexed) {
      final (oldHeading, oldEntries) = previous[index];
      if (heading != oldHeading || !listEquals(entries, oldEntries)) {
        return false;
      }
    }
    return true;
  }

  void _project() {
    _groups = [
      for (final (heading, agents) in widget.groups)
        if (agents.isNotEmpty)
          (
            heading,
            sortMembersUsageRows(
              agents: agents,
              report: widget.report,
              period: widget.period,
              selectedDay: widget.selectedDay,
              withCacheReads: widget.withCacheReads,
              total: widget.total,
              sort: _sort,
              ascending: _ascending,
            ),
          ),
    ];
  }

  void _chooseKey(MembersUsageColumn next) {
    if (next == _sort) return;
    setState(() {
      _sort = next;
      _ascending = next == MembersUsageColumn.agent;
      _project();
    });
  }

  void _chooseOrder(bool ascending) {
    if (ascending == _ascending) return;
    setState(() {
      _ascending = ascending;
      _project();
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final numbers = NumberFormat.compact(locale: locale)
      ..maximumFractionDigits = 1;
    final largeNumbers = NumberFormat.compact(locale: locale)
      ..maximumFractionDigits = 2;
    final percentages = NumberFormat.percentPattern(locale);
    final shares = NumberFormat.percentPattern(locale)
      ..maximumFractionDigits = 1;
    final totalAgents = _groups.fold<int>(
      0,
      (sum, group) => sum + group.$2.length,
    );
    final changeLabel = raftText(
      context,
      widget.selectedDay != null ? 'vs week earlier' : 'vs prior period',
    );
    final shareLabel = raftText(context, 'Share of total');
    final tokensLabel = raftText(context, 'Tokens');

    String formatTokens(num? value) => value == null
        ? '—'
        : (value >= 1e9 ? largeNumbers : numbers).format(value);

    final sortKeyLabel = _sortKeyLabel(context, _sort);
    final sortOrderLabel = _directionLabel(context, _sort, _ascending);
    final applied = _sort != MembersUsageColumn.tokens || _ascending;
    final directions = _sort == MembersUsageColumn.agent
        ? const [true, false]
        : const [false, true];

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            key: const ValueKey('members-usage-list-head'),
            padding: const EdgeInsets.only(
              left: RaftSpace.x5,
              top: RaftSpace.x4,
              right: RaftSpace.x5,
              bottom: RaftSpace.x1,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: RaftSpace.x3,
              children: [
                Flexible(
                  child: RaftSectionEyebrow(
                    '${raftText(context, 'Agents')}  $totalAgents',
                  ),
                ),
                RaftDropdownMenu(
                  label: sortKeyLabel,
                  surfaceKey: const ValueKey('members-usage-sort-menu'),
                  align: RaftDropdownAlign.end,
                  entries: [
                    RaftMenuEntry.heading(raftText(context, 'Sort')),
                    for (final option in _phoneSortKeys)
                      RaftMenuEntry(
                        label: _sortKeyLabel(context, option),
                        checked: _sort == option,
                        onPressed: () => _chooseKey(option),
                      ),
                    const RaftMenuEntry.separator(),
                    RaftMenuEntry.heading(raftText(context, 'Order')),
                    for (final dir in directions)
                      RaftMenuEntry(
                        label: _directionLabel(context, _sort, dir),
                        checked: _ascending == dir,
                        onPressed: () => _chooseOrder(dir),
                      ),
                  ],
                  triggerBuilder: (_, focus, onPressed) =>
                      RaftPickerTriggerButton(
                        key: const ValueKey('members-usage-sort'),
                        label: sortKeyLabel,
                        semanticLabel: raftFormat(
                          context,
                          'Sort: {sort}, {order}',
                          {'sort': sortKeyLabel, 'order': sortOrderLabel},
                        ),
                        glyph: _ascending
                            ? RaftGlyph.arrowUp
                            : RaftGlyph.arrowDownWideNarrow,
                        selected: applied,
                        focusNode: focus,
                        onPressed: onPressed,
                      ),
                ),
              ],
            ),
          ),
        ),
        for (final (heading, rows) in _groups) ...[
          if (heading.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(
                  left: RaftSpace.x5,
                  top: RaftSpace.x3,
                  right: RaftSpace.x5,
                  bottom: RaftSpace.x1,
                ),
                child: RaftSectionEyebrow('$heading  ${rows.length}'),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: RaftSpace.x2),
            sliver: SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (context, index) {
                final (agent, figures) = rows[index];
                final tokensVal = membersUsageColumnValue(
                  figures,
                  MembersUsageColumn.tokens,
                  withCacheReads: widget.withCacheReads,
                  total: widget.total,
                );
                final shareVal = membersUsageColumnValue(
                  figures,
                  MembersUsageColumn.share,
                  withCacheReads: widget.withCacheReads,
                  total: widget.total,
                );
                final changeVal = membersUsageColumnValue(
                  figures,
                  MembersUsageColumn.change,
                  withCacheReads: widget.withCacheReads,
                  total: widget.total,
                );
                final noUsageNote = !figures.supported
                    ? raftText(context, 'Computer needs an update')
                    : figures.empty
                    ? raftText(context, 'No usage yet')
                    : null;
                final managedByApp =
                    agent.record['managedByAppName'] is String &&
                    (agent.record['managedByAppName'] as String).isNotEmpty;
                final roleWord = switch (agent.record['role']) {
                  'owner' => raftText(context, 'Owner'),
                  'admin' => raftText(context, 'Admin'),
                  _ => null,
                };
                final changeText = changeVal == null
                    ? '—'
                    : '${changeVal > 0 ? '+' : ''}${percentages.format(changeVal)}';
                return Padding(
                  padding: index == 0
                      ? const EdgeInsets.only(top: RaftSpace.hairline)
                      : const EdgeInsets.only(
                          top: RaftLayoutMetrics.sidebarRowGap,
                        ),
                  child: RaftNavItem(
                    key: ValueKey('members-usage-row-${agent.target.id}'),
                    label: agent.name,
                    conversationKind: RaftConversationNavKind.memberRoster,
                    wrap: true,
                    onTap: () => widget.onOpen(agent.target.id),
                    leading: usageAgentAvatar(
                      agent,
                      widget.origin,
                      RaftSpace.x4 * 2,
                    ),
                    tag: roleWord != null || managedByApp
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: RaftSpace.x1,
                            children: [
                              if (roleWord != null)
                                RaftCssText(
                                  roleWord,
                                  maxLines: 1,
                                  style: tokens.scale(
                                    RaftTypeScale.caption,
                                    weight: FontWeight.w500,
                                    color: tokens.ui.foregroundHint,
                                  ),
                                ),
                              if (managedByApp)
                                RaftSidebarTag(raftText(context, 'App')),
                            ],
                          )
                        : null,
                    titleTrailing: Semantics(
                      label: tokensLabel,
                      child: RaftCssText(
                        formatTokens(tokensVal),
                        key: ValueKey(
                          'members-usage-tokens-${agent.target.id}',
                        ),
                        maxLines: 1,
                        style: tokens.scale(
                          RaftTypeScale.monoMeta,
                          mono: true,
                          color: tokens.ui.foreground,
                        ),
                      ),
                    ),
                    description: noUsageNote,
                    descriptionChild: noUsageNote != null
                        ? null
                        : Padding(
                            padding: const EdgeInsets.only(top: RaftSpace.half),
                            child: Row(
                              spacing: RaftSpace.x3,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Semantics(
                                    label:
                                        '$shareLabel: ${shareVal == null ? '—' : shares.format(shareVal)}',
                                    child: _UsageShareBar(
                                      share: shareVal?.toDouble(),
                                      height: _shareBarHeight,
                                    ),
                                  ),
                                ),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minWidth: _changeWidth,
                                  ),
                                  child: Semantics(
                                    label: changeLabel,
                                    child: Row(
                                      key: ValueKey(
                                        'members-usage-change-${agent.target.id}',
                                      ),
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      spacing: RaftSpace.x1,
                                      children: [
                                        if (changeVal != null)
                                          RaftIcon(
                                            changeVal < 0
                                                ? RaftGlyph.arrowDownRight
                                                : RaftGlyph.arrowUpRight,
                                            size: RaftMetrics.iconXs,
                                            color: tokens.ui.foregroundMuted,
                                          ),
                                        RaftCssText(
                                          changeText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: tokens.scale(
                                            RaftTypeScale.monoMeta,
                                            mono: true,
                                            color: tokens.ui.foreground,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                );
              },
            ),
          ),
        ],
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(
              left: RaftSpace.x5,
              top: RaftSpace.x2,
              right: RaftSpace.x5,
            ),
            child: Text(
              icuText(
                context,
                'Share of total counts the {count, plural, one {# agent} other {# agents}} you can see.',
                {'count': widget.visibleCount},
              ),
              key: const ValueKey('members-usage-footnote'),
              style: tokens.scale(
                RaftTypeScale.monoMeta,
                mono: true,
                color: tokens.ui.foregroundHint,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _UsageShareBar extends StatelessWidget {
  const _UsageShareBar({required this.share, required this.height});

  final double? share;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    final fraction = share != null && share! > 0 ? share!.clamp(0.0, 1.0) : 0.0;
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, bounds) {
          final trackWidth = bounds.maxWidth.isFinite ? bounds.maxWidth : 0.0;
          final fillWidth = fraction > 0 && trackWidth > 0
              ? (trackWidth * fraction).clamp(height, trackWidth)
              : 0.0;
          return RaftCssBox(
            key: const ValueKey('members-usage-share-bar'),
            height: height,
            radius: RaftRadius.sticker,
            fill: tokens.ui['fill-medium'],
            child: fillWidth > 0
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: RaftCssBox(
                      width: fillWidth,
                      height: height,
                      radius: RaftRadius.sticker,
                      fill: tokens.ui.info,
                      borderWidth: RaftSpace.hairline * 1.5,
                      borderColor: tokens.ui.stickerInk,
                    ),
                  )
                : null,
          );
        },
      ),
    );
  }
}
