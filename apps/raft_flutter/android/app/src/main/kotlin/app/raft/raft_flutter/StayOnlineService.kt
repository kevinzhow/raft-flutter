package app.raft.raft_flutter

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.annotation.RequiresApi
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat

/**
 * "Stay online in the background" (docs/background-inbox.md): keeps this
 * process out of Android's freezer so the live socket goes on receiving. It
 * holds no connection itself; Dart owns the socket and says what to show.
 *
 * Not sticky: a restarted process has no engine and no socket, so a restarted
 * service could only show a state that is not true.
 */
class StayOnlineService : Service() {
    /** What the notification says, in the app's display language (from Dart). */
    data class Content(
        val title: String,
        val turnOff: String,
        val channelName: String,
        val channelDescription: String,
    )

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val shown = content
        if (intent == null || intent.action == TURN_OFF || shown == null) {
            // Dart forgets the switch while the process is still alive.
            if (intent?.action == TURN_OFF) onTurnOff?.invoke()
            stopSelf()
            return START_NOT_STICKY
        }
        try {
            ServiceCompat.startForeground(
                this, NOTIFICATION, notification(this, shown),
                if (Build.VERSION.SDK_INT >= 34) ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE else 0,
            )
            if (!running) mark(this, System.currentTimeMillis())
            running = true
        } catch (_: RuntimeException) {
            // The app left the screen before the service came up (Android 12+
            // refuses it then). Dart asks again the next time the app is seen.
            stopSelf()
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        running = false
        mark(this, 0)
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL = "raft_stay_online_v1"
        private const val NOTIFICATION = 0x52414654
        private const val TURN_OFF = "app.raft.raft_flutter.STAY_ONLINE_OFF"
        private const val SINCE = "since"
        private var content: Content? = null

        /** Whether the foreground service is up; main thread only. */
        var running = false
            private set

        /** Whether something ended the previous process while the service ran:
         * makers' phone managers force-stop an app swiped from recents, service
         * or not. Android's own record says so (Android 11+); an app update is
         * not a stop. A reboot leaves no such record, only older ones, which
         * [SINCE] rules out. Read once, before the service starts again. */
        fun stoppedBySystem(context: Context): Boolean = stopped ?: run {
            val since = store(context).getLong(SINCE, 0)
            val result = since > 0 && Build.VERSION.SDK_INT >= 30 && endedSince(context, since)
            stopped = result
            result
        }
        private var stopped: Boolean? = null

        /** The person has read it: it is not said again, nor by the next
         * process. A service running now keeps its own [SINCE]. */
        fun acknowledgeStop(context: Context) {
            stopped = false
            if (!running) mark(context, 0)
        }

        @RequiresApi(30)
        private fun endedSince(context: Context, since: Long): Boolean {
            val last = ContextCompat.getSystemService(context, ActivityManager::class.java)
                ?.getHistoricalProcessExitReasons(context.packageName, 0, 1)?.firstOrNull() ?: return false
            return last.timestamp >= since && last.description?.contains("installPackage") != true &&
                (last.reason == ApplicationExitInfo.REASON_USER_REQUESTED ||
                    last.reason == ApplicationExitInfo.REASON_SIGNALED ||
                    last.reason == ApplicationExitInfo.REASON_OTHER)
        }

        /** When the running service started; 0 once it ended in good order. */
        private fun mark(context: Context, since: Long) = store(context).edit().putLong(SINCE, since).apply()
        private fun store(context: Context) =
            context.getSharedPreferences("raft_stay_online", Context.MODE_PRIVATE)

        /** The person used "Turn off" on the notification. */
        var onTurnOff: (() -> Unit)? = null

        /** Starts the service, or shows its notification again. Android accepts
         * this only while the app is visible; false when it did not. */
        fun start(context: Context, next: Content): Boolean {
            content = next
            return try {
                // Not startForegroundService: a refused startForeground would
                // then crash the app instead of leaving the service stopped.
                context.startService(Intent(context, StayOnlineService::class.java))
                true
            } catch (_: IllegalStateException) {
                false
            }
        }

        fun update(context: Context, next: Content) {
            content = next
            if (!running) return
            val manager = manager(context)
            // Android 14+ lets the person swipe this notification away; a new
            // connection state must not bring it back.
            if (manager.activeNotifications.none { it.id == NOTIFICATION }) return
            manager.notify(NOTIFICATION, notification(context, next))
        }

        fun stop(context: Context) {
            content = null
            // At once, not in onDestroy: an Activity that closes right after
            // "off" must take the engine with it.
            running = false
            context.stopService(Intent(context, StayOnlineService::class.java))
        }

        private fun manager(context: Context) =
            requireNotNull(ContextCompat.getSystemService(context, NotificationManager::class.java))

        private fun notification(context: Context, content: Content): Notification {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                manager(context).createNotificationChannel(
                    NotificationChannel(CHANNEL, content.channelName, NotificationManager.IMPORTANCE_MIN).apply {
                        description = content.channelDescription
                        setShowBadge(false)
                    },
                )
            }
            val open = PendingIntent.getActivity(
                context, NOTIFICATION,
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val off = PendingIntent.getService(
                context, NOTIFICATION,
                Intent(context, StayOnlineService::class.java).setAction(TURN_OFF),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            return NotificationCompat.Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(content.title)
                .setContentIntent(open)
                .addAction(0, content.turnOff, off)
                .setPriority(NotificationCompat.PRIORITY_MIN)
                .setCategory(NotificationCompat.CATEGORY_SERVICE)
                .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
                .setOngoing(true)
                .setSilent(true)
                .setShowWhen(false)
                .build()
        }
    }
}
