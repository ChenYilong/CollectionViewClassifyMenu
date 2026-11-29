package com.cyl.classifymenu

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.os.Looper
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.time.Duration

private class CYLFoldPressSource : CYLMenuDataSource {
    override fun numberOfSectionsInMenu() = 1
    override fun menuNumberOfItemsInSection(section: Int) = 30
    override fun menuTitleForSection(section: Int) = "Section"
    override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = "Tag %02d".format(indexPath.item)
}

/** While held, the inline fold control shows what a tag of the same style shows: the pressed background and the ripple. */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34])
class CYLTagFoldCellPressTest {

    private fun idle(millis: Long) = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(millis))

    private fun descendants(view: View): List<View> =
        if (view is ViewGroup) (0 until view.childCount).flatMap { val child = view.getChildAt(it); listOf(child) + descendants(child) } else emptyList()

    private fun makeList(): CYLTagListView {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.usePlainSections()
        list.menuDataSource = CYLFoldPressSource()
        list.showsSectionHeaders = false
        list.defaultVisibleRows = 2
        list.foldControl = CYLMenuFoldControl.foldControlWithPosition(CYLMenuFoldControlPosition.TAIL, CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon)
        val style = CYLMenuStyle.defaultStyle()
        style.highlightedBackgroundColor = Color.BLUE
        style.rippleColor = Color.GREEN
        style.rippleAlpha = 1f
        style.rippleDuration = 10.0
        list.style = style
        activity.setContentView(FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT)) })
        list.reloadMenuData()
        idle(100)
        return list
    }

    /** Pressed state, background color and drawn ripple of `cell` while a finger rests on it. */
    private fun heldLook(cell: ViewGroup, button: CYLTagButton): Triple<Boolean, Int?, Int> {
        val downTime = SystemClock.uptimeMillis()
        val down = MotionEvent.obtain(downTime, downTime, MotionEvent.ACTION_DOWN, cell.width / 2f, cell.height / 2f, 0)
        cell.dispatchTouchEvent(down)
        down.recycle()
        // The ripple first: Robolectric ends an animator as soon as the looper runs on.
        val bitmap = Bitmap.createBitmap(cell.width, cell.height, Bitmap.Config.ARGB_8888)
        cell.draw(Canvas(bitmap))
        var green = 0
        for (x in 0 until bitmap.width) for (y in 0 until bitmap.height) {
            val pixel = bitmap.getPixel(x, y)
            if (Color.green(pixel) > Color.red(pixel) + 40) green++
        }
        // Past the tap timeout: in a scrolling list the pressed state waits for it.
        idle(300)
        val look = Triple(button.isHighlighted, button.itemBackgroundColor, green)
        val cancel = MotionEvent.obtain(downTime, SystemClock.uptimeMillis(), MotionEvent.ACTION_CANCEL, 0f, 0f, 0)
        cell.dispatchTouchEvent(cancel)
        cancel.recycle()
        idle(1500)
        return look
    }

    @Test
    fun aHeldTagShowsThePressedBackgroundAndTheRipple() {
        val cell = descendants(makeList()).filterIsInstance<CYLTagListCell>().first()
        val (highlighted, background, ripplePixels) = heldLook(cell, cell.button)
        assertTrue("pressed", highlighted)
        assertEquals(Color.BLUE, background)
        assertTrue("ripple pixels", ripplePixels > 0)
    }

    @Test
    fun aHeldFoldCellShowsThePressedBackground() {
        val cell = descendants(makeList()).filterIsInstance<CYLTagFoldCell>().single()
        val (highlighted, background, _) = heldLook(cell, cell.foldButton)
        assertTrue("pressed", highlighted)
        assertEquals(Color.BLUE, background)
    }

    @Test
    fun aHeldFoldCellShowsTheRipple() {
        val cell = descendants(makeList()).filterIsInstance<CYLTagFoldCell>().single()
        val (_, _, ripplePixels) = heldLook(cell, cell.foldButton)
        assertTrue("ripple pixels", ripplePixels > 0)
    }
}
