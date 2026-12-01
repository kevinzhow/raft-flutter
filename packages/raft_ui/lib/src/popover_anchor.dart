import 'package:flutter/widgets.dart';

import 'anchored_popup.dart';
import 'dismiss_scope.dart';

class RaftPopoverAnchor extends StatefulWidget {
  const RaftPopoverAnchor({
    super.key,
    required this.controller,
    required this.anchorKey,
    required this.builder,
    required this.popup,
    this.childFocusNode,
    this.onOpen,
    this.onClose,
    this.child,
    this.gap = 4,
    this.collisionPadding = 5,
    this.alignRight = false,
    this.centerVertically = false,
    this.flipVertically = true,
    this.scrollChild = true,
    this.snapToDevicePixels = false,
  });

  final MenuController controller;
  final GlobalKey anchorKey;
  final RawMenuAnchorChildBuilder builder;
  final Widget popup;
  final FocusNode? childFocusNode;
  final VoidCallback? onOpen, onClose;
  final Widget? child;
  final double gap, collisionPadding;

  final bool alignRight;
  final bool centerVertically;
  final bool flipVertically;
  final bool scrollChild;
  final bool snapToDevicePixels;

  @override
  State<RaftPopoverAnchor> createState() => _RaftPopoverAnchorState();
}

class _RaftPopoverAnchorState extends State<RaftPopoverAnchor> {
  final _popupFocus = FocusNode(canRequestFocus: false, skipTraversal: true);

  @override
  void dispose() {
    _popupFocus.dispose();
    super.dispose();
  }

  void _closed() {
    final heldFocus = _popupFocus.hasFocus;
    widget.onClose?.call();
    if (!heldFocus) return;
    final trigger = widget.childFocusNode;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final current = FocusManager.instance.primaryFocus;
      final lostOwner =
          current == null ||
          current == FocusManager.instance.rootScope ||
          current.context?.mounted != true;
      if (lostOwner &&
          trigger?.context?.mounted == true &&
          trigger!.canRequestFocus) {
        trigger.requestFocus();
      }
    });
  }

  @override
  Widget build(BuildContext context) => RawMenuAnchor(
    controller: widget.controller,
    childFocusNode: widget.childFocusNode,
    onOpen: widget.onOpen,
    onClose: _closed,
    builder: widget.builder,
    child: widget.child,
    overlayBuilder: (context, info) => Positioned.fill(
      child: RaftBackDismiss(
        onDismiss: widget.controller.close,
        child: RaftAnchoredPopup(
          anchorKey: widget.anchorKey,
          anchorRect: info.anchorRect,
          gap: widget.gap,
          collisionPadding: widget.collisionPadding,
          alignRight: widget.alignRight,
          centerVertically: widget.centerVertically,
          flipVertically: widget.flipVertically,
          scrollChild: widget.scrollChild,
          snapToPixel: true,
          snapToDevicePixels: widget.snapToDevicePixels,
          child: TapRegion(
            groupId: info.tapRegionGroupId,
            onTapOutside: (_) => widget.controller.close(),
            child: Focus(
              focusNode: _popupFocus,
              includeSemantics: false,
              child: widget.popup,
            ),
          ),
        ),
      ),
    ),
  );
}
