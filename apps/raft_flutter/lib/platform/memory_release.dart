import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart' show RaftHotImages, RaftImageBytes;

import '../data/user_activity.dart';
import 'memory_budgets.dart';

enum RaftMemoryTrim { backgrounded, pressure }

typedef RaftMemoryTrimmer = void Function(RaftMemoryTrim reason);

class RaftMemoryRelease with WidgetsBindingObserver {
  RaftMemoryRelease({
    this.backgroundDelay = const Duration(seconds: 30),
    ImageCache Function()? imageCache,
    RaftMemoryBudgets Function()? budgets,
  }) : _imageCache = imageCache ?? (() => PaintingBinding.instance.imageCache),
       _budgets = budgets ?? (() => RaftMemoryBudgets.current);

  static final RaftMemoryRelease instance = RaftMemoryRelease();

  final Duration backgroundDelay;
  final ImageCache Function() _imageCache;
  final RaftMemoryBudgets Function() _budgets;
  VoidCallback? _restoreImageCache, _removeAvatarReporter;
  final _trimmers = <RaftMemoryTrimmer>{};
  final _reporters = <String, String Function()>{};
  Timer? _timer;
  bool _installed = false;

  bool get backgrounded => _backgrounded;
  bool _backgrounded = false;

  void install() {
    if (_installed) return;
    _installed = true;
    RaftUserActivity.install();
    _restoreImageCache = _budgets().applyImageCache(_imageCache());
    _removeAvatarReporter = addReporter('avatars', () {
      final hot = RaftHotImages.instance, bytes = RaftImageBytes.instance;
      return 'hot ${hot.length}/${hot.maxEntries} '
          '${hot.estimatedBytes}/${hot.maxBytes} B '
          'bytes ${bytes.memoryEntries} '
          '${bytes.memoryBytes}/${bytes.memoryBudgetBytes} B';
    });
    WidgetsBinding.instance.addObserver(this);
  }

  void uninstall() {
    if (!_installed) return;
    _installed = false;
    _restoreImageCache?.call();
    _restoreImageCache = null;
    _removeAvatarReporter?.call();
    _removeAvatarReporter = null;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _timer = null;
    _backgrounded = false;
  }

  VoidCallback addTrimmer(RaftMemoryTrimmer trimmer) {
    _trimmers.add(trimmer);
    return () => _trimmers.remove(trimmer);
  }

  VoidCallback addReporter(String name, String Function() report) {
    _reporters[name] = report;
    return () {
      if (identical(_reporters[name], report)) _reporters.remove(name);
    };
  }

  String snapshot() {
    final cache = _imageCache();
    final parts = [
      'imageCache ${cache.currentSize}/${cache.maximumSize} images '
          '${cache.currentSizeBytes}/${cache.maximumSizeBytes} B '
          'live ${cache.liveImageCount}',
      for (final entry in _reporters.entries) '${entry.key} ${entry.value()}',
    ];
    return parts.join(' | ');
  }

  @override
  void didHaveMemoryPressure() => trim(RaftMemoryTrim.pressure);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _timer ??= Timer(backgroundDelay, _enterBackground);
      case AppLifecycleState.resumed:
        _timer?.cancel();
        _timer = null;
        _backgrounded = false;
        RaftUserActivity.install();
      case AppLifecycleState.inactive:
        break;
    }
  }

  void _enterBackground() {
    _timer = null;
    _backgrounded = true;
    trim(RaftMemoryTrim.backgrounded);
  }

  void trim(RaftMemoryTrim reason) {
    final cache = _imageCache();
    if (!kReleaseMode) {
      debugPrint('[raft-memory] ${reason.name}: ${snapshot()}');
    }
    if (reason == RaftMemoryTrim.backgrounded) cache.clear();
    for (final trimmer in List.of(_trimmers)) {
      try {
        trimmer(reason);
      } catch (error, stack) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'raft memory release',
          ),
        );
      }
    }
  }
}
