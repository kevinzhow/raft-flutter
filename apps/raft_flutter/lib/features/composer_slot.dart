import 'package:flutter/widgets.dart';

import '../data/workspace_controller.dart';
import 'notification_activation_banner.dart';

class ComposerSlot extends StatefulWidget {
  const ComposerSlot({
    super.key,
    required this.controller,
    required this.thread,
    required this.builder,
  });
  final WorkspaceController controller;
  final bool thread;

  final WidgetBuilder builder;

  @override
  State<ComposerSlot> createState() => _ComposerSlotState();
}

class _SlotRegistry {
  final keys = <String, GlobalKey>{};
  final holders = <String, State>{};
}

final _registries = Expando<_SlotRegistry>('composer slots');

class _ComposerSlotState extends State<ComposerSlot> {
  late final _SlotRegistry registry = _registries[widget.controller] ??=
      _SlotRegistry();
  String? slot;

  @override
  void initState() {
    super.initState();
    final id = widget.thread
        ? widget.controller.threadChannelId
        : widget.controller.channel?.id;
    if (id == null) return;
    final name = '${widget.thread ? 'thread' : 'main'}:$id';
    if (registry.holders.containsKey(name)) return;
    registry.holders[name] = this;
    slot = name;
  }

  void _release() {
    final name = slot;
    if (name != null && identical(registry.holders[name], this)) {
      registry.holders.remove(name);
    }
  }

  @override
  void deactivate() {
    _release();
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    final name = slot;
    if (name == null) return;
    if (registry.holders.containsKey(name)) {
      slot = null;
    } else {
      registry.holders[name] = this;
    }
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: widget.controller.draftChanges(thread: widget.thread),
      builder: (context, _, _) {
        final composer = NotificationActivationComposer(
          controller: widget.controller,
          thread: widget.thread,
          child: widget.builder(context),
        );
        final name = slot;
        if (name == null) return composer;
        return KeyedSubtree(
          key: registry.keys[name] ??= GlobalKey(debugLabel: 'composer:$name'),
          child: composer,
        );
      },
    );
  }
}
