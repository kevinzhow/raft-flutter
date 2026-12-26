package app.raft.raft_flutter

import android.content.Intent
import android.os.Bundle

/**
 * One conversation in an Android bubble's window.
 *
 * It shows the same engine as MainActivity, not one of its own: Android starts
 * it when the person opens the bubble, it takes the engine over
 * (MainActivity.detachFromFlutterEngine), and Dart shows that conversation
 * alone until the bubble closes. Whoever needs the engine next takes it back.
 */
class BubbleActivity : MainActivity() {
    /** A screen this one waits for (file picker, camera) covers the bubble: the
     * conversation is still open under it. */
    private var awaitsResult = false

    private val conversation get() = intent.getStringExtra(EXTRA_CONVERSATION).orEmpty()

    override fun onStart() {
        super.onStart()
        if (evicted || awaitsResult) return
        raft.bubbles.opened(conversation, intent.getStringExtra(EXTRA_PAYLOAD).orEmpty())
    }

    override fun onStop() {
        super.onStop()
        if (!evicted && !awaitsResult) close()
    }

    override fun onDestroy() {
        if (!evicted) close()
        super.onDestroy()
    }

    private fun close() {
        raft.bubbles.closed(conversation)
        raft.returnToVisibleHost(this)
    }

    override fun startActivityForResult(intent: Intent, requestCode: Int, options: Bundle?) {
        super.startActivityForResult(intent, requestCode, options)
        awaitsResult = requestCode >= 0
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        awaitsResult = false
        super.onActivityResult(requestCode, resultCode, data)
    }

    // Another Activity takes the engine while this one is still open.
    override fun detachFromFlutterEngine() {
        raft.bubbles.closed(conversation)
        super.detachFromFlutterEngine()
    }

    companion object {
        const val EXTRA_CONVERSATION = "app.raft.bubble.conversation"
        const val EXTRA_PAYLOAD = "app.raft.bubble.payload"
    }
}
