package com.cyl.classifymenu

import android.view.View
import android.view.ViewGroup
import android.view.ViewTreeObserver
import java.util.IdentityHashMap
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * [EN] Issue #9 (view reuse): the tag cells of a content view (the tag list, the classify menu, the filter) exist only near the
 *      screen, like the cells of a UICollectionView. The host computes every item's frame from the model ([setItems], dp, in
 *      layout order); this keeps a cell only for the items whose frames meet the window — one screen above the visible
 *      area to two screens below it — puts the others in a pool per cell type and binds pooled cells to the items that
 *      come in. The content keeps its full height, so the scroll range does not change. The window follows the scroll of
 *      every ancestor (the list's own scroll view, the menu's and the filter's, or an app's), on layout and on scroll.
 * [CN] Issue #9（视图复用）：内容视图（标签列表、分类菜单、筛选面板）的标签 cell 只在屏幕附近存在，与 UICollectionView 的 cell 相同。宿主
 *      依模型算出每个条目的 frame（[setItems]，dp，按布局顺序）；本类只为 frame 落在窗口（可见区域上方一屏到下方两屏）内的条目保留 cell，
 *      其余放入按 cell 类型区分的复用池，再把池中的 cell 绑定给新进入窗口的条目。内容高度保持完整，滚动范围不变。窗口跟随所有祖先的滚动
 *      （列表自己的、分类菜单和筛选面板的、或 App 的滚动视图），在布局与滚动时更新。
 */
internal class CYLCellRecycler<C : View>(
    private val host: ViewGroup,
    /** Adds a cell to the host without a layout request (`addViewInLayout`, protected in ViewGroup). */
    private val attach: (View) -> Unit,
    private val typeOf: (CYLIndexPath) -> Int,
    private val create: (Int) -> C,
    /** Configures a cell for an item (every field, nulls included: the cell may have shown another item). */
    private val bind: (C, CYLIndexPath) -> Unit,
    /** Called after a bound cell joined the host (attached to the window when the host is). */
    private val didAttach: (C, CYLIndexPath) -> Unit = { _, _ -> },
    /** Called before a cell leaves the host for the pool (stop its animation, end its press). */
    private val willRecycle: (C) -> Unit = {},
    /** Called after every update that moved the window or was forced (the host follows with views of its own, e.g. section headers). */
    private val didUpdate: () -> Unit = {},
    /**
     * Holds back (true) and lets through (false) the host's layout requests while cells are bound and moved: a bound tag asks
     * for a layout when its title or image changes, which would lay out every frame of the host again; the recycler measures
     * and places the cells it binds itself (issue #9).
     */
    private val holdLayout: (Boolean) -> Unit = {},
    /**
     * The visible part of the host (px, host coordinates) when the host knows it better than its ancestors do: a list that a
     * host scrolls outside the native view tree (a Flutter platform view at its content height). null: from the ancestors.
     */
    private val hostVisibleRange: () -> Pair<Int, Int>? = { null },
) {
    private var holding = false

    private inline fun held(body: () -> Unit) {
        if (holding) { body(); return }
        holding = true
        holdLayout(true)
        try { body() } finally { holding = false; holdLayout(false) }
    }

    private val density get() = host.resources.displayMetrics.density
    private var keys: List<CYLIndexPath> = emptyList()
    private var frames: List<CYLRect> = emptyList()
    /** The largest bottom of the frames up to each index: never decreases, so a binary search finds the window's first item. */
    private var bottoms = FloatArray(0)
    private var tallest = 0f
    private val frameByKey = HashMap<CYLIndexPath, CYLRect>()
    private val live = LinkedHashMap<CYLIndexPath, C>()
    private val keyOf = IdentityHashMap<C, CYLIndexPath>()
    private val typeOfCell = IdentityHashMap<C, Int>()
    private val pools = HashMap<Int, ArrayDeque<C>>()
    private var lastWindow: Pair<Int, Int>? = null
    /** A cell that must stay (the one being dragged). */
    var pinned: C? = null

    private val scrollListener = ViewTreeObserver.OnScrollChangedListener { update() }
    private val attachListener = object : View.OnAttachStateChangeListener {
        override fun onViewAttachedToWindow(v: View) { v.viewTreeObserver.addOnScrollChangedListener(scrollListener) }
        override fun onViewDetachedFromWindow(v: View) { v.viewTreeObserver.removeOnScrollChangedListener(scrollListener) }
    }

    init {
        host.addOnAttachStateChangeListener(attachListener)
        if (host.isAttachedToWindow) host.viewTreeObserver.addOnScrollChangedListener(scrollListener)
    }

    /** The items and their frames (dp, host coordinates), in layout order: rows from the top, sections one after another. */
    fun setItems(keys: List<CYLIndexPath>, frames: List<CYLRect>) {
        this.keys = keys
        this.frames = frames
        frameByKey.clear()
        bottoms = FloatArray(frames.size)
        tallest = 0f
        var bottom = Float.NEGATIVE_INFINITY
        for (index in frames.indices) {
            val frame = frames[index]
            frameByKey[keys[index]] = frame
            bottom = max(bottom, frame.maxY)
            bottoms[index] = bottom
            tallest = max(tallest, frame.height)
        }
        lastWindow = null
    }

    fun frameOf(key: CYLIndexPath): CYLRect? = frameByKey[key]

    /** Every item with its frame, in layout order (shown or not). */
    fun forEachItem(body: (CYLIndexPath, CYLRect) -> Unit) {
        for (index in keys.indices) body(keys[index], frames[index])
    }

    fun cellAt(key: CYLIndexPath): C? = live[key]

    fun keyOf(cell: C): CYLIndexPath? = keyOf[cell]

    val liveCells: Collection<C> get() = live.values

    val liveEntries: Set<Map.Entry<CYLIndexPath, C>> get() = live.entries

    /** Moves every cell to the pool (the items change); the host removes its views itself. */
    fun recycleAll() {
        for (cell in live.values.toList()) recycle(cell, removeView = false)
        pinned = null
        lastWindow = null
    }

    /** Binds the shown cells again (the items' data changed, their places did not). */
    fun rebindAll() {
        held { for ((key, cell) in live) bind(cell, key) }
    }

    /**
     * The window in host px: from one screen above the visible area to two screens below it. The host's top is found by
     * walking its ancestors (their offsets minus their scroll), so it works before the host is in a window.
     */
    /** The window in dp (host coordinates), for the host's own views. */
    fun windowDp(): Pair<Float, Float> = window().let { (top, bottom) -> top / density to bottom / density }

    private fun window(): Pair<Int, Int> {
        hostVisibleRange()?.let { (top, bottom) ->
            val screen = host.resources.displayMetrics.heightPixels
            return (top - screen) to (bottom + screen)
        }
        var y = 0f
        var view: View = host
        while (true) {
            y += view.top + view.translationY
            val parent = view.parent as? View ?: break
            y -= parent.scrollY
            view = parent
        }
        val screen = max(view.height, host.resources.displayMetrics.heightPixels)
        val visibleTop = (-y).roundToInt()
        return (visibleTop - screen) to (visibleTop + 2 * screen)
    }

    /** Shows the cells of the items in the window and pools the others. Lays out the new cells (the host lays out the rest). */
    fun update(force: Boolean = false) {
        val window = window()
        if (!force && window == lastWindow) return
        lastWindow = window
        val wanted = itemsIn(window.first / density, window.second / density)
        var changed = false
        held { changed = recycleUnwanted(wanted) or showWanted(wanted) }
        if (changed) host.invalidate()
        didUpdate()
    }

    /** The items whose frames meet `top`..`bottom` (dp), in layout order. */
    private fun itemsIn(top: Float, bottom: Float): LinkedHashMap<CYLIndexPath, CYLRect> {
        var low = 0
        var high = frames.size
        while (low < high) {
            val mid = (low + high) ushr 1
            if (bottoms[mid] < top) low = mid + 1 else high = mid
        }
        val wanted = LinkedHashMap<CYLIndexPath, CYLRect>()
        var index = low
        // Items are centered in their rows: a row whose top is below the window starts after an item more than one
        // tallest item below it.
        while (index < frames.size && frames[index].y <= bottom + tallest) {
            val frame = frames[index]
            if (frame.maxY >= top && frame.y <= bottom) wanted[keys[index]] = frame
            index++
        }
        return wanted
    }

    /** Puts the cells of items no longer wanted in the pool (not the pinned one); true when any left. */
    private fun recycleUnwanted(wanted: Map<CYLIndexPath, CYLRect>): Boolean {
        var changed = false
        val iterator = live.entries.iterator()
        while (iterator.hasNext()) {
            val (key, cell) = iterator.next()
            if (key in wanted || cell === pinned) continue
            iterator.remove()
            recycle(cell, removeView = true, fromLive = false)
            changed = true
        }
        return changed
    }

    /** Binds, attaches and lays out a cell for each wanted item that has none; true when any was added. */
    private fun showWanted(wanted: Map<CYLIndexPath, CYLRect>): Boolean {
        var changed = false
        for ((key, frame) in wanted) {
            if (live.containsKey(key)) continue
            val type = typeOf(key)
            val cell = pools[type]?.removeLastOrNull() ?: create(type).also { typeOfCell[it] = type }
            bind(cell, key)
            live[key] = cell
            keyOf[cell] = key
            if (cell.parent == null) attach(cell)
            layOut(cell, frame)
            didAttach(cell, key)
            changed = true
        }
        return changed
    }

    /** Measures and places a cell at `frame` (dp). */
    fun layOut(cell: View, frame: CYLRect) {
        val d = density
        cell.measure(View.MeasureSpec.makeMeasureSpec((frame.width * d).roundToInt(), View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec((frame.height * d).roundToInt(), View.MeasureSpec.EXACTLY))
        cell.layout((frame.x * d).roundToInt(), (frame.y * d).roundToInt(), (frame.maxX * d).roundToInt(), (frame.maxY * d).roundToInt())
    }

    private fun recycle(cell: C, removeView: Boolean, fromLive: Boolean = true) {
        val key = keyOf.remove(cell)
        if (fromLive && key != null) live.remove(key)
        willRecycle(cell)
        if (removeView && cell.parent === host) host.removeViewInLayout(cell)
        pools.getOrPut(typeOfCell[cell] ?: 0) { ArrayDeque() }.addLast(cell)
    }
}
