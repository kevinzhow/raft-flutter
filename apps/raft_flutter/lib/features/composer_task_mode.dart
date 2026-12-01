import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart' show RaftComposer;

abstract final class ComposerTaskModeTargets {
  static final _targets = <String, List<VoidCallback>>{};

  static VoidCallback register(String channelId, VoidCallback turnOn) {
    (_targets[channelId] ??= []).add(turnOn);
    return () {
      final list = _targets[channelId];
      if (list == null) return;
      list.remove(turnOn);
      if (list.isEmpty) _targets.remove(channelId);
    };
  }

  static bool request(String channelId) {
    final list = _targets[channelId];
    if (list == null || list.isEmpty) return false;
    list.last();
    return true;
  }
}

class ComposerTaskModeTarget extends StatefulWidget {
  const ComposerTaskModeTarget({
    super.key,
    required this.channelId,
    required this.onTurnOn,
    required this.child,
  });
  final String? channelId;
  final VoidCallback onTurnOn;
  final Widget child;

  @override
  State<ComposerTaskModeTarget> createState() => _ComposerTaskModeTargetState();
}

class _ComposerTaskModeTargetState extends State<ComposerTaskModeTarget> {
  VoidCallback? withdraw;

  void bind() {
    withdraw?.call();
    final id = widget.channelId;
    withdraw = id == null ? null : ComposerTaskModeTargets.register(id, turnOn);
  }

  void turnOn() {
    widget.onTurnOn();
    Element? composer;
    context.visitAncestorElements((e) {
      if (e.widget is! RaftComposer) return true;
      composer = e;
      return false;
    });
    EditableTextState? field;
    void visit(Element e) {
      if (field != null) return;
      if (e is StatefulElement && e.state is EditableTextState) {
        field = e.state as EditableTextState;
        return;
      }
      e.visitChildren(visit);
    }

    composer?.visitChildren(visit);
    final editable = field;
    if (editable == null) return;
    editable.requestKeyboard();
    final text = editable.textEditingValue.text;
    editable.userUpdateTextEditingValue(
      editable.textEditingValue.copyWith(
        selection: TextSelection.collapsed(offset: text.length),
      ),
      SelectionChangedCause.keyboard,
    );
  }

  @override
  void initState() {
    super.initState();
    bind();
  }

  @override
  void didUpdateWidget(ComposerTaskModeTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.channelId != widget.channelId) bind();
  }

  @override
  void dispose() {
    withdraw?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
