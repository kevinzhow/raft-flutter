import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import 'agent_typing_line_host.dart' show agentTypingInsetKey;
import 'message_selection.dart';

import '../data/thread_unread_by_parent.dart';
import '../data/workspace_controller.dart';

enum RowPlacement { above, visible, below }

class LoadedRange {
  const LoadedRange({this.oldestAt, this.newestAt, this.hasNewer = false});
  final DateTime? oldestAt, newestAt;

  final bool hasNewer;
}

class ThreadJumpTargets {
  const ThreadJumpTargets(this.above, this.below);
  final List<Map<String, dynamic>> above, below;

  Map<String, dynamic>? get nearestBelow => below.firstOrNull;
  Map<String, dynamic>? get earliestAbove => above.firstOrNull;
}

DateTime? _time(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

ThreadJumpTargets placeJumpTargets(
  List<Map<String, dynamic>> threads,
  Map<String, RowPlacement> measured,
  LoadedRange range, {
  DateTime? viewTop,
  DateTime? viewBottom,
  List<String> loadedIds = const [],
  List<String> visibleIds = const [],
}) {
  final above = <Map<String, dynamic>>[], below = <Map<String, dynamic>>[];
  final indexes = {for (final (index, id) in loadedIds.indexed) id: index};
  final first = indexes[visibleIds.firstOrNull];
  final last = indexes[visibleIds.lastOrNull];
  RowPlacement? byIndex(Object? id) {
    final index = indexes[id];
    if (index == null || first == null || last == null) return null;
    if (index < first) return RowPlacement.above;
    if (index > last) return RowPlacement.below;
    return RowPlacement.visible;
  }

  for (final thread in threads) {
    final parent = thread['parentMessageId'];
    final at = _time(thread['parentMessageCreatedAt']);
    final placement =
        (parent is String ? measured[parent] : null) ??
        byIndex(parent) ??
        _placeUnbuilt(at, range, viewTop, viewBottom);
    switch (placement) {
      case RowPlacement.above:
        above.add(thread);
      case RowPlacement.below:
        below.add(thread);
      case RowPlacement.visible:
        break;
    }
  }
  return ThreadJumpTargets(above, below);
}

RowPlacement _placeUnbuilt(
  DateTime? at,
  LoadedRange range,
  DateTime? viewTop,
  DateTime? viewBottom,
) {
  if (at != null) {
    if (viewBottom != null && at.isAfter(viewBottom)) return RowPlacement.below;
    if (viewTop != null && at.isBefore(viewTop)) return RowPlacement.above;
    if (viewTop != null && viewBottom != null) return RowPlacement.visible;
  }
  final newest = range.newestAt;
  if (range.hasNewer && newest != null && at != null && at.isAfter(newest)) {
    return RowPlacement.below;
  }
  return RowPlacement.above;
}

({Map<String, RowPlacement> placements, List<String> visible})
measureTimelineRows(Element scope) {
  final placements = <String, RowPlacement>{};
  final visible = <({double top, String id})>[];
  void visit(Element element) {
    final key = element.widget.key;
    if (key is ValueKey<String> && key.value.startsWith('message-wrapper-')) {
      final row = element.renderObject;
      final Object? clip = row == null
          ? null
          : RenderAbstractViewport.maybeOf(row);
      if (row is RenderBox &&
          clip is RenderBox &&
          row.attached &&
          row.hasSize &&
          clip.hasSize) {
        final top =
            row.localToGlobal(Offset.zero).dy -
            clip.localToGlobal(Offset.zero).dy;
        final id = key.value.substring('message-wrapper-'.length);
        final placement = top + row.size.height <= 0
            ? RowPlacement.above
            : top >= clip.size.height
            ? RowPlacement.below
            : RowPlacement.visible;
        placements[id] = placement;
        if (placement == RowPlacement.visible) visible.add((top: top, id: id));
      }
      return;
    }
    element.visitChildren(visit);
  }

  scope.visitChildren(visit);
  visible.sort((a, b) => a.top.compareTo(b.top));
  return (placements: placements, visible: [for (final v in visible) v.id]);
}

class ChatBottomControls extends StatefulWidget {
  const ChatBottomControls({
    super.key,
    required this.controller,
    required this.rows,
    required this.hasNewer,
    required this.scroll,
    required this.showBottom,
    required this.bottomCount,
    required this.onBottom,
    this.onLoadedJump,
    this.thread = false,
    this.selection,
  });
  final WorkspaceController controller;

  final List<RaftMessage> rows;
  final bool hasNewer, showBottom, thread;
  final Listenable scroll;
  final MessageSelection? selection;

  final int bottomCount;
  final VoidCallback onBottom;
  final ValueChanged<String>? onLoadedJump;

  @override
  State<ChatBottomControls> createState() => _ChatBottomControlsState();
}

class _ChatBottomControlsState extends State<ChatBottomControls> {
  static const _settle = Duration(milliseconds: 120);

  WorkspaceController get w => widget.controller;
  Timer? _timer;
  ({Map<String, RowPlacement> placements, List<String> visible}) _measured = (
    placements: const {},
    visible: const [],
  );
  ({String channel, int count})? _dismissed;
  String _renderKey = '';
  Object? _pendingJump;
  String? _busyChannel;
  bool _measuredOnce = false;

  RaftChannel? get _channel => w.channel;

  bool get _eligible {
    final channel = _channel;
    return !widget.thread &&
        channel != null &&
        channel.type != 'dm' &&
        channel.type != 'thread';
  }

  List<Map<String, dynamic>> get _threads => _eligible
      ? orderParentUnreadThreadsForJump(w.followedThreads.threads, _channel!.id)
      : const [];

  @override
  void initState() {
    super.initState();
    w.followedThreads.addListener(_changed);
    widget.scroll.addListener(_scrolled);
    widget.selection?.addListener(_selectionChanged);
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(ChatBottomControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.scroll, widget.scroll)) {
      oldWidget.scroll.removeListener(_scrolled);
      widget.scroll.addListener(_scrolled);
    }
    if (!identical(oldWidget.selection, widget.selection)) {
      oldWidget.selection?.removeListener(_selectionChanged);
      widget.selection?.addListener(_selectionChanged);
      _selectionChanged();
    }
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.followedThreads.removeListener(_changed);
      w.followedThreads.addListener(_changed);
    }
    final key =
        '${widget.rows.length}:${widget.rows.firstOrNull?.id}:'
        '${widget.rows.lastOrNull?.id}';
    if (key != _renderKey) {
      _renderKey = key;
      _scheduleMeasure();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    w.followedThreads.removeListener(_changed);
    widget.scroll.removeListener(_scrolled);
    widget.selection?.removeListener(_selectionChanged);
    super.dispose();
  }

  void _changed() {
    if (_eligible) w.followedThreads.ensure();
    if (mounted) setState(() {});
    _scheduleMeasure();
  }

  void _scrolled() => _scheduleMeasure(delay: _settle);

  void _selectionChanged() => _scheduleMeasure();

  void _scheduleMeasure({Duration delay = Duration.zero}) {
    if ((_threads.isEmpty && widget.selection?.anchorId == null) ||
        _timer?.isActive == true && delay == _settle) {
      return;
    }
    _timer?.cancel();
    // ignore: raft_lints/avoid_unreviewed_idle_work -- One-shot measure of the built rows after a scroll settles or the rows change; it schedules nothing itself and is cancelled in dispose.
    _timer = Timer(delay, () {
      if (!mounted) return;
      // ignore: raft_lints/avoid_unreviewed_idle_work -- Single post-frame read of the laid-out rows after a rebuild.
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
      // ignore: raft_lints/avoid_unreviewed_idle_work -- Requests the one frame the read above waits for.
      WidgetsBinding.instance.ensureVisualUpdate();
    });
  }

  void _measure() {
    if (!mounted) return;
    Element? scope;
    context.visitAncestorElements((element) {
      if (element.widget is Stack &&
          element.widget.key != agentTypingInsetKey) {
        scope = element;
        return false;
      }
      return true;
    });
    if (scope == null) return;
    final next = measureTimelineRows(scope!);
    if (_sameMeasure(next)) return;
    setState(() => _measured = next);
  }

  bool _sameMeasure(
    ({Map<String, RowPlacement> placements, List<String> visible}) next,
  ) {
    if (next.visible.length != _measured.visible.length ||
        next.placements.length != _measured.placements.length) {
      return false;
    }
    for (var i = 0; i < next.visible.length; i++) {
      if (next.visible[i] != _measured.visible[i]) return false;
    }
    for (final entry in next.placements.entries) {
      if (_measured.placements[entry.key] != entry.value) return false;
    }
    return true;
  }

  LoadedRange get _range => LoadedRange(
    oldestAt: _time(widget.rows.firstOrNull?.json['createdAt']),
    newestAt: _time(widget.rows.lastOrNull?.json['createdAt']),
    hasNewer: widget.hasNewer,
  );

  ThreadJumpTargets _targets(List<Map<String, dynamic>> threads) {
    final created = <String, DateTime?>{
      if (_measured.visible.isNotEmpty)
        for (final row in widget.rows)
          if (_measured.visible.contains(row.id))
            row.id: _time(row.json['createdAt']),
    };
    return placeJumpTargets(
      threads,
      _measured.placements,
      _range,
      viewTop: created[_measured.visible.firstOrNull],
      viewBottom: created[_measured.visible.lastOrNull],
      loadedIds: [for (final row in widget.rows) row.id],
      visibleIds: _measured.visible,
    );
  }

  Future<void> _jump(Map<String, dynamic> thread) async {
    final channel = _channel, parent = thread['parentMessageId'];
    if (channel == null || parent is! String || _busyChannel == channel.id) {
      return;
    }
    final threadId = thread['threadChannelId'];
    if (threadId is String &&
        thread['parentInHistory'] == false &&
        thread['repliesInHistory'] == true) {
      await w.openThreadIdentity(
        parentChannelId: channel.id,
        parentMessageId: parent,
        initialThreadChannelId: threadId,
      );
      return;
    }
    final locate = widget.onLoadedJump;
    if (locate != null && widget.rows.any((row) => row.id == parent)) {
      locate(parent);
      return;
    }

    final request = Object();
    final authority = w.client.generation;
    setState(() {
      _pendingJump = request;
      _busyChannel = channel.id;
    });
    try {
      await w.jumpToMessage(channel.id, parent);
      if (mounted &&
          _pendingJump == request &&
          w.client.generation == authority &&
          _channel?.id == channel.id &&
          threadId is String &&
          w.messageDomain.contextLoadError ==
              MessageContextLoadError.beyondHistory) {
        await w.conversationReads.markAllRead(threadId);
      }
    } catch (_) {
    } finally {
      if (mounted && _pendingJump == request) {
        setState(() {
          _pendingJump = null;
          _busyChannel = null;
        });
      }
    }
  }

  Widget _pill(
    BuildContext context,
    bool up,
    Map<String, dynamic> target,
    int total,
  ) => RaftThreadUnreadJumpPill(
    up: up,
    busy: _busyChannel == _channel?.id,
    label: _busyChannel == _channel?.id
        ? raftText(context, 'Loading thread…')
        : raftFormat(
            context,
            up
                ? 'Earliest unread thread ({count})'
                : 'Next unread thread ({count})',
            {'count': total},
          ),
    dismissLabel: raftText(context, 'Dismiss'),
    onJump: () => _jump(target),
    onDismiss: () =>
        setState(() => _dismissed = (channel: _channel!.id, count: total)),
  );

  @override
  Widget build(BuildContext context) {
    final bottom = widget.showBottom
        ? RaftTimelineBottomButtonBody(
            label: widget.bottomCount > 0
                ? raftFormat(
                    context,
                    widget.thread ? '{count} New' : '{count} New Messages',
                    {'count': widget.bottomCount},
                  )
                : raftText(
                    context,
                    widget.thread ? 'Back to bottom' : 'Back to Bottom',
                  ),
            onPressed: widget.onBottom,
          )
        : null;
    final threads = _threads;
    if (widget.selection case final selection? when selection.active) {
      final range = selection.rangeToVisible(_measured.visible);
      return RaftTimelineBottomControls(
        button: bottom,
        pill: range == null
            ? null
            : RaftButton(
                label: raftText(context, 'Select to here'),
                glyph: range.anchorAbove
                    ? RaftGlyph.arrowUp
                    : RaftGlyph.arrowDown,
                tone: RaftButtonRecipeVariant.outline,
                size: RaftButtonRecipeSize.sm,
                onPressed: () => selection.selectToVisible(_measured.visible),
              ),
      );
    }
    if (threads.isEmpty) {
      _measuredOnce = false;
    } else if (!_measuredOnce) {
      _measuredOnce = true;
      _scheduleMeasure();
    }
    if (threads.isEmpty) {
      return bottom == null
          ? const SizedBox.shrink()
          : RaftTimelineBottomControls(button: bottom);
    }
    final targets = _targets(threads);
    final total = threads.length;
    final dismissed =
        _dismissed?.channel == _channel!.id && _dismissed?.count == total;
    final below = dismissed ? null : targets.nearestBelow;
    final above = dismissed || below != null ? null : targets.earliestAbove;
    return Positioned.fill(
      child: Stack(
        children: [
          if (above != null)
            RaftTimelineTopPill(child: _pill(context, true, above, total)),
          if (below != null || bottom != null)
            RaftTimelineBottomControls(
              button: bottom,
              pill: below == null ? null : _pill(context, false, below, total),
            ),
        ],
      ),
    );
  }
}
