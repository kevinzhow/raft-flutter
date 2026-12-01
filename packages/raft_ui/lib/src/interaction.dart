import 'package:flutter/material.dart' show Theme;
import 'package:flutter/widgets.dart';

import 'design_primitives.dart' show RaftDensity, RaftDensityScope;

enum RaftInputMode { touch, pointer }

@immutable
class RaftInteraction {
  const RaftInteraction(this.mode);

  factory RaftInteraction.forPlatform(TargetPlatform platform) =>
      RaftInteraction(
        platformIsTouch(platform) ? RaftInputMode.touch : RaftInputMode.pointer,
      );

  static const touchMode = RaftInteraction(RaftInputMode.touch);
  static const pointerMode = RaftInteraction(RaftInputMode.pointer);

  final RaftInputMode mode;

  static bool platformIsTouch(TargetPlatform platform) => switch (platform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.fuchsia => true,
    TargetPlatform.macOS ||
    TargetPlatform.windows ||
    TargetPlatform.linux => false,
  };

  static RaftInteraction of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<RaftInteractionScope>();
    if (scope != null) return scope.interaction;
    final density = context
        .dependOnInheritedWidgetOfExactType<RaftDensityScope>();
    if (density != null) {
      return density.density == RaftDensity.touch ? touchMode : pointerMode;
    }
    return RaftInteraction.forPlatform(Theme.of(context).platform);
  }

  bool get touch => mode == RaftInputMode.touch;

  bool get pointer => mode == RaftInputMode.pointer;

  bool get hover => pointer;

  bool get enterSends => pointer;

  bool get shortcutHints => pointer;

  @override
  bool operator ==(Object other) =>
      other is RaftInteraction && other.mode == mode;

  @override
  int get hashCode => mode.hashCode;

  @override
  String toString() => 'RaftInteraction(${mode.name})';
}

class RaftInteractionScope extends InheritedWidget {
  const RaftInteractionScope({
    super.key,
    required this.interaction,
    required super.child,
  });

  final RaftInteraction interaction;

  @override
  bool updateShouldNotify(RaftInteractionScope oldWidget) =>
      interaction != oldWidget.interaction;
}
