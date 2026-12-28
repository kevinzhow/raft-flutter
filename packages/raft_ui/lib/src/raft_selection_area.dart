import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SelectedContent;
import 'package:flutter/services.dart';

import 'interaction.dart';
import 'message_selection_focus_line.dart';
import 'selected_text_quote.dart';
import 'text_selection_toolbar.dart';

class RaftSelectionChangedNotification extends Notification {
  const RaftSelectionChangedNotification();
}

/// [SelectionArea] whose touch selection ends with the next touch elsewhere.
///
/// Flutter keeps a touch selection (highlight, handles) until the same text is
/// tapped again: only Web unfocuses a [SelectableRegion] on an outside tap. The
/// message timeline hides the platform toolbar, so a phone user has no Copy /
/// Clear button either, and the selection stays on screen like a stuck desktop
/// hover. A touch or stylus press outside every selectable region clears it.
/// The shared [SelectableRegion] tap group keeps taps on the selection handles
/// and on other selectable regions "inside". Mouse and trackpad keep Flutter's
/// desktop behaviour (the selection stays until replaced).
class RaftSelectionArea extends StatefulWidget {
  const RaftSelectionArea({
    super.key,
    required this.child,
    this.contextMenuBuilder = _platformToolbar,
    this.shortcut,
    this.onSelectionChanged,
  });
  final Widget child;
  final ValueChanged<SelectedContent?>? onSelectionChanged;
  final SelectableRegionContextMenuBuilder? contextMenuBuilder;

  /// Web `MessageSelectionShortcut`: a mouse selection here shows Quote / Copy
  /// beside it.
  final RaftSelectionShortcut? shortcut;

  static Widget _platformToolbar(
    BuildContext context,
    SelectableRegionState state,
  ) => RaftTextSelectionToolbar.selectableRegion(context, state);

  /// The platform Copy / Select all toolbar for a touch selection, nothing
  /// for a mouse or trackpad. For areas whose desktop right-click belongs to
  /// the host (a message row's action menu) but whose phone selection still
  /// needs its Copy / Select all toolbar: the host hides the platform
  /// toolbar everywhere, so without this a long-press selection on a phone
  /// has no way to copy.
  static Widget touchToolbarOnly(
    BuildContext context,
    SelectableRegionState state,
  ) {
    // The density scope falls back to the platform (phones are touch).
    return RaftInteraction.of(context).touch
        ? _platformToolbar(context, state)
        : const SizedBox.shrink();
  }

  @override
  State<RaftSelectionArea> createState() => _RaftSelectionAreaState();
}

class _RaftSelectionAreaState extends State<RaftSelectionArea>
    with WidgetsBindingObserver {
  /// Context inside the area: its [SelectableRegionState] is the nearest
  /// ancestor state (no per-row GlobalKey).
  BuildContext? inside;
  SelectionContainerDelegate? selection;
  final FocusNode _focusNode = FocusNode(debugLabel: 'RaftSelectionArea');
  bool _observingFocus = false;

  Timer? shortcutTimer;
  String selected = '';
  bool pointerDown = false;
  OverlayEntry? shortcutEntry;

  bool get reportsToNativeMenu =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  SelectableRegionState? get region => inside?.mounted == true
      ? inside!.findAncestorStateOfType<SelectableRegionState>()
      : null;

  void _startWatchingFocus() {
    if (_observingFocus) return;
    _observingFocus = true;
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_handlePrimaryFocusChanged);
  }

  void _stopWatchingFocus() {
    if (!_observingFocus) return;
    _observingFocus = false;
    WidgetsBinding.instance.removeObserver(this);
    FocusManager.instance.removeListener(_handlePrimaryFocusChanged);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || selected.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _clearIfUnfocused();
    });
  }

  void _clearIfUnfocused() {
    if (selected.isEmpty || _focusNode.hasPrimaryFocus) return;
    hideShortcut();
    region?.clearSelection();
  }

  void _handlePrimaryFocusChanged() {
    if (selected.isEmpty) return;
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null &&
        primary != FocusManager.instance.rootScope &&
        !_focusNode.hasPrimaryFocus) {
      hideShortcut();
      region?.clearSelection();
    }
  }

  void outsidePress(PointerDownEvent event) {
    hideShortcut();
    if (event.kind == PointerDeviceKind.mouse ||
        event.kind == PointerDeviceKind.trackpad) {
      return;
    }
    region?.clearSelection();
  }

  void selectionChanged(SelectedContent? content) {
    final hadSelection = selected.isNotEmpty;
    selected = content?.plainText ?? '';
    if (selected.isNotEmpty) {
      _startWatchingFocus();
    } else {
      _stopWatchingFocus();
    }
    if (reportsToNativeMenu && hadSelection != selected.isNotEmpty) {
      const RaftSelectionChangedNotification().dispatch(context);
    }
    widget.onSelectionChanged?.call(content);
    if (!pointerDown) scheduleShortcut();
  }

  void scheduleShortcut() {
    final shortcut = widget.shortcut;
    if (shortcut == null) return;
    shortcutTimer?.cancel();
    hideShortcut();
    if (!raftHasQuotableSelection(selected)) return;
    shortcutTimer = Timer(raftSelectionShortcutDelay, showShortcut);
  }

  /// The pair beside the selection: the platform toolbar's own layout, placed
  /// from the selection's anchors, as an overlay of its own (the region only
  /// shows its toolbar for a right click or a long press, which belong to the
  /// message menu).
  void showShortcut() {
    final shortcut = widget.shortcut, state = region, context = inside;
    if (shortcut == null ||
        state == null ||
        context == null ||
        !context.mounted ||
        RaftInteraction.of(context).touch) {
      return;
    }
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    shortcut.text = selected;
    final quote = shortcut.onQuote;
    final delegate = selection;
    final box = overlay.context.findRenderObject();
    final anchors =
        (delegate != null && box is RenderBox
            ? raftMessageSelectionFocusLine(delegate, box)
            : null) ??
        state.contextMenuAnchors;
    shortcutEntry = OverlayEntry(
      builder: (overlayContext) => TapRegion(
        groupId: SelectableRegion,
        child: RaftSelectionShortcutBar(
          anchors: anchors,
          onQuote: quote == null
              ? null
              : () {
                  if (raftHasQuotableSelection(shortcut.text)) {
                    quote(shortcut.text);
                  }
                  state.clearSelection();
                  hideShortcut();
                },
          onCopy: () {
            Clipboard.setData(ClipboardData(text: shortcut.text));
            state.clearSelection();
            hideShortcut();
          },
        ),
      ),
    );
    overlay.insert(shortcutEntry!);
    HardwareKeyboard.instance.addHandler(escapeShortcut);
  }

  /// Web: Escape closes the pair (it never consumes the key).
  bool escapeShortcut(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      hideShortcut();
    }
    return false;
  }

  void hideShortcut() {
    shortcutTimer?.cancel();
    shortcutTimer = null;
    HardwareKeyboard.instance.removeHandler(escapeShortcut);
    shortcutEntry?.remove();
    shortcutEntry?.dispose();
    shortcutEntry = null;
  }

  @override
  void dispose() {
    _stopWatchingFocus();
    _focusNode.dispose();
    shortcutTimer?.cancel();
    hideShortcut();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TapRegion(
    groupId: SelectableRegion,
    onTapOutside: outsidePress,
    // ignore: raft_lints/avoid_bare_selection_area -- this is the wrapper
    child: Listener(
      onPointerDown: (_) {
        pointerDown = true;
        hideShortcut();
      },
      onPointerUp: (_) {
        pointerDown = false;
        scheduleShortcut();
      },
      onPointerCancel: (_) => pointerDown = false,
      // ignore: raft_lints/avoid_bare_selection_area -- this is the wrapper
      child: SelectionArea(
        focusNode: _focusNode,
        contextMenuBuilder: widget.contextMenuBuilder,
        onSelectionChanged: selectionChanged,
        child: Builder(
          builder: (context) {
            inside = context;
            final registrar = widget.shortcut == null
                ? null
                : SelectionContainer.maybeOf(context);
            selection = registrar is SelectionContainerDelegate
                ? registrar
                : null;
            return widget.child;
          },
        ),
      ),
    ),
  );
}
