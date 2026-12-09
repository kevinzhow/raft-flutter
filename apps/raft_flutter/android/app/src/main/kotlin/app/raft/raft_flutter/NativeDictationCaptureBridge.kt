package app.raft.raft_flutter

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.SystemClock
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.UUID
import java.util.concurrent.Executors

internal class NativeDictationCaptureBridge(
    private val activity: Activity,
    engine: FlutterEngine,
) {
    private val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "app.raft/dictation-capture")
    private val audioThread = Executors.newSingleThreadExecutor()
    private var epoch = 0
    @Volatile private var foregroundEpoch: Int? = null
    @Volatile private var recording: Recording? = null
    private var permissionReply: MethodChannel.Result? = null
    private var permissionGranted = false
    private var reading = false

    init {
        channel.setMethodCallHandler { call, result ->
            val id = call.arguments as? String
            when (call.method) {
                "available" -> result.success(isAvailable())
                "requestPermission" -> requestPermission(result)
                "start" -> inForeground(result, ::start)
                "read" -> {
                    if (reading) {
                        result.error("capture_busy", "A microphone read is already pending.", null)
                    } else {
                        reading = true
                        inForeground(result, { owner -> read(id, owner) }) { reading = false }
                    }
                }
                "flush" -> {
                    requestStop(id)
                    inForeground(result, { owner -> flush(id, owner) })
                }
                "cancel" -> {
                    requestStop(id)
                    audioThread.execute {
                        recording?.takeIf { it.id == id }?.let(::release)
                        activity.runOnUiThread { result.success(null) }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    fun resume() {
        foregroundEpoch = ++epoch
        if (permissionGranted) completePermission(true)
    }

    fun pause() {
        foregroundEpoch = null
        audioThread.execute { recording?.let(::release) }
    }

    fun dispose() {
        pause()
        completePermission(false)
        channel.setMethodCallHandler(null)
        audioThread.shutdown()
    }

    fun onPermissionResult(requestCode: Int, grants: IntArray): Boolean {
        if (requestCode != MICROPHONE_REQUEST) return false
        if (permissionReply == null) return true
        permissionGranted = grants.firstOrNull() == PackageManager.PERMISSION_GRANTED
        // The runtime dialog may pause this activity. Resume before the caller
        // can use the grant to start a recording.
        if (!permissionGranted || foregroundEpoch != null) completePermission(permissionGranted)
        return true
    }

    private fun isAvailable(): Boolean =
        activity.packageManager.hasSystemFeature(PackageManager.FEATURE_MICROPHONE) && minBufferSize() > 0

    private fun hasPermission(): Boolean =
        activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

    private fun requestPermission(result: MethodChannel.Result) {
        if (foregroundEpoch == null || !isAvailable() || permissionReply != null) {
            result.success(false)
        } else if (hasPermission()) {
            result.success(true)
        } else {
            permissionReply = result
            try {
                activity.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), MICROPHONE_REQUEST)
            } catch (_: RuntimeException) {
                completePermission(false)
            }
        }
    }

    private fun completePermission(granted: Boolean) {
        val reply = permissionReply
        permissionReply = null
        permissionGranted = false
        reply?.success(granted)
    }

    private fun inForeground(
        result: MethodChannel.Result,
        action: (Int) -> Any?,
        onReply: () -> Unit = {},
    ) {
        val owner = foregroundEpoch
        if (owner == null) {
            onReply()
            result.error("capture_inactive", "The app is not in the foreground.", null)
            return
        }
        audioThread.execute {
            val outcome: Result<Any?> = try {
                requireForeground(owner)
                Result.success(action(owner))
            } catch (error: Exception) {
                Result.failure(error)
            }
            activity.runOnUiThread {
                onReply()
                outcome.fold(
                    onSuccess = {
                        if (owner == foregroundEpoch) result.success(it)
                        else result.error("capture_inactive", "The app is no longer in the foreground.", null)
                    },
                    onFailure = {
                        val failure = it as? CaptureFailure
                        result.error(failure?.code ?: "capture_failed", failure?.message ?: "Microphone capture failed.", null)
                    },
                )
            }
        }
    }

    private fun requireForeground(owner: Int) {
        if (owner != foregroundEpoch) throw CaptureFailure("capture_inactive", "The app is no longer in the foreground.")
    }

    private fun requestStop(id: String?) {
        recording?.takeIf { it.id == id }?.stopRequested = true
    }

    @SuppressLint("MissingPermission") // Checked immediately before opening on the audio worker.
    private fun start(owner: Int): String {
        if (recording != null) throw CaptureFailure("capture_busy", "The microphone is already recording.")
        if (!hasPermission()) throw CaptureFailure("microphone_denied", "Microphone permission is required.")
        val minBuffer = minBufferSize()
        if (minBuffer <= 0 || !activity.packageManager.hasSystemFeature(PackageManager.FEATURE_MICROPHONE)) {
            throw CaptureFailure("capture_unavailable", "This microphone does not support dictation.")
        }
        val recorder = AudioRecord.Builder()
            .setAudioSource(MediaRecorder.AudioSource.VOICE_RECOGNITION)
            .setAudioFormat(
                AudioFormat.Builder()
                    .setSampleRate(SAMPLE_RATE)
                    .setChannelMask(AudioFormat.CHANNEL_IN_MONO)
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .build(),
            )
            .setBufferSizeInBytes(maxOf(minBuffer, FRAME_SAMPLES * 4))
            .build()
        val active = Recording(UUID.randomUUID().toString(), recorder)
        try {
            check(recorder.state == AudioRecord.STATE_INITIALIZED && recorder.sampleRate == SAMPLE_RATE)
            recorder.startRecording()
            check(recorder.recordingState == AudioRecord.RECORDSTATE_RECORDING)
            requireForeground(owner)
            recording = active
            return active.id
        } catch (error: Exception) {
            release(active)
            throw error
        }
    }

    private fun activeRecording(id: String?): Recording = recording?.takeIf { it.id == id }
        ?: throw CaptureFailure("capture_closed", "This microphone recording has ended.")

    private fun read(id: String?, owner: Int): ByteArray {
        val active = activeRecording(id)
        try {
            val samples = ShortArray(FRAME_SAMPLES)
            val deadline = SystemClock.elapsedRealtime() + READ_DEADLINE_MS
            var length = 0
            while (length < samples.size && !active.stopRequested) {
                requireForeground(owner)
                length += readAvailable(active, samples, length)
                if (length == samples.size || SystemClock.elapsedRealtime() >= deadline) break
                // Only the active microphone worker waits. Stop, pause and
                // engine detachment interrupt this wait at its next poll.
                Thread.sleep(10)
            }
            check(length > 0 || active.stopRequested)
            return toPcm16(samples, length)
        } catch (error: Exception) {
            release(active)
            throw error
        }
    }

    private fun flush(id: String?, owner: Int): ByteArray {
        val active = activeRecording(id)
        return try {
            val tail = ShortArray(FRAME_SAMPLES)
            requireForeground(owner)
            toPcm16(tail, readAvailable(active, tail, 0))
        } finally {
            release(active)
        }
    }

    private fun readAvailable(active: Recording, samples: ShortArray, start: Int): Int {
        val read = active.recorder.read(samples, start, samples.size - start, AudioRecord.READ_NON_BLOCKING)
        check(read >= 0)
        return read
    }

    private fun release(active: Recording) {
        if (recording === active) recording = null
        val recorder = active.recorder
        try {
            if (recorder.recordingState == AudioRecord.RECORDSTATE_RECORDING) recorder.stop()
        } catch (_: IllegalStateException) {
            // The audio service can invalidate an active recording.
        } finally {
            recorder.release()
        }
    }

    private class Recording(val id: String, val recorder: AudioRecord) {
        @Volatile var stopRequested = false
    }

    private class CaptureFailure(val code: String, message: String) : IllegalStateException(message)

    private companion object {
        const val MICROPHONE_REQUEST = 45074
        const val SAMPLE_RATE = 16000
        const val FRAME_SAMPLES = SAMPLE_RATE / 10
        const val READ_DEADLINE_MS = 500L

        fun minBufferSize(): Int = AudioRecord.getMinBufferSize(
            SAMPLE_RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT,
        )

        fun toPcm16(samples: ShortArray, count: Int): ByteArray = ByteArray(count * 2).also { bytes ->
            for (index in 0 until count) {
                val sample = samples[index].toInt()
                bytes[index * 2] = sample.toByte()
                bytes[index * 2 + 1] = (sample shr 8).toByte()
            }
        }
    }
}
