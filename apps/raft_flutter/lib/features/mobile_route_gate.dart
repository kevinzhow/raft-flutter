import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../data/raft_location.dart';
import '../data/workspace_controller.dart';

export 'route_transition_gate.dart';

class MobileChatDirectRead extends InheritedWidget {
  const MobileChatDirectRead({
    super.key,
    required this.channel,
    required this.thread,
    required super.child,
  });

  final bool channel, thread;

  static MobileChatDirectRead? maybeOf(BuildContext context) {
    final found = context
        .getElementForInheritedWidgetOfExactType<MobileChatDirectRead>()
        ?.widget;
    return found is MobileChatDirectRead ? found : null;
  }

  @override
  bool updateShouldNotify(MobileChatDirectRead oldWidget) =>
      channel != oldWidget.channel || thread != oldWidget.thread;
}

class MobileRouteGate extends InheritedWidget {
  const MobileRouteGate({super.key, required super.child});

  static final _covered = Expando<bool>();
  static final _location = Expando<RaftLocation>();

  @override
  bool updateShouldNotify(MobileRouteGate oldWidget) => false;

  static State? _state(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<MobileRouteGate>();
    if (element == null) return null;
    State? route;
    element.visitAncestorElements((ancestor) {
      if (ancestor is StatefulElement) {
        route = ancestor.state;
        return false;
      }
      return true;
    });
    return route;
  }

  static void write(
    State state, {
    required bool covered,
    required RaftLocation location,
  }) {
    final changed = _covered[state] != covered;
    _covered[state] = covered;
    _location[state] = location;
    if (changed) _flips[state]?.notifyListeners();
  }

  static final _live = Expando<bool Function()>();

  static void follow(State state, bool Function() covered) =>
      _live[state] = covered;

  static final _flips = Expando<_Flips>();

  static _Flips? _flipsOf(BuildContext context) {
    final state = _state(context);
    return state == null ? null : (_flips[state] ??= _Flips());
  }

  static RaftLocation? locationOf(BuildContext context) {
    final state = _state(context);
    return state == null ? null : _location[state];
  }

  static bool Function() coveredReader(BuildContext context) {
    final state = _state(context);
    if (state == null) return _never;
    return () => _live[state]?.call() ?? _covered[state] == true;
  }

  static bool _never() => false;

  static bool paused(BuildContext context, WorkspaceController workspace) =>
      holds(context, workspace);

  static bool sharedWindow(
    BuildContext context,
    WorkspaceController workspace, {
    required bool direct,
    required bool visible,
  }) => direct && visible && !paused(context, workspace);

  static bool holds(BuildContext context, WorkspaceController workspace) {
    final state = _state(context);
    if (state == null) return false;
    if (_covered[state] == true) return true;
    final location = _location[state];
    if (location == null) return false;
    if (location.route != RaftRoute.channel && location.route != RaftRoute.dm) {
      return false;
    }
    final task = location.task;
    final discussion = workspace.threadIdentity;
    if (task != null &&
        discussion != null &&
        discussion.taskId != null &&
        task.channelId == discussion.parentChannelId &&
        task.itemId == discussion.parentMessageId) {
      return false;
    }
    return workspace.channel?.id != location.entityId;
  }

  static bool staleChannel(
    RaftLocation location,
    WorkspaceController workspace,
  ) {
    if (location.route != RaftRoute.channel && location.route != RaftRoute.dm) {
      return false;
    }
    if (workspace.missingConversationChannelId == location.entityId) {
      return false;
    }
    return workspace.channel?.id != location.entityId;
  }
}

final _retained = Expando<_Retained>();

class _Retained {
  Widget? last;
  bool Function()? covered;
  VoidCallback? release;
}

class _Flips {
  final _listeners = <VoidCallback>[];
  void addListener(VoidCallback listener) => _listeners.add(listener);
  void removeListener(VoidCallback listener) => _listeners.remove(listener);
  void notifyListeners() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }
}

Widget retainWhileCovered(
  State owner,
  BuildContext context,
  Widget Function(BuildContext context) build,
) {
  final held = _retained[owner] ??= _Retained();
  if (held.covered == null) {
    held.covered = MobileRouteGate.coveredReader(context);
    final flips = MobileRouteGate._flipsOf(context);
    if (flips != null) {
      void refresh() {
        if (!owner.mounted) {
          flips.removeListener(refresh);
        } else if (!held.covered!()) {
          void rebuild() {
            // ignore: invalid_use_of_protected_member
            if (owner.mounted) owner.setState(() {});
          }

          if (SchedulerBinding.instance.schedulerPhase ==
              SchedulerPhase.persistentCallbacks) {
            SchedulerBinding.instance.addPostFrameCallback((_) => rebuild());
          } else {
            rebuild();
          }
        }
      }

      flips.addListener(refresh);
      held.release = () => flips.removeListener(refresh);
    }
  }
  final last = held.last;
  if (last != null && held.covered!()) return last;
  return held.last = build(context);
}

void releaseRetained(Object owner) => _retained[owner]?.release?.call();

class RetainWhileCovered extends StatefulWidget {
  const RetainWhileCovered({super.key, required this.builder});
  final WidgetBuilder builder;

  @override
  State<RetainWhileCovered> createState() => _RetainWhileCoveredState();
}

class _RetainWhileCoveredState extends State<RetainWhileCovered> {
  @override
  void dispose() {
    releaseRetained(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      retainWhileCovered(this, context, widget.builder);
}

abstract class PhonePageState<T extends StatefulWidget> extends State<T>
    with WidgetsBindingObserver {
  Widget buildLive(BuildContext context);

  @override
  void dispose() {
    releaseRetained(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      retainWhileCovered(this, context, buildLive);
}
