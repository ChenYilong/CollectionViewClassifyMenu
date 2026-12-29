package com.cyl.classifymenu

import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.SystemClock
import android.util.Log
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
    /** What [take] did. */
    enum class Result { KEPT, ALREADY_KEPT, BLANK, NOT_NOW, TOO_LARGE }

    /**
     * Issue #9 (owner, 2026-12-10: "keep cached stills but side effect is the slower first pass"): the scroll views a user is
     * scrolling now. Meanwhile only cheap captures run (a software draw into a small bitmap, at most [SCROLL_BUDGET_MS] per
     * frame); a TextureView read-back (PAG, Rive) or a frame copied by reflection waits for the idle fill
     * ([CYLTagScrollPause]), as the iOS cache leaves its GPU views to the end of the scroll.
     */
    private val scrolling: MutableSet<Any> = java.util.Collections.newSetFromMap(java.util.WeakHashMap())
    private var budgetFrame = -1L
    private var budgetUsedNs = 0L

    /** Captures and look-ups so far (tests and the measuring harness). */
    @Volatile var captures = 0
        private set
    @Volatile var hits = 0
        private set
    @Volatile var misses = 0
        private set

    /** Look-ups by engine (the file's extension: json, pag, riv, svga, gif): hits and misses (the measuring harness). */
    private val hitsByEngine = HashMap<String, Int>()
    private val missesByEngine = HashMap<String, Int>()

    /** The hit rate so far by engine, "json=40/41 pag=12/12" (hits / look-ups), logged when a scroll ends. */
    fun hitRateSummary(): String = (hitsByEngine.keys + missesByEngine.keys).sorted().joinToString(" ") { engine ->
        val hit = hitsByEngine[engine] ?: 0
        "$engine=$hit/${hit + (missesByEngine[engine] ?: 0)}"
    }

    fun scrollBegan(owner: Any) {
        scrolling.add(owner)
    }

    fun scrollEnded(owner: Any) {
        scrolling.remove(owner)
        if (hits + misses > 0) {
            Log.d(LOG_TAG, "stills hits=$hits misses=$misses captures=$captures ${hitRateSummary()}")
        }
    }

    val isScrolling: Boolean get() = scrolling.isNotEmpty()

    fun contains(key: String): Boolean = stills.get(key) != null

    /** Forgets every still and count (tests). */
    fun reset() {
        stills.evictAll()
        scrolling.clear()
        captures = 0
        hits = 0
        misses = 0
        hitsByEngine.clear()
        missesByEngine.clear()
    }

    private const val CACHE_BYTES = 4 * 1024 * 1024

    /**
     * The largest still that is kept: an eighth of the cache (512 KB, a 120 dp icon on a 3x screen). A larger one would
     * push out the stills of several other icons each time it is kept, so the idle fill captured it, and them, again on
     * every pass (PR #74 review); such an icon shows the placeholder while its animation is deferred.
     */
    const val MAX_STILL_BYTES = CACHE_BYTES / 8

    /** The classes looked up by reflection for a frame method so far: once per class (tests). */
    @Volatile var frameLookups = 0
        private set

    /** About 4 MB of stills (the ×100 animations screen repeats 44 files). */
    private val stills = object : LruCache<String, Bitmap>(CACHE_BYTES) {
        override fun sizeOf(key: String, value: Bitmap) = value.byteCount
    }

    fun get(key: String): Bitmap? = stills.get(key).also { still ->
        val engine = key.substringBefore('|').substringBefore('#').substringAfterLast('.', "").lowercase()
        val counts = if (still != null) hitsByEngine else missesByEngine
        counts[engine] = (counts[engine] ?: 0) + 1
        if (still != null) hits++ else misses++
    }

    /**
     * Keeps what `view` shows now under `key`. While a user scrolls, only a software draw within the frame's budget runs;
     * anything else returns [Result.NOT_NOW] for the idle fill. A blank capture (a view that has not drawn its first frame)
     * is never kept: it would hide the icon until the cache drops it.
     */
    fun take(view: View, key: String): Result {
        if (stills.get(key) != null) return Result.ALREADY_KEPT
        if (view.width <= 0 || view.height <= 0) return Result.NOT_NOW
        // Before anything is captured: the size is known from the view.
        if (view.width.toLong() * view.height * 4 > MAX_STILL_BYTES) return Result.TOO_LARGE
        // While scrolling, the cheap tests come first: the frame's budget, then the texture, then the frame-method search.
        if (isScrolling && !withinBudget()) return Result.NOT_NOW
        val texture = textureOf(view)
        val kind = captureKind(view, texture)
        // Only a software draw runs while scrolling.
        if (isScrolling && kind != KIND_CANVAS) return Result.NOT_NOW
        val start = SystemClock.elapsedRealtimeNanos()
        val still = capture(view, texture)
        val ns = SystemClock.elapsedRealtimeNanos() - start
        if (isScrolling) budgetUsedNs += ns
        captures++
        Log.d(LOG_TAG, "still kind=$kind ms=${"%.2f".format(ns / 1e6)} scrolling=$isScrolling kept=${still != null}")
        if (still == null) return Result.BLANK
        // A texture or a copied frame can be larger than its view.
        if (still.byteCount > MAX_STILL_BYTES) return Result.TOO_LARGE
        stills.put(key, still)
        return Result.KEPT
    }

    /**
     * What `view` shows now, for the tag's own held frame (not kept under a file key). While a user scrolls, only a software
     * draw within the frame's budget runs; null otherwise, and for a blank or too large picture.
     */
    fun snapshot(view: View): Bitmap? {
        if (view.width <= 0 || view.height <= 0 || view.width.toLong() * view.height * 4 > MAX_STILL_BYTES) return null
        if (isScrolling && !withinBudget()) return null
        val texture = textureOf(view)
        if (isScrolling && captureKind(view, texture) != KIND_CANVAS) return null
        val start = SystemClock.elapsedRealtimeNanos()
        val still = capture(view, texture)
        if (isScrolling) budgetUsedNs += SystemClock.elapsedRealtimeNanos() - start
        return still?.takeIf { it.byteCount <= MAX_STILL_BYTES }
    }

    /**
     * How `view`'s picture is taken: from its texture, from the frame it hands, else by a software draw. The frame-method
     * search runs only without a texture.
     */
    private fun captureKind(view: View, texture: TextureView?): String = when {
        texture != null -> "texture"
        findFrameView(view) != null -> "frame"
        else -> KIND_CANVAS
    }

    /** What `view` shows: its texture's bitmap, else a software draw, else the frame it hands; null when that is blank. */
    private fun capture(view: View, texture: TextureView?): Bitmap? {
        val bitmap = if (texture != null) {
            runCatching { texture.bitmap }.getOrNull()
        } else {
            runCatching {
                Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888).also { view.draw(Canvas(it)) }
            }.getOrNull()
        }
        return bitmap?.takeUnless { isEmpty(it) } ?: frameOf(view)?.takeUnless { isEmpty(it) }
    }

    /** Whether this frame (16 ms slot) still has room for a capture while scrolling. */
    private fun withinBudget(): Boolean {
        val frame = SystemClock.uptimeMillis() / FRAME_MS
        if (frame != budgetFrame) {
            budgetFrame = frame
            budgetUsedNs = 0
        }
        return budgetUsedNs < SCROLL_BUDGET_MS * 1_000_000L
    }

    private const val LOG_TAG = "CYLStills"
    private const val KIND_CANVAS = "canvas"
    private const val FRAME_MS = 16L
    /** The capture time allowed per frame while a user scrolls. */
    const val SCROLL_BUDGET_MS = 2L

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

    /** Whether a class hands its frame ([FRAME_METHODS]), looked up by reflection once per class. */
    private val handsFrame = HashMap<Class<*>, Boolean>()

    private fun findFrameView(view: View): View? {
        val hands = handsFrame.getOrPut(view.javaClass) {
            frameLookups++
            FRAME_METHODS.any { name -> runCatching { view.javaClass.getMethod(name) }.isSuccess }
        }
        if (hands) return view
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
