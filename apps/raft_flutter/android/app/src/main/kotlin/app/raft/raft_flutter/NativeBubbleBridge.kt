package app.raft.raft_flutter

import android.app.ActivityManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.Person
import androidx.core.content.ContextCompat
import androidx.core.content.LocusIdCompat
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.util.concurrent.ConcurrentHashMap

/**
 * Android conversation bubbles (lib/platform/conversation_bubbles.dart).
 *
 * The notification plugin has no bubbles, so a conversation that may bubble is
 * posted here: same id, channel, group, number and tap as the plugin's, plus
 * what Android asks of a bubble (a long-lived shortcut, MessagingStyle with a
 * Person, BubbleMetadata). The plugin still removes it.
 */
internal class NativeBubbleBridge(private val context: Context, engine: FlutterEngine) {
    /** Calls come one after another on a thread of their own: a photo is
     * decoded here. [opened] and [closed] are the main thread's. */
    private val channel = engine.dartExecutor.binaryMessenger.let {
        MethodChannel(it, "app.raft/bubbles", StandardMethodCodec.INSTANCE, it.makeBackgroundTaskQueue())
    }
    private val manager = requireNotNull(ContextCompat.getSystemService(context, NotificationManager::class.java))

    /** The newest payload of each conversation: an open bubble's intent is the
     * one it was first started with. */
    private val latest = ConcurrentHashMap<String, String>()
    @Volatile private var open: Pair<String, String>? = null

    /** How each conversation's shortcut looks now. Android limits how often an
     * app in the background may publish, so only changes are. */
    private val published = HashMap<String, String>()

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "allowed" -> result.success(allowed())
                "supported" -> result.success(supported())
                "current" -> result.success(open?.let(::message))
                "show" -> try {
                    show(call)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("bubble", e.javaClass.simpleName, null)
                }
                "openSettings" -> result.success(openSettings())
                "openApp" -> result.success(openApp())
                "showOnly" -> {
                    showOnly(requireNotNull(call.argument<String>("server")))
                    result.success(null)
                }
                "forget" -> {
                    latest.clear()
                    published.clear()
                    if (Build.VERSION.SDK_INT >= 30) {
                        val ids = shortcuts()
                        if (ids.isNotEmpty()) ShortcutManagerCompat.removeLongLivedShortcuts(context, ids)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    fun opened(conversation: String, payload: String) {
        open = conversation to (latest[conversation] ?: payload)
        channel.invokeMethod("opened", message(open!!))
    }

    fun closed(conversation: String) {
        if (open?.first != conversation) return
        open = null
        channel.invokeMethod("closed", mapOf("conversation" to conversation))
    }

    private fun message(value: Pair<String, String>) =
        mapOf("conversation" to value.first, "payload" to value.second)

    private fun supported() = Build.VERSION.SDK_INT >= 30 &&
        ContextCompat.getSystemService(context, ActivityManager::class.java)?.isLowRamDevice != true

    /** The person lets Raft bubble, all conversations or the ones they pick.
     * Off is Android's default. */
    @Suppress("DEPRECATION")
    private fun allowed() = supported() && if (Build.VERSION.SDK_INT >= 31) {
        manager.areBubblesEnabled() && manager.bubblePreference != NotificationManager.BUBBLE_PREFERENCE_NONE
    } else manager.areBubblesAllowed()

    private fun openSettings(): Boolean {
        for (intent in listOf(
            Intent(Settings.ACTION_APP_NOTIFICATION_BUBBLE_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName),
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${context.packageName}")),
        )) {
            try {
                context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return true
            } catch (_: Exception) {
            }
        }
        return false
    }

    /** The whole app instead of the bubble. A new task, so Android closes the
     * bubble's window. */
    private fun openApp(): Boolean = try {
        context.startActivity(Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (_: Exception) {
        false
    }

    private fun show(call: MethodCall) {
        val id = requireNotNull(call.argument<Int>("id"))
        val conversation = requireNotNull(call.argument<String>("conversation"))
        val payload = requireNotNull(call.argument<String>("payload"))
        val title = call.argument<String>("title").orEmpty()
        val sender = call.argument<String>("sender")?.takeIf { it.isNotBlank() } ?: title.ifBlank { "Rafft" }
        val picture = call.argument<Map<String, Any>>("icon")
        val drawn = picture?.let(::looksOf)
        val icon = picture(picture)
        // In a DM both are the peer's.
        val face = call.argument<Map<String, Any>>("senderIcon")
        val person = Person.Builder().setName(sender).setKey(call.argument<String>("senderId"))
            .setIcon(if (face?.let(::looksOf) == drawn) icon else picture(face)).build()
        val group = call.argument<Boolean>("groupConversation") == true
        latest[conversation] = payload

        // As the notification plugin's: MainActivity hands it to the plugin.
        val tap = Intent(context, MainActivity::class.java)
            .setAction("SELECT_NOTIFICATION")
            .putExtra("notificationId", id)
            .putExtra("payload", payload)
        val shortcut = "$PREFIX${call.argument<String>("server")}.$conversation"
        val looks = listOf(title, drawn, if (group) null else person.key).toString()
        if (published[shortcut] != looks || shortcut !in shortcuts()) {
            ShortcutManagerCompat.pushDynamicShortcut(
                context,
                ShortcutInfoCompat.Builder(context, shortcut)
                    .setLongLived(true)
                    .setIsConversation()
                    .setLocusId(LocusIdCompat(shortcut))
                    .setShortLabel(title.ifBlank { sender })
                    .setIcon(icon)
                    .apply { if (!group) setPerson(person) }
                    .setIntent(tap)
                    .build(),
            )
            published[shortcut] = looks
        }

        val bubble = PendingIntent.getActivity(
            context, id,
            Intent(context, BubbleActivity::class.java)
                .setAction("app.raft.BUBBLE")
                .putExtra(BubbleActivity.EXTRA_CONVERSATION, conversation)
                .putExtra(BubbleActivity.EXTRA_PAYLOAD, payload),
            // Android fills in how it starts the bubble's task.
            PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0),
        )
        val style = NotificationCompat.MessagingStyle(Person.Builder().setName("Rafft").build())
            .setGroupConversation(group)
            .setConversationTitle(if (group) title else null)
            .addMessage(call.argument<String>("body").orEmpty(), System.currentTimeMillis(), person)
        val number = call.argument<Int>("number")
        val notification = NotificationCompat.Builder(context, requireNotNull(call.argument<String>("channel")))
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(call.argument<String>("body"))
            .setSubText(call.argument<String>("subText"))
            .setStyle(style)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setShortcutId(shortcut)
            .setLocusId(LocusIdCompat(shortcut))
            .setContentIntent(
                PendingIntent.getActivity(
                    context, id, tap,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setGroup(call.argument<String>("group"))
            .setGroupAlertBehavior(NotificationCompat.GROUP_ALERT_CHILDREN)
            .setOnlyAlertOnce(call.argument<Boolean>("onlyAlertOnce") == true)
            .apply { if (number != null) setNumber(number) }
            .setBubbleMetadata(
                NotificationCompat.BubbleMetadata.Builder(bubble, icon).setDesiredHeight(HEIGHT_DP).build(),
            )
            .build()
        // The count's quiet notification may have come first. System UI applies
        // the new channel's importance to it before it has this one, and then
        // shows a banner. Gone, there is nothing to show but the bubble.
        if (manager.activeNotifications.any { it.id == id && it.notification.channelId != notification.channelId }) {
            manager.cancel(id)
        }
        NotificationManagerCompat.from(context).notify(id, notification)
    }

    /** Equal for equal pictures. */
    private fun looksOf(picture: Map<String, Any>) = picture.mapValues { (_, value) ->
        when (value) {
            is ByteArray -> value.contentHashCode()
            is IntArray -> value.contentHashCode()
            else -> value
        }
    }

    private fun shortcuts(
        kinds: Int = ShortcutManagerCompat.FLAG_MATCH_DYNAMIC or ShortcutManagerCompat.FLAG_MATCH_CACHED,
    ) = ShortcutManagerCompat.getShortcuts(context, kinds).map { it.id }.filter { it.startsWith(PREFIX) }

    /** Only [server]'s conversations stay under the launcher's icon: Raft
     * opens no other's. Android keeps its own copy of the rest, and with it
     * which of them the person picked to bubble. */
    private fun showOnly(server: String) {
        if (Build.VERSION.SDK_INT < 30) return
        val others = shortcuts(ShortcutManagerCompat.FLAG_MATCH_DYNAMIC)
            .filter { !it.startsWith("$PREFIX$server.") }
        if (others.isEmpty()) return
        published.keys.removeAll(others.toSet())
        ShortcutManagerCompat.removeDynamicShortcuts(context, others)
    }

    private fun picture(value: Map<String, Any>?) =
        value?.let { drawBubblePicture(context, it) }
            ?.let(IconCompat::createWithAdaptiveBitmap)
            ?: IconCompat.createWithResource(context, R.mipmap.ic_launcher)

    fun dispose() = channel.setMethodCallHandler(null)

    private companion object {
        const val PREFIX = "raft."
        const val HEIGHT_DP = 640
    }
}
