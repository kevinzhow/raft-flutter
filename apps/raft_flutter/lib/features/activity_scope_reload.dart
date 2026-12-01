import 'dart:convert';

import '../data/activity_filter_choice.dart';

class ActivityScopeReload {
  String? _pins;
  int? _saved;

  bool changed({
    required ActivityFilterChoice choice,
    required Object? pinned,
    required int savedRevision,
  }) {
    final pins = jsonEncode(pinned ?? const []);
    final pinsChanged = _pins != null && _pins != pins;
    final savedChanged = _saved != null && _saved != savedRevision;
    _pins = pins;
    _saved = savedRevision;
    return switch (choice) {
      ActivityFilterChoice.pinned => pinsChanged,
      ActivityFilterChoice.saved => savedChanged,
      _ => false,
    };
  }
}
