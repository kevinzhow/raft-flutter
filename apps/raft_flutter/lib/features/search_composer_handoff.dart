// Source: packages/web/src/features/search/searchComposerHandoff.ts at
// 8a89bcc6d014 (#triage:#579). A hit opened from the search overlay hands
// keyboard focus to the composer of the conversation it opens. The
// composer's own autofocus runs only as it mounts, so the conversation
// already on screen behind the overlay, and a thread's composer drawn after
// the channel's, were left with focus on the search trigger.
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';

/// The one pending hand-off of a workspace: the conversation whose composer
/// takes focus once it is shown. A plain [Listenable] (not a ChangeNotifier):
/// it lives as long as its workspace and is never disposed by a widget.
class SearchComposerHandoff implements Listenable {
  SearchComposerHandoff({DateTime Function()? clock})
    : _clock = clock ?? (() => now());

  /// The clock of the workspaces' hand-offs ([of]); tests pin it.
  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  static final _owners = Expando<SearchComposerHandoff>(
    'searchComposerHandoff',
  );
  static SearchComposerHandoff of(WorkspaceController w) =>
      _owners[w.presentationSource ?? w] ??= SearchComposerHandoff();

  /// A hand-off older than this was not followed by the conversation showing
  /// (Web HANDOFF_MS) and is dropped.
  static const window = Duration(seconds: 2);

  final DateTime Function() _clock;
  ({String channelId, DateTime at})? _pending;
  final List<VoidCallback> _listeners = [];

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  /// A search hit opened [channelId] and closed the overlay.
  void handOff(String channelId) {
    _pending = (channelId: channelId, at: _clock());
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }

  /// The overlay opened or closed without opening a hit.
  void reset() => _pending = null;

  bool pendingFor(String? channelId) =>
      channelId != null && _pending?.channelId == channelId;

  /// The composer of [channelId] is shown: true, once, when focus is its.
  /// When [focus] is given and fails (no composer takes it yet), the hand-off
  /// stays for the composer drawn next.
  bool claim(String channelId, [bool Function()? focus]) {
    final pending = _pending;
    if (pending == null || pending.channelId != channelId) return false;
    if (_clock().difference(pending.at) > window) {
      _pending = null;
      return false;
    }
    if (focus != null && !focus()) return false;
    _pending = null;
    return true;
  }
}

/// Sits beside a conversation's composer and gives it the hand-off for
/// [channelId] once that composer is the current one. Only where a keyboard
/// is the input (desktop density): a touch screen keeps the composer's own
/// rule (Web `(hover: hover)`).
class SearchComposerHandoffTarget extends StatefulWidget {
  const SearchComposerHandoffTarget({
    super.key,
    required this.controller,
    required this.channelId,
    required this.handle,
    required this.active,
    this.child = const SizedBox.shrink(),
  });
  final WorkspaceController controller;
  final String? channelId;
  final RaftComposerHandle handle;
  final bool Function() active;

  /// Built unchanged; the target only listens for the hand-off.
  final Widget child;

  @override
  State<SearchComposerHandoffTarget> createState() =>
      _SearchComposerHandoffTargetState();
}

class _SearchComposerHandoffTargetState
    extends State<SearchComposerHandoffTarget> {
  late SearchComposerHandoff handoff;
  bool queued = false;

  @override
  void initState() {
    super.initState();
    handoff = SearchComposerHandoff.of(widget.controller)..addListener(take);
    take();
  }

  @override
  void didUpdateWidget(SearchComposerHandoffTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = SearchComposerHandoff.of(widget.controller);
    if (!identical(next, handoff)) {
      handoff.removeListener(take);
      handoff = next..addListener(take);
    }
    // The page rebuilds as its composer becomes the current one.
    take();
  }

  /// Waits a frame for the overlay to let go of the page, then focuses. A
  /// composer that is not current yet keeps the hand-off for a later build.
  void take() {
    if (queued || !handoff.pendingFor(widget.channelId)) return;
    queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      queued = false;
      final id = widget.channelId;
      if (!mounted || id == null || !widget.active()) return;
      final keyboard = RaftDensityScope.of(context) == RaftDensity.desktop;
      handoff.claim(id, keyboard ? widget.handle.focus : null);
    });
  }

  @override
  void dispose() {
    handoff.removeListener(take);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
