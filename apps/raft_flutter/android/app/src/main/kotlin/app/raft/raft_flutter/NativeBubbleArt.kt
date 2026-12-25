package app.raft.raft_flutter

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import androidx.core.content.ContextCompat

/** An adaptive bitmap is 108 dp, of which a mask shows the middle 72. */
private const val SIZE = 324
private const val VISIBLE = 216

/** Pixel art is square; a circle would cut its corners. */
private const val PIXELS = 176
private const val GLYPH = 104
private val YELLOW = Color.rgb(0xFF, 0xD4, 0x40)
private val LAVENDER = Color.rgb(0xBB, 0xAF, 0xE6)

/** Draws a BubblePicture (lib/platform/bubble_avatar.dart); null when it
 * cannot be read. */
internal fun drawBubblePicture(context: Context, picture: Map<String, Any>): Bitmap? {
    val bitmap = Bitmap.createBitmap(SIZE, SIZE, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    fun centered(extent: Int) = ((SIZE - extent) / 2).let { Rect(it, it, it + extent, it + extent) }

    (picture["photo"] as? ByteArray)?.let { bytes ->
        val photo = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return null
        val side = minOf(photo.width, photo.height)
        val left = (photo.width - side) / 2
        val top = (photo.height - side) / 2
        canvas.drawColor(Color.WHITE)
        canvas.drawBitmap(
            photo,
            Rect(left, top, left + side, top + side),
            centered(VISIBLE),
            Paint(Paint.FILTER_BITMAP_FLAG),
        )
        return bitmap
    }
    (picture["pixels"] as? IntArray)?.let { pixels ->
        val side = Math.sqrt(pixels.size.toDouble()).toInt()
        val art = Bitmap.createBitmap(pixels, side, side, Bitmap.Config.ARGB_8888)
        canvas.drawColor((picture["background"] as Number).toInt())
        canvas.drawBitmap(art, null, centered(PIXELS), Paint().apply { isFilterBitmap = false })
        return bitmap
    }
    val name = picture["glyph"]
    val glyph = ContextCompat.getDrawable(
        context,
        when (name) {
            "hash" -> R.drawable.ic_bubble_hash
            "lock" -> R.drawable.ic_bubble_lock
            "branch" -> R.drawable.ic_bubble_branch
            "thread" -> R.drawable.ic_bubble_thread
            "user" -> R.drawable.ic_bubble_user
            else -> return null
        },
    ) ?: return null
    canvas.drawColor(if (name == "user") LAVENDER else YELLOW)
    glyph.bounds = centered(GLYPH)
    glyph.draw(canvas)
    return bitmap
}
