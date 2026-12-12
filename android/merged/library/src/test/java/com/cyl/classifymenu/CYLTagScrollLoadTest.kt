package com.cyl.classifymenu

import android.app.Activity
import android.net.Uri
import android.os.Looper
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ScrollView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.time.Duration

/**
 * Issue #9, owner's decision (2026-12-09): "pause animation of icons during fast flings and animate again when scrolling
 * stops". Tags bound while the user scrolls keep their animation unloaded (no Lottie parse or SVGA decode during the fling)
 * and load it when the scroll ends; tags bound before the scroll, or with the pause turned off, load at once.
 */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h891dp-xxhdpi")
class CYLTagScrollLoadTest {

    private class Source : CYLMenuDataSource {
        override fun numberOfSectionsInMenu() = 20
        override fun menuNumberOfItemsInSection(section: Int) = 100
        override fun menuTitleForSection(section: Int) = "Section $section"
        override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = "Tag ${indexPath.section * 100 + indexPath.item}"
        override fun menuAnimationURLForItemAtIndexPath(indexPath: CYLIndexPath): Uri = Uri.parse(url(indexPath))
    }

    private fun idle(ms: Long) = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(ms))

    private fun scroller(view: View): ScrollView {
        val found = ArrayList<ScrollView>()
        fun walk(v: View) {
            if (v is ScrollView) found.add(v)
            if (v is ViewGroup) for (i in 0 until v.childCount) walk(v.getChildAt(i))
        }
        walk(view)
        return found.maxByOrNull { it.getChildAt(0)?.height ?: 0 }!!
    }

    private var downTime = 0L

    private fun touch(view: View, action: Int, y: Float = 400f, x: Float = 200f) {
        val now = SystemClock.uptimeMillis()
        if (action == MotionEvent.ACTION_DOWN) downTime = now
        val event = MotionEvent.obtain(downTime, now, action, x, y, 0)
        view.dispatchTouchEvent(event)
        event.recycle()
    }

    private fun makeList(pauses: Boolean, make: (Activity) -> CYLTagListView = { CYLTagListView(it) }): CYLTagListView {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = make(activity)
        list.pausesAnimationsWhileScrolling = pauses
        list.menuDataSource = Source()
        val root = FrameLayout(activity).apply {
            addView(list, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
        }
        activity.setContentView(root)
        list.reloadMenuData()
        root.requestLayout()
        idle(50)
        return list
    }

    /** The buttons the list shows now. */
    private fun shown(list: CYLTagListView): List<Pair<CYLIndexPath, CYLTagButton>> =
        (0 until 20).flatMap { s -> (0 until 100).mapNotNull { i -> list.tagButtonAtIndexPath(CYLIndexPath(i, s))?.let { CYLIndexPath(i, s) to it } } }

    /**
     * Scrolls by touch: the finger goes down and moves past the touch slop (the scroll view takes the gesture, as in a fling),
     * then the content moves to `y`. The finger stays down until the test lifts it.
     */
    private fun userScroll(scroll: ScrollView, y: Int) {
        touch(scroll, MotionEvent.ACTION_DOWN, 600f)
        touch(scroll, MotionEvent.ACTION_MOVE, 500f)
        touch(scroll, MotionEvent.ACTION_MOVE, 400f)
        scroll.scrollTo(0, y / 2)
        idle(16)
        scroll.scrollTo(0, y)
        idle(16)
    }

    @Test
    fun tagsBoundDuringAUserScrollLoadTheirAnimationWhenItEnds() {
        val list = makeList(pauses = true)
        val top = shown(list)
        assertTrue("tags at the top: ${top.size}", top.isNotEmpty())
        top.forEach { (path, button) -> assertEquals("bound before the scroll: loads at once", url(path), button.animationURL) }

        val scroll = scroller(list)
        userScroll(scroll, scroll.height * 6)
        val during = shown(list).filter { (path, _) -> top.none { it.first == path } }
        assertTrue("new tags during the scroll: ${during.size}", during.isNotEmpty())
        during.forEach { (path, button) ->
            assertNull("not loaded during the scroll: $path", button.animationURL)
            assertEquals("kept for later: $path", url(path), button.deferredAnimationURL)
        }

        // The finger lifts; no movement for longer than CYLTagScrollPause.IDLE_MS ends the scroll.
        touch(scroll, MotionEvent.ACTION_UP)
        idle(CYLTagScrollPause.IDLE_MS * 3)
        during.forEach { (path, button) ->
            val now = list.tagButtonAtIndexPath(path) ?: return@forEach
            assertEquals("loaded when the scroll ends: $path", url(path), now.animationURL)
            assertNull(now.deferredAnimationURL)
            assertTrue(button === now || button.deferredAnimationURL == null)
        }
    }

    /**
     * The Play All request is remembered (HarmonyOS fix, PR #76): tags bound during a user scroll, whose icons load when the
     * scroll ends, play then although Play All was pressed before they existed (`playsAnimationsOnDisplay` stays false).
     */
    @Test
    fun playAllIsRememberedForTagsWhoseIconLoadsAfterTheScroll() {
        val list = makeList(pauses = true)
        // A file that exists: the item checks a local file before it makes a view.
        val file = java.io.File.createTempFile("cyl-tag", ".json").apply { writeText("{}"); deleteOnExit() }
        list.menuDataSource = object : CYLMenuDataSource {
            override fun numberOfSectionsInMenu() = 20
            override fun menuNumberOfItemsInSection(section: Int) = 100
            override fun menuTitleForSection(section: Int) = "Section $section"
            override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = "Tag ${indexPath.section * 100 + indexPath.item}"
            override fun menuAnimationURLForItemAtIndexPath(indexPath: CYLIndexPath): Uri = Uri.parse(file.absolutePath.replace(java.io.File.separatorChar, '/'))
        }
        list.reloadMenuData()
        idle(50)
        list.playsAnimationsOnDisplay = false
        list.animationLoops = true
        list.playAllAnimations()
        val top = shown(list)
        val source = object : com.cyl.animateditem.CYLTabBarItemAnimationViewMaking {
            override fun animationViewWithURL(context: android.content.Context, url: String, size: com.cyl.animateditem.CYLSize,
                contentMode: android.widget.ImageView.ScaleType): View = View(context)
            override fun playerForView(view: View?): com.cyl.animateditem.CYLTabBarItemAnimationPlayer? = null
            override fun isAnimationView(view: View?): Boolean = view != null
        }
        val scroll = scroller(list)
        userScroll(scroll, scroll.height * 6)
        val during = shown(list).filter { (path, _) -> top.none { it.first == path } }
        assertTrue("new tags during the scroll: ${during.size}", during.isNotEmpty())
        // Only the tags still deferred get the source: their view is made when the scroll ends, from the loading path.
        val deferred = during.filter { (_, button) -> button.deferredAnimationURL != null }
        assertTrue("deferred tags during the scroll: ${deferred.size}", deferred.isNotEmpty())
        deferred.forEach { (_, button) -> button.animationSource = source }
        touch(scroll, MotionEvent.ACTION_UP)
        idle(CYLTagScrollPause.IDLE_MS * 3 + 2000)
        val loaded = deferred.filter { (path, button) -> list.tagButtonAtIndexPath(path) === button && button.animationView != null }
        assertTrue("loaded after the scroll: ${loaded.size}", loaded.isNotEmpty())
        assertTrue("plays after it loads: ${loaded.count { it.second.cylAnimationRunning }} of ${loaded.size}",
            loaded.all { it.second.cylAnimationRunning })

        // Setting playsAnimationsOnDisplay to false forgets the request: the next list of tags stays still.
        list.playsAnimationsOnDisplay = false
        assertTrue(list.animationLoops)
    }

    /** PR #74 review: a refresh of the shown cells during a user scroll (a selection change) keeps their loaded animations. */
    @Test
    fun aRefreshDuringAUserScrollKeepsLoadedAnimations() {
        val list = makeList(pauses = true)
        val top = shown(list)
        val scroll = scroller(list)
        userScroll(scroll, 8)
        list.selectItemAtIndexPath(top.first().first)
        top.forEach { (path, button) ->
            if (list.tagButtonAtIndexPath(path) !== button) return@forEach
            assertEquals("still loaded after the refresh: $path", url(path), button.animationURL)
            assertNull(button.deferredAnimationURL)
        }
        touch(scroll, MotionEvent.ACTION_UP)
    }

    @Test
    fun withThePauseTurnedOffTagsLoadAtOnce() {
        val list = makeList(pauses = false)
        val scroll = scroller(list)
        userScroll(scroll, scroll.height * 6)
        val shown = shown(list)
        assertTrue(shown.isNotEmpty())
        shown.forEach { (path, button) ->
            assertEquals(url(path), button.animationURL)
            assertNull(button.deferredAnimationURL)
        }
        touch(scroll, MotionEvent.ACTION_UP)
    }

    /** A list that chooses the content mode itself, as the React Native and Flutter wrappers' lists do. */
    private class FillList(activity: Activity) : CYLTagListView(activity) {
        override fun tagItemAnimationViewContentMode() = android.widget.ImageView.ScaleType.CENTER_CROP
    }

    /**
     * PR #74 second review: the list gives each tag it binds itself as the content mode's host, so a cell bound before it
     * joins the list (every reused cell) makes its animation view with the list's mode the first time.
     */
    @Test
    fun theListIsTheContentModeHostOfEveryTagItBinds() {
        val list = makeList(pauses = false) { FillList(it) }
        val scroll = scroller(list)
        userScroll(scroll, scroll.height * 6)
        val shown = shown(list)
        assertTrue(shown.isNotEmpty())
        shown.forEach { (path, button) ->
            assertTrue("the list is the host: $path", button.animationContentModeHost?.get() === list)
            assertEquals(android.widget.ImageView.ScaleType.CENTER_CROP, button.tagItemAnimationViewContentMode())
        }
        touch(scroll, MotionEvent.ACTION_UP)
    }

    /**
     * PR #74 review, third round: icons the app started itself (`playAllAnimations()`, `playsAnimationsOnDisplay` false) are
     * stopped while the list is out of its window and play again when it is back.
     */
    @Test
    fun iconsTheAppStartedPlayAgainWhenTheListIsBackInItsWindow() {
        val list = makeList(pauses = false)
        // A file that exists (the item checks a local file before it makes a view) and a source that makes a plain view.
        val file = java.io.File.createTempFile("cyl-tag", ".json").apply { writeText("{}"); deleteOnExit() }
        list.menuDataSource = object : CYLMenuDataSource {
            override fun numberOfSectionsInMenu() = 1
            override fun menuNumberOfItemsInSection(section: Int) = 12
            override fun menuTitleForSection(section: Int) = "Section"
            override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = "Tag ${indexPath.item}"
            override fun menuAnimationURLForItemAtIndexPath(indexPath: CYLIndexPath): Uri = Uri.parse(file.absolutePath.replace(java.io.File.separatorChar, '/'))
        }
        list.playsAnimationsOnDisplay = false
        list.animationLoops = true
        list.reloadMenuData()
        idle(50)
        val source = object : com.cyl.animateditem.CYLTabBarItemAnimationViewMaking {
            override fun animationViewWithURL(context: android.content.Context, url: String, size: com.cyl.animateditem.CYLSize,
                contentMode: android.widget.ImageView.ScaleType): View = View(context)
            override fun playerForView(view: View?): com.cyl.animateditem.CYLTabBarItemAnimationPlayer? = null
            override fun isAnimationView(view: View?): Boolean = view != null
        }
        val buttons = shown(list).map { it.second }
        buttons.forEach { it.animationSource = source }
        list.playAllAnimations()
        val playing = buttons.filter { it.cylAnimationRunning }
        assertTrue("some icons play: ${buttons.size} " + buttons.take(2).map { "${it.animationURL} ${it.animationView}" }, playing.isNotEmpty())
        val parent = list.parent as ViewGroup
        parent.removeView(list)
        assertTrue("stopped out of the window", playing.none { it.cylAnimationRunning })
        parent.addView(list)
        idle(50)
        assertTrue("playing again", playing.all { it.cylAnimationRunning })
    }

    /**
     * PR #74 second review, counted: with a list that chooses the content mode, every tag asks for its animation view
     * once, in the list's mode. Before, a cell bound outside the list made it in the default mode and again on attach.
     */
    @Test
    fun aTagOfAListThatChoosesTheModeLoadsItsAnimationOnce() {
        val list = makeList(pauses = false) { FillList(it) }
        // One file for every tag, and one that exists: a reused cell keeps its view, so each tag makes exactly one.
        val file = java.io.File.createTempFile("cyl-tag", ".json").apply { writeText("{}"); deleteOnExit() }
        list.menuDataSource = object : CYLMenuDataSource {
            override fun numberOfSectionsInMenu() = 20
            override fun menuNumberOfItemsInSection(section: Int) = 100
            override fun menuTitleForSection(section: Int) = "Section $section"
            override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = "Tag ${indexPath.item}"
            override fun menuAnimationURLForItemAtIndexPath(indexPath: CYLIndexPath): Uri = Uri.parse(file.absolutePath.replace(java.io.File.separatorChar, '/'))
        }
        list.reloadMenuData()
        idle(50)
        val scroll = scroller(list)
        userScroll(scroll, scroll.height * 6)
        touch(scroll, MotionEvent.ACTION_UP)
        idle(500)
        val shown = shown(list)
        assertTrue(shown.isNotEmpty())
        shown.forEach { (path, button) ->
            assertEquals("made in the list's mode: $path", android.widget.ImageView.ScaleType.CENTER_CROP, button.animationViewMadeWith)
            assertEquals("made once: $path", 1, button.animationViewMakes)
        }
    }

    /**
     * PR #74 review: a tag cell's own layout request is answered for that cell only (issue #9), without a layout of the
     * whole list; a cell the list cannot place (here: one it does not know) makes the whole list lay out, as before.
     */
    @Test
    fun aCellTheListCannotPlaceFallsBackToAFullLayout() {
        val list = makeList(pauses = false)
        val content = scroller(list).getChildAt(0) as ViewGroup
        var layouts = 0
        content.addOnLayoutChangeListener { _, _, _, _, _, _, _, _, _ -> layouts++ }
        val known = shown(list).first().second
        (known.parent as View).requestLayout()
        idle(50)
        assertEquals("a known cell is placed by itself", 0, layouts)
        val unknown = CYLTagListCell(list.context)
        content.addView(unknown)
        idle(50)
        layouts = 0
        unknown.requestLayout()
        idle(50)
        assertTrue("an unknown cell: the whole list is laid out", layouts > 0)
    }

    /** A list whose tags all show one existing file, drawn by a plain coloured view (the test's files do not exist). */
    private fun drawnList(pauses: Boolean, sections: Int = 20): CYLTagListView {
        val list = makeList(pauses)
        val file = java.io.File.createTempFile("cyl-tag", ".json").apply { writeText("{}"); deleteOnExit() }
        list.menuDataSource = object : CYLMenuDataSource {
            override fun numberOfSectionsInMenu() = sections
            override fun menuNumberOfItemsInSection(section: Int) = 100
            override fun menuTitleForSection(section: Int) = "Section $section"
            override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = "Tag ${indexPath.item}"
            override fun menuAnimationURLForItemAtIndexPath(indexPath: CYLIndexPath): Uri = Uri.parse(file.absolutePath.replace(java.io.File.separatorChar, '/'))
        }
        list.reloadMenuData()
        idle(20)
        return list
    }

    private val colouredViews = object : com.cyl.animateditem.CYLTabBarItemAnimationViewMaking {
        override fun animationViewWithURL(context: android.content.Context, url: String, size: com.cyl.animateditem.CYLSize,
            contentMode: android.widget.ImageView.ScaleType): View = View(context).apply { setBackgroundColor(android.graphics.Color.BLUE) }
        override fun playerForView(view: View?): com.cyl.animateditem.CYLTabBarItemAnimationPlayer? = null
        override fun isAnimationView(view: View?): Boolean = view != null
    }

    /**
     * PR #74 review: the idle fill (`fillOneStill`) captures the still of the icons on screen while nothing scrolls, one
     * per tick, and ends: every shown tag has the same look here, so one capture, and no more however long the list idles.
     */
    @Test
    fun theIdleFillCapturesOnceAndEnds() {
        CYLTagIconStills.reset()
        val list = drawnList(pauses = true, sections = 1)
        val buttons = shown(list).map { it.second }
        assertTrue(buttons.isNotEmpty())
        buttons.forEach { it.animationSource = colouredViews }
        idle(CYLTagScrollPause.FILL_AFTER_LAYOUT_MS + 1000)
        assertEquals("one look, one capture", 1, CYLTagIconStills.captures)
        assertTrue(CYLTagIconStills.contains(buttons.first().stillKey(buttons.first().animationURL!!)))
        idle(10_000)
        assertEquals("the fill ended", 1, CYLTagIconStills.captures)
        CYLTagIconStills.reset()
    }

    /**
     * PR #74 first review, item 5: a tag taken off its list and put back during a user scroll (a host that re-attaches
     * views) still loads its deferred animation when the scroll ends.
     */
    @Test
    fun aTagReattachedDuringAUserScrollLoadsWhenItEnds() {
        val list = makeList(pauses = true)
        val top = shown(list)
        val scroll = scroller(list)
        userScroll(scroll, scroll.height * 6)
        val (path, button) = shown(list).first { (p, b) -> top.none { it.first == p } && b.deferredAnimationURL != null }
        val cell = button.parent as View
        val content = cell.parent as ViewGroup
        val index = content.indexOfChild(cell)
        content.removeViewAt(index)
        assertEquals("still deferred while it is off the list", url(path), button.deferredAnimationURL)
        content.addView(cell, index)
        touch(scroll, MotionEvent.ACTION_UP)
        idle(CYLTagScrollPause.IDLE_MS * 3)
        assertEquals("loaded when the scroll ends", url(path), button.animationURL)
        assertNull(button.deferredAnimationURL)
    }

    /**
     * PR #74 first review, item 6: with scrolling turned off the scroll view gets no touch after the first, so a touch
     * must not leave the list believing the finger is down: a later scroll by code is not a user scroll, and the tags it
     * shows load at once.
     */
    @Test
    fun aTouchOnAListThatDoesNotScrollDoesNotStartAUserScroll() {
        val list = makeList(pauses = true)
        val top = shown(list)
        list.isScrollEnabled = false
        val scroll = scroller(list)
        // On the list's edge, beside the tags (a touch on a tag goes to the tag). Only the first touch: the scroll view
        // does not take it, so the system sends it no move, up or cancel.
        touch(scroll, MotionEvent.ACTION_DOWN, 600f, scroll.width - 1f)
        // Two steps by code: the tags the second one shows would be deferred if the first counted as a user scroll.
        scroll.scrollTo(0, scroll.height * 3)
        idle(16)
        val middle = shown(list)
        scroll.scrollTo(0, scroll.height * 6)
        idle(16)
        val after = shown(list).filter { (p, _) -> top.none { it.first == p } && middle.none { it.first == p } }
        assertTrue(after.isNotEmpty())
        after.forEach { (p, button) ->
            assertEquals("a scroll by code: loaded at once: $p", url(p), button.animationURL)
            assertNull(button.deferredAnimationURL)
        }
    }

    /**
     * PR #74 first review, item 8: when a scroll ends the deferred icons load a few per frame, those on screen first; the
     * list also keeps cells just outside the screen.
     */
    @Test
    fun theTagsOnScreenLoadBeforeTheOnesOutside() {
        val list = makeList(pauses = true)
        val scroll = scroller(list)
        userScroll(scroll, scroll.height * 6)
        val deferred = shown(list).map { it.second }.filter { it.deferredAnimationURL != null }
        val rect = android.graphics.Rect()
        val onScreen = deferred.filter { it.isShown && it.getGlobalVisibleRect(rect) }
        val outside = deferred - onScreen.toSet()
        assertTrue("deferred on screen ${onScreen.size}, outside ${outside.size}", onScreen.size > CYLTagScrollPause.LOADS_PER_FRAME && outside.isNotEmpty())
        val pause = CYLTagScrollPause.of(onScreen.first())!!
        val next = pause.nextLoadBatch()
        assertEquals(CYLTagScrollPause.LOADS_PER_FRAME, next.size)
        assertTrue("the next ones to load are all on screen", next.all { it in onScreen })
        touch(scroll, MotionEvent.ACTION_UP)
        idle(CYLTagScrollPause.IDLE_MS + 2000)
        assertTrue("all load in the end", deferred.all { it.deferredAnimationURL == null })
    }

    private companion object {
        fun url(indexPath: CYLIndexPath) = "file:///android_asset/tag_${indexPath.section}_${indexPath.item}.json"
    }

    /** A player that only counts its calls. */
    private class CountingPlayer(private val view: View) : com.cyl.animateditem.CYLTabBarItemAnimationPlayer {
        var pauses = 0
        var resumes = 0
        override val animationView: View get() = view
        override fun play() {}
        override fun showLastFrame() {}
        override fun stop() {}
        override fun pause() { pauses += 1 }
        override fun resume() { resumes += 1 }
        override var progress = 0f
        override var animationSpeed = 1f
        override var loops = false
        override fun applyDarkColors(colors: Map<String, Int>, configuration: android.content.res.Configuration) {}
        override var tintColor: Int? = null
        override fun setTintColor(color: Int?, animated: Boolean) { tintColor = color }
    }

    /**
     * Issue #9 / PR #74 item 2: the pauser's pause and resume, driven by a touch scroll. The icons that play pause once when
     * the user's scroll begins (not again while it goes on), stay paused until it ends, and resume once each; a list that
     * does not pause (`pausesAnimationsWhileScrolling = false`) never pauses them.
     */
    @Test
    fun aUserScrollPausesThePlayingIconsOnceAndItsEndResumesThem() {
        for (pauses in listOf(true, false)) {
            val list = makeList(pauses = pauses)
            val file = java.io.File.createTempFile("cyl-tag", ".json").apply { writeText("{}"); deleteOnExit() }
            list.menuDataSource = object : CYLMenuDataSource {
                override fun numberOfSectionsInMenu() = 1
                override fun menuNumberOfItemsInSection(section: Int) = 600
                override fun menuTitleForSection(section: Int) = "Section"
                override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = "Tag ${indexPath.item}"
                override fun menuAnimationURLForItemAtIndexPath(indexPath: CYLIndexPath): Uri = Uri.parse(file.absolutePath.replace(java.io.File.separatorChar, '/'))
            }
            list.playsAnimationsOnDisplay = false
            list.reloadMenuData()
            idle(50)
            val players = HashMap<View, CountingPlayer>()
            val source = object : com.cyl.animateditem.CYLTabBarItemAnimationViewMaking {
                override fun animationViewWithURL(context: android.content.Context, url: String, size: com.cyl.animateditem.CYLSize,
                    contentMode: android.widget.ImageView.ScaleType): View = View(context).also { players[it] = CountingPlayer(it) }
                override fun playerForView(view: View?): com.cyl.animateditem.CYLTabBarItemAnimationPlayer? = players[view]
                override fun isAnimationView(view: View?): Boolean = view != null
            }
            val buttons = shown(list).map { it.second }
            buttons.forEach { it.animationSource = source }
            list.playAllAnimations()
            val playing = buttons.filter { it.cylAnimationRunning }
            assertTrue("some icons play (pauses=$pauses): ${buttons.size}", playing.isNotEmpty())
            val mine = playing.mapNotNull { players[it.animationView] }
            assertTrue("their players are counted", mine.size == playing.size)

            val scroll = scroller(list)
            userScroll(scroll, 200)
            val expected = if (pauses) 1 else 0
            assertTrue("pauses=$pauses: each playing icon paused $expected time(s) at the scroll's start: ${mine.map { it.pauses }}",
                mine.all { it.pauses == expected })
            userScroll(scroll, 400)
            assertTrue("a scroll that goes on does not pause again", mine.all { it.pauses == expected })
            assertTrue("not resumed while the scroll goes on", mine.all { it.resumes == 0 })

            touch(scroll, MotionEvent.ACTION_UP)
            idle(CYLTagScrollPause.IDLE_MS * 3)
            assertTrue("pauses=$pauses: each paused icon resumed $expected time(s) when the scroll ended: ${mine.map { it.resumes }}",
                mine.all { it.resumes == expected })
        }
    }
}
