import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

bool usesCommandShortcuts([TargetPlatform? platform]) {
  final target = platform ?? defaultTargetPlatform;
  return target == TargetPlatform.macOS || target == TargetPlatform.iOS;
}

bool primaryShortcutModifierDown([
  HardwareKeyboard? keyboard,
  TargetPlatform? platform,
]) {
  final state = keyboard ?? HardwareKeyboard.instance;
  return usesCommandShortcuts(platform)
      ? state.isMetaPressed && !state.isControlPressed
      : state.isControlPressed && !state.isMetaPressed;
}

({bool control, bool meta}) primaryShortcutFlags([TargetPlatform? platform]) {
  final command = usesCommandShortcuts(platform);
  return (control: !command, meta: command);
}

String globalSearchShortcutLabel([TargetPlatform? platform]) =>
    usesCommandShortcuts(platform) ? '⌘K' : 'Ctrl+K';
