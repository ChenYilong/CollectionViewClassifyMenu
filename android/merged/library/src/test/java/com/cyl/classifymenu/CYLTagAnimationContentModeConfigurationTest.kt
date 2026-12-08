package com.cyl.classifymenu

import android.app.Activity
import android.widget.ImageView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner

/**
 * The configuration key `animationContentMode` (CYLMenuStyleAnimationContentMode) on Android, as iOS
 * `testConfigurationContentModeReachesTheListsTags`: the three names in any case set `CYLMenuStyle.animationContentMode` and so
 * the list's tags; an unknown name or a number leaves it unset (the host's method, the tab bar's, then aspect fit decide).
 */
@RunWith(RobolectricTestRunner::class)
class CYLTagAnimationContentModeConfigurationTest {

    private fun listWithStyle(style: Map<String, Any?>): CYLTagListView {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val sections = listOf(mapOf(CYLTagSectionTitle to "A", CYLTagSectionItems to listOf("One", "Two")))
        return CYLTagListView.tagListViewWithConfiguration(activity, mapOf(CYLTagListViewStyle to style, CYLTagListViewSections to sections))
    }

    @Test
    fun theThreeNamesInAnyCaseReachTheListsTags() {
        for ((name, mode) in listOf("aspectFit" to ImageView.ScaleType.FIT_CENTER, "AspectFill" to ImageView.ScaleType.CENTER_CROP,
                "scaletofill" to ImageView.ScaleType.FIT_XY)) {
            val list = listWithStyle(mapOf(CYLMenuStyleAnimationContentMode to name))
            assertEquals(name, mode, list.style!!.animationContentMode)
            assertEquals("$name: the list's tags follow its style", mode, list.tagItemAnimationViewContentMode())
        }
    }

    @Test
    fun anUnknownNameOrANumberLeavesItUnset() {
        for (value in listOf<Any>("center", "fill", 1, 2.0)) {
            val list = listWithStyle(mapOf(CYLMenuStyleAnimationContentMode to value))
            assertNull("$value", list.style!!.animationContentMode)
            assertEquals("$value: the default (no tab bar controller here)", CYLTagAnimationContentMode.defaultMode, list.tagItemAnimationViewContentMode())
        }
    }
}
