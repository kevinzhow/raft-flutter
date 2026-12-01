import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

String? nearestColumn(Map<String, double> centers, String from, int direction) {
  final origin = centers[from];
  if (origin == null) return null;
  String? best;
  var gap = double.infinity;
  for (final entry in centers.entries) {
    if (entry.key == from) continue;
    final distance = (entry.value - origin) * direction;
    if (distance <= 1 || distance >= gap) continue;
    best = entry.key;
    gap = distance;
  }
  return best;
}

class TaskBoardKeyboardDrag extends ChangeNotifier {
  TaskBoardKeyboardDrag({
    required this.centers,
    required this.onPickUp,
    required this.onOver,
    required this.onDrop,
    required this.onCancel,
  });

  final Map<String, double> Function() centers;
  final void Function(String taskId, String status) onPickUp;
  final void Function(String taskId, String status) onOver;

  final void Function(String taskId, String status) onDrop;
  final void Function(String taskId) onCancel;

  String? _taskId, _over;

  String? get taskId => _taskId;

  String? get over => _over;
  bool get active => _taskId != null;

  KeyEventResult handle(String id, String home, KeyEvent event) {
    final key = event.logicalKey;
    if (!active) {
      if (event is! KeyDownEvent || key != LogicalKeyboardKey.space) {
        return KeyEventResult.ignored;
      }
      _taskId = id;
      _over = home;
      onPickUp(id, home);
      notifyListeners();
      return KeyEventResult.handled;
    }
    if (_taskId != id) return KeyEventResult.ignored;
    final down = event is KeyDownEvent;
    final arrow =
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown;
    if (arrow) {
      if (event is KeyUpEvent) return KeyEventResult.handled;
      final direction = key == LogicalKeyboardKey.arrowLeft
          ? -1
          : key == LogicalKeyboardKey.arrowRight
          ? 1
          : 0;
      final next = direction == 0
          ? null
          : nearestColumn(centers(), _over ?? home, direction);
      if (next != null) {
        _over = next;
        onOver(id, next);
        notifyListeners();
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      if (down) _end(drop: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter) return KeyEventResult.handled;
    if (key == LogicalKeyboardKey.escape) {
      if (down) _end(drop: false);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void cancel() {
    if (active) _end(drop: false);
  }

  void _end({required bool drop}) {
    final id = _taskId!, status = _over;
    _taskId = _over = null;
    if (drop && status != null) {
      onDrop(id, status);
    } else {
      onCancel(id);
    }
    notifyListeners();
  }
}
