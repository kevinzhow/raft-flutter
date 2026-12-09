import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../form_controls.dart';
import '../icons.dart';
import '../localization.dart';
import '../raft/avatar.dart';
import '../raft/badge.dart';
import '../raft/button.dart';
import '../raft/segmented_control.dart';
import '../raft/ui_tokens.dart';
import '../recipes/badge.g.dart';
import '../space.dart';
import '../theme.dart';
import '../tokens/tokens.dart';
import 'agent_context_view_filter.dart';
import 'agent_context_view_model.dart';
import 'agent_context_view_notice.dart';
import 'agent_context_view_steps.dart';
import 'agent_context_view_text.dart';
import 'raft_delivery_parse.dart';

/// Quick jump targets in [RaftAgentContextViewToolbar].
enum AgentContextViewJump { trigger, top, end }

/// Fold bucket for persisted open/collapsed state in the Messages list.
enum AgentContextViewFoldKind { result, text, notice }

/// Persisted open-fold keys owned by the Messages list so rows keep their state
/// when scrolled out of the viewport and back in.
@immutable
final class AgentContextViewFolds {
  const AgentContextViewFolds({
    this.result = const <String>{},
    this.text = const <String>{},
    this.notice = const <String>{},
  });

  static const empty = AgentContextViewFolds();

  final Set<String> result;
  final Set<String> text;
  final Set<String> notice;

  AgentContextViewFolds toggle(AgentContextViewFoldKind kind, String key) {
    Set<String> toggled(Set<String> current) {
      final next = Set<String>.of(current);
      if (!next.remove(key)) next.add(key);
      return Set<String>.unmodifiable(next);
    }

    return switch (kind) {
      AgentContextViewFoldKind.result => AgentContextViewFolds(
        result: toggled(result),
        text: text,
        notice: notice,
      ),
      AgentContextViewFoldKind.text => AgentContextViewFolds(
        result: result,
        text: toggled(text),
        notice: notice,
      ),
      AgentContextViewFoldKind.notice => AgentContextViewFolds(
        result: result,
        text: text,
        notice: toggled(notice),
      ),
    };
  }

  AgentContextViewFolds addAll({
    String? resultKey,
    String? textKey,
    String? noticeKey,
  }) {
    final nextResult = resultKey != null && !result.contains(resultKey)
        ? Set<String>.unmodifiable({...result, resultKey})
        : result;
    final nextText = textKey != null && !text.contains(textKey)
        ? Set<String>.unmodifiable({...text, textKey})
        : text;
    final nextNotice = noticeKey != null && !notice.contains(noticeKey)
        ? Set<String>.unmodifiable({...notice, noticeKey})
        : notice;
    if (identical(nextResult, result) &&
        identical(nextText, text) &&
        identical(nextNotice, notice)) {
      return this;
    }
    return AgentContextViewFolds(
      result: nextResult,
      text: nextText,
      notice: nextNotice,
    );
  }
}

/// Callback for toggling a fold bucket.
typedef AgentContextViewToggleFold = void Function(
  AgentContextViewFoldKind kind,
  String key,
);

/// Scroll request issued by search, filter switches, jumps, or initial mount.
@immutable
sealed class AgentContextViewScrollRequest {
  const AgentContextViewScrollRequest();
}

final class AgentContextViewScrollTop extends AgentContextViewScrollRequest {
  const AgentContextViewScrollTop();
}

final class AgentContextViewScrollToRow extends AgentContextViewScrollRequest {
  const AgentContextViewScrollToRow({
    required this.rowIndex,
    required this.alignment,
    this.revealMatch = false,
  });

  final int rowIndex;
  final double alignment;
  final bool revealMatch;
}

/// Active search state inside [AgentContextViewMessagesController].
@immutable
final class AgentContextViewSearchState {
  const AgentContextViewSearchState({
    required this.pattern,
    required this.matches,
    required this.active,
  });

  final RegExp pattern;
  final AgentContextViewMatches matches;
  final int? active;
}

/// Holds precomputed filter/timeline data, active filter, search, and open folds
/// for one [AgentContextView] so both [RaftAgentContextViewMessageList] and
/// sliver-integrated [RaftAgentContextViewBody] share identical behavior.
class AgentContextViewMessagesController extends ChangeNotifier {
  AgentContextViewMessagesController(this.context)
    : filtered = agentContextViewFilter(context),
      timeline = agentContextViewTimeline(context),
      calls = agentContextViewCallsById(context);

  final AgentContextView context;
  final AgentContextViewFiltered filtered;
  final AgentContextViewTimeline timeline;
  final Map<String, AgentContextViewToolUsePart> calls;

  AgentContextViewFilter _filter = AgentContextViewFilter.all;
  AgentContextViewSearchState? _search;
  AgentContextViewFolds _folds = AgentContextViewFolds.empty;
  AgentContextViewScrollRequest? _pendingScroll;

  /// Key attached to the active search match widget for precise reveal scrolling.
  final GlobalKey currentMatchKey = GlobalKey(
    debugLabel: 'agent-context-view-current-match',
  );

  /// Keys for mounted rows keyed by `(filter, rowIndex)`.
  final Map<int, GlobalKey> _rowKeys = <int, GlobalKey>{};

  GlobalKey rowKey(int rowIndex) => _rowKeys.putIfAbsent(
    rowIndex,
    () => GlobalKey(debugLabel: 'agent-context-view-row-$rowIndex'),
  );

  AgentContextViewFilter get filter => _filter;
  List<AgentContextViewRow> get rows => filtered.rowsFor(_filter);
  Map<AgentContextViewFilter, int> get counts => filtered.countsByFilter;
  AgentContextViewSearchState? get search => _search;
  AgentContextViewFolds get folds => _folds;
  AgentContextViewScrollRequest? get pendingScroll => _pendingScroll;

  AgentContextViewMatch? get activeMatch {
    final s = _search;
    if (s == null || s.active == null || s.matches.total == 0) return null;
    return locateAgentContextViewMatch(s.matches, s.active!);
  }

  AgentContextViewScrollRequest? takePendingScroll() {
    final req = _pendingScroll;
    _pendingScroll = null;
    return req;
  }

  void requestInitialScroll() {
    if (context.messages.isEmpty) return;
    final allRows = filtered.rowsFor(AgentContextViewFilter.all);
    if (allRows.isEmpty) return;
    final trigger = context.trigger;
    final targetRow = trigger != null
        ? agentContextViewRowAtOrAfter(allRows, trigger.messageIndex)
        : allRows.length - 1;
    _pendingScroll = AgentContextViewScrollToRow(
      rowIndex: targetRow,
      alignment: trigger != null ? 0.5 : 0.0,
    );
    notifyListeners();
  }

  void setQuery(String query, {int fromRow = 0}) {
    final pattern = agentContextViewSearchPattern(query);
    if (pattern == null) {
      if (_search != null) {
        _search = null;
        notifyListeners();
      }
      return;
    }
    _searchInRows(pattern, rows, fromRow);
  }

  void stepMatch(int direction) {
    final current = _search;
    if (current == null || current.matches.total == 0) return;
    final total = current.matches.total;
    final nextActive = current.active == null
        ? (direction > 0 ? 0 : total - 1)
        : (current.active! + direction + total) % total;
    _goToMatch(
      AgentContextViewSearchState(
        pattern: current.pattern,
        matches: current.matches,
        active: nextActive,
      ),
    );
  }

  void setFilter(AgentContextViewFilter next, {int currentFirstRow = 0}) {
    if (next == _filter) return;
    final currentRows = rows;
    final nextRows = filtered.rowsFor(next);
    final inViewMessage =
        currentRows.isNotEmpty &&
            currentFirstRow >= 0 &&
            currentFirstRow < currentRows.length
        ? currentRows[currentFirstRow].messageIndex
        : 0;
    final fromRow = nextRows.isNotEmpty
        ? agentContextViewRowAtOrAfter(nextRows, inViewMessage)
        : 0;
    _filter = next;
    _rowKeys.clear();
    if (_search != null) {
      _searchInRows(_search!.pattern, nextRows, fromRow);
    } else {
      if (nextRows.isNotEmpty) {
        _pendingScroll = AgentContextViewScrollToRow(
          rowIndex: fromRow,
          alignment: 0.0,
        );
      }
      notifyListeners();
    }
  }

  void jump(AgentContextViewJump to) {
    switch (to) {
      case AgentContextViewJump.top:
        _pendingScroll = const AgentContextViewScrollTop();
        notifyListeners();
      case AgentContextViewJump.end:
        if (rows.isEmpty) return;
        _pendingScroll = AgentContextViewScrollToRow(
          rowIndex: rows.length - 1,
          alignment: 1.0,
        );
        notifyListeners();
      case AgentContextViewJump.trigger:
        final trigger = context.trigger;
        if (trigger == null) return;
        final shown = rows.any(
          (row) =>
              row.messageIndex == trigger.messageIndex &&
              row.parts.contains(trigger.partIndex),
        );
        if (!shown) {
          _filter = AgentContextViewFilter.all;
          _rowKeys.clear();
          if (_search != null) {
            final nextRows = filtered.rowsFor(AgentContextViewFilter.all);
            final matches = findAgentContextViewMatches(
              context,
              nextRows,
              _search!.pattern,
              filtered.pairs,
            );
            _search = AgentContextViewSearchState(
              pattern: _search!.pattern,
              matches: matches,
              active: matches.total > 0 ? 0 : null,
            );
          }
        }
        final targetRows = shown
            ? rows
            : filtered.rowsFor(AgentContextViewFilter.all);
        final targetRow = agentContextViewRowAtOrAfter(
          targetRows,
          trigger.messageIndex,
        );
        if (targetRow >= 0) {
          _pendingScroll = AgentContextViewScrollToRow(
            rowIndex: targetRow,
            alignment: 0.5,
          );
        }
        notifyListeners();
    }
  }

  void toggleFold(AgentContextViewFoldKind kind, String key) {
    _folds = _folds.toggle(kind, key);
    notifyListeners();
  }

  void _searchInRows(
    RegExp pattern,
    List<AgentContextViewRow> searched,
    int fromRow,
  ) {
    final matches = findAgentContextViewMatches(
      context,
      searched,
      pattern,
      filtered.pairs,
    );
    final active = matches.total > 0
        ? firstAgentContextViewMatchFrom(matches, fromRow)
        : null;
    _goToMatch(
      AgentContextViewSearchState(
        pattern: pattern,
        matches: matches,
        active: active,
      ),
    );
  }

  void _goToMatch(AgentContextViewSearchState next) {
    _search = next;
    if (next.active != null && next.matches.total > 0) {
      final match = locateAgentContextViewMatch(next.matches, next.active!);
      _folds = _unfoldMatch(_folds, match, next.pattern);
      _pendingScroll = AgentContextViewScrollToRow(
        rowIndex: match.row,
        alignment: 0.5,
        revealMatch: true,
      );
    }
    notifyListeners();
  }

  AgentContextViewFolds _unfoldMatch(
    AgentContextViewFolds current,
    AgentContextViewMatch match,
    RegExp pattern,
  ) {
    final message = context.messages[match.messageIndex];
    final part = message.parts[match.partIndex];
    final key = agentContextViewPartKey(match.messageIndex, match.partIndex);
    final delivery = agentContextViewDelivery(message, part);
    if (delivery != null && part is AgentContextViewTextPart) {
      final offset = agentContextViewHitOffset(part.text, pattern, match.hit);
      final segment = raftSegmentAt(delivery.segments, offset);
      if (segment == -1 || delivery.segments[segment] is RaftTextSegment) {
        return current;
      }
      return current.addAll(
        noticeKey: agentContextViewNoticeKey(
          match.messageIndex,
          match.partIndex,
          segment,
        ),
      );
    }
    return current.addAll(
      resultKey: filtered.pairs.callOf[key] ?? key,
      textKey: key,
    );
  }
}

/// Sticky Messages toolbar (`AgentContextViewToolbar.tsx`): search input with
/// match counter & Previous/Next, segmented filter (switching to compact
/// icon+count mode when labels do not fit), and quick jump buttons.
class RaftAgentContextViewToolbar extends StatefulWidget {
  const RaftAgentContextViewToolbar({
    super.key,
    required this.filter,
    required this.counts,
    required this.onFilter,
    required this.onQuery,
    required this.onStep,
    required this.active,
    required this.total,
    required this.hasTrigger,
    required this.onJump,
  });

  final AgentContextViewFilter filter;
  final Map<AgentContextViewFilter, int> counts;
  final ValueChanged<AgentContextViewFilter> onFilter;
  final ValueChanged<String> onQuery;
  final ValueChanged<int> onStep;
  final int? active;
  final int? total;
  final bool hasTrigger;
  final ValueChanged<AgentContextViewJump> onJump;

  @override
  State<RaftAgentContextViewToolbar> createState() =>
      _RaftAgentContextViewToolbarState();
}

class _RaftAgentContextViewToolbarState
    extends State<RaftAgentContextViewToolbar> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _fieldFocus = FocusNode();
  String _committed = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _fieldFocus.dispose();
    super.dispose();
  }

  bool _commit(String query) {
    _debounce?.cancel();
    _debounce = null;
    final trimmed = query.trim();
    if (trimmed == _committed) return false;
    _committed = trimmed;
    widget.onQuery(trimmed);
    return true;
  }

  void _schedule(String query) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: agentContextViewSearchDebounceMs),
      () => _commit(query),
    );
  }

  void _onChanged(String value) {
    // Wait while an IME is composing.
    if (_controller.value.composing.isValid) return;
    _schedule(value);
  }

  void _clear() {
    _controller.clear();
    _commit('');
    _fieldFocus.requestFocus();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (_controller.value.composing.isValid) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      if (!_commit(_controller.text)) {
        final shift = HardwareKeyboard.instance.isShiftPressed;
        widget.onStep(shift ? -1 : 1);
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape &&
        _controller.text.isNotEmpty) {
      _clear();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  double _measureLabeledSegmentsWidth(
    BuildContext context,
    RaftTokens t,
    List<
      ({
        AgentContextViewFilter value,
        String label,
        String count,
        RaftGlyph glyph,
      })
    >
    segments,
  ) {
    final labelStyle = t.scale(
      RaftTypeScale.control,
      weight: FontWeight.w600,
      color: t.ui.foreground,
    );
    final countStyle = t.scale(
      RaftTypeScale.monoMeta,
      mono: true,
      color: t.ui.foregroundMuted,
    );
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);

    // Track horizontal padding (3px * 2) + gaps between items (2px each).
    var total = 6.0 + (segments.length - 1) * 2.0;
    for (final segment in segments) {
      final lp = TextPainter(
        text: TextSpan(text: segment.label, style: labelStyle),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final cp = TextPainter(
        text: TextSpan(text: segment.count, style: countStyle),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      // px-3 (24px) + icon (16px) + 2 gaps (6px each) + label + count.
      total += 24.0 + 16.0 + 12.0 + lp.width + cp.width;
      lp.dispose();
      cp.dispose();
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final margin = agentContextViewColumnMargin(context);
    final searchLabel = raftText(context, 'Search messages');
    final previousLabel = raftTextKeyed(
      context,
      'Previous match',
      'agentContextView.search.previous',
    );
    final nextLabel = raftText(context, 'Next match');
    final clearLabel = raftTextKeyed(
      context,
      'Clear search',
      'agentContextView.search.clear',
    );
    final total = widget.total;
    final active = widget.active;
    final countText = total == null
        ? ''
        : total == 0 || active == null
        ? raftTextKeyed(
            context,
            'No matches',
            'agentContextView.search.noMatches',
          )
        : raftFormat(context, '{active} of {total}', {
            'active': agentContextViewFormatNumber(context, active + 1),
            'total': agentContextViewFormatNumber(context, total),
          });
    final moves = total != null && total > 0;

    final segments =
        <
          ({
            AgentContextViewFilter value,
            String label,
            String count,
            RaftGlyph glyph,
          })
        >[
          (
            value: AgentContextViewFilter.all,
            label: raftTextKeyed(context, 'All', 'agentContextView.filter.all'),
            count: agentContextViewFormatNumber(
              context,
              widget.counts[AgentContextViewFilter.all] ?? 0,
            ),
            glyph: RaftGlyph.list,
          ),
          (
            value: AgentContextViewFilter.conversation,
            label: raftTextZh(context, 'Conversation', '对话'),
            count: agentContextViewFormatNumber(
              context,
              widget.counts[AgentContextViewFilter.conversation] ?? 0,
            ),
            glyph: RaftGlyph.message,
          ),
          (
            value: AgentContextViewFilter.notices,
            label: raftText(context, 'Raft notices'),
            count: agentContextViewFormatNumber(
              context,
              widget.counts[AgentContextViewFilter.notices] ?? 0,
            ),
            glyph: RaftGlyph.inbox,
          ),
          (
            value: AgentContextViewFilter.tools,
            label: raftText(context, 'Tool calls'),
            count: agentContextViewFormatNumber(
              context,
              widget.counts[AgentContextViewFilter.tools] ?? 0,
            ),
            glyph: RaftGlyph.wrench,
          ),
        ];

    final searchGroup = Row(
      key: const ValueKey('agent-context-view-toolbar-search'),
      children: [
        Expanded(
          child: Focus(
            onKeyEvent: _handleKeyEvent,
            child: RaftInputGroup(
              fieldKey: const ValueKey('agent-context-view-search'),
              clearKey: const ValueKey('agent-context-view-search-clear'),
              controller: _controller,
              focusNode: _fieldFocus,
              leading: const RaftInputGroupAddon.icon(RaftGlyph.search),
              hintText: searchLabel,
              semanticLabel: searchLabel,
              onChanged: _onChanged,
              clearLabel: clearLabel,
              onClear: _clear,
              clearOnEscape: true,
              trailing: countText.isEmpty
                  ? null
                  : RaftInputGroupAddon.custom(
                      Padding(
                        padding: const EdgeInsets.only(left: RaftSpace.x2),
                        child: Text(
                          countText,
                          key: const ValueKey(
                            'agent-context-view-search-count',
                          ),
                          maxLines: 1,
                          softWrap: false,
                          style: t.scale(
                            RaftTypeScale.monoMeta,
                            mono: true,
                            color: t.ui.foregroundHint,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(width: RaftSpace.x1),
        RaftButton(
          key: const ValueKey('agent-context-view-search-previous'),
          label: '',
          glyph: RaftGlyph.chevronUp,
          uiVariant: RaftButtonVariant.ghost,
          uiSize: RaftButtonSize.iconMd,
          tooltip: previousLabel,
          semanticLabel: previousLabel,
          onPressed: moves ? () => widget.onStep(-1) : null,
        ),
        const SizedBox(width: RaftSpace.x1),
        RaftButton(
          key: const ValueKey('agent-context-view-search-next'),
          label: '',
          glyph: RaftGlyph.chevronDown,
          uiVariant: RaftButtonVariant.ghost,
          uiSize: RaftButtonSize.iconMd,
          tooltip: nextLabel,
          semanticLabel: nextLabel,
          onPressed: moves ? () => widget.onStep(1) : null,
        ),
      ],
    );

    final jumpsRow = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: RaftSpace.x1,
      children: [
        if (widget.hasTrigger)
          RaftButton(
            key: const ValueKey('agent-context-view-jump-trigger'),
            label: '',
            glyph: RaftGlyph.locateFixed,
            uiVariant: RaftButtonVariant.ghost,
            uiSize: RaftButtonSize.iconMd,
            tooltip: raftText(context, 'Go to the call that sent this message'),
            semanticLabel: raftText(
              context,
              'Go to the call that sent this message',
            ),
            onPressed: () => widget.onJump(AgentContextViewJump.trigger),
          ),
        RaftButton(
          key: const ValueKey('agent-context-view-jump-top'),
          label: '',
          glyph: RaftGlyph.arrowUpToLine,
          uiVariant: RaftButtonVariant.ghost,
          uiSize: RaftButtonSize.iconMd,
          tooltip: raftText(context, 'Go to the top'),
          semanticLabel: raftText(context, 'Go to the top'),
          onPressed: () => widget.onJump(AgentContextViewJump.top),
        ),
        RaftButton(
          key: const ValueKey('agent-context-view-jump-end'),
          label: '',
          glyph: RaftGlyph.arrowDownToLine,
          uiVariant: RaftButtonVariant.ghost,
          uiSize: RaftButtonSize.iconMd,
          tooltip: raftText(context, 'Go to the last message'),
          semanticLabel: raftText(context, 'Go to the last message'),
          onPressed: () => widget.onJump(AgentContextViewJump.end),
        ),
      ],
    );

    final filterAndJumps = Row(
      key: const ValueKey('agent-context-view-toolbar-filters'),
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, room) {
              final needed = _measureLabeledSegmentsWidth(context, t, segments);
              final labelsFit =
                  !room.hasBoundedWidth ||
                  room.maxWidth <= 0 ||
                  needed <= room.maxWidth + 0.5;
              return RaftSegmentedControl<AgentContextViewFilter>(
                key: const ValueKey('agent-context-view-filter'),
                value: widget.filter,
                onChanged: widget.onFilter,
                label: raftText(context, 'Show'),
                visualHeight: t.desktop ? 34 : 32,
                compact: !labelsFit,
                items: [
                  for (final segment in segments)
                    RaftSegmentedOption<AgentContextViewFilter>(
                      value: segment.value,
                      label: segment.label,
                      glyph: segment.glyph,
                      count: segment.count,
                      tooltip: labelsFit ? null : segment.label,
                      itemKey: ValueKey(
                        'agent-context-view-filter-${segment.value.name}',
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(width: RaftSpace.x2),
        jumpsRow,
      ],
    );

    return Container(
      key: const ValueKey('agent-context-view-toolbar'),
      padding: EdgeInsets.symmetric(horizontal: margin, vertical: RaftSpace.x2),
      decoration: BoxDecoration(
        color: t.ui.layerCanvas,
        border: Border(
          bottom: BorderSide(
            color: t.ui.lineHairline,
            width: RaftSpace.hairline,
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              constraints.maxWidth >= (RaftScale.container['3xl'] ?? 768.0);
          if (wide) {
            return Row(
              children: [
                Expanded(child: searchGroup),
                const SizedBox(width: RaftSpace.x1_5),
                Expanded(child: filterAndJumps),
              ],
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x2,
            children: [searchGroup, filterAndJumps],
          );
        },
      ),
    );
  }
}

/// One message row on the context timeline (`AgentContextViewMessageRow.tsx`).
class RaftAgentContextViewMessageRow extends StatelessWidget {
  const RaftAgentContextViewMessageRow({
    super.key,
    required this.message,
    required this.index,
    required this.row,
    required this.messages,
    required this.turn,
    required this.turnKind,
    required this.first,
    required this.last,
    required this.joinTop,
    required this.joinBottom,
    required this.agentName,
    required this.agentAvatarUrl,
    required this.trigger,
    required this.stepOf,
    required this.pairs,
    required this.calls,
    required this.sent,
    required this.folds,
    required this.onToggle,
    this.pattern,
    this.activeMatch,
    this.buildAvatar,
    this.formatMessageTime,
    this.onCopyText,
    this.onOpenUrl,
    this.currentMatchKey,
  });

  final AgentContextViewMessage message;
  final int index;
  final AgentContextViewRow row;
  final List<AgentContextViewMessage> messages;
  final AgentContextViewTurn? turn;
  final AgentContextViewTurnKind turnKind;
  final bool first;
  final bool last;
  final bool joinTop;
  final bool joinBottom;
  final String agentName;
  final String? agentAvatarUrl;
  final AgentContextViewTrigger? trigger;
  final Map<String, int> stepOf;
  final AgentContextViewPairs pairs;
  final Map<String, AgentContextViewToolUsePart> calls;
  final AgentContextViewSentMessage? sent;
  final AgentContextViewFolds folds;
  final AgentContextViewToggleFold onToggle;
  final RegExp? pattern;
  final AgentContextViewMatch? activeMatch;
  final AgentContextViewAvatarBuilder? buildAvatar;
  final AgentContextViewTimeFormatter? formatMessageTime;
  final ValueChanged<String>? onCopyText;
  final ValueChanged<String>? onOpenUrl;
  final GlobalKey? currentMatchKey;

  int? _hitIn(int messageIndex, int partIndex) =>
      activeMatch != null &&
          activeMatch!.messageIndex == messageIndex &&
          activeMatch!.partIndex == partIndex
      ? activeMatch!.hit
      : null;

  AgentContextViewPartSearch? _searchFor(int messageIndex, int partIndex) =>
      pattern == null
      ? null
      : AgentContextViewPartSearch(
          pattern: pattern!,
          hit: _hitIn(messageIndex, partIndex),
        );

  String _speakerName(BuildContext context) {
    if (message.role == AgentContextViewMessageRole.assistant) return agentName;
    if (message.role == AgentContextViewMessageRole.user &&
        row.parts.isNotEmpty &&
        row.parts.every(
          (partIndex) =>
              message.parts[partIndex] is AgentContextViewToolResultPart,
        )) {
      return raftText(context, 'Tool');
    }
    return switch (message.role) {
      AgentContextViewMessageRole.system => raftTextKeyed(
        context,
        'System',
        'agentContextView.role.system',
      ),
      AgentContextViewMessageRole.user => raftText(context, 'User'),
      AgentContextViewMessageRole.tool => raftText(context, 'Tool'),
      AgentContextViewMessageRole.assistant => agentName,
    };
  }

  String _turnTitle(BuildContext context, AgentContextViewTurnKind kind) =>
      switch (kind) {
        AgentContextViewTurnKind.agent => agentName,
        AgentContextViewTurnKind.system => raftTextKeyed(
          context,
          'System',
          'agentContextView.role.system',
        ),
        AgentContextViewTurnKind.user => raftText(context, 'User'),
      };

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final margin = agentContextViewColumnMargin(context);
    final renderAvatar = buildAvatar ?? agentContextViewDefaultAvatar;

    final items = <_RowItem>[];
    final paired = <String>{};
    for (final partIndex in row.parts) {
      final part = message.parts[partIndex];
      final key = agentContextViewPartKey(index, partIndex);
      if (part is AgentContextViewToolUsePart &&
          trigger != null &&
          trigger!.messageIndex == index &&
          trigger!.partIndex == partIndex) {
        final matchKey = _hitIn(index, partIndex) != null
            ? currentMatchKey
            : null;
        items.add(
          _RowItem(
            key: key,
            isStep: false,
            build: (_) => RaftAgentContextViewSendStep(
              call: part,
              step: stepOf[key],
              index: index,
              sent: sent,
              agentName: agentName,
              agentAvatarUrl: agentAvatarUrl,
              open: folds.result.contains(key),
              onToggle: () => onToggle(AgentContextViewFoldKind.result, key),
              inputOpen: folds.text.contains(key),
              onToggleInput: () => onToggle(AgentContextViewFoldKind.text, key),
              search: _searchFor(index, partIndex),
              buildAvatar: buildAvatar,
              formatMessageTime: formatMessageTime,
              onCopyText: onCopyText,
              onOpenUrl: onOpenUrl,
              currentMatchKey: matchKey,
            ),
          ),
        );
        continue;
      }
      if (part is AgentContextViewToolUsePart) {
        final place = pairs.resultOf[key];
        final inRow =
            place != null &&
            row.members.any(
              (m) =>
                  m.messageIndex == place.messageIndex &&
                  m.parts.contains(place.partIndex),
            );
        if (inRow) {
          paired.add(
            agentContextViewPartKey(place.messageIndex, place.partIndex),
          );
        }
        final resultKey = inRow
            ? agentContextViewPartKey(place.messageIndex, place.partIndex)
            : null;
        final stepResult = inRow
            ? AgentContextViewStepResult(
                part:
                    messages[place.messageIndex].parts[place.partIndex]
                        as AgentContextViewToolResultPart,
                messageIndex: place.messageIndex,
              )
            : null;
        final matchKey =
            _hitIn(index, partIndex) != null ||
                (inRow && _hitIn(place.messageIndex, place.partIndex) != null)
            ? currentMatchKey
            : null;
        items.add(
          _RowItem(
            key: key,
            isStep: true,
            build: (join) => RaftAgentContextViewToolStep(
              joinTop: join.top,
              joinBottom: join.bottom,
              call: part,
              step: stepOf[key],
              result: stepResult,
              open: folds.result.contains(key),
              onToggle: () => onToggle(AgentContextViewFoldKind.result, key),
              inputOpen: folds.text.contains(key),
              onToggleInput: () => onToggle(AgentContextViewFoldKind.text, key),
              outputOpen: resultKey != null && folds.text.contains(resultKey),
              onToggleOutput: () {
                if (resultKey != null) {
                  onToggle(AgentContextViewFoldKind.text, resultKey);
                }
              },
              callSearch: _searchFor(index, partIndex),
              resultSearch: inRow
                  ? _searchFor(place.messageIndex, place.partIndex)
                  : null,
              onCopyText: onCopyText,
              currentMatchKey: matchKey,
            ),
          ),
        );
        continue;
      }
      final delivery = agentContextViewDelivery(message, part);
      if (delivery != null && part is AgentContextViewTextPart) {
        final matchKey = _hitIn(index, partIndex) != null
            ? currentMatchKey
            : null;
        items.add(
          _RowItem(
            key: key,
            isStep: false,
            build: (_) => RaftAgentContextViewRaftNotice(
              text: part.text,
              delivery: delivery,
              isOpen: (segment) => folds.notice.contains(
                agentContextViewNoticeKey(index, partIndex, segment),
              ),
              onToggle: (segment) => onToggle(
                AgentContextViewFoldKind.notice,
                agentContextViewNoticeKey(index, partIndex, segment),
              ),
              search: _searchFor(index, partIndex),
              formatMessageTime: formatMessageTime,
              onCopyText: onCopyText,
              currentMatchKey: matchKey,
            ),
          ),
        );
        continue;
      }
      items.add(
        _RowItem(
          key: key,
          isStep: false,
          build: (_) => _buildPart(context, message, index, partIndex),
        ),
      );
    }

    for (final member in row.members) {
      for (final partIndex in member.parts) {
        final key = agentContextViewPartKey(member.messageIndex, partIndex);
        if (paired.contains(key)) continue;
        items.add(
          _RowItem(
            key: key,
            isStep: false,
            build: (_) => _buildPart(
              context,
              messages[member.messageIndex],
              member.messageIndex,
              partIndex,
            ),
          ),
        );
      }
    }

    final rangeLabel = turn == null
        ? null
        : turn!.first == turn!.last
        ? raftFormat(context, '#{index}', {'index': turn!.first})
        : raftFormat(context, '#{first}–#{last}', {
            'first': turn!.first,
            'last': turn!.last,
          });
    final turnMeta = turn == null
        ? null
        : turn!.kind == AgentContextViewTurnKind.agent && turn!.steps > 0
        ? agentContextViewFormatIcu(
            context,
            '{count, plural, one {# step} other {# steps}}',
            {'count': turn!.steps},
          )
        : turn!.kind == AgentContextViewTurnKind.user && turn!.fromRaft
        ? raftText(context, 'from Raft')
        : null;

    final rowLabel = raftFormat(context, '{name} {index}', {
      'name': _speakerName(context),
      'index': raftFormat(context, '#{index}', {'index': index}),
    });

    final Widget? turnMark = turn == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: RaftSpace.x2),
            child: Center(
              child: turnKind == AgentContextViewTurnKind.agent
                  ? renderAvatar(
                      context,
                      isAgent: true,
                      name: agentName,
                      avatarUrl: agentAvatarUrl,
                      size: RaftAvatarSize.md,
                    )
                  : Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: t.ui.layerCanvas,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: t.ui.lineHairline,
                          width: RaftSpace.hairline,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: RaftIcon(
                        turnKind == AgentContextViewTurnKind.user
                            ? RaftGlyph.user
                            : RaftGlyph.scrollText,
                        size: 16,
                        color: t.ui.foregroundMuted,
                      ),
                    ),
            ),
          );

    // Rail geometry: centered in the 35px gutter (`columnMargin + 17`),
    // starts at y=20 on the first row and stops at y=20 on the last row.
    final showRail = !(first && last);

    return Semantics(
      label: rowLabel,
      container: true,
      child: Stack(
        children: [
          if (showRail)
            PositionedDirectional(
              start: margin + 17,
              top: first ? RaftSpace.x5 : 0,
              bottom: last ? null : 0,
              height: last ? RaftSpace.x5 : null,
              width: RaftSpace.hairline,
              child: ColoredBox(
                key: const ValueKey('agent-context-view-rail'),
                color: t.ui.lineHairline,
              ),
            ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: margin),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: RaftAvatarSize.md.extent,
                  child: turnMark ?? const SizedBox.shrink(),
                ),
                const SizedBox(width: RaftSpace.x3),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: joinTop ? 0 : RaftSpace.x2,
                      bottom: joinBottom ? 0 : RaftSpace.x2,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (turn != null)
                          Row(
                            key: const ValueKey(
                              'agent-context-view-row-header',
                            ),
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        _turnTitle(context, turn!.kind),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.scale(
                                          RaftTypeScale.subhead,
                                          weight: FontWeight.w700,
                                          color: t.ui.foreground,
                                        ),
                                      ),
                                    ),
                                    if (turnMeta != null) ...[
                                      const SizedBox(width: RaftSpace.x1_5),
                                      Text(
                                        '·',
                                        maxLines: 1,
                                        style: t.scale(
                                          RaftTypeScale.caption,
                                          color: t.ui.foregroundMuted,
                                        ),
                                      ),
                                      const SizedBox(width: RaftSpace.x1_5),
                                      Text(
                                        turnMeta,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.scale(
                                          RaftTypeScale.caption,
                                          color: t.ui.foregroundMuted,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (rangeLabel != null) ...[
                                const SizedBox(width: RaftSpace.x2),
                                Text(
                                  rangeLabel,
                                  style: t
                                      .scale(
                                        RaftTypeScale.monoMeta,
                                        mono: true,
                                        color: t.ui.foregroundHint,
                                      )
                                      .copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                              ],
                            ],
                          ),
                        for (var at = 0; at < items.length; at++)
                          _buildItemSlot(items, at),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemSlot(List<_RowItem> items, int at) {
    final item = items[at];
    final above = at == 0 ? joinTop : item.isStep && items[at - 1].isStep;
    final below = at == items.length - 1
        ? joinBottom
        : item.isStep && items[at + 1].isStep;
    final spaced = at == 0 ? turn != null : !above;
    final child = item.build((
      top: item.isStep && above,
      bottom: item.isStep && below,
    ));
    if (!spaced) return child;
    return Padding(
      padding: const EdgeInsets.only(top: RaftSpace.x2),
      child: child,
    );
  }

  Widget _buildPart(
    BuildContext context,
    AgentContextViewMessage msg,
    int messageIndex,
    int partIndex,
  ) {
    final t = RaftTokens.of(context);
    final part = msg.parts[partIndex];
    final key = agentContextViewPartKey(messageIndex, partIndex);
    final search = _searchFor(messageIndex, partIndex);
    final matchKey = _hitIn(messageIndex, partIndex) != null
        ? currentMatchKey
        : null;
    final textOpen = folds.text.contains(key);
    final resultOpen = folds.result.contains(key);

    switch (part) {
      case AgentContextViewTextPart(:final text):
        return RaftAgentContextViewFoldedText(
          text: text,
          markdown: true,
          open: textOpen,
          onToggle: () => onToggle(AgentContextViewFoldKind.text, key),
          search: search,
          onOpenUrl: onOpenUrl,
          currentMatchKey: matchKey,
        );
      case AgentContextViewThinkingPart(:final text):
        if (text == null) {
          return Align(
            alignment: AlignmentDirectional.centerStart,
            child: RaftBadge(
              key: const ValueKey('agent-context-view-thinking-hidden'),
              appearance: RaftBadgeRecipeAppearance.soft,
              variant: RaftBadgeRecipeVariant.muted,
              label: raftText(context, 'Thinking · hidden'),
            ),
          );
        }
        return RaftAgentContextViewCodeCard(
          title: Text(raftText(context, 'Thinking block')),
          text: text,
          open: textOpen,
          onToggle: () => onToggle(AgentContextViewFoldKind.text, key),
          search: search,
          currentMatchKey: matchKey,
        );
      case final AgentContextViewToolUsePart toolUse:
        return RaftAgentContextViewToolCall(
          part: toolUse,
          open: textOpen,
          onToggle: () => onToggle(AgentContextViewFoldKind.text, key),
          search: search,
          onCopyText: onCopyText,
          currentMatchKey: matchKey,
        );
      case final AgentContextViewToolResultPart toolResult:
        final call = toolResult.toolUseId != null
            ? calls[toolResult.toolUseId!]
            : null;
        return RaftAgentContextViewToolResult(
          part: toolResult,
          call: call,
          expanded: resultOpen,
          onExpand: () => onToggle(AgentContextViewFoldKind.result, key),
          textOpen: textOpen,
          onToggleText: () => onToggle(AgentContextViewFoldKind.text, key),
          search: search,
          currentMatchKey: matchKey,
        );
      case AgentContextViewImagePart(:final mediaType, :final sizeBytes):
        final unknown = raftTextKeyed(
          context,
          'Unknown',
          'agentContextView.unknown',
        );
        return RaftAgentContextViewHint(
          glyph: RaftGlyph.image,
          text: raftFormat(context, 'Image · {type} · {size} · not shown', {
            'type': mediaType ?? unknown,
            'size': sizeBytes == null
                ? unknown
                : agentContextViewFormatFileSize(context, sizeBytes),
          }),
        );
      case AgentContextViewCompactionPart(:final text):
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x2,
          children: [
            Row(
              spacing: RaftSpace.x3,
              children: [
                Expanded(
                  child: SizedBox(
                    height: RaftSpace.hairline,
                    child: ColoredBox(color: t.ui.lineHairline),
                  ),
                ),
                Text(
                  raftText(context, 'Earlier conversation compacted'),
                  style: t.scale(
                    RaftTypeScale.callout,
                    color: t.ui.foregroundMuted,
                  ),
                ),
                Expanded(
                  child: SizedBox(
                    height: RaftSpace.hairline,
                    child: ColoredBox(color: t.ui.lineHairline),
                  ),
                ),
              ],
            ),
            if (text == null)
              RaftAgentContextViewHint(
                text: raftText(
                  context,
                  'The summary is encrypted and not shown.',
                ),
              )
            else
              RaftAgentContextViewCodeCard(
                title: Text(raftText(context, 'Summary')),
                text: text,
                open: textOpen,
                onToggle: () => onToggle(AgentContextViewFoldKind.text, key),
                search: search,
                currentMatchKey: matchKey,
              ),
          ],
        );
      case AgentContextViewUnknownPart(:final originalKind):
        return RaftAgentContextViewHint(
          key: const ValueKey('agent-context-view-unknown-part'),
          glyph: RaftGlyph.circleHelp,
          text: raftFormat(
            context,
            "A part this version can't show yet ({kind})",
            {'kind': originalKind},
          ),
        );
    }
  }
}

final class _RowItem {
  const _RowItem({
    required this.key,
    required this.isStep,
    required this.build,
  });

  final String key;
  final bool isStep;
  final Widget Function(({bool top, bool bottom}) join) build;
}

/// Builds a [RaftAgentContextViewMessageRow] at [rowIndex] from [controller].
Widget buildAgentContextViewMessageRowItem({
  required AgentContextViewMessagesController controller,
  required int rowIndex,
  required String agentName,
  required String? agentAvatarUrl,
  required AgentContextViewSentMessage? sent,
  AgentContextViewAvatarBuilder? buildAvatar,
  AgentContextViewTimeFormatter? formatMessageTime,
  ValueChanged<String>? onCopyText,
  ValueChanged<String>? onOpenUrl,
}) {
  final context = controller.context;
  final rows = controller.rows;
  final row = rows[rowIndex];
  final trigger = context.trigger;
  final triggerShown =
      trigger != null &&
      trigger.messageIndex == row.messageIndex &&
      row.parts.contains(trigger.partIndex);
  final timeline = controller.timeline;
  final turnIndex = timeline.turnOf[row.messageIndex];
  final previous = rowIndex > 0 ? rows[rowIndex - 1] : null;
  final startsTurn =
      previous == null || timeline.turnOf[previous.messageIndex] != turnIndex;
  final next = rowIndex + 1 < rows.length ? rows[rowIndex + 1] : null;
  final edges = agentContextViewRowStepEdges(context, row);
  final joinTop =
      !startsTurn &&
      edges.starts &&
      agentContextViewRowStepEdges(context, previous).ends;
  final joinBottom =
      next != null &&
      timeline.turnOf[next.messageIndex] == turnIndex &&
      edges.ends &&
      agentContextViewRowStepEdges(context, next).starts;
  final activeMatch = controller.activeMatch;

  return KeyedSubtree(
    key: controller.rowKey(rowIndex),
    child: RaftAgentContextViewMessageRow(
      message: context.messages[row.messageIndex],
      index: row.messageIndex,
      row: row,
      messages: context.messages,
      turn: startsTurn ? timeline.turns[turnIndex] : null,
      turnKind: timeline.turns[turnIndex].kind,
      first: rowIndex == 0,
      last: rowIndex == rows.length - 1,
      joinTop: joinTop,
      joinBottom: joinBottom,
      agentName: agentName,
      agentAvatarUrl: agentAvatarUrl,
      trigger: triggerShown ? trigger : null,
      stepOf: timeline.stepOf,
      pairs: controller.filtered.pairs,
      calls: controller.calls,
      sent: sent,
      folds: controller.folds,
      onToggle: controller.toggleFold,
      pattern: controller.search?.pattern,
      activeMatch: activeMatch?.row == rowIndex ? activeMatch : null,
      buildAvatar: buildAvatar,
      formatMessageTime: formatMessageTime,
      onCopyText: onCopyText,
      onOpenUrl: onOpenUrl,
      currentMatchKey: controller.currentMatchKey,
    ),
  );
}

/// Standalone Messages list widget (`AgentContextViewMessageList.tsx`) with
/// toolbar, empty-filter hint, and message rows.
///
/// When hosted inside [RaftAgentContextViewBody]'s `CustomScrollView`, the body
/// mounts [RaftAgentContextViewToolbar] in a `PinnedHeaderSliver` + rows in a
/// `SliverList.builder` driven by the same [AgentContextViewMessagesController].
class RaftAgentContextViewMessageList extends StatefulWidget {
  const RaftAgentContextViewMessageList({
    super.key,
    required this.context,
    required this.agentName,
    required this.agentAvatarUrl,
    this.sent,
    this.controller,
    this.scrollController,
    this.autoScrollToTrigger = true,
    this.buildAvatar,
    this.formatMessageTime,
    this.onCopyText,
    this.onOpenUrl,
  });

  final AgentContextView context;
  final String agentName;
  final String? agentAvatarUrl;
  final AgentContextViewSentMessage? sent;
  final AgentContextViewMessagesController? controller;
  final ScrollController? scrollController;
  final bool autoScrollToTrigger;
  final AgentContextViewAvatarBuilder? buildAvatar;
  final AgentContextViewTimeFormatter? formatMessageTime;
  final ValueChanged<String>? onCopyText;
  final ValueChanged<String>? onOpenUrl;

  @override
  State<RaftAgentContextViewMessageList> createState() =>
      _RaftAgentContextViewMessageListState();
}

class _RaftAgentContextViewMessageListState
    extends State<RaftAgentContextViewMessageList> {
  AgentContextViewMessagesController? _ownedController;

  AgentContextViewMessagesController get _controller =>
      widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _ownedController = AgentContextViewMessagesController(widget.context);
    }
    _controller.addListener(_onChanged);
    if (widget.autoScrollToTrigger) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.requestInitialScroll();
      });
    }
  }

  @override
  void didUpdateWidget(RaftAgentContextViewMessageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        (widget.controller == null && oldWidget.context != widget.context)) {
      (oldWidget.controller ?? _ownedController)?.removeListener(_onChanged);
      _ownedController?.dispose();
      _ownedController = widget.controller == null
          ? AgentContextViewMessagesController(widget.context)
          : null;
      _controller.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _ownedController?.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {});
    final req = _controller.takePendingScroll();
    if (req != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        executeAgentContextViewScrollRequest(
          request: req,
          controller: _controller,
          scrollController: widget.scrollController,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final margin = agentContextViewColumnMargin(context);
    final rows = _controller.rows;
    final search = _controller.search;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftAgentContextViewToolbar(
          filter: _controller.filter,
          counts: _controller.counts,
          onFilter: _controller.setFilter,
          onQuery: _controller.setQuery,
          onStep: _controller.stepMatch,
          active: search?.active,
          total: search?.matches.total,
          hasTrigger: widget.context.trigger != null,
          onJump: _controller.jump,
        ),
        if (rows.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: margin,
              vertical: RaftSpace.x3,
            ),
            child: RaftAgentContextViewHint(
              key: const ValueKey('agent-context-view-filter-empty'),
              text: raftText(context, 'No messages to show with this filter.'),
            ),
          )
        else
          Column(
            key: const ValueKey('agent-context-view-message-list'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < rows.length; i++)
                buildAgentContextViewMessageRowItem(
                  controller: _controller,
                  rowIndex: i,
                  agentName: widget.agentName,
                  agentAvatarUrl: widget.agentAvatarUrl,
                  sent: widget.sent,
                  buildAvatar: widget.buildAvatar,
                  formatMessageTime: widget.formatMessageTime,
                  onCopyText: widget.onCopyText,
                  onOpenUrl: widget.onOpenUrl,
                ),
            ],
          ),
      ],
    );
  }
}

/// Applies a pending [AgentContextViewScrollRequest] to a scrollable viewport,
/// handling both already-mounted rows and virtualized offscreen rows cleanly.
void executeAgentContextViewScrollRequest({
  required AgentContextViewScrollRequest request,
  required AgentContextViewMessagesController controller,
  ScrollController? scrollController,
  int remainingAttempts = 3,
}) {
  switch (request) {
    case AgentContextViewScrollTop():
      if (scrollController != null && scrollController.hasClients) {
        scrollController.jumpTo(0);
      }
    case AgentContextViewScrollToRow(
      :final rowIndex,
      :final alignment,
      :final revealMatch,
    ):
      if (revealMatch) {
        final matchCtx = controller.currentMatchKey.currentContext;
        if (matchCtx != null) {
          unawaited(
            Scrollable.ensureVisible(
              matchCtx,
              alignment: 0.5,
              duration: Duration.zero,
            ),
          );
          return;
        }
      }
      final rowCtx = controller.rowKey(rowIndex).currentContext;
      if (rowCtx != null) {
        unawaited(
          Scrollable.ensureVisible(
            rowCtx,
            alignment: alignment,
            duration: Duration.zero,
          ),
        );
        if (revealMatch && remainingAttempts > 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final matchCtx = controller.currentMatchKey.currentContext;
            if (matchCtx != null) {
              unawaited(
                Scrollable.ensureVisible(
                  matchCtx,
                  alignment: 0.5,
                  duration: Duration.zero,
                ),
              );
            }
          });
        }
        return;
      }
      if (scrollController == null || !scrollController.hasClients) return;
      final totalRows = controller.rows.length;
      if (totalRows <= 0) return;
      final maxExtent = scrollController.position.maxScrollExtent;
      final fraction = totalRows == 1 ? 1.0 : rowIndex / (totalRows - 1);
      final targetOffset = (maxExtent * fraction).clamp(0.0, maxExtent);
      scrollController.jumpTo(targetOffset);
      if (remainingAttempts > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          executeAgentContextViewScrollRequest(
            request: request,
            controller: controller,
            scrollController: scrollController,
            remainingAttempts: remainingAttempts - 1,
          );
        });
      }
  }
}
