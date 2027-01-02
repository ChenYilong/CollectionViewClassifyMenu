package com.cyl.classifymenu

import android.app.Activity
import android.content.Context
import android.net.Uri
import android.os.Looper
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.ScrollView
import com.cyl.animateditem.CYLTabBarItemAnimationPlayableView
import com.cyl.animateditem.CYLTabBarItemAnimationViewProviding
import com.cyl.animateditem.CYLTabBarItemAnimatorRegistry
import com.cyl.animateditem.CYLTabBarItemViewAnimator
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.io.File
import java.time.Duration

/**
 * The frame an animated tag icon showed when its view went away (recycled, list out of the window) is the one it shows
 * when it is back: not a placeholder, not the resting frame.
 */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h891dp-xxhdpi")
class CYLTagHeldFrameTest {

    private class Player(context: Context) : View(context), CYLTabBarItemAnimationPlayableView {
        override fun cyl_playAnimationView() { /* Stub: the tests read the list's animation player, not this view. */ }
        override fun cyl_pauseAnimationView() { /* Stub: the tests read the list's animation player, not this view. */ }
        override fun cyl_resumeAnimationView() { /* Stub: the tests read the list's animation player, not this view. */ }
        override fun cyl_stopAnimationView() { /* Stub: the tests read the list's animation player, not this view. */ }
        override fun cylShowAnimationViewLastFrame() { /* Stub: the tests read the list's animation player, not this view. */ }
        override fun cyl_setAnimationViewLoops(loops: Boolean) { /* Stub: the tests read the list's animation player, not this view. */ }
        override fun cyl_setAnimationViewSpeed(speed: Float) { /* Stub: the tests read the list's animation player, not this view. */ }
        override fun cyl_setAnimationViewProgress(progress: Float) { /* Stub: the tests read the list's animation player, not this view. */ }
        override fun cyl_isAnimationViewPlaying(): Boolean? = null
    }

    private val directory = File.createTempFile("cyl-held", "").run { delete(); mkdirs(); deleteOnExit(); this }

    private inner class Source : CYLMenuDataSource {
        override fun numberOfSectionsInMenu() = 10
        override fun menuNumberOfItemsInSection(section: Int) = 100
        override fun menuTitleForSection(section: Int) = "Section $section"
        override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = "Tag ${indexPath.section * 100 + indexPath.item}"
        override fun menuAnimationURLForItemAtIndexPath(indexPath: CYLIndexPath): Uri {
            val file = File(directory, "${indexPath.section}-${indexPath.item}.cylheld")
            if (!file.exists()) file.apply { writeText("x"); deleteOnExit() }
            return Uri.parse(file.absolutePath.replace(File.separatorChar, '/'))
        }
    }

    private val path = CYLIndexPath(0, 0)

    private fun idle(ms: Long) = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(ms))

    private fun makeList(source: CYLMenuDataSource = Source()): Pair<CYLTagListView, FrameLayout> {
        CYLTabBarItemAnimatorRegistry.registerAnimator(CYLTabBarItemViewAnimator("CYLHeldTest", listOf("cylheld"), null,
            object : CYLTabBarItemAnimationViewProviding {
                override fun cyl_animationViewWithFileURL(context: Context, fileURL: String, options: Map<String, String>,
                    contentMode: ImageView.ScaleType): View = Player(context)
            }))
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.menuDataSource = source
        val root = FrameLayout(activity).apply {
            addView(list, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
        }
        activity.setContentView(root)
        list.reloadMenuData()
        root.requestLayout()
        idle(50)
        return list to root
    }

    private fun scroller(view: View): ScrollView {
        val found = ArrayList<ScrollView>()
        fun walk(v: View) {
            if (v is ScrollView) found.add(v)
            if (v is ViewGroup) for (i in 0 until v.childCount) walk(v.getChildAt(i))
        }
        walk(view)
        return found.maxByOrNull { it.getChildAt(0)?.height ?: 0 }!!
    }

    private fun touch(view: View, action: Int, y: Float) {
        val now = SystemClock.uptimeMillis()
        val event = MotionEvent.obtain(now, now, action, 200f, y, 0)
        view.dispatchTouchEvent(event)
        event.recycle()
    }

    private fun userScroll(scroll: ScrollView, y: Int) {
        touch(scroll, MotionEvent.ACTION_DOWN, 600f)
        touch(scroll, MotionEvent.ACTION_MOVE, 500f)
        touch(scroll, MotionEvent.ACTION_MOVE, 400f)
        scroll.scrollTo(0, y)
        idle(16)
    }

    /** The first tag, with its icon standing on frame 0.4. */
    private fun holdFirstTagAt(list: CYLTagListView) {
        val player = list.tagButtonAtIndexPath(path)!!.animationPlayer!!
        player.progress = 0.4f
        assertEquals(0.4f, player.progress, 0.001f)
    }

    private fun progressOfFirstTag(list: CYLTagListView) = list.tagButtonAtIndexPath(path)!!.animationPlayer!!.progress

    @Test
    fun aRecycledTagComesBackOnItsOwnFrame() {
        val (list, _) = makeList()
        val scroll = scroller(list)
        holdFirstTagAt(list)
        scroll.scrollTo(0, scroll.height * 4)
        idle(16)
        assertNull("its cell is recycled", list.tagButtonAtIndexPath(path))
        scroll.scrollTo(0, 0)
        idle(16)
        assertEquals(0.4f, progressOfFirstTag(list), 0.001f)
    }

    @Test
    fun aTagScrolledBackByTheUserShowsItsFrameNotAPlaceholder() {
        val (list, _) = makeList()
        val scroll = scroller(list)
        holdFirstTagAt(list)
        userScroll(scroll, scroll.height * 4)
        assertNull(list.tagButtonAtIndexPath(path))
        scroll.scrollTo(0, 0)
        idle(16)
        val button = list.tagButtonAtIndexPath(path)!!
        // No still can be taken of the test view, so the icon itself loads at once, on the frame.
        assertNull("not deferred to a placeholder", button.deferredAnimationURL)
        assertEquals(0.4f, button.animationPlayer!!.progress, 0.001f)
        touch(scroll, MotionEvent.ACTION_UP, 400f)
        idle(CYLTagScrollPause.IDLE_MS * 3 + 500)
        assertEquals(0.4f, progressOfFirstTag(list), 0.001f)
    }

    /** Puts a still in the file cache, as the idle fill does for an engine whose view can be captured. */
    @Suppress("UNCHECKED_CAST")
    private fun keepStill(key: String) {
        val field = CYLTagIconStills::class.java.getDeclaredField("stills").apply { isAccessible = true }
        val stills = field.get(CYLTagIconStills) as android.util.LruCache<String, android.graphics.Bitmap>
        stills.put(key, android.graphics.Bitmap.createBitmap(4, 4, android.graphics.Bitmap.Config.ARGB_8888))
    }

    /** An engine without progress (Rive) stays on the start: its still stands in, and nothing loads during the scroll. */
    @Test
    fun aTagOnTheStartWithAStillIsNotLoadedDuringTheScroll() {
        val (list, _) = makeList()
        val scroll = scroller(list)
        val first = list.tagButtonAtIndexPath(path)!!
        val key = first.stillKey(first.animationURL!!)
        userScroll(scroll, scroll.height * 4)
        assertNull(list.tagButtonAtIndexPath(path))
        keepStill(key)
        scroll.scrollTo(0, 0)
        idle(16)
        val button = list.tagButtonAtIndexPath(path)!!
        assertTrue("deferred", button.deferredAnimationURL != null)
        assertTrue("shows the still", button.showsStillStandIn)
        touch(scroll, MotionEvent.ACTION_UP, 400f)
        idle(CYLTagScrollPause.IDLE_MS * 3 + 500)
        assertNull("loaded after the scroll", list.tagButtonAtIndexPath(path)!!.deferredAnimationURL)
    }

    @Test
    fun aListBackInTheWindowShowsTheFramesItLeftWith() {
        val (list, root) = makeList()
        holdFirstTagAt(list)
        root.removeView(list)
        idle(16)
        root.addView(list)
        idle(50)
        assertEquals(0.4f, progressOfFirstTag(list), 0.001f)
    }

    @Test
    fun playingAHeldIconContinuesFromItsFrame() {
        val (list, _) = makeList()
        val scroll = scroller(list)
        holdFirstTagAt(list)
        scroll.scrollTo(0, scroll.height * 4)
        idle(16)
        scroll.scrollTo(0, 0)
        idle(16)
        val button = list.tagButtonAtIndexPath(path)!!
        button.playAnimation()
        assertEquals(0.4f, button.animationPlayer!!.progress, 0.001f)
    }

    @Test
    fun playAllStartsFromTheBeginning() {
        val (list, _) = makeList()
        val scroll = scroller(list)
        holdFirstTagAt(list)
        scroll.scrollTo(0, scroll.height * 4)
        idle(16)
        list.playAllAnimations()
        scroll.scrollTo(0, 0)
        idle(16)
        assertTrue(progressOfFirstTag(list) < 0.001f)
    }

    @Test
    fun aTagSelectedWhileOffScreenDropsItsFrame() {
        val (list, _) = makeList()
        val scroll = scroller(list)
        holdFirstTagAt(list)
        scroll.scrollTo(0, scroll.height * 4)
        idle(16)
        list.selectItemAtIndexPath(path)
        scroll.scrollTo(0, 0)
        idle(16)
        assertNull(list.tagButtonAtIndexPath(path)!!.heldFrame)
    }

    @Test
    fun aTagSelectedAndDeselectedWhileOffScreenDoesNotGetItsFrameBack() {
        val (list, _) = makeList()
        val scroll = scroller(list)
        holdFirstTagAt(list)
        scroll.scrollTo(0, scroll.height * 4)
        idle(16)
        list.selectItemAtIndexPath(path)
        list.deselectItemAtIndexPath(path)
        scroll.scrollTo(0, 0)
        idle(16)
        assertNull(list.tagButtonAtIndexPath(path)!!.heldFrame)
        assertTrue(progressOfFirstTag(list) < 0.001f)
    }

    /**
     * Section 0 holds `rows`, whose titles a move or a removal changes the way the app's data does; the other sections
     * are fixed (as in `Source`), so that scrolling far down recycles the cells of section 0.
     */
    private inner class RowsSource(val rows: MutableList<String>) : CYLMenuDataSource {
        override fun numberOfSectionsInMenu() = 10
        override fun menuNumberOfItemsInSection(section: Int) = if (section == 0) rows.size else 100
        override fun menuTitleForSection(section: Int) = "Section $section"
        override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) =
            if (indexPath.section == 0) rows[indexPath.item] else "Tag ${indexPath.section * 100 + indexPath.item}"
        override fun menuAnimationURLForItemAtIndexPath(indexPath: CYLIndexPath): Uri {
            val name = if (indexPath.section == 0) rows[indexPath.item] else "${indexPath.section}-${indexPath.item}"
            val file = File(directory, "$name.cylheld")
            if (!file.exists()) file.apply { writeText("x"); deleteOnExit() }
            return Uri.parse(file.absolutePath.replace(File.separatorChar, '/'))
        }
        override fun supportsMovingItems() = true
        override fun menuItemIsDeletableAtIndexPath(indexPath: CYLIndexPath) = true
        override fun menuMoveItemAtIndexPath(sourceIndexPath: CYLIndexPath, toIndexPath: CYLIndexPath) {
            rows.add(toIndexPath.item, rows.removeAt(sourceIndexPath.item))
        }
        override fun menuRemoveItemAtIndexPath(indexPath: CYLIndexPath) {
            rows.removeAt(indexPath.item)
        }
    }

    private fun progressAt(list: CYLTagListView, indexPath: CYLIndexPath): Float? =
        list.tagButtonAtIndexPath(indexPath)?.animationPlayer?.progress

    /** Holds the icon at `indexPath` on `progress`, then scrolls the list so that its cell is recycled. */
    private fun holdAndRecycle(list: CYLTagListView, scroll: ScrollView, indexPath: CYLIndexPath, progress: Float) {
        list.tagButtonAtIndexPath(indexPath)!!.animationPlayer!!.progress = progress
        scroll.scrollTo(0, scroll.height * 4)
        idle(16)
        assertNull("recycled", list.tagButtonAtIndexPath(indexPath))
    }

    @Test
    fun aMovedTagKeepsItsFrameAtItsNewPlace() {
        val rows = MutableList(100) { "T$it" }
        val (list, _) = makeList(RowsSource(rows))
        list.allowsReordering = true
        val scroll = scroller(list)
        holdAndRecycle(list, scroll, CYLIndexPath(1, 0), 0.4f)
        list.moveItemAtIndexPath(CYLIndexPath(1, 0), CYLIndexPath(3, 0))
        idle(16)
        assertEquals("T1", rows[3])
        scroll.scrollTo(0, 0)
        idle(16)
        assertEquals(0.4f, progressAt(list, CYLIndexPath(3, 0))!!, 0.001f)
    }

    @Test
    fun aRemovedTagTakesItsFrameAndTheOthersKeepTheirs() {
        val rows = MutableList(100) { "T$it" }
        val (list, _) = makeList(RowsSource(rows))
        val scroll = scroller(list)
        holdAndRecycle(list, scroll, CYLIndexPath(0, 0), 0.4f)
        scroll.scrollTo(0, 0)
        idle(16)
        holdAndRecycle(list, scroll, CYLIndexPath(2, 0), 0.6f)
        scroll.scrollTo(0, 0)
        idle(16)
        list.setEditing(true, false)
        list.deleteItemAtIndexPath(CYLIndexPath(0, 0))
        idle(16)
        assertEquals("T1", rows[0])
        assertEquals("T2", rows[1])
        scroll.scrollTo(0, 0)
        idle(16)
        assertEquals("the removed tag's frame is gone", 0f, progressAt(list, CYLIndexPath(0, 0))!!, 0.001f)
        assertEquals("the tag that moved up keeps its frame", 0.6f, progressAt(list, CYLIndexPath(1, 0))!!, 0.001f)
    }
}
