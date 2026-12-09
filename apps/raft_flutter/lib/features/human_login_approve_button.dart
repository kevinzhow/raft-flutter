import 'dart:async';
import 'dart:ui' show ViewFocusEvent, ViewFocusState;

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

/// Waits for the embedded approval to be available in a focused view, as
/// Web's desktop browser sheet does. Cancel has no delay.
class HumanLoginApproveButton extends StatefulWidget {
  const HumanLoginApproveButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  State<HumanLoginApproveButton> createState() =>
      _HumanLoginApproveButtonState();
}

class _HumanLoginApproveButtonState extends State<HumanLoginApproveButton>
    with WidgetsBindingObserver {
  static const delay = Duration(seconds: 1);
  late int viewId;
  Timer? timer;
  bool unlocked = false;
  bool viewFocused = true;
  bool appActive = true;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    appActive =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    viewId = View.of(context).viewId;
    restart();
  }

  @override
  void didUpdateWidget(HumanLoginApproveButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.onPressed == null) != (widget.onPressed == null)) restart();
  }

  @override
  void didChangeViewFocus(ViewFocusEvent event) {
    if (event.viewId != viewId) return;
    setState(() {
      viewFocused = event.state == ViewFocusState.focused;
      restart();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (active == appActive) return;
    setState(() {
      appActive = active;
      restart();
    });
  }

  void restart() {
    timer?.cancel();
    unlocked = false;
    if (widget.onPressed == null || !viewFocused || !appActive) return;
    timer = Timer(delay, () => setState(() => unlocked = true));
  }

  void approve() {
    // A pointer or key may still hold the previous frame's callback after
    // a focus event. Check the current lock before calling the action.
    final pressed = widget.onPressed;
    if (!mounted || !unlocked || pressed == null) return;
    setState(restart);
    pressed();
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RaftButton(
    key: const ValueKey('human-login-continue'),
    label: widget.label,
    tone: RaftButtonRecipeVariant.accent,
    size: RaftButtonRecipeSize.md,
    onPressed: unlocked && widget.onPressed != null ? approve : null,
  );
}
