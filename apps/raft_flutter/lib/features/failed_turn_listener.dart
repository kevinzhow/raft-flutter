import 'package:flutter/widgets.dart';

import '../data/failed_turn_store.dart';
import '../data/workspace_controller.dart';
import 'failed_turn_flags.dart';
import 'composer_directory.dart' show channelRosterChanges;

/// Owns a conversation watch only while the server enables the feature.
class FailedTurnListener extends StatefulWidget {
  const FailedTurnListener({
    super.key,
    required this.controller,
    required this.scope,
    required this.builder,
  });
  final WorkspaceController controller;
  final (String?, String?) Function() scope;
  final WidgetBuilder builder;
  @override
  State<FailedTurnListener> createState() => _FailedTurnListenerState();
}

class _FailedTurnListenerState extends State<FailedTurnListener> {
  late FailedTurnFlags flags;
  FailedTurnStore? store;
  FailedTurnConversation? conversation;
  VoidCallback? unwatch;
  Listenable? roster;
  void changed() {
    if (mounted) setState(() {});
  }

  void bind() {
    final (channel, parent) = widget.scope();
    final next = flags.enabled && channel != null
        ? (channelId: channel, parentMessageId: parent)
        : null;
    final owner = next == null
        ? null
        : FailedTurnStore.of(widget.controller.client);
    if (owner != null) owner.autoResume = flags.autoResume;
    if (owner == store && next == conversation) return;
    store?.removeListener(changed);
    roster?.removeListener(changed);
    roster = null;
    unwatch?.call();
    store = owner;
    conversation = next;
    unwatch = null;
    if (owner != null && next != null) {
      roster = channelRosterChanges(widget.controller)..addListener(changed);
      unwatch = _retain(owner, next);
      owner.addListener(changed);
    }
  }

  void flagsChanged() {
    bind();
    changed();
  }

  @override
  void initState() {
    super.initState();
    flags = FailedTurnFlags.of(widget.controller)..addListener(flagsChanged);
    bind();
  }

  @override
  void didUpdateWidget(FailedTurnListener old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      flags.removeListener(flagsChanged);
      flags = FailedTurnFlags.of(widget.controller)..addListener(flagsChanged);
    }
    bind();
  }

  @override
  void dispose() {
    flags.removeListener(flagsChanged);
    store?.removeListener(changed);
    roster?.removeListener(changed);
    roster = null;
    unwatch?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

// The overlay, list footer and controls lay out the same slot. They share one
// store watch, so mounting the three presentations causes one initial read.
final _leases = Expando<Map<FailedTurnConversation, _Lease>>();

class _Lease {
  _Lease(this.stop);
  final VoidCallback stop;
  int users = 0;
}

VoidCallback _retain(
  FailedTurnStore store,
  FailedTurnConversation conversation,
) {
  final leases = _leases[store] ??= {};
  final lease = leases[conversation] ??= _Lease(store.watch(conversation));
  lease.users++;
  return () {
    if (--lease.users == 0) {
      leases.remove(conversation);
      lease.stop();
    }
  };
}
