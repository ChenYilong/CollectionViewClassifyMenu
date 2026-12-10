package com.cyl.classifymenu

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Color
import android.view.View
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner

/**
 * Issue #9 (owner, 2026-12-10: "keep cached stills but side effect is the slower first pass"): the still cache keeps no
 * blank capture, and while a user scrolls it runs only cheap software captures; a view whose frame is copied (PAG's
 * `currentImage`) or read back from a TextureView waits for the idle fill after the scroll.
 */
@RunWith(RobolectricTestRunner::class)
class CYLTagIconStillsTest {

    /** A view that draws nothing into a canvas but hands its frame, as libpag's PAGImageView. */
    class FrameView(activity: Activity) : View(activity) {
        @Suppress("unused")
        fun getCurrentImage(): Bitmap = Bitmap.createBitmap(8, 8, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.RED) }
    }

    private lateinit var activity: Activity

    @Before
    fun setUp() {
        CYLTagIconStills.reset()
        activity = Robolectric.buildActivity(Activity::class.java).setup().get()
    }

    @After
    fun tearDown() = CYLTagIconStills.reset()

    private fun laidOut(view: View): View = view.apply {
        measure(View.MeasureSpec.makeMeasureSpec(40, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(40, View.MeasureSpec.EXACTLY))
        layout(0, 0, 40, 40)
    }

    @Test
    fun aBlankCaptureIsNotKeptADrawnOneIs() {
        val blank = laidOut(View(activity))
        assertEquals(CYLTagIconStills.Result.BLANK, CYLTagIconStills.take(blank, "blank"))
        assertFalse(CYLTagIconStills.contains("blank"))
        val drawn = laidOut(View(activity).apply { setBackgroundColor(Color.BLUE) })
        assertEquals(CYLTagIconStills.Result.KEPT, CYLTagIconStills.take(drawn, "drawn"))
        assertTrue(CYLTagIconStills.contains("drawn"))
        assertEquals(CYLTagIconStills.Result.ALREADY_KEPT, CYLTagIconStills.take(drawn, "drawn"))
    }

    @Test
    fun aCopiedFrameWaitsWhileTheUserScrolls() {
        val owner = Any()
        val frame = laidOut(FrameView(activity))
        CYLTagIconStills.scrollBegan(owner)
        assertEquals(CYLTagIconStills.Result.NOT_NOW, CYLTagIconStills.take(frame, "pag"))
        assertFalse(CYLTagIconStills.contains("pag"))
        // A software draw is cheap: it may run during the scroll.
        val drawn = laidOut(View(activity).apply { setBackgroundColor(Color.BLUE) })
        assertEquals(CYLTagIconStills.Result.KEPT, CYLTagIconStills.take(drawn, "lottie"))
        CYLTagIconStills.scrollEnded(owner)
        assertEquals(CYLTagIconStills.Result.KEPT, CYLTagIconStills.take(frame, "pag"))
        assertTrue(CYLTagIconStills.contains("pag"))
    }

    @Test
    fun lookUpsAreCountedByEngine() {
        val drawn = laidOut(View(activity).apply { setBackgroundColor(Color.BLUE) })
        CYLTagIconStills.take(drawn, "a.json|20x20|false|true|")
        assertTrue(CYLTagIconStills.get("a.json|20x20|false|true|") != null)
        assertTrue(CYLTagIconStills.get("b.pag|20x20|false|true|") == null)
        assertTrue(CYLTagIconStills.get("c.riv#artboard=bell|20x20|false|true|") == null)
        assertEquals(1, CYLTagIconStills.hits)
        assertEquals(2, CYLTagIconStills.misses)
        assertEquals("json=1/1 pag=0/1 riv=0/1", CYLTagIconStills.hitRateSummary())
    }
}
