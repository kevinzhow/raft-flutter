package app.raft.raft_flutter

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Dart's control of [StayOnlineService] (lib/platform/stay_online.dart). */
internal class NativeStayOnlineBridge(private val context: Context, engine: FlutterEngine) {
    private val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "app.raft/stay-online")
    private val turnOff = { channel.invokeMethod("turnedOff", null) }

    init {
        val stopped = StayOnlineService.stoppedBySystem(context)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> result.success(StayOnlineService.start(context, content(call)))
                "update" -> {
                    StayOnlineService.update(context, content(call))
                    result.success(null)
                }
                "stop" -> {
                    StayOnlineService.stop(context)
                    result.success(null)
                }
                "stoppedBySystem" -> result.success(stopped)
                else -> result.notImplemented()
            }
        }
        StayOnlineService.onTurnOff = turnOff
    }

    private fun content(call: MethodCall) = StayOnlineService.Content(
        title = call.argument<String>("title") ?: "Raft",
        turnOff = call.argument<String>("turnOff") ?: "Turn off",
        channelName = call.argument<String>("channelName") ?: "Raft",
        channelDescription = call.argument<String>("channelDescription") ?: "",
    )

    fun dispose() {
        channel.setMethodCallHandler(null)
        // Another engine may already own the service.
        if (StayOnlineService.onTurnOff !== turnOff) return
        StayOnlineService.onTurnOff = null
        StayOnlineService.stop(context)
    }
}
