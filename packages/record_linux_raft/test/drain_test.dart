@TestOn('linux')
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:record_platform_interface/record_platform_interface.dart';
import 'package:record_linux/src/capture_pipeline.dart';

void main() {
  final python = Process.runSync('sh', ['-c', 'command -v python3']);
  final pythonPath = (python.stdout as String).trim();
  final hasPython = python.exitCode == 0 && pythonPath.isNotEmpty;
  test('stop kills a capture producer ignoring SIGTERM', () async {
    final dir = Directory.systemTemp.createTempSync('record-stuck-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final producer = File('${dir.path}/producer.py');
    producer.writeAsStringSync('''#!$pythonPath
import os, signal, time
signal.signal(signal.SIGTERM, signal.SIG_IGN)
os.write(1, bytes([1, 0]))
time.sleep(30)
''');
    await Process.run('chmod', ['+x', producer.path]);
    final pipeline = CapturePipeline(
      parecordBin: producer.path,
      stopTimeout: const Duration(milliseconds: 100),
    );
    final first = Completer<void>();
    final stream = await pipeline.startStream(
      const RecordConfig(encoder: AudioEncoder.pcm16bits),
    );
    final sub = stream.listen((_) {
      if (!first.isCompleted) first.complete();
    });
    await first.future;
    final pid = pipeline.capturePid!;
    addTearDown(() => Process.killPid(pid, ProcessSignal.sigkill));
    await pipeline.stop().timeout(const Duration(seconds: 3));
    await sub.asFuture<void>();
    expect(Process.killPid(pid, ProcessSignal.sigcont), isFalse);
  }, skip: hasPython ? false : 'python3 required');
  test('stop must drain PCM already written by capture before closing', () async {
    final dir = Directory.systemTemp.createTempSync('record-drain-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final producer = File('${dir.path}/producer.py');
    producer.writeAsStringSync('''#!$pythonPath
import os, signal, time
signal.signal(signal.SIGTERM, lambda *_: (os.write(1, bytes([3, 0]) * 80), exit(0)))
os.write(1, bytes([1, 0]) * 1600)
time.sleep(.15)
os.write(1, bytes([2, 0]) * 1600)
open('${dir.path}/written', 'w').close()
time.sleep(30)
''');
    await Process.run('chmod', ['+x', producer.path]);
    final pipeline = CapturePipeline(parecordBin: producer.path);
    final stream = await pipeline.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
      ),
    );
    var received = 0;
    final first = Completer<void>();
    final sub = stream.listen((b) {
      received += b.length;
      if (!first.isCompleted) first.complete();
    });
    await first.future;
    sub.pause();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(File('${dir.path}/written').existsSync(), isTrue);
    await pipeline.stop().timeout(const Duration(seconds: 5));
    sub.resume();
    await sub.asFuture<void>();
    expect(
      received,
      6560,
      reason:
          'flush must preserve pending PCM, including the final spoken syllable',
    );
  }, skip: hasPython ? false : 'python3 is required for the capture producer');
}
