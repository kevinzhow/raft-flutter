# Raft record_windows override

Upstream: record_windows 2.4.0 (llfbandit/record, pub.dev). BSD-3-Clause;
LICENSE retained. Original documentation: README.upstream.md.

Exact changes:
- ReaderCallback retains each posted sample in a synchronized pending queue.
  The dispatcher can consume it during stop even when its ordinary delivery task
  is queued behind stop. Atomic consumption prevents duplicates; rejected tasks
  release COM references. Cancel/close still disarms and discards.
- CaptureEngine.Drain stops issuing ordinary reads, accepts the outstanding
  read, pauses the source and reads with MF_SOURCE_READER_CONTROLF_DRAIN until
  a null sample/EOS. It then closes only after Recorder processes all samples.
  Pause drains before pausing so a pending ordinary read cannot strand stop.
- Recorder drains before deciding an empty take should be discarded and before
  finalizing the sink. Sample-processing and drain failures return failure and
  terminate the take. Cancel skips drain.

The native dispatcher waits for the MF callback's queue notification (at most
five seconds per read), never for a task on its own dispatcher. MF callback
threads only enqueue; all sink delivery stays on the dispatcher. Timeout fails
stop rather than silently claiming a complete recording.

windows/test/drain_test.cpp covers an empty take with a pending tail and a sample
posted behind the stop task, delivered exactly once before disarm. CMake adds it
to the upstream native test target. On EQ/MSVC: these two and the four existing
ReaderCallback tests passed. A native Recorder harness with the real microphone
at PCM16/16k/mono delivered 1662 additional bytes inside stop before onStopped;
paused-stop also completed (its tail was already delivered by pause). This is
native backend evidence, not a Flutter app/public AudioRecorder stream test.
Existing Flutter 3.47.9 headers were used; no SDK was installed or upgraded.
The public Dart forwarding/paused-listener guarantee remains a Phase 2 gate.
AAC finalization, OS privacy/route loss and a full Flutter runner were not verified.
