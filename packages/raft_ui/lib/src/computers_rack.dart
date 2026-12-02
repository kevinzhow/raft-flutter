import 'package:flutter/widgets.dart';

import 'adaptive_workspace.dart' show RaftPanelResizeHandle;
import 'banner.dart';
import 'card.dart' show RaftCard;
import 'design_primitives.dart';
import 'focus_visible.dart';
import 'hover_region.dart';
import 'icons.dart';
import 'indicators.dart';
import 'panel_edge.dart' show RaftPanelEdge;
import 'rack_runtime_usage.dart';
import 'raft/avatar.dart' show RaftAvatarSize;
import 'raft/css_box.dart' show RaftCssBox;
import 'raft/status.dart';
import 'raft/ui_tokens.dart';
import 'theme.dart';
import 'tokens/raft_tokens.g.dart'
    show RaftRadius, RaftTypeScale, RaftTypeStyle;

enum RaftRackLayout { list, phone, card }

const double raftRackGap = 12;
const double raftRackIdentityWidth = 252;
const double raftRackCellWidth = 80;
const double raftRackActionWidth = 184;
const double raftRackMenuWidth = 32;
const double raftRackCardMinWidth = 250;

double raftRackRuntimeColumnsWidth(int usage, bool other) =>
    usage == 0 && !other
    ? 0
    : raftRackGap +
          1 +
          usage * (raftRackUsageCellWidth + raftRackGap) +
          (other ? raftRackOtherCellWidth + raftRackGap : 0);

enum RaftRackDot { online, offline, upgrade, upgrading }

TextStyle _type(
  RaftTokens t,
  RaftTypeStyle s, {
  Color? color,
  FontWeight? weight,
  bool mono = false,
}) =>
    (mono
            ? RaftTypography.mono(
                t,
                size: s.fontSize,
                line: s.lineHeight,
                color: color,
              )
            : RaftTypography.body(
                t,
                size: s.fontSize,
                line: s.lineHeight,
                color: color,
              ))
        .copyWith(fontWeight: weight);

TextStyle _monoHint(RaftTokens t) =>
    _type(t, RaftTypeScale.monoMeta, mono: true, color: t.ui.foregroundHint);

Text _singleLine(String text, TextStyle style, {Key? key}) => Text(
  text,
  key: key,
  maxLines: 1,
  overflow: TextOverflow.ellipsis,
  style: style,
);

Column _startColumn(List<Widget> children, {double spacing = 0, Key? key}) =>
    Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: spacing,
      children: children,
    );

Widget _band(
  Color border, {
  Key? key,
  Color? color,
  EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 8,
  ),
  required Widget child,
}) => DecoratedBox(
  key: key,
  decoration: BoxDecoration(
    color: color,
    border: Border(bottom: BorderSide(color: border)),
  ),
  child: Padding(padding: padding, child: child),
);

class RaftRackComputer {
  const RaftRackComputer({
    required this.id,
    required this.name,
    required this.dot,
    required this.offline,
    required this.facts,
    required this.owner,
    this.availableVersion,
    this.factNote,
    this.diskLowLabel,
    this.diskLowTitle,
    this.disk,
    this.memory,
    this.agentCount = 0,
    this.agents = const [],
    this.otherRuntimes = const [],
    this.usageCells = const [],
    this.usageLines = const [],
    this.otherCell,
    this.selected = false,
    this.dotLabel,
    this.glyph = RaftGlyph.monitor,
  });

  final RaftGlyph glyph;
  final String id, name, facts, owner;
  final RaftRackDot dot;
  final bool offline, selected;
  final String? availableVersion,
      factNote,
      diskLowLabel,
      diskLowTitle,
      dotLabel;
  final RaftRackMeter? disk, memory;
  final int agentCount;
  final List<Widget> agents, usageCells, usageLines;
  final List<String> otherRuntimes;
  final Widget? otherCell;
}

class RaftRackMeter {
  const RaftRackMeter({
    required this.label,
    required this.used,
    required this.text,
    this.warn = false,
    this.emphasized = false,
  });

  final String label, text;
  final double? used;
  final bool warn, emphasized;
}

class RaftRackDeviceIcon extends StatelessWidget {
  const RaftRackDeviceIcon({
    super.key,
    required this.dot,
    this.label,
    this.glyph = RaftGlyph.monitor,
  });

  final RaftGlyph glyph;
  final RaftRackDot dot;
  final String? label;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 20,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        RaftIcon(glyph, size: 20, color: RaftTokens.of(context).muted),
        Positioned(
          right: -4,
          bottom: -4,
          child: RaftStatus(
            semanticLabel: label,
            presence: switch (dot) {
              RaftRackDot.online => RaftPresence.online,
              RaftRackDot.offline => RaftPresence.offline,
              RaftRackDot.upgrade => RaftPresence.error,
              RaftRackDot.upgrading => RaftPresence.busy,
            },
          ),
        ),
      ],
    ),
  );
}

class RaftRackResource extends StatelessWidget {
  const RaftRackResource({super.key, required this.meter, this.line = false});

  final RaftRackMeter meter;
  final bool line;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final used = meter.used;
    final valueText = used == null ? '—' : meter.text;
    final mono = _type(
      t,
      RaftTypeScale.monoMeta,
      mono: true,
      color: meter.warn ? t.colors['warning-strong'] : t.ui.foregroundHint,
      weight: meter.emphasized || meter.warn ? FontWeight.w700 : null,
    );
    final bar = used == null
        ? const SizedBox.shrink()
        : RaftProgressBar(
            value: used.clamp(0, 1) * 100,
            size: RaftProgressRecipeSize.sm,
            holdToneWhenFull: true,
            tone: meter.warn
                ? RaftProgressRecipeVariant.warning
                : RaftProgressRecipeVariant.information,
          );
    if (line) {
      return Row(
        spacing: 8,
        children: [
          SizedBox(
            width: 76,
            child: Text(
              meter.label,
              style: _type(
                t,
                RaftTypeScale.footnote,
                color: t.muted,
                weight: meter.emphasized ? FontWeight.w700 : null,
              ),
            ),
          ),
          Expanded(child: bar),
          Text(valueText, style: mono),
        ],
      );
    }
    return SizedBox(
      width: raftRackCellWidth,
      child: Semantics(
        label: '${meter.label}: $valueText',
        excludeSemantics: true,
        child: _startColumn(spacing: 4, [
          _singleLine(valueText, mono),
          if (used != null) bar,
        ]),
      ),
    );
  }
}

class RaftRackGroupTitle extends StatelessWidget {
  const RaftRackGroupTitle({
    super.key,
    required this.title,
    required this.counts,
    required this.collapsed,
    required this.onToggle,
    required this.semanticLabel,
    this.cards = false,
  });

  final String title, counts, semanticLabel;
  final bool collapsed, cards;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final toggle = RaftInteractive(
      onPressed: onToggle,
      semanticLabel: semanticLabel,
      builder: (context, state) => Row(
        spacing: 8,
        children: [
          AnimatedRotation(
            turns: collapsed ? -.25 : 0,
            duration: const Duration(milliseconds: 150),
            child: RaftIcon(
              RaftGlyph.chevronDown,
              size: 14,
              color: state.hovered ? t.strong : t.ui.foregroundHint,
            ),
          ),
          Flexible(
            child: _singleLine(
              title,
              _type(
                t,
                RaftTypeScale.subhead,
                color: t.strong,
                weight: FontWeight.w700,
              ),
            ),
          ),
          Text(counts, style: _monoHint(t)),
        ],
      ),
    );
    return cards
        ? Padding(padding: const EdgeInsets.only(top: 8), child: toggle)
        : _band(
            t.ui.lineHairline,
            color: t.canvas,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: toggle,
          );
  }
}

class RaftRackListHeader extends StatelessWidget {
  const RaftRackListHeader({
    super.key,
    required this.computerLabel,
    required this.agentsLabel,
    required this.diskLabel,
    required this.memoryLabel,
    this.otherLabel,
    this.usage = const [],
    this.sortedKey,
    this.descending = false,
    this.onSort,
  });

  final String computerLabel, agentsLabel, diskLabel, memoryLabel;
  final String? otherLabel, sortedKey;
  final List<RaftRackUsageHeading> usage;
  final bool descending;
  final ValueChanged<String>? onSort;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final hint = t.ui.foregroundHint;
    final style = _type(t, RaftTypeScale.caption, color: hint);

    Widget heading(
      String label,
      String? key,
      double? width, {
      Widget Function(Color color)? content,
    }) {
      final sorted = key != null && key == sortedKey;
      final labelRow = Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Flexible(
            child: content != null
                ? content(sorted ? t.strong : hint)
                : _singleLine(
                    label,
                    sorted ? style.copyWith(color: t.strong) : style,
                  ),
          ),
          if (sorted)
            RaftIcon(
              descending ? RaftGlyph.arrowDown : RaftGlyph.arrowUp,
              size: 12,
              color: t.strong,
            ),
        ],
      );
      final control = key != null && onSort != null
          ? RaftInteractive(
              key: ValueKey('rack-sort-$key'),
              onPressed: () => onSort!(key),
              semanticLabel: label,
              builder: (_, _) => labelRow,
            )
          : labelRow;
      return width == null
          ? Expanded(child: control)
          : SizedBox(width: width, child: control);
    }

    return _band(
      t.ui.lineHairline,
      child: Row(
        spacing: raftRackGap,
        children: [
          heading(computerLabel, 'name', raftRackIdentityWidth),
          heading(agentsLabel, null, null),
          heading(diskLabel, 'disk', raftRackCellWidth),
          heading(memoryLabel, 'memory', raftRackCellWidth),
          if (usage.isNotEmpty || otherLabel != null)
            Container(width: 1, height: 16, color: t.ui.lineHairline),
          for (final u in usage)
            heading(
              u.fullName,
              u.key,
              raftRackUsageCellWidth,
              content: (color) => RaftRackRuntimeHeading(
                shortName: u.shortName,
                fullName: u.fullName,
                color: color,
              ),
            ),
          if (otherLabel != null)
            heading(otherLabel!, null, raftRackOtherCellWidth),
          const SizedBox(width: raftRackActionWidth),
          const SizedBox(width: raftRackMenuWidth),
        ],
      ),
    );
  }
}

class RaftRackRow extends StatefulWidget {
  const RaftRackRow({
    super.key,
    required this.computer,
    required this.layout,
    required this.onOpen,
    this.action,
    this.menu,
    this.noAgentsLabel = 'No agents on this computer yet',
    this.otherRuntimesLabel = 'Other runtimes',
  });

  final RaftRackComputer computer;
  final RaftRackLayout layout;
  final VoidCallback onOpen;
  final Widget? action, menu;
  final String noAgentsLabel, otherRuntimesLabel;

  @override
  State<RaftRackRow> createState() => _RaftRackRowState();
}

class _RaftRackRowState extends State<RaftRackRow> {
  final nameFocus = FocusNode();
  bool hovered = false, ring = false;

  @override
  void initState() {
    super.initState();
    nameFocus.addListener(_updateRing);
    RaftFocusVisible.shared.addListener(_updateRing);
  }

  @override
  void dispose() {
    RaftFocusVisible.shared.removeListener(_updateRing);
    nameFocus.dispose();
    super.dispose();
  }

  void _updateRing() {
    final next = nameFocus.hasFocus && RaftFocusVisible.shared.keyboard;
    if (mounted && next != ring) setState(() => ring = next);
  }

  Widget _surface(double radius, Widget child) => RaftHoverRegion(
    key: ValueKey('rack-row-${widget.computer.id}'),
    cursor: SystemMouseCursors.click,
    onEnter: (_) => setState(() => hovered = true),
    onExit: (_) => setState(() => hovered = false),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: widget.onOpen,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: RaftCssBox(
                radius: radius,
                insetRingWidth: ring ? 2 : 0,
                insetRingColor: RaftTokens.of(context).ink,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _actionSlot(double width, Widget? action) => SizedBox(
    width: width,
    child: Align(
      alignment: AlignmentDirectional.centerEnd,
      child: action ?? const SizedBox.shrink(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final c = widget.computer;
    final layout = widget.layout;
    final action = widget.action, menu = widget.menu;
    final hint = _monoHint(t);
    final warnStyle = hint.copyWith(
      color: t.colors['warning-strong'],
      fontWeight: FontWeight.w700,
    );
    final name = RaftInteractive(
      key: ValueKey('rack-row-name-${c.id}'),
      focusNode: nameFocus,
      onPressed: widget.onOpen,
      semanticLabel: c.name,
      selected: c.selected ? true : null,
      builder: (_, _) => ExcludeSemantics(
        child: _singleLine(
          c.name,
          _type(
            t,
            RaftTypeScale.callout,
            color: t.strong,
            weight: FontWeight.w700,
          ),
        ),
      ),
    );
    final identity = Row(
      spacing: 8,
      children: [
        RaftRackDeviceIcon(dot: c.dot, label: c.dotLabel, glyph: c.glyph),
        Flexible(child: name),
        if (layout == RaftRackLayout.phone)
          Text('${c.agentCount}', style: hint),
        if (c.diskLowLabel case final diskLow?)
          RaftBadge(
            key: ValueKey('rack-disk-low-${c.id}'),
            label: diskLow,
            appearance: RaftBadgeRecipeAppearance.soft,
            variant: RaftBadgeRecipeVariant.warning,
          ),
      ],
    );
    final facts = Text.rich(
      TextSpan(
        children: [
          TextSpan(text: c.facts),
          if (!c.offline && c.availableVersion != null)
            TextSpan(text: ' ${c.availableVersion}', style: warnStyle),
          if (!c.offline && c.factNote != null)
            TextSpan(text: ' · ${c.factNote}', style: warnStyle),
        ],
      ),
      key: ValueKey('rack-row-facts-${c.id}'),
      style: hint,
      maxLines: c.offline && layout == RaftRackLayout.card ? 2 : 1,
      overflow: TextOverflow.ellipsis,
    );
    final owner = _singleLine(
      c.owner,
      _type(t, RaftTypeScale.caption, color: t.ui.foregroundHint),
      key: ValueKey('rack-row-owner-${c.id}'),
    );
    final meters = [?c.disk, ?c.memory];
    Widget slots({bool reserve = false}) => c.agents.isEmpty
        ? (reserve
              ? const SizedBox(height: 28)
              : Semantics(
                  label: widget.noAgentsLabel,
                  excludeSemantics: true,
                  child: Text('—', style: hint),
                ))
        : SizedBox(
            key: ValueKey('rack-slots-${c.id}'),
            height: RaftAvatarSize.sm.extent,
            child: OverflowBox(
              minHeight: RaftAvatarSize.sm.extent + 8,
              maxHeight: RaftAvatarSize.sm.extent + 8,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 4),
                scrollDirection: Axis.horizontal,
                itemCount: c.agents.length,
                separatorBuilder: (_, _) => const SizedBox(width: 4),
                itemBuilder: (_, i) => Center(
                  child: Opacity(
                    opacity: c.offline ? .5 : 1,
                    child: c.agents[i],
                  ),
                ),
              ),
            ),
          );
    final fill = c.selected
        ? t.colors['info-soft']
        : hovered
        ? t.ui.fillMuted
        : c.offline
        ? (t.colors['fill-subtle'] ?? t.canvas)
        : null;

    return switch (layout) {
      RaftRackLayout.card => _surface(
        RaftRadius.container,
        RaftCard(
          background: fill,
          padding: const EdgeInsets.all(16),
          child: _startColumn(spacing: 12, [
            _startColumn([
              Row(
                children: [
                  Expanded(child: identity),
                  ?menu,
                ],
              ),
              const SizedBox(height: 4),
              facts,
              owner,
            ]),
            slots(reserve: true),
            if (!c.offline) ...[
              _startColumn(spacing: 8, [
                for (final m in meters) RaftRackResource(meter: m, line: true),
                ...c.usageLines,
              ]),
              if (c.otherRuntimes.isNotEmpty)
                Row(
                  spacing: 8,
                  children: [
                    Text(
                      widget.otherRuntimesLabel,
                      style: _type(t, RaftTypeScale.footnote, color: t.muted),
                    ),
                    Expanded(
                      child: _singleLine(c.otherRuntimes.join(', '), hint),
                    ),
                  ],
                ),
            ],
            if (action != null)
              Align(
                alignment: c.offline
                    ? AlignmentDirectional.centerStart
                    : AlignmentDirectional.centerEnd,
                child: action,
              ),
          ]),
        ),
      ),
      RaftRackLayout.phone => _surface(
        0,
        _band(
          t.ui.lineSeam,
          color: fill,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: _startColumn(spacing: 8, [
            _startColumn([
              identity,
              const SizedBox(height: 2),
              facts,
              const SizedBox(height: 4),
              owner,
            ]),
            if (c.agents.isNotEmpty) slots(),
            if (!c.offline && (c.usageCells.isNotEmpty || c.otherCell != null))
              Row(
                key: ValueKey('rack-metrics-${c.id}'),
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  for (final cell in c.usageCells)
                    Expanded(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: raftRackUsageCellWidth,
                          ),
                          child: cell,
                        ),
                      ),
                    ),
                  if (c.otherCell != null)
                    SizedBox(width: raftRackOtherCellWidth, child: c.otherCell),
                ],
              ),
            ?action,
          ]),
        ),
      ),
      RaftRackLayout.list => _surface(
        0,
        _band(
          t.ui.lineHairline,
          color: fill,
          padding: EdgeInsets.zero,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                spacing: raftRackGap,
                children: [
                  SizedBox(
                    width: raftRackIdentityWidth,
                    child: _startColumn([
                      identity,
                      Padding(
                        padding: const EdgeInsets.only(left: 28, top: 2),
                        child: facts,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 28),
                        child: owner,
                      ),
                    ]),
                  ),
                  Expanded(child: slots()),
                  if (c.offline)
                    _actionSlot(
                      raftRackCellWidth * 2 +
                          raftRackGap * 2 +
                          raftRackActionWidth +
                          raftRackRuntimeColumnsWidth(
                            c.usageCells.length,
                            c.otherCell != null,
                          ),
                      action,
                    )
                  else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: raftRackGap,
                      children: [
                        for (final m in meters) RaftRackResource(meter: m),
                        if (c.usageCells.isNotEmpty || c.otherCell != null)
                          Container(width: 1),
                        for (final cell in c.usageCells)
                          SizedBox(width: raftRackUsageCellWidth, child: cell),
                        if (c.otherCell != null)
                          SizedBox(
                            width: raftRackOtherCellWidth,
                            child: c.otherCell,
                          ),
                      ],
                    ),
                    _actionSlot(raftRackActionWidth, action),
                  ],
                  SizedBox(
                    width: raftRackMenuWidth,
                    child: menu ?? const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    };
  }
}

class RaftRackRowSkeleton extends StatelessWidget {
  const RaftRackRowSkeleton({super.key, required this.layout});

  final RaftRackLayout layout;

  @override
  Widget build(BuildContext context) {
    final bars = _startColumn(const [
      RaftSkeleton(width: 112, height: 14),
      SizedBox(height: 6),
      RaftSkeleton(width: 160, height: 10),
      SizedBox(height: 4),
      RaftSkeleton(width: 96, height: 10),
    ]);
    return ExcludeSemantics(
      child: layout == RaftRackLayout.card
          ? RaftCard(padding: const EdgeInsets.all(16), child: bars)
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: bars,
            ),
    );
  }
}

class RaftRackAttentionSummary extends StatelessWidget {
  const RaftRackAttentionSummary({super.key, required this.lines});

  final List<List<Widget>> lines;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = _type(t, RaftTypeScale.callout, color: t.muted);
    return _band(
      t.ui.lineHairline,
      key: const ValueKey('computers-attention-summary'),
      child: DefaultTextStyle.merge(
        style: style,
        child: _startColumn([
          for (final parts in lines)
            Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (var i = 0; i < parts.length; i++) ...[
                  if (i > 0) ExcludeSemantics(child: Text('·', style: style)),
                  parts[i],
                ],
              ],
            ),
        ]),
      ),
    );
  }
}

class RaftRackAttentionSummarySkeleton extends StatelessWidget {
  const RaftRackAttentionSummarySkeleton({super.key, required this.lines});

  final int lines;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: _startColumn([
        for (var i = 0; i < lines.clamp(0, 2); i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: RaftSkeleton(width: i == 0 ? 224 : 160, height: 16),
          ),
      ]),
    ),
  );
}

class RaftRackToolbar extends StatelessWidget {
  const RaftRackToolbar({
    super.key,
    required this.search,
    required this.filters,
    required this.display,
    this.add,
  });

  final Widget search;
  final List<Widget> filters, display;
  final Widget? add;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return _band(
      t.ui.lineHairline,
      key: const ValueKey('computers-rack-toolbar'),
      child: LayoutBuilder(
        builder: (context, box) {
          final controls = [
            ...filters,
            if (filters.isNotEmpty && display.isNotEmpty)
              const SizedBox(width: 4),
            ...display,
          ];
          Widget strip({bool reverse = false}) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: reverse,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: controls,
            ),
          );
          if (box.maxWidth >= 900) {
            return Row(
              spacing: 8,
              children: [
                SizedBox(width: 322, child: search),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: strip(reverse: true),
                  ),
                ),
                ?add,
              ],
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                spacing: 8,
                children: [
                  Expanded(child: search),
                  ?add,
                ],
              ),
              strip(),
            ],
          );
        },
      ),
    );
  }
}

class RaftRackCounts extends StatelessWidget {
  const RaftRackCounts(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => _singleLine(
    text,
    _monoHint(RaftTokens.of(context)),
    key: const ValueKey('computers-rack-counts'),
  );
}

class RaftForceUnbindAgentList extends StatelessWidget {
  const RaftForceUnbindAgentList({
    super.key,
    required this.message,
    required this.listLabel,
    required this.agents,
  });

  final String message, listLabel;
  final List<({String id, String name, String meta})> agents;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Column(
      key: const ValueKey('force-unbind-dialog-body'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        RaftBanner(
          status: RaftBannerRecipeStatus.destructive,
          size: RaftBannerRecipeSize.sm,
          description: message,
        ),
        Semantics(
          label: listLabel,
          container: true,
          child: _startColumn([
            for (final a in agents)
              Padding(
                key: ValueKey('force-unbind-agent-${a.id}'),
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: RaftIcon(RaftGlyph.bot, size: 16, color: t.muted),
                    ),
                    Expanded(
                      child: _startColumn([
                        Text(
                          a.name,
                          style: _type(
                            t,
                            RaftTypeScale.body,
                            color: t.strong,
                            weight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          a.meta,
                          style: _type(
                            t,
                            RaftTypeScale.callout,
                            color: t.muted,
                          ),
                        ),
                      ]),
                    ),
                  ],
                ),
              ),
          ]),
        ),
      ],
    );
  }
}

class RaftRackRecovery extends StatelessWidget {
  const RaftRackRecovery({super.key, this.label, required this.command});

  final String? label;
  final Widget command;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (label != null)
          Text(label!, style: _type(t, RaftTypeScale.footnote, color: t.muted)),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 192, maxWidth: 520),
          child: command,
        ),
      ],
    );
  }
}

class RaftRackMenuSpace extends StatelessWidget {
  const RaftRackMenuSpace({super.key});

  @override
  Widget build(BuildContext context) =>
      const SizedBox.square(dimension: raftRackMenuWidth);
}

class RaftRackScroller extends StatelessWidget {
  const RaftRackScroller({
    super.key,
    required this.layout,
    required this.children,
    this.header,
    this.extraWidth = 0,
  });

  final RaftRackLayout layout;
  final List<Widget> children;
  final Widget? header;
  final double extraWidth;

  static const double listMinWidth =
      raftRackIdentityWidth +
      96 +
      raftRackCellWidth * 2 +
      raftRackActionWidth +
      raftRackMenuWidth +
      raftRackGap * 5 +
      40;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    if (layout != RaftRackLayout.card) {
      final list = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?header,
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: children,
            ),
          ),
        ],
      );
      return ColoredBox(
        color: layout == RaftRackLayout.phone
            ? (t.colors['layer-card'] ?? t.panel)
            : t.canvas,
        child: layout == RaftRackLayout.phone
            ? list
            : LayoutBuilder(
                builder: (context, box) =>
                    box.maxWidth >= listMinWidth + extraWidth
                    ? list
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: listMinWidth + extraWidth,
                          child: list,
                        ),
                      ),
              ),
      );
    }
    return ColoredBox(
      color: t.canvas,
      child: LayoutBuilder(
        builder: (context, box) {
          const gap = raftRackGap, pad = 20.0;
          final perRow =
              ((box.maxWidth - pad * 2 + gap) / (raftRackCardMinWidth + gap))
                  .floor()
                  .clamp(1, 64);
          final rows = <Widget>[];
          var pending = <Widget>[];
          void addRow(Widget row) => rows.add(
            Padding(
              padding: const EdgeInsets.only(bottom: gap),
              child: row,
            ),
          );
          void flush() {
            if (pending.isEmpty) return;
            final cells = pending;
            pending = [];
            addRow(
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: gap,
                  children: [
                    for (var i = 0; i < perRow; i++)
                      Expanded(
                        child: i < cells.length
                            ? cells[i]
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
            );
          }

          for (final child in children) {
            if (child is RaftRackGroupTitle) {
              flush();
              addRow(child);
            } else {
              pending.add(child);
              if (pending.length == perRow) flush();
            }
          }
          flush();
          return ListView(padding: const EdgeInsets.all(pad), children: rows);
        },
      ),
    );
  }
}

class RaftRackSidePanelLayout extends StatelessWidget {
  const RaftRackSidePanelLayout({
    super.key,
    required this.rack,
    required this.width,
    this.panel,
    this.onResize,
    this.onResizeEnd,
    this.resizeLabel = 'Resize profile',
    this.resizeMin = 300,
    this.resizeMax = 600,
    this.resizeDefault = 380,
  });

  final double resizeMin, resizeMax, resizeDefault, width;
  final Widget rack;
  final Widget? panel;
  final ValueChanged<double>? onResize;
  final VoidCallback? onResizeEnd;
  final String resizeLabel;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: rack),
        if (panel != null)
          Container(
            key: const ValueKey('computers-rack-side-panel'),
            width: width,
            color: t.panel,
            foregroundDecoration: BoxDecoration(
              border: RaftPanelEdge.left(context),
            ),
            child: panel,
          ),
      ],
    );
    if (panel == null || onResize == null) return row;
    return Stack(
      fit: StackFit.expand,
      children: [
        row,
        Positioned(
          right: width - RaftPanelResizeHandle.seamOffset,
          top: 0,
          bottom: 0,
          width: RaftPanelResizeHandle.hitExtent,
          child: RaftPanelResizeHandle(
            key: const ValueKey('rack-side-panel-resize-handle'),
            seamLine: true,
            label: resizeLabel,
            value: width,
            reversed: true,
            onChanged: onResize!,
            onChangeEnd: onResizeEnd,
            min: resizeMin,
            max: resizeMax,
            defaultValue: resizeDefault,
          ),
        ),
      ],
    );
  }
}

class RaftRackDropTarget<T extends Object> extends StatelessWidget {
  const RaftRackDropTarget({
    super.key,
    required this.accepts,
    required this.onDrop,
    required this.child,
  });

  final bool Function(T value) accepts;
  final ValueChanged<T> onDrop;
  final Widget child;

  @override
  Widget build(BuildContext context) => DragTarget<T>(
    onWillAcceptWithDetails: (d) => accepts(d.data),
    onAcceptWithDetails: (d) => onDrop(d.data),
    builder: (context, candidates, _) => Container(
      key: const ValueKey('rack-drop-surface'),
      color: candidates.isEmpty
          ? null
          : RaftTokens.of(context).colors['info-soft'],
      child: child,
    ),
  );
}
