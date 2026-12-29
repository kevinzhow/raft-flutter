package app.raft.raft_flutter

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.app.Activity
import android.content.Context
import android.Manifest
import android.content.pm.PackageManager
import android.os.Bundle
import androidx.core.content.IntentCompat
import java.util.ArrayDeque
import android.os.Build
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import java.io.File
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsAnimationCompat
import androidx.core.view.WindowInsetsCompat

open class MainActivity : FlutterActivity() {
    private lateinit var engine: RaftEngine
    internal val raft get() = engine
    /** Another Activity (a bubble's, or this one after a bubble) took the
     * engine: this window keeps its last picture until [takeBack]. */
    internal var evicted = false
        private set
    internal var visible = false
        private set
    private var takingBack = false
    /** Screens this Activity waits for (file picker, camera), by request. */
    protected val awaited = LinkedHashSet<Int>()
    // This Activity took over an engine that outlived another one.
    private var reattached = false
    // Channels whose handlers use this Activity: cleared when it lets go of the
    // engine, so a kept engine neither holds nor calls a destroyed Activity.
    private val activityChannels = mutableListOf<MethodChannel>()
    private val earlyShares = ArrayDeque<Intent>()
    private var sharing: NativeSharingBridge? = null
    private var imageClipboard: NativeImageClipboardBridge? = null
    private var clipboardAttachments: NativeClipboardAttachmentsBridge? = null
    private var dictationCapture: NativeDictationCaptureBridge? = null

    override fun provideFlutterEngine(context: Context): FlutterEngine {
        val kept = RaftEngine.kept(this)
        reattached = kept != null
        engine = kept ?: RaftEngine.create(
            this, flutterShellArgs.toArray(), dartEntrypointFunctionName, initialRoute, dartEntrypointArgs)
        engine.hosts.add(this)
        return engine.flutter
    }

    // Asked when this Activity is destroyed, or when a new one takes over.
    override fun shouldDestroyEngineWithHost() =
        !StayOnlineService.running && engine.hosts.none { it !== this }

    override fun detachFromFlutterEngine() {
        // Its answer would come to a window without the engine, and Dart would
        // wait for ever: to Dart the person has cancelled the picker.
        for (request in awaited.toList()) onActivityResult(request, Activity.RESULT_CANCELED, null)
        evicted = true
        super.detachFromFlutterEngine()
    }

    /** Shows the engine again. FlutterActivity attaches only in onCreate, so
     * the Activity is rebuilt; Dart never notices more than a new window. */
    internal fun takeBack() {
        if (takingBack) return
        takingBack = true
        // Not what opened this Activity: Dart has had that link or share.
        setIntent(Intent(Intent.ACTION_MAIN).setClass(this, javaClass).putExtras(intent))
        recreate()
    }

    override fun onStart() {
        super.onStart()
        visible = true
        if (evicted) takeBack()
    }

    override fun onStop() {
        visible = false
        super.onStop()
    }

    // Raft stayed on the screen behind a bubble. A bubble that is folded away
    // while a file picker covers it says nothing; Raft having the focus does.
    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus && evicted && visible) takeBack()
    }

    override fun startActivityForResult(intent: Intent, requestCode: Int, options: Bundle?) {
        super.startActivityForResult(intent, requestCode, options)
        if (requestCode >= 0) awaited.add(requestCode)
    }

    // A kept engine still has its state; nothing saved may be pushed over it.
    override fun shouldRestoreAndSaveState() = !reattached && super.shouldRestoreAndSaveState()

    // Dart sends this only when it changes. A new window starts without it.
    override fun setFrameworkHandlesBack(frameworkHandlesBack: Boolean) {
        super.setFrameworkHandlesBack(frameworkHandlesBack)
        if (::engine.isInitialized) engine.frameworkHandlesBack = frameworkHandlesBack
    }

    private fun activityChannel(flutterEngine: FlutterEngine, name: String) =
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, name).also { activityChannels.add(it) }

    override fun onCreate(savedInstanceState: Bundle?) {
        // The system rebuilds a destroyed Activity with the intent that first
        // opened it. A kept engine has already received that share.
        if (savedInstanceState != null && RaftEngine.kept(this) != null) consumeShare(intent)
        prepareSharedUris(intent)
        super.onCreate(savedInstanceState)
        if (reattached) {
            setFrameworkHandlesBack(engine.frameworkHandlesBack)
            engine.gestureExclusion?.let(::excludeGestures)
            if (savedInstanceState == null) redeliverNotificationTap()
        }
        // Flutter switches to NormalTheme before first paint. Give the window
        // the stored theme's canvas for that startup interval, and persist the
        // splash theme (stored appearance + enabled icon) for the next launch.
        window.setBackgroundDrawable(LaunchTheme.background(this))
        LaunchTheme.apply(this)
        consumeShare(intent)
        if (this !is BubbleActivity) {
            engine.pendingIntent?.let { engine.pendingIntent = null; onNewIntent(it) }
        }
    }

    // The notification plugin reads the intent that opened the Activity only
    // once, when Dart starts. With a kept engine Dart is long running, so hand
    // it over as a new intent. Shares and links need no help: their plugins
    // send the opening intent of every Activity they are attached to.
    private fun redeliverNotificationTap() {
        if (intent.action != "SELECT_NOTIFICATION") return
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        super.onNewIntent(intent)
    }

    // receive_intent forwards extras, but not ClipData. Normalize URI references
    // only: no file queries, copies, or binary data are processed here.
    private fun prepareSharedUris(intent: Intent) {
        if (intent.action !in listOf(Intent.ACTION_SEND, Intent.ACTION_SEND_MULTIPLE)) return
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) {
            intent.action = Intent.ACTION_MAIN
            return
        }
        try {
            intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.let { text ->
                if (text.length > 65536) { intent.action = Intent.ACTION_MAIN; return }
                intent.putExtra(Intent.EXTRA_TEXT, text.toString())
            }
            val streams = if (intent.action == Intent.ACTION_SEND_MULTIPLE)
                IntentCompat.getParcelableArrayListExtra(intent, Intent.EXTRA_STREAM, Uri::class.java) ?: emptyList()
            else listOfNotNull(IntentCompat.getParcelableExtra(intent, Intent.EXTRA_STREAM, Uri::class.java))
            val clips = intent.clipData?.let { clip ->
                (0 until minOf(clip.itemCount, 11)).mapNotNull { clip.getItemAt(it).uri }
            } ?: emptyList()
            intent.putStringArrayListExtra("app.raft.sharedUris", ArrayList((streams + clips).distinct().map { it.toString() }))
        } catch (_: Exception) { intent.action = Intent.ACTION_MAIN }
    }

    private fun consumeShare(intent: Intent) {
        if (intent.action in listOf(Intent.ACTION_SEND, Intent.ACTION_SEND_MULTIPLE)) {
            intent.action = Intent.ACTION_MAIN
            intent.removeExtra(Intent.EXTRA_STREAM)
            intent.removeExtra(Intent.EXTRA_TEXT)
            intent.removeExtra("app.raft.sharedUris")
            intent.clipData = null
        }
    }

    private fun shareReceiverAttached() {
        engine.shareReceiverReady = true
        while (earlyShares.isNotEmpty()) dispatchNewIntent(earlyShares.removeFirst())
    }

    private fun dispatchNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        consumeShare(intent)
    }
    private var saveResult: MethodChannel.Result? = null
    private var trackedSave = false
    private val artifactSaveTargets get() = engine.saveTargets
    private val artifactDocumentCleanup by lazy {
        ArtifactDocumentCleanup(artifactSaveTargets) { uri ->
            // ACTION_CREATE_DOCUMENT returns a DocumentsProvider URI. Its generic
            // ContentResolver.delete is unsupported; use the document contract.
            DocumentsContract.deleteDocument(contentResolver, Uri.parse(uri))
        }
    }
    private val saveRequest = 45071
    private val localNetworkRequest = 45072
    private val galleryPermissionRequest = 45073
    private var galleryPending: Pair<Map<String, String>, MethodChannel.Result>? = null
    private val localNetworkResults = mutableListOf<MethodChannel.Result>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        engine.attached = true
        // The language may have changed while no window showed this engine.
        flutterEngine.localizationPlugin.sendLocalesToFlutter(resources.configuration)
        sharing = NativeSharingBridge(this, flutterEngine, ::shareReceiverAttached)
        imageClipboard = NativeImageClipboardBridge(this, flutterEngine)
        clipboardAttachments = NativeClipboardAttachmentsBridge(this, flutterEngine)
        NativePermissionBridge(this, activityChannel(flutterEngine, "app.raft/permissions"))
        dictationCapture = NativeDictationCaptureBridge(this, flutterEngine)
        LaunchTheme.register(this, activityChannel(flutterEngine, LaunchTheme.CHANNEL))
        // System back-gesture exclusion for a rail on the window's right edge.
        // Rects are Flutter logical pixels in window coordinates; Android
        // honours at most 200 dp of exclusion per edge, so clip to that here
        // too. API 29+, a no-op below.
        activityChannel(flutterEngine, "app.raft/gesture-exclusion")
            .setMethodCallHandler { call, result ->
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                    result.success(false)
                    return@setMethodCallHandler
                }
                when (call.method) {
                    "set" -> {
                        val rects = mapOf("ratio" to call.argument<Double>("ratio"), "rects" to call.argument<Any>("rects"))
                        engine.gestureExclusion = rects
                        excludeGestures(rects)
                        result.success(true)
                    }
                    "clear" -> {
                        engine.gestureExclusion = null
                        window.decorView.systemGestureExclusionRects = emptyList()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        activityChannel(flutterEngine, "app.raft/ime")
            .setMethodCallHandler { call, result ->
                if (call.method == "visible") result.success(imeVisible()) else result.notImplemented()
            }
        activityChannel(flutterEngine, "app.raft/local-network")
            .setMethodCallHandler { call, result ->
                if (call.method != "ensure") {
                    result.notImplemented()
                } else if (Build.VERSION.SDK_INT < 37 ||
                    checkSelfPermission(Manifest.permission.ACCESS_LOCAL_NETWORK) == PackageManager.PERMISSION_GRANTED) {
                    result.success(true)
                } else if (call.argument<Boolean>("request") != true) {
                    result.success(false)
                } else {
                    localNetworkResults.add(result)
                    if (localNetworkResults.size == 1) {
                        requestPermissions(arrayOf(Manifest.permission.ACCESS_LOCAL_NETWORK), localNetworkRequest)
                    }
                }
            }
        activityChannel(flutterEngine, "app.raft/attachment-files")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "chooseSave" -> {
                        if (saveResult != null) {
                            result.error("busy", "A document picker is already open.", null)
                        } else {
                            saveResult = result
                            trackedSave = call.argument<Boolean>("trackIncomplete") == true
                            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = call.argument<String>("mimeType") ?: "application/octet-stream"
                                putExtra(Intent.EXTRA_TITLE, call.argument<String>("filename") ?: "attachment")
                            }
                            try { startActivityForResult(intent, saveRequest) }
                            catch (_: Exception) {
                                saveResult = null
                                trackedSave = false
                                result.error("unavailable", "No document picker is available.", null)
                            }
                        }
                    }
                    "cancelSave", "acknowledgeSave" -> {
                        val uri = call.argument<String>("uri")
                        val token = call.argument<String>("saveToken")
                        if (uri == null || token == null) result.error("invalid", "Invalid save destination.", null)
                        else if (call.method == "cancelSave") result.success(artifactSaveTargets.cancel(token, uri))
                        else { artifactSaveTargets.acknowledge(token, uri); result.success(null) }
                    }
                    "discardSave" -> {
                        val uri = try { call.argument<String>("uri")?.let(Uri::parse) }
                        catch (_: Exception) { null }
                        val token = call.argument<String>("saveToken")
                        if (uri == null || uri.scheme != "content" || uri.authority.isNullOrBlank() ||
                            token == null) {
                            result.error("invalid", "Invalid save destination.", null)
                        } else {
                            // Opt-in cleanup for an incomplete document created
                            // by ACTION_CREATE_DOCUMENT; no raw filesystem path.
                            Thread {
                                try {
                                    val discarded = artifactDocumentCleanup.discard(token, uri.toString())
                                    runOnUiThread {
                                        if (discarded) result.success(null)
                                        else result.error("invalid", "Invalid save destination.", null)
                                    }
                                } catch (_: Exception) {
                                    runOnUiThread { result.error("discard_failed", "The incomplete document could not be removed.", null) }
                                }
                            }.start()
                        }
                    }
                    "writeSaved" -> {
                        val uri = call.argument<String>("uri")
                        val path = call.argument<String>("path")
                        val token = call.argument<String>("saveToken")
                        if (uri == null || path == null ||
                            !File(path).canonicalPath.startsWith(cacheDir.canonicalPath + File.separator) ||
                            (token == null && artifactSaveTargets.owns(uri)) ||
                            (token != null && !artifactSaveTargets.beginWrite(token, uri))) {
                            result.error("invalid", "Invalid temporary attachment file.", null)
                        } else {
                            Thread {
                                try {
                                    contentResolver.openOutputStream(Uri.parse(uri), "wt").use { output ->
                                        requireNotNull(output)
                                        File(path).inputStream().use { input ->
                                            if (token == null) input.copyTo(output)
                                            else {
                                                val bytes = ByteArray(65536)
                                                while (true) {
                                                    if (artifactSaveTargets.isCancelled(token, uri)) {
                                                        throw java.util.concurrent.CancellationException()
                                                    }
                                                    val count = input.read(bytes)
                                                    if (count < 0) break
                                                    output.write(bytes, 0, count)
                                                }
                                            }
                                        }
                                    }
                                    val committed = token == null || artifactSaveTargets.finishWrite(token, uri, true)
                                    if (!committed && token != null) {
                                        check(artifactDocumentCleanup.discard(token, uri))
                                    }
                                    runOnUiThread { result.success(if (token == null) null else mapOf("committed" to committed, "discarded" to !committed)) }
                                } catch (_: Exception) {
                                    if (token != null) {
                                        artifactSaveTargets.finishWrite(token, uri, false)
                                        if (artifactSaveTargets.isCancelled(token, uri)) {
                                            try {
                                                check(artifactDocumentCleanup.discard(token, uri))
                                                runOnUiThread { result.success(mapOf("committed" to false, "discarded" to true)) }
                                            } catch (_: Exception) {
                                                runOnUiThread { result.error("discard_failed", "The incomplete document could not be removed.", null) }
                                            }
                                        } else runOnUiThread { result.error("save_failed", "The attachment could not be saved.", null) }
                                    } else runOnUiThread { result.error("save_failed", "The attachment could not be saved.", null) }
                                }
                            }.start()
                        }
                    }
                    "saveToGallery" -> {
                        val path = call.argument<String>("path")
                        val filename = call.argument<String>("filename")
                        val mimeType = call.argument<String>("mimeType") ?: "image/*"
                        if (path == null || filename.isNullOrEmpty() ||
                            !File(path).canonicalPath.startsWith(cacheDir.canonicalPath + File.separator)) {
                            result.error("invalid", "Invalid temporary image file.", null)
                        } else if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q &&
                            checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
                            // Before Android 10 a public Pictures folder needs the legacy permission.
                            if (galleryPending != null) {
                                result.error("busy", "A permission request is already open.", null)
                            } else {
                                galleryPending = Pair(mapOf("path" to path, "filename" to filename, "mimeType" to mimeType), result)
                                requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), galleryPermissionRequest)
                            }
                        } else {
                            writeToGallery(path, filename, mimeType, result)
                        }
                    }
                    "openSaved" -> {
                        try {
                            val intent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(Uri.parse(call.argument<String>("uri")),
                                    call.argument<String>("mimeType") ?: "application/octet-stream")
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(intent)
                            result.success(null)
                        } catch (_: Exception) {
                            result.error("no_viewer", "No application can open this file.", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun excludeGestures(request: Map<String, Any?>) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        val ratio = (request["ratio"] as? Double ?: 1.0).toFloat()
        @Suppress("UNCHECKED_CAST")
        val raw = request["rects"] as? List<List<Double>> ?: emptyList()
        var budget = (200 * resources.displayMetrics.density).toInt()
        val rects = ArrayList<android.graphics.Rect>()
        for (r in raw) {
            if (r.size != 4 || budget <= 0) continue
            val rect = android.graphics.Rect(
                (r[0] * ratio).toInt(), (r[1] * ratio).toInt(),
                (r[2] * ratio).toInt(), (r[3] * ratio).toInt(),
            )
            if (rect.height() > budget) rect.bottom = rect.top + budget
            budget -= rect.height()
            rects.add(rect)
        }
        window.decorView.systemGestureExclusionRects = rects
    }

    // The IME closes with the window when the app is backgrounded. Back in the
    // foreground the system runs an IME animation that changes nothing, and at its
    // end Flutter's ImeSyncDeferringInsetsCallback re-dispatches the WindowInsets it
    // cached at the last keyboard show, so the engine reports the old
    // viewInsets.bottom although the IME is hidden (flutter#118761, device log in
    // docs/keyboard-repro.md). Re-dispatch the real insets right after every IME
    // animation ends (a callback on the decor view runs before the one Flutter
    // installed on FlutterView, hence post). Dart's KeyboardInsetGuard is the net.
    override fun onResume() {
        super.onResume()
        dictationCapture?.resume()
        if (!imeAnimationObserved) {
            imeAnimationObserved = true
            ViewCompat.setWindowInsetsAnimationCallback(
                window.decorView,
                object : WindowInsetsAnimationCompat.Callback(DISPATCH_MODE_CONTINUE_ON_SUBTREE) {
                    override fun onProgress(
                        insets: WindowInsetsCompat,
                        runningAnimations: MutableList<WindowInsetsAnimationCompat>,
                    ) = insets

                    override fun onEnd(animation: WindowInsetsAnimationCompat) {
                        if (animation.typeMask and WindowInsetsCompat.Type.ime() == 0) return
                        val decor = window.decorView
                        decor.post { decor.rootWindowInsets?.let { decor.dispatchApplyWindowInsets(it) } }
                    }
                },
            )
        }
        ViewCompat.requestApplyInsets(window.decorView)
        disableNativeFocusHighlight(window.decorView)
    }

    override fun onPause() {
        dictationCapture?.pause()
        super.onPause()
    }

    // After any keyboard key event (hardware or an IME's Enter / Backspace) Android
    // draws its own focus ring around the focused FlutterView and keeps it through
    // later touches, like a stuck desktop focus state. Flutter paints its own focus
    // highlights (FocusManager.highlightMode follows touch vs key input), so the
    // platform ring is never wanted.
    private fun disableNativeFocusHighlight(view: android.view.View) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) view.defaultFocusHighlightEnabled = false
        if (view is android.view.ViewGroup) {
            for (i in 0 until view.childCount) disableNativeFocusHighlight(view.getChildAt(i))
        }
    }

    private var imeAnimationObserved = false

    // null when the insets are not attached yet: Dart then trusts the engine.
    private fun imeVisible(): Boolean? =
        ViewCompat.getRootWindowInsets(window.decorView)?.isVisible(WindowInsetsCompat.Type.ime())

    override fun onNewIntent(intent: Intent) {
        if (evicted) {
            engine.pendingIntent = intent
            if (visible) takeBack()
            return
        }
        prepareSharedUris(intent)
        if (!engine.shareReceiverReady && intent.action in listOf(Intent.ACTION_SEND, Intent.ACTION_SEND_MULTIPLE)) {
            earlyShares.addLast(intent)
            return
        }
        dispatchNewIntent(intent)
    }

    /** Adds an image to the public gallery (MediaStore); off the UI thread. */
    private fun writeToGallery(path: String, filename: String, mimeType: String, result: MethodChannel.Result) {
        Thread {
            try {
                val source = File(path)
                val uri: String
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    val values = android.content.ContentValues().apply {
                        put(android.provider.MediaStore.MediaColumns.DISPLAY_NAME, filename)
                        put(android.provider.MediaStore.MediaColumns.MIME_TYPE, mimeType)
                        put(android.provider.MediaStore.MediaColumns.RELATIVE_PATH, "Pictures/Rafft")
                        put(android.provider.MediaStore.MediaColumns.IS_PENDING, 1)
                    }
                    val target = requireNotNull(contentResolver.insert(
                        android.provider.MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values))
                    try {
                        contentResolver.openOutputStream(target, "wt").use { output ->
                            requireNotNull(output)
                            source.inputStream().use { input -> input.copyTo(output) }
                        }
                        val done = android.content.ContentValues().apply {
                            put(android.provider.MediaStore.MediaColumns.IS_PENDING, 0)
                        }
                        contentResolver.update(target, done, null, null)
                    } catch (e: Exception) {
                        contentResolver.delete(target, null, null)
                        throw e
                    }
                    uri = target.toString()
                } else {
                    @Suppress("DEPRECATION")
                    val folder = File(android.os.Environment.getExternalStoragePublicDirectory(
                        android.os.Environment.DIRECTORY_PICTURES), "Rafft")
                    check(folder.isDirectory || folder.mkdirs())
                    var destination = File(folder, filename)
                    var n = 1
                    while (destination.exists()) {
                        val dot = filename.lastIndexOf('.')
                        destination = File(folder, if (dot > 0) filename.substring(0, dot) + " ($n)" + filename.substring(dot) else "$filename ($n)")
                        n++
                    }
                    source.copyTo(destination)
                    android.media.MediaScannerConnection.scanFile(this, arrayOf(destination.path), arrayOf(mimeType), null)
                    uri = Uri.fromFile(destination).toString()
                }
                runOnUiThread { result.success(uri) }
            } catch (_: Exception) {
                runOnUiThread { result.error("save_failed", "The image could not be saved.", null) }
            }
        }.start()
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (dictationCapture?.onPermissionResult(requestCode, grantResults) == true) return
        if (requestCode == galleryPermissionRequest) {
            val pending = galleryPending
            galleryPending = null
            if (pending != null) {
                val (args, result) = pending
                if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
                    writeToGallery(args.getValue("path"), args.getValue("filename"), args.getValue("mimeType"), result)
                } else {
                    result.error("permission", "Photo library access was declined.", null)
                }
            }
            return
        }
        if (requestCode == localNetworkRequest) {
            val granted = grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED
            val pending = localNetworkResults.toList()
            localNetworkResults.clear()
            pending.forEach { it.success(granted) }
        }
    }

    /** This Activity lets go of the engine: it is destroyed, or another Activity
     * took the engine over. Dart may live on, so every call still waiting for
     * this Activity gets an answer. */
    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        dictationCapture?.dispose()
        dictationCapture = null
        imageClipboard?.dispose()
        imageClipboard = null
        clipboardAttachments?.dispose()
        clipboardAttachments = null
        sharing?.dispose(finishWork = !shouldDestroyEngineWithHost())
        sharing = null
        localNetworkResults.forEach { it.success(false) }
        localNetworkResults.clear()
        saveResult?.success(null)
        saveResult = null
        galleryPending?.second?.error("permission", "Photo library access was declined.", null)
        galleryPending = null
        activityChannels.forEach { it.setMethodCallHandler(null) }
        activityChannels.clear()
        // FlutterView never clears these two itself (Flutter 3.47): the engine
        // would keep the destroyed Activity's view. The next view sets its own.
        flutterEngine.scribeChannel.setScribeMethodHandler(null)
        flutterEngine.dartExecutor.binaryMessenger.setMessageHandler("flutter/keyboard", null)
        engine.attached = false
        if (shouldDestroyEngineWithHost()) engine.dispose()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        earlyShares.clear()
        super.onDestroy()
        engine.hosts.remove(this)
        // Rebuilt to show the engine again ([takeBack]): the next one needs it.
        if (!isChangingConfigurations) engine.endUnhosted()
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        awaited.remove(requestCode)
        if (evicted) return
        if (sharing?.onActivityResult(requestCode) == true) return
        if (requestCode == saveRequest) {
            val pending = saveResult
            saveResult = null
            val tracked = trackedSave
            trackedSave = false
            val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
            if (pending == null) return
            if (tracked && uri != null) {
                try {
                    val token = artifactSaveTargets.selected(uri.toString())
                    pending.success(mapOf("uri" to uri.toString(), "saveToken" to token))
                } catch (_: Exception) {
                    pending.error("invalid", "Invalid save destination.", null)
                }
            } else pending.success(uri?.toString())
        } else { super.onActivityResult(requestCode, resultCode, data) }
    }
}
