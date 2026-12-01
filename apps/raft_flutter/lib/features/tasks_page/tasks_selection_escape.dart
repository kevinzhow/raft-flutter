abstract final class TasksSelectionEscape {
  static bool active = false;

  static bool consumed = false;

  static bool get pending => active || consumed;
}
