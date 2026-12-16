# Raft record_darwin override

Upstream: record_darwin 2.0.0 (llfbandit/record, pub.dev). BSD-3-Clause;
LICENSE retained. Original documentation: README.upstream.md.
iOS and macOS use this same sharedDarwinSource plugin.

Exact changes:
- AudioStreamProcessor finishes AVAudioConverter with endOfStream, collecting
  PCM until converter EOS. Stream/raw/file outputs finish before disposal on
  graceful close, once only. Delete/cancel skips drain. Conversion failures are
  reported as terminal recording errors, rather than silently completing.
- RecorderController retains captured events in a per-take locked mailbox.
  After input shutdown and conversion finish it emits queued/tail PCM before
  onStopped; cancelling discards the mailbox. This also covers events queued
  behind the stop task itself, which upstream dropped after clearing the session.
- iOS stops the engine before removing its tap, then joins callbacks already
  inside the tap delivery gate outside the capture lock. macOS retains upstream
  HAL stop/ring-buffer flush. No sleep is used as a drain barrier.

Native regressions in darwin/Tests/DrainTests.swift cover unequal rates
(44.1k/48k -> 16k), partial final input, controller queued/stop-produced chunks,
and cancellation. On Mac mini: 78 native tests passed, one input probe skipped;
no CoreAudio input was exposed (including no active virtual input). Converter
and controller tests run real AVFoundation conversion with generated tone;
they do not establish live HAL or iPhone microphone acceptance.

iOS core/engine sources typecheck against the installed iPhoneOS SDK. Phone
runtime acceptance is still required: 44.1k/48k hardware to 16k mono PCM16,
known final tone/syllable with a partial final buffer, stop during an active tap,
paused listener then resume until stream done, cancel/no tail, repeated takes,
permission denial and interruption. Assert all native captured sample counts
(including converter tail) precede stream done/onStopped and no data follows.
The public AudioRecorder Dart forwarding subscription remains a separate gate
before Phase 2; these backend changes do not prove its paused-stream contract.
AAC encoder finalization is outside this PCM-focused fix.
