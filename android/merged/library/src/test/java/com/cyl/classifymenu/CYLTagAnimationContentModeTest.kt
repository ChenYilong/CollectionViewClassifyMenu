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
 * Owner, 2026-12-09: the display mode of a tag's animated icon is CYLTabBarController's tabBarItemAnimationViewContentMode()
 * (default implementation: FIT_CENTER). Without a tab bar controller in the activity, the default.
 */
@RunWith(RobolectricTestRunner::class)
class CYLTagAnimationContentModeTest {

    @Test
    fun animatedIconUsesTheDefaultContentModeWithoutATabBarController() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val button = CYLTagButton(activity)
        assertEquals(ImageView.ScaleType.FIT_CENTER, button.animationContentMode)
        assertTrue("the tag asks the engine through its own source", button.animationSource is CYLTagAnimationSource)
    }
}
