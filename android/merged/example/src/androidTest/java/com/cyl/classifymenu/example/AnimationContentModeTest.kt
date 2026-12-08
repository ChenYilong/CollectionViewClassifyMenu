package com.cyl.classifymenu.example

import android.content.Intent
import android.widget.ImageView
import androidx.test.platform.app.InstrumentationRegistry
import com.cyl.classifymenu.CYLTagButton
import com.cyl.tabbar.CYLTabBarController
import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * Owner, 2026-12-09 (issue #9 follow-up): a tag's animated icon takes its display mode from the activity's
 * `CYLTabBarController.tabBarItemAnimationViewContentMode()`. The library finds the controller by reflection, and a miss falls
 * back to FIT_CENTER without an error, so only a build that links the tab bar can show the override arrives.
 */
class AnimationContentModeTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()

    @Test
    fun tagsFollowTheTabBarControllersContentMode() {
        val intent = Intent(instrumentation.targetContext, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK).putExtra(MainActivity.STILL_EXTRA, true)
        // Not startActivitySync: it waits for an idle main thread, which the example's animated home tab never gives.
        val monitor = instrumentation.addMonitor(MainActivity::class.java.name, null, false)
        instrumentation.targetContext.startActivity(intent)
        val activity = monitor.waitForActivityWithTimeout(30_000) as MainActivity
        instrumentation.removeMonitor(monitor)
        try {
            instrumentation.runOnMainSync {
                // The example's own controller keeps the default implementation.
                assertEquals(ImageView.ScaleType.FIT_CENTER, CYLTagButton(activity).animationContentMode)
                // A newer controller of the same activity that overrides the API: its mode reaches the tags.
                object : CYLTabBarController(activity) {
                    override fun tabBarItemAnimationViewContentMode() = ImageView.ScaleType.CENTER_CROP
                }
                assertEquals(ImageView.ScaleType.CENTER_CROP, CYLTagButton(activity).animationContentMode)
            }
        } finally {
            instrumentation.runOnMainSync { activity.finish() }
        }
    }
}
