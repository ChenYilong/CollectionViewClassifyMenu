package com.cyl.classifymenu

import android.app.Activity
import android.widget.ImageView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner

/**
 * Owner, 2026-12-09: the display mode of a tag's animated icon follows CYLTabBarController's
 * tabBarItemAnimationViewContentMode() (default implementation: FIT_CENTER), and CVCM has the same kind of open API:
 * an injected value (`CYLMenuStyle.animationContentMode`) or a host subclass overriding `tagItemAnimationViewContentMode()`.
 */
@RunWith(RobolectricTestRunner::class)
class CYLTagAnimationContentModeTest {

    @Test
    fun animatedIconUsesTheDefaultContentModeWithoutATabBarController() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val button = CYLTagButton(activity)
        assertEquals(ImageView.ScaleType.FIT_CENTER, button.tagItemAnimationViewContentMode())
        assertTrue("the tag asks the engine through its own source", button.animationSource is CYLTagAnimationSource)
    }

    @Test
    fun anInjectedStyleValueDecides() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val button = CYLTagButton(activity)
        button.style = CYLMenuStyle().apply { animationContentMode = ImageView.ScaleType.CENTER }
        assertEquals(ImageView.ScaleType.CENTER, button.tagItemAnimationViewContentMode())
        assertEquals("copied with the style", ImageView.ScaleType.CENTER, button.style?.copy()?.animationContentMode)
    }

    @Test
    fun aHostSubclassDecidesForTheTagsInside() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = object : CYLTagListView(activity) {
            override fun tagItemAnimationViewContentMode() = ImageView.ScaleType.FIT_XY
        }
        val inside = CYLTagButton(activity)
        list.addView(inside)
        assertEquals(ImageView.ScaleType.FIT_XY, inside.tagItemAnimationViewContentMode())
        inside.style = CYLMenuStyle().apply { animationContentMode = ImageView.ScaleType.CENTER_CROP }
        assertEquals("the tag's own value (a section's style) before the host", ImageView.ScaleType.CENTER_CROP,
            inside.tagItemAnimationViewContentMode())

        val plain = CYLTagListView(activity)
        assertEquals("a plain list: the default", ImageView.ScaleType.FIT_CENTER, plain.tagItemAnimationViewContentMode())
        plain.style = CYLMenuStyle().apply { animationContentMode = ImageView.ScaleType.CENTER_CROP }
        assertEquals("a plain list: its injected style", ImageView.ScaleType.CENTER_CROP, plain.tagItemAnimationViewContentMode())
    }

    @Test
    fun theClassifyMenuFragmentIsTheHostOfItsTags() {
        val activity = Robolectric.buildActivity(androidx.fragment.app.FragmentActivity::class.java).setup().get()
        val container = android.widget.FrameLayout(activity).apply { id = android.view.View.generateViewId() }
        activity.setContentView(container)
        val menu = CYLFitXYMenu()
        menu.menuDataSource = object : CYLMenuDataSource {
            override fun numberOfSectionsInMenu() = 1
            override fun menuNumberOfItemsInSection(section: Int) = 3
            override fun menuTitleForSection(section: Int) = "Section"
            override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = "Tag ${indexPath.item}"
        }
        activity.supportFragmentManager.beginTransaction().add(container.id, menu).commitNow()
        container.measure(android.view.View.MeasureSpec.makeMeasureSpec(1080, android.view.View.MeasureSpec.EXACTLY),
            android.view.View.MeasureSpec.makeMeasureSpec(1920, android.view.View.MeasureSpec.EXACTLY))
        container.layout(0, 0, 1080, 1920)
        val tag = generateSequence(listOf<android.view.View>(menu.requireView())) { level ->
            level.flatMap { v -> (v as? android.view.ViewGroup)?.let { g -> (0 until g.childCount).map { g.getChildAt(it) } } ?: emptyList() }
                .ifEmpty { null }
        }.flatten().filterIsInstance<CYLTagButton>().firstOrNull()
        org.junit.Assert.assertNotNull("the menu made a tag", tag)
        assertEquals("found through the fragment", ImageView.ScaleType.FIT_XY, tag!!.tagItemAnimationViewContentMode())
        assertEquals("the names, as iOS", setOf("aspectfit", "aspectfill", "scaletofill"), CYLTagAnimationContentMode.names.keys)
    }
}

/** A classify menu that chooses the display mode of its tags' animated icons by overriding the open method. */
class CYLFitXYMenu : CYLClassifyMenuViewController() {
    override fun tagItemAnimationViewContentMode() = ImageView.ScaleType.FIT_XY
}
