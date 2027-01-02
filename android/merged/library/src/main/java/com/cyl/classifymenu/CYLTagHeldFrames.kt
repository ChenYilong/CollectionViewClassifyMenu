package com.cyl.classifymenu

import android.graphics.Bitmap
import android.util.LruCache

/**
 * [EN] The frame a tag's animated icon showed when its view went away (recycled, or its list left the window): the
 *      player's progress (0 where the engine reports none: SVGA, Rive) and a picture of it, if one could be taken.
 * [CN] 标签动效图标的视图离开（被回收或列表离开窗口）时显示的帧：播放器进度（引擎不提供时为 0：SVGA、Rive）与截图（若能截到）。
 */
internal class CYLTagHeldFrame(val progress: Float, val still: Bitmap?)

/**
 * [EN] The held frames of a list's items, so a tag bound again shows its own frame, not a placeholder or a reset one. The
 *      key has the title and file, so another item at the same index path does not get the frame. The pictures are bounded
 *      (the least recently used go first); the progress is kept.
 * [CN] 列表各项保存的帧，使再次绑定的标签显示自己的帧，而不是占位图或重置帧。键包含标题与文件，同一 index path 上的另一项不会拿到它。
 *      截图总量有上限（最久未用者先淘汰）；进度一直保留。
 */
internal class CYLTagHeldFrames {
    data class Key(val indexPath: CYLIndexPath, val title: String, val url: String)

    private val progresses = HashMap<Key, Float>()
    private val stills = object : LruCache<Key, Bitmap>(STILL_BYTES) {
        override fun sizeOf(key: Key, value: Bitmap) = value.byteCount
    }

    fun put(key: Key, frame: CYLTagHeldFrame?) {
        if (frame == null) return
        progresses[key] = frame.progress
        if (frame.still != null) stills.put(key, frame.still) else stills.remove(key)
    }

    /** The frame of `key`, which leaves the store: the button holds it until its icon plays or goes away again. */
    fun take(key: Key): CYLTagHeldFrame? {
        val progress = progresses.remove(key) ?: return null
        return CYLTagHeldFrame(progress, stills.remove(key))
    }

    /** Drops the frames of the items at `indexPaths`. */
    fun remove(indexPaths: Set<CYLIndexPath>) {
        if (indexPaths.isEmpty()) return
        progresses.keys.filter { it.indexPath in indexPaths }.forEach {
            progresses.remove(it)
            stills.remove(it)
        }
    }

    /**
     * Gives each frame the key `transform` gives it, or drops it for null: the frames follow their items when the list
     * moves, inserts or removes them (the positions of the saved keys change with the items).
     */
    fun remap(transform: (Key) -> Key?) {
        val progressList = progresses.entries.map { it.key to it.value }
        val stillList = stills.snapshot().entries.map { it.key to it.value }
        progresses.clear()
        stills.evictAll()
        for ((key, progress) in progressList) transform(key)?.let { progresses[it] = progress }
        for ((key, still) in stillList) transform(key)?.let { stills.put(it, still) }
    }

    fun clear() {
        progresses.clear()
        stills.evictAll()
    }

    private companion object {
        const val STILL_BYTES = 4 * 1024 * 1024
    }
}
