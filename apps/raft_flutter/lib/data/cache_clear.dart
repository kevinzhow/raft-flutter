import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../platform/cache_staging.dart';
import 'attachment_disk_cache.dart';

class CacheClearResult {
  const CacheClearResult(this.cleared, this.failed);

  final List<String> cleared;

  final Map<String, Object> failed;

  bool get ok => failed.isEmpty;
}

class CacheClear {
  CacheClear();

  static final CacheClear instance = CacheClear();

  final List<_Hook> _hooks = [];
  Future<CacheClearResult>? _running;

  List<String> get names => [for (final hook in _hooks) hook.name];

  VoidCallback register(String name, FutureOr<void> Function() hook) {
    final entry = _Hook(name, hook);
    _hooks.add(entry);
    return () => _hooks.remove(entry);
  }

  Future<CacheClearResult> run() => _running ??= _run().whenComplete(() {
    _running = null;
  });

  Future<CacheClearResult> _run() async {
    final cleared = <String>[];
    final failed = <String, Object>{};
    for (final hook in List.of(_hooks)) {
      try {
        await hook.run();
        cleared.add(hook.name);
      } catch (error, stack) {
        failed[hook.name] = error;
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'raft cache clear',
            context: ErrorDescription('while clearing "${hook.name}"'),
          ),
        );
      }
    }
    return CacheClearResult(cleared, failed);
  }

  VoidCallback installAppLayers({
    AttachmentDiskCache? cache,
    Future<Directory> Function()? stagingDirectory,
    Future<Directory> Function()? legacyTemporary,
  }) {
    final removers = <VoidCallback>[
      if (cache != null) register('disk', cache.clear),
      if (stagingDirectory != null)
        register('staging', () async {
          await clearStaging(
            staging: await stagingDirectory(),
            legacyTemporary: await legacyTemporary?.call(),
          );
        }),
      register('image-cache', PaintingBinding.instance.imageCache.clear),
    ];
    return () {
      for (final remove in removers) {
        remove();
      }
    };
  }
}

class _Hook {
  _Hook(this.name, this.run);
  final String name;
  final FutureOr<void> Function() run;
}
