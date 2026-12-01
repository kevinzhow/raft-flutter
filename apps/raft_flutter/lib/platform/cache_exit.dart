import 'dart:async';

import 'package:raft_updater/raft_updater.dart' show AppUpdater, AppExitVeto;

const Duration cacheExitBudget = Duration(seconds: 2);

enum CacheExitOutcome { vetoed, absent, completed, timedOut, failed }

void Function(String message) cacheExitLog = _logCacheExit;

void _logCacheExit(String message) {
  // ignore: avoid_print -- quit runs read this line from the process log
  print(message);
}

Future<CacheExitOutcome>? _inflight;

Future<CacheExitOutcome> closeCacheWithin(
  Future<void> Function()? close,
  Duration budget,
) {
  if (close == null) {
    return Future<CacheExitOutcome>.value(CacheExitOutcome.absent);
  }
  return _inflight ??= _closeWithin(close, budget);
}

Future<CacheExitOutcome> _closeWithin(
  Future<void> Function() close,
  Duration budget,
) {
  final done = Completer<CacheExitOutcome>();
  final timer = Timer(budget, () {
    if (!done.isCompleted) done.complete(CacheExitOutcome.timedOut);
  });
  close()
      .then<void>(
        (_) {
          if (!done.isCompleted) done.complete(CacheExitOutcome.completed);
        },
        onError: (Object _, StackTrace _) {
          if (!done.isCompleted) done.complete(CacheExitOutcome.failed);
        },
      )
      .whenComplete(timer.cancel);
  return done.future;
}

Future<CacheExitOutcome> Function()? cachePrepareExit;

void bindCacheExit(Future<CacheExitOutcome> Function()? hook) {
  AppUpdater.requiredExitHook = hook == null
      ? null
      : () async {
          if (await hook() == CacheExitOutcome.vetoed) {
            throw const AppExitVeto();
          }
        };
  cachePrepareExit = hook;
}

Future<CacheExitOutcome> closeCacheForExit(
  Future<void> Function()? close,
) async {
  final outcome = await closeCacheWithin(close, cacheExitBudget);
  cacheExitLog('raft.cache_exit ${outcome.name}');
  return outcome;
}

void resetCacheExitForTest() {
  _inflight = null;
}
