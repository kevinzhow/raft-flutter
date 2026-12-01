import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SelectedContent;
import 'package:flutter/services.dart';

import 'design_primitives.dart';
import 'selected_text_quote.dart';
import 'text_selection_toolbar.dart';

class RaftSelectionChangedNotification extends Notification {
  const RaftSelectionChangedNotification();
}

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

  final RaftSelectionShortcut? shortcut;

  static Widget _platformToolbar(
    BuildContext context,
    SelectableRegionState state,
  ) => RaftTextSelectionToolbar.selectableRegion(context, state);

  static Widget touchToolbarOnly(
    BuildContext context,
    SelectableRegionState state,
  ) {
    return RaftDensityScope.of(context) == RaftDensity.touch
        ? _platformToolbar(context, state)
        : const SizedBox.shrink();
  }

  @override
  State<RaftSelectionArea> createState() => _RaftSelectionAreaState();
}

class _RaftSelectionAreaState extends State<RaftSelectionArea> {
  BuildContext? inside;

  Timer? shortcutTimer;
  String selected = '';
  bool pointerDown = false;
  OverlayEntry? shortcutEntry;

  bool get reportsToNativeMenu =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  SelectableRegionState? get region => inside?.mounted == true
      ? inside!.findAncestorStateOfType<SelectableRegionState>()
      : null;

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

  void showShortcut() {
    final shortcut = widget.shortcut, state = region, context = inside;
    if (shortcut == null ||
        state == null ||
        context == null ||
        !context.mounted ||
        RaftDensityScope.of(context) == RaftDensity.touch) {
      return;
    }
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    shortcut.text = selected;
    final anchors = state.contextMenuAnchors;
    shortcutEntry = OverlayEntry(
      builder: (overlayContext) => TapRegion(
        groupId: SelectableRegion,
        child: RaftSelectionShortcutBar(
          anchors: anchors,
          onQuote: () {
            if (raftHasQuotableSelection(shortcut.text)) {
              shortcut.onQuote(shortcut.text);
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

  bool escapeShortcut(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      hideShortcut();
    }
    return false;
  }

  void hideShortcut() {
    HardwareKeyboard.instance.removeHandler(escapeShortcut);
    shortcutEntry?.remove();
    shortcutEntry?.dispose();
    shortcutEntry = null;
  }

  @override
  void dispose() {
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
        contextMenuBuilder: widget.contextMenuBuilder,
        onSelectionChanged:
            reportsToNativeMenu ||
                widget.shortcut != null ||
                widget.onSelectionChanged != null
            ? selectionChanged
            : null,
        child: Builder(
          builder: (context) {
            inside = context;
            return widget.child;
          },
        ),
      ),
    ),
  );
}
