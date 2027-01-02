package com.cyl.classifymenu

import android.annotation.SuppressLint
import android.view.MotionEvent
import android.view.View
import android.widget.ScrollView
import com.chenyilong.cyldeallocblockexecutor.LifecycleController
import com.chenyilong.cyldeallocblockexecutor.LifecycleEvent
import com.chenyilong.cyldeallocblockexecutor.LifecycleTiming
import java.util.Collections
import java.lang.ref.WeakReference
import java.util.WeakHashMap

/**
 * [EN] Issue #9: pauses the animated icons of the tags while the user scrolls the list, and resumes them from the same frame when
 *      the scroll ends (iOS: CYLTagButton+ScrollPause.swift). The scroll moments go through CYLDeallocBlockExecutor: a
 *      `LifecycleController(scrollView)` reports them (a touch that moves the content begins the scroll, lifting the finger ends the
 *      drag, no movement for [IDLE_MS] ends the scroll), and the callbacks on `LifecycleRegistry.of(scrollView)`
 *      (`scrollWillBeginDragging`, `scrollDidEndScrolling`) pause and resume the buttons. A scroll made by code (`scrollTo`) is not a
 *      user scroll and pauses nothing. On by default; `CYLTagButton.pausesAnimationWhileScrolling = false` (or the list's
 *      `pausesAnimationsWhileScrolling`) opts out. Only icons this class paused are resumed: one the app paused stays paused.
 * [CN] Issue #9：用户滚动列表时暂停标签的动效图标，滚动结束后从同一帧继续（iOS：CYLTagButton+ScrollPause.swift）。滚动时刻经由
 *      CYLDeallocBlockExecutor：`LifecycleController(scrollView)` 报告（手指移动内容即开始滚动，抬起手指结束拖动，[IDLE_MS] 内不再移动即
 *      结束滚动），`LifecycleRegistry.of(scrollView)` 上的回调（`scrollWillBeginDragging`、`scrollDidEndScrolling`）暂停与恢复按钮。代码滚动
 *      （`scrollTo`）不是用户滚动，不暂停。默认开启；`CYLTagButton.pausesAnimationWhileScrolling = false`（或列表的
 *      `pausesAnimationsWhileScrolling`）关闭。只恢复本类暂停的图标：App 自己暂停的保持暂停。
 */
internal class CYLTagScrollPause private constructor(private val scrollView: ScrollView) {

    private val controller = LifecycleController<Any>(scrollView)
    private val buttons: MutableSet<CYLTagButton> = Collections.newSetFromMap(WeakHashMap())
    private val pausedByScroll: MutableSet<CYLTagButton> = Collections.newSetFromMap(WeakHashMap())
    /** Buttons shown during a user scroll that play when it ends (a reused cell bound mid-scroll does not start, then pause). */
    private val playAfterScroll: MutableSet<CYLTagButton> = Collections.newSetFromMap(WeakHashMap())
    /** Buttons bound during a user scroll whose animation loads when it ends; the value: play it then. */
    private val loadAfterScroll: MutableMap<CYLTagButton, Boolean> = WeakHashMap()
    /** Buttons removed while their animation was deferred: whether to play it when they come back and load it. */
    private val playWhenLoaded: MutableMap<CYLTagButton, Boolean> = WeakHashMap()
    /** Issue #9 (view reuse): told on every scroll step, user or code, so the content's cell window follows. */
    private val scrollObservers = ArrayList<() -> Unit>()
    private var touching = false
    private var lastY = 0
    /** Issue #9: blank captures per button, retried a few ticks later up to [FILL_RETRIES] times. */
    private val blankCaptures: MutableMap<CYLTagButton, Int> = WeakHashMap()
    /**
     * The buttons whose still this idle pass already kept (cleared when a user scroll begins). Without it the fill never
     * ended when the stills of the shown tags did not fit the cache: the still it had just kept was evicted, so it was
     * the next one missing (PR #74 review).
     */
    private val filledThisPass: MutableSet<CYLTagButton> = Collections.newSetFromMap(WeakHashMap())
    // A queued tick holds the pauser weakly: a strong one kept the list alive until the tick ran (CYLTagListConfigurationLeakTest).
    private val fillTick = FillTick(WeakReference(this))
    private val loadTick = LoadTick(WeakReference(this))

    private class FillTick(private val pause: WeakReference<CYLTagScrollPause>) : Runnable {
        override fun run() {
            pause.get()?.fillOneStill()
        }
    }

    private class LoadTick(private val pause: WeakReference<CYLTagScrollPause>) : Runnable {
        override fun run() {
            pause.get()?.loadSomeDeferred()
        }
    }

    /** Whether a user scroll is under way (from its first movement to its end). */
    var isUserScrolling = false
        private set

    private val endScroll = Runnable {
        if (touching || !isUserScrolling) return@Runnable
        isUserScrolling = false
        CYLTagIconStills.scrollEnded(this)
        controller.scrollEnded(scrollView)
        // The tags bound during the scroll load now; their stills are kept once they drew.
        scheduleFill(FILL_AFTER_SCROLL_MS)
    }

    init {
        lastY = scrollView.scrollY
        installReporting()
        // The first tags shown give their stills once they drew, before any fling needs them.
        scheduleFill(FILL_AFTER_LAYOUT_MS)
        // [EN] Issue #9: the callbacks reach this pauser through a weak reference. CYLDeallocBlockExecutor keeps its registries in a
        //      static map (owners weak, callbacks strong), so a callback capturing `this` kept the scroll view, its list, cells
        //      and animations alive after the list was gone.
        // [CN] Issue #9：回调通过弱引用访问本暂停器。CYLDeallocBlockExecutor 把注册表放在静态 map 中（owner 弱引用、回调强引用），
        //      捕获 `this` 的回调会在列表移除后仍让滚动视图、列表、cell 和动画无法释放。
        val self = WeakReference(this)
        controller.registry.addLifecycleCallback<Any>(LifecycleEvent.scrollWillBeginDragging, LifecycleTiming.afterSuper, false,
            PAUSE_KEY) { _, _, _ -> self.get()?.pauseAll() }
        controller.registry.addLifecycleCallback<Any>(LifecycleEvent.scrollDidEndScrolling, LifecycleTiming.afterSuper, false,
            RESUME_KEY) { _, _, _ -> self.get()?.resumeAll() }
    }

    private fun pauseAll() {
        // A new scroll stops the loading of the last one's deferred animations; the rest load when this one ends.
        scrollView.removeCallbacks(loadTick)
        buttons.toList().forEach {
            // The tags on screen now give the stills that tags bound during this scroll show until their animation loads.
            it.keepStillOfCurrentAnimation()
            pause(it)
        }
    }

    private fun resumeAll() {
        val paused = pausedByScroll.toList()
        pausedByScroll.clear()
        paused.forEach { it.resumeAnimation() }
        // The icons of the tags bound during the scroll load now, a few per frame, and play if they were to play on display.
        loadSomeDeferred()
        val waiting = playAfterScroll.toList()
        playAfterScroll.clear()
        waiting.forEach { if (it in buttons && !it.cylAnimationRunning) it.playAnimation() }
    }

    /**
     * Issue #9: loads up to [LOADS_PER_FRAME] deferred animations, then the next ones a frame later. Loading all of them in
     * one turn at the scroll's end made one frame of about 120 ms on the emulator (43 tags on the x50 animations screen),
     * the longest frame of a pass.
     */
    private fun loadSomeDeferred() {
        scrollView.removeCallbacks(loadTick)
        if (isUserScrolling) return
        nextLoadBatch().forEach { button ->
            val play = loadAfterScroll.remove(button) ?: false
            if (button.loadDeferredAnimation() && play && !button.cylAnimationRunning) button.playAnimation()
        }
        if (loadAfterScroll.isNotEmpty()) scrollView.postOnAnimation(loadTick)
    }

    /**
     * The deferred icons that load next: up to [LOADS_PER_FRAME], the tags on screen first (PR #74 review). The map has no
     * order, and the list also keeps cells just outside the screen, whose icons nobody sees yet.
     */
    internal fun nextLoadBatch(): List<CYLTagButton> {
        val visible = android.graphics.Rect()
        return loadAfterScroll.keys
            .sortedBy { button -> if (button.isShown && button.getGlobalVisibleRect(visible)) 0 else 1 }
            .take(LOADS_PER_FRAME)
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun installReporting() {
        // [EN] The touch listener sees the gesture once the scroll view owns it (it intercepted the move); it never consumes it.
        // [CN] 滚动视图接管手势（拦截了移动）后触摸监听器才收到事件；它从不消费事件。
        scrollView.setOnTouchListener { _, event ->
            when (event.actionMasked) {
                // Not on ACTION_DOWN: a scroll view that does not take the gesture (scrolling turned off) gets no UP or
                // CANCEL after it, so `touching` stayed true and a later scroll by code counted as a user scroll that never
                // ended (PR #74 review). A move arrives only while the scroll view handles the gesture.
                MotionEvent.ACTION_MOVE -> touching = true
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    touching = false
                    if (isUserScrolling) {
                        controller.scrollEndedDragging(true, scrollView)
                        scheduleEnd()
                    }
                }
            }
            false
        }
        scrollView.setOnScrollChangeListener { _, _, y, _, _ ->
            // The user scroll begins before the cell window follows, so the cells this first step binds already defer
            // their animations (issue #9).
            if (y != lastY && !isUserScrolling && touching) {
                isUserScrolling = true
                scrollView.removeCallbacks(fillTick)
                filledThisPass.clear()
                CYLTagIconStills.scrollBegan(this)
                controller.scrollBegan(scrollView)
            }
            scrollObservers.forEach { it() }
            if (y == lastY) return@setOnScrollChangeListener
            lastY = y
            if (isUserScrolling && !touching) scheduleEnd()
        }
    }

    /** Starts the idle fill after `delay` ms (cancelled when a user scroll begins). */
    private fun scheduleFill(delay: Long) {
        scrollView.removeCallbacks(fillTick)
        scrollView.postDelayed(fillTick, delay)
    }

    /**
     * Issue #9 (owner, 2026-12-10: keep the stills, fix the slower first pass): one capture per tick while nothing scrolls,
     * for a tag on screen whose animation has no still yet; a blank one is tried again a few ticks later.
     */
    private fun fillOneStill() {
        if (isUserScrolling || !scrollView.isAttachedToWindow) return
        for (button in buttons.toList()) {
            if (button.deferredAnimationURL != null || button in filledThisPass) continue
            val tries = blankCaptures[button] ?: 0
            if (tries >= FILL_RETRIES) continue
            when (button.fillStill()) {
                CYLTagIconStills.Result.KEPT -> {
                    blankCaptures.remove(button)
                    filledThisPass.add(button)
                    scrollView.postDelayed(fillTick, FILL_TICK_MS)
                    return
                }
                CYLTagIconStills.Result.BLANK -> {
                    blankCaptures[button] = tries + 1
                    scrollView.postDelayed(fillTick, FILL_RETRY_MS)
                    return
                }
                else -> Unit
            }
        }
        blankCaptures.clear()
    }

    private fun scheduleEnd() {
        scrollView.removeCallbacks(endScroll)
        scrollView.postDelayed(endScroll, IDLE_MS)
    }

    private fun pause(button: CYLTagButton) {
        if (!button.pausesAnimationWhileScrolling || !button.cylAnimationRunning) return
        button.pauseAnimation()
        pausedByScroll.add(button)
    }

    /** A button shown in this scroll view: it pauses with it, and at once if the user scrolls now. */
    fun add(button: CYLTagButton) {
        buttons.add(button)
        if (isUserScrolling) pause(button)
        // A button taken off and put back with its animation still deferred (a host that detaches and re-attaches the
        // same views: react-native-screens, a Flutter platform view): `remove` forgot it, so it loads when this scroll
        // ends, or now when nothing scrolls (PR #74 review).
        if (button.deferredAnimationURL != null && button !in loadAfterScroll) {
            val play = playWhenLoaded.remove(button) ?: false
            if (isUserScrolling) loadAfterScroll[button] = play
            else if (button.loadDeferredAnimation() && play && !button.cylAnimationRunning) button.playAnimation()
        }
    }

    fun remove(button: CYLTagButton) {
        buttons.remove(button)
        playAfterScroll.remove(button)
        loadAfterScroll.remove(button)?.let { play -> if (button.deferredAnimationURL != null) playWhenLoaded[button] = play }
        if (pausedByScroll.remove(button)) button.resumeAnimation()
    }

    /** A button stopped its animation: nothing of it is resumed or played when the scroll ends. */
    fun stopped(button: CYLTagButton) {
        pausedByScroll.remove(button)
        playAfterScroll.remove(button)
    }

    /**
     * Issue #9 (view reuse): a button shown during a user scroll that should play (`playsAnimationsOnDisplay`) waits for the
     * scroll to end. Returns false (play now) when no user scroll is under way or the button opts out.
     */
    fun playWhenScrollEnds(button: CYLTagButton): Boolean {
        if (!isUserScrolling || !button.pausesAnimationWhileScrolling || button !in buttons) return false
        playAfterScroll.add(button)
        return true
    }

    /**
     * Issue #9 (owner's decision, 2026-12-09): during a user scroll, a tag bound with an animation keeps it unloaded
     * ([CYLTagButton.deferAnimation]) and loads it when the scroll ends, playing it then when `play`. Returns false (load now)
     * when no user scroll is under way or the button opts out of pausing.
     */
    fun loadWhenScrollEnds(button: CYLTagButton, url: String, play: Boolean, requiresStill: Boolean = false): Boolean {
        loadAfterScroll.remove(button)
        if (!isUserScrolling || !button.pausesAnimationWhileScrolling) return false
        button.deferAnimation(url)
        // A tag shown before must not fall back to the placeholder or its static image: without a still it loads now.
        if (requiresStill && !button.showsStillStandIn) {
            button.loadDeferredAnimation()
            return false
        }
        loadAfterScroll[button] = play
        return true
    }

    /** Issue #9 (view reuse): `observer` runs on every scroll step of this scroll view. */
    fun addScrollObserver(observer: () -> Unit) {
        scrollObservers.add(observer)
    }

    /** A button that started playing during a user scroll waits for the scroll to end. */
    fun buttonStartedPlaying(button: CYLTagButton) {
        if (isUserScrolling && button in buttons) pause(button)
    }

    /** The opt-out of one button while it is paused by the scroll. */
    fun release(button: CYLTagButton) {
        if (pausedByScroll.remove(button)) button.resumeAnimation()
    }

    companion object {
        private const val PAUSE_KEY = "cyl.tagButton.scrollPause.pause"
        private const val RESUME_KEY = "cyl.tagButton.scrollPause.resume"
        /** Issue #9: deferred animations loaded per frame after a scroll ends. */
        const val LOADS_PER_FRAME = 4
        /** [EN] No movement for this long after the finger lifts ends the scroll. [CN] 抬起手指后这么久不再移动即结束滚动。 */
        const val IDLE_MS = 120L
        /** The idle fill: its first tick after the first layout and after a scroll ends, one capture per tick, blank retries. */
        const val FILL_AFTER_LAYOUT_MS = 500L
        const val FILL_AFTER_SCROLL_MS = 300L
        const val FILL_TICK_MS = 16L
        const val FILL_RETRY_MS = 200L
        const val FILL_RETRIES = 3

        /**
         * [EN] Installs the reporting on a scroll view of the library (the tag list, the classify menu, the filter). The pauser is
         *      kept in the scroll view's own tag, so it lives as long as the view: a static WeakHashMap whose value referred to its
         *      key kept every list's scroll view, cells and animations alive (issue #9).
         * [CN] 在库的滚动视图（标签列表、分类菜单、筛选面板）上安装报告。暂停器保存在滚动视图自己的 tag 中，与视图同生命周期：值引用键的静态
         *      WeakHashMap 曾使每个列表的滚动视图、cell 和动画都无法释放（issue #9）。
         */
        fun install(scrollView: ScrollView): CYLTagScrollPause =
            pauserOf(scrollView) ?: CYLTagScrollPause(scrollView).also { scrollView.setTag(R.id.cyl_tag_scroll_pause, it) }

        private fun pauserOf(scrollView: ScrollView): CYLTagScrollPause? = scrollView.getTag(R.id.cyl_tag_scroll_pause) as? CYLTagScrollPause

        /** The pauser of the nearest ancestor scroll view that has one. */
        fun of(view: View): CYLTagScrollPause? {
            var parent = view.parent
            while (parent is View) {
                if (parent is ScrollView) pauserOf(parent)?.let { return it }
                parent = parent.parent
            }
            return null
        }
    }
}
