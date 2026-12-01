import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show AppExitType;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'appimage_environment.dart';
import 'appimage_failure.dart';
import 'appimage_http.dart';
import 'ed25519.dart';
import 'update_information.dart';
import 'zsync_control.dart';
import 'zsync_matcher.dart';
import 'zsync_plan.dart';

@immutable
class AppImageRelease {
  const AppImageRelease({
    required this.tag,
    required this.artifact,
    required this.sha256,
    required this.bytes,
    this.edSignature = '',
  });
  final String tag, artifact, sha256, edSignature;
  final int bytes;
}

enum AppImageUpdatePhase { idle, running, ready, failed }

enum AppImageUpdateStage { preparing, downloading, verifying, installing }

@immutable
class AppImageUpdateStatus {
  const AppImageUpdateStatus._(
    this.phase,
    this.stage,
    this.progress,
    this.failure,
  );
  const AppImageUpdateStatus.idle()
    : this._(AppImageUpdatePhase.idle, null, 0, null);
  const AppImageUpdateStatus.running(AppImageUpdateStage stage, double progress)
    : this._(AppImageUpdatePhase.running, stage, progress, null);
  const AppImageUpdateStatus.ready()
    : this._(AppImageUpdatePhase.ready, null, 1, null);
  const AppImageUpdateStatus.failed(AppImageUpdateFailure failure)
    : this._(AppImageUpdatePhase.failed, null, 0, failure);

  final AppImageUpdatePhase phase;
  final AppImageUpdateStage? stage;
  final double progress;
  final AppImageUpdateFailure? failure;

  @override
  bool operator ==(Object other) =>
      other is AppImageUpdateStatus &&
      other.phase == phase &&
      other.stage == stage &&
      other.progress == progress &&
      other.failure == failure;

  @override
  int get hashCode => Object.hash(phase, stage, progress, failure?.kind);
}

@immutable
class AppImageTransferReport {
  const AppImageTransferReport({
    required this.targetBytes,
    required this.reusedBytes,
    required this.downloadedBytes,
    required this.controlBytes,
    required this.requests,
    required this.scan,
    required this.download,
    required this.verify,
    required this.total,
  });
  final int targetBytes, reusedBytes, downloadedBytes, controlBytes, requests;
  final Duration scan, download, verify, total;

  @override
  String toString() =>
      'AppImage delta update: new file $targetBytes B, reused $reusedBytes B, '
      'downloaded $downloadedBytes B in $requests range requests '
      '(+$controlBytes B control file); scan ${scan.inMilliseconds} ms, '
      'download ${download.inMilliseconds} ms, verify ${verify.inMilliseconds} ms, '
      'total ${total.inMilliseconds} ms';
}

class AppImageUpdater {
  AppImageUpdater({
    required this.path,
    required this.information,
    required this._http,
    required this.publicKey,
    this._origin,
    Map<String, String>? environment,
    Future<void> Function()? quit,
    int? processId,
    this.rangeGap = 64 * 1024,
    this.pieceSize = 2 << 20,
    this.connections = 4,
    void Function(String message)? log,
  }) : _environment = environment ?? Platform.environment,
       _quit = quit ?? _exitApplication,
       _processId = processId ?? pid,
       _log = log ?? debugPrint;

  final String path, publicKey;
  final AppImageUpdateInformation information;
  final int rangeGap, pieceSize, connections, _processId;
  final AppImageHttp _http;
  final Uri? _origin;
  final Map<String, String> _environment;
  final Future<void> Function() _quit;
  final void Function(String message) _log;

  // ignore: raft_lints/avoid_unreleased_resource -- Owned by the app-wide AppUpdater, which is never torn down.
  final ValueNotifier<AppImageUpdateStatus> _status = ValueNotifier(
    const AppImageUpdateStatus.idle(),
  );
  ValueListenable<AppImageUpdateStatus> get status => _status;
  AppImageTransferReport? lastReport;
  bool _cancelled = false;
  Isolate? _scanner;

  String get _folder => File(path).parent.path;
  String get _name => path.substring(_folder.length + 1);
  String get _part => '$_folder/.$_name.part';
  String get _backup => '$_folder/.$_name.old';

  static Future<void> _exitApplication() => ServicesBinding.instance
      .exitApplication(AppExitType.required)
      .then((_) {});

  void reset() {
    if (_status.value.phase == AppImageUpdatePhase.failed) {
      _status.value = const AppImageUpdateStatus.idle();
    }
  }

  void cancel() {
    if (_status.value.phase != AppImageUpdatePhase.running) return;
    _cancelled = true;
    _scanner?.kill(priority: Isolate.immediate);
    _http.close();
  }

  Uri _zsyncUrl(AppImageRelease release) => switch (information) {
    final GithubReleasesInformation info => () {
      final asset = '${release.artifact}.zsync';
      if (!info.matches(asset)) {
        throw AppImageUpdateFailure(
          AppImageUpdateFailureKind.releaseMismatch,
          asset,
        );
      }
      return info.assetUrl(release.tag, asset, origin: _origin);
    }(),
    final DirectZsyncInformation info => info.url,
  };

  void _set(AppImageUpdateStage stage, double progress) {
    if (_cancelled) {
      throw const AppImageUpdateFailure(AppImageUpdateFailureKind.cancelled);
    }
    _status.value = AppImageUpdateStatus.running(stage, progress.clamp(0, 1));
  }

  Future<void> install(AppImageRelease release) async {
    if (_status.value.phase == AppImageUpdatePhase.running) return;
    _cancelled = false;
    void fail(AppImageUpdateFailureKind k, [String d = '']) => _status.value =
        AppImageUpdateStatus.failed(AppImageUpdateFailure(k, d));
    if (release.sha256.length != 64 || release.bytes <= 0) {
      return fail(AppImageUpdateFailureKind.missingChecksum);
    }
    final signature = release.edSignature.trim();
    if (signature.isEmpty || !Ed25519Verifier.isPublicKey(publicKey)) {
      return fail(
        AppImageUpdateFailureKind.missingSignature,
        signature.isEmpty ? 'no signature in the manifest' : 'no public key',
      );
    }
    try {
      Ed25519Verifier.fromBase64(publicKey, signature);
    } on FormatException catch (e) {
      return fail(AppImageUpdateFailureKind.badSignature, e.message);
    }
    final clock = Stopwatch()..start();
    _set(AppImageUpdateStage.preparing, 0);
    try {
      await _run(release, clock);
      _status.value = const AppImageUpdateStatus.ready();
    } on Object catch (error) {
      await _discard();
      final failure = _cancelled
          ? const AppImageUpdateFailure(AppImageUpdateFailureKind.cancelled)
          : error is AppImageUpdateFailure
          ? error
          : _translate(error) ??
                AppImageUpdateFailure(
                  AppImageUpdateFailureKind.unexpected,
                  '$error',
                );
      _status.value = AppImageUpdateStatus.failed(failure);
      _log('AppImage update stopped: $failure');
    } finally {
      _http.close();
      _scanner = null;
    }
  }

  AppImageUpdateFailure? _translate(Object error) {
    if (error is! FileSystemException) return null;
    final code = error.osError?.errorCode;
    if (code == 28) {
      return AppImageUpdateFailure(AppImageUpdateFailureKind.diskFull, _folder);
    }
    if (code == 13 || code == 1 || code == 30) {
      return AppImageUpdateFailure(
        AppImageUpdateFailureKind.notWritable,
        _folder,
      );
    }
    return null;
  }

  Future<void> _discard() async {
    try {
      final file = File(_part);
      if (file.existsSync()) file.deleteSync();
    } on FileSystemException {
      // Best-effort cleanup of stale partial download.
    }
  }

  Future<void> _run(AppImageRelease release, Stopwatch clock) async {
    await _discard();
    final baseline = _http.bytesReceived, baseReq = _http.rangeRequests;
    final zsyncUrl = _zsyncUrl(release);
    final controlBytes = await _http.getBytes(
      zsyncUrl,
      missing: AppImageUpdateFailureKind.noDeltaFile,
    );
    final ZsyncControl control;
    try {
      control = ZsyncControl.parse(controlBytes);
    } on FormatException catch (e) {
      throw AppImageUpdateFailure(
        AppImageUpdateFailureKind.releaseMismatch,
        e.message,
      );
    }
    final target = zsyncUrl.resolve(control.url);
    if (target.origin != zsyncUrl.origin ||
        control.length != release.bytes ||
        target.pathSegments.last != release.artifact) {
      throw AppImageUpdateFailure(
        AppImageUpdateFailureKind.releaseMismatch,
        'control file names ${control.url} (${control.length} B)',
      );
    }
    final controlTransfer = _http.bytesReceived - baseline;
    final afterControl = _http.bytesReceived;

    final scanWatch = Stopwatch()..start();
    final match = await _scan(control);
    scanWatch.stop();
    final plan = ZsyncPlan.build(control, match.source, gap: rangeGap);

    final downloadWatch = Stopwatch()..start();
    await _assemble(plan, target);
    downloadWatch.stop();

    final verifyWatch = Stopwatch()..start();
    _set(AppImageUpdateStage.verifying, 0.9);
    final part = _part, key = publicKey, sig = release.edSignature;
    final digests = await Isolate.run(() => _hashFile(part, key, sig));
    if (_cancelled) {
      throw const AppImageUpdateFailure(AppImageUpdateFailureKind.cancelled);
    }
    if (File(_part).lengthSync() != release.bytes ||
        digests.$1 != control.sha1 ||
        digests.$2 != release.sha256.toLowerCase()) {
      throw const AppImageUpdateFailure(AppImageUpdateFailureKind.verification);
    }
    if (!digests.$3) {
      throw const AppImageUpdateFailure(
        AppImageUpdateFailureKind.badSignature,
        'the signature does not match the downloaded file',
      );
    }
    verifyWatch.stop();

    _set(AppImageUpdateStage.installing, 0.97);
    await _install();
    lastReport = AppImageTransferReport(
      targetBytes: control.length,
      reusedBytes: plan.reusedBytes,
      downloadedBytes: _http.bytesReceived - afterControl,
      controlBytes: controlTransfer,
      requests: _http.rangeRequests - baseReq,
      scan: scanWatch.elapsed,
      download: downloadWatch.elapsed,
      verify: verifyWatch.elapsed,
      total: clock.elapsed,
    );
    _log('$lastReport');
  }

  Future<ZsyncMatch> _scan(ZsyncControl control) async {
    final messages = ReceivePort(), errors = ReceivePort();
    final done = Completer<ZsyncMatch>();
    messages.listen((Object? message) {
      if (message is double) {
        if (!_cancelled) {
          _status.value = AppImageUpdateStatus.running(
            AppImageUpdateStage.preparing,
            message * 0.1,
          );
        }
      } else if (message is ZsyncMatch && !done.isCompleted) {
        done.complete(message);
      }
    });
    errors.listen((Object? error) {
      if (!done.isCompleted) done.completeError(StateError('$error'));
    });
    try {
      _scanner = await Isolate.spawn(
        _scanEntry,
        (messages.sendPort, path, control),
        onError: errors.sendPort,
        onExit: errors.sendPort,
        errorsAreFatal: true,
      );
      if (_cancelled) {
        throw const AppImageUpdateFailure(AppImageUpdateFailureKind.cancelled);
      }
      return await done.future;
    } finally {
      messages.close();
      errors.close();
    }
  }

  Future<void> _assemble(ZsyncPlan plan, Uri target) async {
    final control = plan.control;
    final output = await File(_part).open(mode: FileMode.write);
    final seed = await File(path).open();
    var aborted = false, done = 0;
    var lock = Future<void>.value();
    Future<void> write(int offset, Uint8List data) {
      final next = lock.then((_) async {
        if (aborted || _cancelled) {
          throw const AppImageUpdateFailure(
            AppImageUpdateFailureKind.cancelled,
          );
        }
        await output.setPosition(offset);
        await output.writeFrom(data);
      });
      lock = next.then((_) {}, onError: (Object _) {});
      return next;
    }

    void advance(int bytes) {
      done += bytes;
      _set(AppImageUpdateStage.downloading, 0.1 + 0.8 * done / control.length);
    }

    try {
      await output.truncate(control.length);
      for (final copy in plan.copies) {
        for (var at = 0; at < copy.length; at += 1 << 20) {
          final len = copy.length - at < 1 << 20 ? copy.length - at : 1 << 20;
          await seed.setPosition(copy.seedOffset + at);
          final data = await seed.read(len);
          if (data.length != len) {
            throw const AppImageUpdateFailure(
              AppImageUpdateFailureKind.unexpected,
              'the current file changed',
            );
          }
          await write(copy.targetOffset + at, data);
        }
        advance(copy.length);
      }
      final queue = plan.pieces(pieceSize);
      var next = 0;
      Future<void> worker() async {
        while (next < queue.length && !aborted) {
          final p = queue[next++];
          await _http.getRange(target, p.start, p.end, (offset, chunk) async {
            await write(offset, chunk);
            advance(chunk.length);
          });
        }
      }

      try {
        await Future.wait([
          for (
            var i = 0;
            i < connections && i < (queue.isEmpty ? 1 : queue.length);
            i++
          )
            worker(),
        ]);
      } on Object {
        aborted = true;
        rethrow;
      }
      await lock;
      await output.flush();
    } finally {
      aborted = true;
      await seed.close();
      await output.close();
    }
    if (_cancelled) {
      throw const AppImageUpdateFailure(AppImageUpdateFailureKind.cancelled);
    }
    final chmod = await Process.run(
      'chmod',
      ['--reference=$path', _part],
      environment: hostEnvironment(_environment),
      includeParentEnvironment: false,
    );
    if (chmod.exitCode != 0) {
      throw AppImageUpdateFailure(
        AppImageUpdateFailureKind.notWritable,
        _folder,
      );
    }
  }

  Future<void> _install() async {
    final backup = File(_backup);
    try {
      if (backup.existsSync()) backup.deleteSync();
      File(path).renameSync(_backup);
    } on FileSystemException {
      throw AppImageUpdateFailure(
        AppImageUpdateFailureKind.notWritable,
        _folder,
      );
    }
    try {
      File(_part).renameSync(path);
    } on FileSystemException catch (e) {
      try {
        backup.renameSync(path);
      } on FileSystemException {
        // Best-effort cleanup of stale partial download.
      }
      throw AppImageUpdateFailure(
        AppImageUpdateFailureKind.replace,
        e.osError?.message ?? '',
      );
    }
    try {
      backup.deleteSync();
    } on FileSystemException {
      // Best-effort cleanup of stale partial download.
    }
  }

  Future<bool> restart() async {
    if (_status.value.phase != AppImageUpdatePhase.ready) return false;
    const script =
        r'''i=0; while kill -0 "$1" 2>/dev/null && [ "$i" -lt 150 ]; do sleep 0.2; i=$((i+1)); done; exec "$2" ${3:+"$3"}''';
    final extracted = (_environment['APPDIR'] ?? '').contains(
      'appimage_extracted_',
    );
    try {
      await Process.start(
        '/bin/sh',
        [
          '-c',
          script,
          'sh',
          '$_processId',
          path,
          if (extracted) '--appimage-extract-and-run',
        ],
        environment: hostEnvironment(_environment),
        includeParentEnvironment: false,
        mode: ProcessStartMode.detached,
      );
    } on ProcessException {
      return false;
    }
    await _quit();
    return true;
  }
}

void _scanEntry((SendPort, String, ZsyncControl) job) =>
    Isolate.exit(job.$1, matchSeed(job.$2, job.$3, progress: job.$1.send));

(String, String, bool) _hashFile(String path, String publicKey, String sig) {
  final s1 = _DigestSink(), s2 = _DigestSink();
  final i1 = sha1.startChunkedConversion(s1);
  final i2 = sha256.startChunkedConversion(s2);
  final signed = Ed25519Verifier.fromBase64(publicKey, sig);
  final file = File(path).openSync();
  try {
    final buf = Uint8List(1 << 20);
    while (true) {
      final read = file.readIntoSync(buf);
      if (read <= 0) break;
      final view = Uint8List.sublistView(buf, 0, read);
      i1.add(view);
      i2.add(view);
      signed.add(view);
    }
  } finally {
    file.closeSync();
  }
  i1.close();
  i2.close();
  return ('${s1.value}', '${s2.value}', signed.close());
}

class _DigestSink implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}
