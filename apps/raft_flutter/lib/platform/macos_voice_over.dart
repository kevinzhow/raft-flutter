import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

class MacosVoiceOver extends ValueNotifier<bool> {
  @visibleForTesting
  MacosVoiceOver({
    MethodChannel channel = const MethodChannel('app.raft/voiceover'),
  }) : super(SemanticsBinding.instance.semanticsEnabled) {
    channel.setMethodCallHandler((call) async {
      if (call.method == 'changed' && call.arguments is bool) {
        value = call.arguments as bool;
      }
    });
    unawaited(
      channel.invokeMethod<bool>('isEnabled').then((on) {
        if (on != null) value = on;
      }, onError: (Object _) {}),
    );
  }

  static ValueListenable<bool>? _instance;

  static ValueListenable<bool> get instance =>
      _instance ??= !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS
      ? MacosVoiceOver()
      : const _Off();
}

class _Off implements ValueListenable<bool> {
  const _Off();
  @override
  bool get value => false;
  @override
  void addListener(VoidCallback listener) {}
  @override
  void removeListener(VoidCallback listener) {}
}
