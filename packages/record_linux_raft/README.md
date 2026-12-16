# Raft record_linux override

Upstream: record_linux 2.2.0 from pub.dev, part of llfbandit/record.
License: BSD-3-Clause; upstream LICENSE retained. Original documentation is in README.upstream.md.

Exact change: CapturePipeline.stop signals parecord with SIGTERM (and SIGCONT
if paused), resumes the stdout subscription, waits for stdout EOF and process
exit, and only then closes PCM. Downstream pause cannot re-pause stdout while
draining. Intentional process exit does not report a capture failure. Pipe errors
are forwarded to PCM. Suspend/restart behavior is unchanged.

The shutdown tail is queued even when the consumer is paused; stop need not wait
for that consumer to resume. Consumers must wait for stream done to consume it.
This fixes the subprocess pipe boundary; it does not promise recovery of samples
still internal to PulseAudio/parecord, nor fix AudioRecorder's Dart forwarding
subscription cancellation. Other platform gaps remain documented in the spike.

Runtime requires parecord and pactl (Ubuntu/Debian: pulseaudio-utils), plus
PulseAudio or pipewire-pulse. PCM streaming does not require ffmpeg.

Regression: test/drain_test.dart runs the actual pipeline with a deterministic
Python 3 producer: 6400 bytes before stop plus 160 bytes on SIGTERM. It checks
EOF draining with downstream paused and a five-second shutdown bound.

R1 shutdown bound: after two seconds without producer EOF/exit, SIGKILL
terminates parecord; ffmpeg pipe/exit waits have the same fallback. The timeout
is injectable for the real-process regression that ignores SIGTERM.
