package com.cyl.classifymenu

import android.graphics.Bitmap
import android.graphics.Canvas
import android.util.LruCache
import android.view.TextureView
import android.view.View
import android.view.ViewGroup

/**
 * Issue #9: stills of animated tag icons, by file, size, state and colour. A tag bound during a fling keeps its animation
 * unloaded until the scroll stops ([CYLTagButton.deferAnimation]); meanwhile it draws the still another tag with the same
 * file showed, so the icon does not disappear. A still is taken from a reused cell's outgoing icon. Lottie, SVGA and GIF
 * views draw into a canvas; PAG and Rive draw into a TextureView, read with `getBitmap()`.
 */
internal object CYLTagIconStills {
    /** About 4 MB of stills (the ×100 animations screen repeats 44 files). */
    private val stills = object : LruCache<String, Bitmap>(4 * 1024 * 1024) {
        override fun sizeOf(key: String, value: Bitmap) = value.byteCount
    }

    fun get(key: String): Bitmap? = stills.get(key)

    /** Keeps what `view` shows now under `key` (nothing when it is not laid out yet or already kept). */
    fun take(view: View, key: String) {
        if (view.width <= 0 || view.height <= 0 || stills.get(key) != null) return
        val bitmap = textureOf(view)?.let { texture -> runCatching { texture.bitmap }.getOrNull() } ?: runCatching {
            Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888).also { view.draw(Canvas(it)) }
        }.getOrNull()
        // A view taken before it drew its first frame is empty: such a still would hide the icon until the cache drops it.
        val still = bitmap?.takeUnless { isEmpty(it) } ?: frameOf(view)?.takeUnless { isEmpty(it) }
        if (still != null) stills.put(key, still)
    }

    /**
     * The current frame of a view that draws nothing into a canvas (libpag's `PAGImageView` keeps its frames as bitmaps),
     * asked for by name: the engines are optional libraries, reached by reflection as CYLTabBarController does.
     */
    private fun frameOf(view: View): Bitmap? {
        val target = findFrameView(view) ?: return null
        for (name in FRAME_METHODS) {
            val method = runCatching { target.javaClass.getMethod(name) }.getOrNull() ?: continue
            val frame = runCatching { method.invoke(target) as? Bitmap }.getOrNull()
            if (frame != null && frame.width > 0 && frame.height > 0) return frame.copy(Bitmap.Config.ARGB_8888, false)
        }
        return null
    }

    private fun findFrameView(view: View): View? {
        if (FRAME_METHODS.any { name -> runCatching { view.javaClass.getMethod(name) }.isSuccess }) return view
        if (view is ViewGroup) for (i in 0 until view.childCount) findFrameView(view.getChildAt(i))?.let { return it }
        return null
    }

    private val FRAME_METHODS = listOf("currentImage", "getCurrentImage")

    /** Whether every pixel of `bitmap` on a 16 × 16 grid is fully transparent. */
    private fun isEmpty(bitmap: Bitmap): Boolean {
        val steps = 16
        for (i in 0 until steps) for (j in 0 until steps) {
            val x = (bitmap.width - 1) * i / (steps - 1)
            val y = (bitmap.height - 1) * j / (steps - 1)
            if (bitmap.getPixel(x, y) ushr 24 != 0) return false
        }
        return true
    }

    private fun textureOf(view: View): TextureView? {
        if (view is TextureView) return if (view.isAvailable) view else null
        if (view is ViewGroup) for (i in 0 until view.childCount) textureOf(view.getChildAt(i))?.let { return it }
        return null
    }
}
