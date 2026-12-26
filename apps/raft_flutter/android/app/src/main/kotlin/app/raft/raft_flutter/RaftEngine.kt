package app.raft.raft_flutter

import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.webkit.CookieManager
import android.webkit.WebStorage
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineGroup
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.embedding.engine.plugins.util.GeneratedPluginRegister
import io.flutter.plugin.common.MethodChannel
import io.flutter.util.ViewUtils

/**
 * A Flutter engine and everything that belongs to it rather than to a screen.
 *
 * Normally it lives exactly as long as its MainActivity. While
 * [StayOnlineService] runs it survives the Activity (swiped from recents,
 * Back), so Dart and its live socket go on, and the next MainActivity takes it
 * over. Nothing here may hold an Activity: the engine and its services get the
 * application context, and an Activity's own channels are cleared when it lets
 * go (MainActivity.cleanUpFlutterEngine).
 */
internal class RaftEngine private constructor(context: Context, val flutter: FlutterEngine) {
    /** An Activity shows this engine. */
    var attached = false

    /** Every living Activity of this engine: the one that shows it and any it
     * was taken from (MainActivity behind an open bubble). It ends with the
     * last one, unless the service keeps it. */
    val hosts = LinkedHashSet<MainActivity>()

    /** An intent for an Activity that no longer shows the engine; it gets it
     * once it does again. */
    var pendingIntent: Intent? = null

    /** Dart listens for incoming shares; true for the rest of the engine's life. */
    var shareReceiverReady = false

    /** Window state Dart sends only when it changes; a new window needs it again. */
    var frameworkHandlesBack = false
    var gestureExclusion: Map<String, Any?>? = null

    /** Documents chosen for a save in progress; Dart holds their tokens. */
    val saveTargets = ArtifactSaveTargets()

    private val main = Handler(Looper.getMainLooper())
    private val endLater = Runnable(::endUnhosted)
    private val messenger = flutter.dartExecutor.binaryMessenger
    private val systemProxy = NativeProxyBridge(context, flutter)
    private val artifactDownloads = ArtifactDownloadBridge(flutter)
    private val stayOnline = NativeStayOnlineBridge(context, flutter, ::endUnseen)
    val bubbles = NativeBubbleBridge(context, flutter)

    init {
        NativeBatteryBridge(context, flutter)
        NativePdfPreviewBridge(context, flutter)
        NativeVideoFrameBridge(flutter)
        registerDevice(context)
        registerHtmlPreviewPrivacy()
    }

    private fun registerDevice(context: Context) {
        MethodChannel(messenger, "app.raft/device-memory").setMethodCallHandler { call, result ->
            if (call.method == "availableStorageBytes") {
                val path = call.argument<String>("path")
                try {
                    if (path.isNullOrBlank()) result.error("invalid_path", "A storage path is required.", null)
                    else result.success(android.os.StatFs(path).availableBytes)
                } catch (_: Exception) {
                    result.error("storage_unavailable", "Available storage could not be read.", null)
                }
            } else if (call.method != "snapshot") {
                result.notImplemented()
            } else {
                val manager = context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                val memory = ActivityManager.MemoryInfo()
                manager.getMemoryInfo(memory)
                result.success(mapOf("totalBytes" to memory.totalMem, "lowRam" to manager.isLowRamDevice))
            }
        }
    }

    // Uploaded HTML previews run in an Android WebView. Its documents are
    // hostile input, so the process-wide cookie jar and web storage belong
    // to the preview while it is open: never send or keep cookies, drop
    // storage. The artifact browser is the one other WebView; it switches
    // cookies back on when it opens (`enableCookies`).
    // Mirrors the Web sandbox (opaque origin, no cookie/storage access).
    private fun registerHtmlPreviewPrivacy() {
        MethodChannel(messenger, "app.raft/html-preview-privacy").setMethodCallHandler { call, result ->
            when (call.method) {
                "lockDown" -> {
                    val cookies = CookieManager.getInstance()
                    cookies.setAcceptCookie(false)
                    cookies.removeAllCookies { WebStorage.getInstance().deleteAllData(); result.success(null) }
                    cookies.flush()
                }
                // The in-app artifact browser needs its session cookie: it
                // switches back on what lockDown switched off.
                "enableCookies" -> {
                    CookieManager.getInstance().setAcceptCookie(true)
                    result.success(null)
                }
                "purge" -> {
                    val cookies = CookieManager.getInstance()
                    cookies.removeAllCookies { WebStorage.getInstance().deleteAllData(); result.success(null) }
                    cookies.flush()
                }
                else -> result.notImplemented()
            }
        }
    }

    /**
     * The service stopped. With no Activity left ("Turn off" on the
     * notification after Raft was closed) nobody else would end this engine and
     * its socket. Dart gets a moment to finish, for example a sign-out; an
     * Activity that opens meanwhile takes the engine over as usual.
     */
    private fun endUnseen() {
        main.removeCallbacks(endLater)
        main.postDelayed(endLater, 3000)
    }

    /** Ends the engine when no Activity and no service needs it any more. */
    fun endUnhosted() {
        if (current !== this || attached || hosts.isNotEmpty() || StayOnlineService.running) return
        dispose()
        flutter.destroy()
    }

    /** [from] left the screen while it showed the engine. An Activity it took
     * the engine from may still be on it (Raft open behind the bubble). */
    fun returnToVisibleHost(from: MainActivity) {
        hosts.lastOrNull { it !== from && it.evicted && it.visible }?.takeBack()
    }

    /** Right before the engine itself is destroyed. */
    fun dispose() {
        if (current === this) current = null
        main.removeCallbacks(endLater)
        artifactDownloads.dispose()
        systemProxy.dispose()
        stayOnline.dispose()
        bubbles.dispose()
    }

    companion object {
        private var current: RaftEngine? = null

        /** The engine a new Activity takes over: one that outlived its Activity,
         * that the service keeps while the old Activity is still going away, or
         * that goes to a bubble's Activity or back from it. */
        fun kept(host: MainActivity): RaftEngine? = current?.takeIf {
            !it.attached || StayOnlineService.running ||
                host is BubbleActivity || it.hosts.any { other -> other is BubbleActivity }
        }

        /**
         * What FlutterActivity would create for itself, except that the engine
         * gets the application context. FlutterEngine keeps the context it is
         * given (LocalizationPlugin), which would keep the first Activity.
         */
        fun create(activity: Activity, shellArgs: Array<String>, entrypoint: String, route: String?, args: List<String>?): RaftEngine {
            val context = activity.applicationContext
            val group = FlutterEngineGroup(context, shellArgs)
            val engine = group.createAndRunEngine(
                FlutterEngineGroup.Options(context)
                    .setDartEntrypoint(
                        DartExecutor.DartEntrypoint(
                            FlutterInjector.instance().flutterLoader().findAppBundlePath(), entrypoint,
                        ),
                    )
                    .setInitialRoute(route ?: "/")
                    .setDartEntrypointArgs(args)
                    .setAutomaticallyRegisterPlugins(false)
                    .setWaitForRestorationData(true),
            )
            // Needs a window, so not done for an application context.
            ViewUtils.calculateMaximumDisplayMetrics(activity, engine)
            GeneratedPluginRegister.registerGeneratedPlugins(engine)
            return RaftEngine(context, engine).also { current = it }
        }
    }
}
