package com.cyl.classifymenu

import android.app.Activity
import android.graphics.Color
import android.graphics.drawable.BitmapDrawable
import android.view.View
import android.widget.FrameLayout
import android.widget.ImageView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertSame
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner

/**
 * PR #74 review, item 7: the still that stands in for an animated icon during a fling is kept under everything that changes
 * the picture (also the content mode and the resting frame), and a disabled tag's stand-in gets the disabled look, as its
 * animation view does.
 */
@RunWith(RobolectricTestRunner::class)
class CYLTagStillKeyTest {

    private val url = "file:///android_asset/animations/tab_home_animate.json"

    private fun button(): CYLTagButton = CYLTagButton(Robolectric.buildActivity(Activity::class.java).setup().get())

    @Test
    fun theContentModeAndTheRestingFrameArePartOfTheKey() {
        val fit = button()
        val fill = button()
        fill.style = CYLMenuStyle().apply { animationContentMode = ImageView.ScaleType.CENTER_CROP }
        assertNotEquals("another content mode, another still", fit.stillKey(url), fill.stillKey(url))

        val resting = button()
        resting.animationRestingProgress = 0.5f
        assertNotEquals("another resting frame, another still", fit.stillKey(url), resting.stillKey(url))

        assertEquals("the same look shares the still", fit.stillKey(url), button().stillKey(url))
    }

    /** A host that chooses the content mode of the tags inside, as the React Native and Flutter lists do. */
    private class FillHost(activity: Activity) : FrameLayout(activity), CYLTagAnimationContentModeProviding {
        override fun tagItemAnimationViewContentMode(): ImageView.ScaleType = ImageView.ScaleType.CENTER_CROP
    }

    private fun standIn(button: CYLTagButton): ImageView =
        (0 until button.childCount).map(button::getChildAt).last { it is ImageView && it.visibility == View.VISIBLE } as ImageView

    /**
     * A cell is bound, and its animation deferred, before it joins its list; the host's content mode is known only inside.
     * The still kept by an attached tag of the same look must be the one the deferred tag shows once it is attached.
     */
    @Test
    fun aTagDeferredBeforeItJoinsItsHostShowsTheStillKeptInsideTheHost() {
        CYLTagIconStills.reset()
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val host = FillHost(activity)
        activity.setContentView(host)
        val attached = CYLTagButton(activity)
        host.addView(attached)
        val drawn = View(activity).apply {
            setBackgroundColor(Color.BLUE)
            measure(View.MeasureSpec.makeMeasureSpec(40, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(40, View.MeasureSpec.EXACTLY))
            layout(0, 0, 40, 40)
        }
        assertEquals(CYLTagIconStills.Result.KEPT, CYLTagIconStills.take(drawn, attached.stillKey(url)))

        val deferred = CYLTagButton(activity)
        deferred.deferAnimation(url)
        assertNotEquals("outside the host the mode is the default", attached.stillKey(url), deferred.stillKey(url))
        host.addView(deferred)
        assertEquals("inside, the same look gives the same key", attached.stillKey(url), deferred.stillKey(url))
        val shown = (standIn(deferred).drawable as BitmapDrawable).bitmap
        assertSame("the stand-in shows the still kept inside the host", CYLTagIconStills.get(attached.stillKey(url)), shown)
        CYLTagIconStills.reset()
    }

    @Test
    fun theStandInOfADisabledTagHasTheDisabledLook() {
        val enabled = button()
        enabled.deferAnimation(url)
        assertEquals(1f, standIn(enabled).alpha, 0f)

        val disabled = button()
        disabled.isEnabled = false
        disabled.deferAnimation(url)
        assertEquals(0.4f, standIn(disabled).alpha, 0f)

        // Enabled again while the animation is still deferred: the stand-in follows.
        disabled.isEnabled = true
        assertEquals(1f, standIn(disabled).alpha, 0f)
    }

    private fun kept(activity: Activity, key: String) {
        val drawn = View(activity).apply {
            setBackgroundColor(Color.BLUE)
            measure(View.MeasureSpec.makeMeasureSpec(40, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(40, View.MeasureSpec.EXACTLY))
            layout(0, 0, 40, 40)
        }
        assertEquals(CYLTagIconStills.Result.KEPT, CYLTagIconStills.take(drawn, key))
    }

    /**
     * PR #74 second review: a tag with a static image and a deferred animation shows its own image, with nothing over it,
     * whether a still of that animation is kept or not (a still of a playing icon can be any frame); a tag without an
     * image shows the still.
     */
    @Test
    fun aDeferredTagWithItsOwnImageShowsItsImageWithOrWithoutAStill() {
        CYLTagIconStills.reset()
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val image = android.graphics.drawable.ColorDrawable(Color.RED)

        val first = CYLTagButton(activity)
        first.image = image
        first.deferAnimation(url)
        assertSame("no still yet: the tag's own image is the icon", image, first.imageView.drawable)
        assertEquals(View.VISIBLE, first.imageView.visibility)
        assertSame("and nothing is drawn over it", first.imageView, standIn(first))

        kept(activity, first.stillKey(url))
        val second = CYLTagButton(activity)
        second.image = image
        second.deferAnimation(url)
        assertSame("a still is kept, and the tag still shows its own image", image, second.imageView.drawable)
        assertEquals(View.VISIBLE, second.imageView.visibility)
        assertSame("with nothing over it", second.imageView, standIn(second))
        second.isSelected = true
        assertEquals(View.VISIBLE, second.imageView.visibility)
        assertSame(second.imageView, standIn(second))

        // A tag without an image: the still stands in.
        val plain = CYLTagButton(activity)
        kept(activity, plain.stillKey(url))
        plain.deferAnimation(url)
        assertSame("the still stands in", CYLTagIconStills.get(plain.stillKey(url)), (standIn(plain).drawable as BitmapDrawable).bitmap)
        // It gets an image while deferred (the cell is bound again): the image takes the still's place.
        plain.image = image
        assertSame(plain.imageView, standIn(plain))
        CYLTagIconStills.reset()
    }

    /** A list that chooses the content mode itself, as the React Native and Flutter wrappers' lists do. */
    private class FillList(activity: Activity) : CYLTagListView(activity) {
        override fun tagItemAnimationViewContentMode(): ImageView.ScaleType = ImageView.ScaleType.CENTER_CROP
    }

    /**
     * PR #74 second review: a button knows the host that binds it before it is inside it, so the animation view is made
     * with the host's mode the first time (it was made with the default mode and made again on attach).
     */
    @Test
    fun aTagBoundBeforeItJoinsItsListAlreadyHasTheListsMode() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = FillList(activity)
        val outside = CYLTagButton(activity)
        assertEquals(ImageView.ScaleType.FIT_CENTER, outside.tagItemAnimationViewContentMode())
        outside.animationContentModeHost = java.lang.ref.WeakReference(list)
        assertEquals(ImageView.ScaleType.CENTER_CROP, outside.tagItemAnimationViewContentMode())
        // A style's own value still comes first.
        outside.style = CYLMenuStyle().apply { animationContentMode = ImageView.ScaleType.FIT_XY }
        assertEquals(ImageView.ScaleType.FIT_XY, outside.tagItemAnimationViewContentMode())
    }
}
