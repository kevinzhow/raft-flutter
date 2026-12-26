package app.raft.raft_flutter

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
    private val awaitsResult get() = awaited.isNotEmpty()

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
