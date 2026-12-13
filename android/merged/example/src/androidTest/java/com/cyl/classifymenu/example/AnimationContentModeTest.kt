package com.cyl.classifymenu.example

import android.content.Intent
import android.net.Uri
import android.widget.ImageView
import androidx.test.platform.app.InstrumentationRegistry
import com.cyl.classifymenu.CYLMenuStyle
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
                assertEquals(ImageView.ScaleType.FIT_CENTER, CYLTagButton(activity).tagItemAnimationViewContentMode())
                // A newer controller of the same activity that overrides the API: its mode reaches the tags.
                object : CYLTabBarController(activity) {
                    override fun tabBarItemAnimationViewContentMode() = ImageView.ScaleType.CENTER_CROP
                }
                assertEquals(ImageView.ScaleType.CENTER_CROP, CYLTagButton(activity).tagItemAnimationViewContentMode())
            }
            // The views really made with the mode, per engine: the tab bar's mode, then a value injected in the style.
            for (name in listOf("Lottie/tab_home_animate.json", "GIF/tab_star.gif", "SVGA/tab_home.svga")) {
                var button: CYLTagButton? = null
                instrumentation.runOnMainSync {
                    button = CYLTagButton(activity, name, null, Uri.parse("file:///android_asset/CYLMenuExample.bundle/Animations/$name"))
                }
                val made = checkNotNull(button)
                assertEquals("$name: the tab bar's mode", ImageView.ScaleType.CENTER_CROP, madeScaleType(made))
                instrumentation.runOnMainSync {
                    made.style = CYLMenuStyle().apply { animationContentMode = ImageView.ScaleType.CENTER }
                }
                assertEquals("$name: the injected mode", ImageView.ScaleType.CENTER, madeScaleType(made))
            }
        } finally {
            instrumentation.runOnMainSync { activity.finish() }
        }
    }

    /** The scale type of the button's animation view once the engine made it (it may load off the main thread). */
    private fun madeScaleType(button: CYLTagButton): ImageView.ScaleType? {
        var type: ImageView.ScaleType? = null
        val deadline = System.currentTimeMillis() + 5_000
        while (System.currentTimeMillis() < deadline) {
            instrumentation.runOnMainSync { type = button.animationView?.let { scaleTypeOf(it) } }
            if (type != null) return type
            Thread.sleep(100)
        }
        return type
    }

    /** An ImageView's scale type; a custom engine view (GIF) keeps the mode it was made with in a ScaleType field. */
    private fun scaleTypeOf(view: android.view.View): ImageView.ScaleType? {
        if (view is ImageView) return view.scaleType
        return view.javaClass.declaredFields.firstOrNull { it.type == ImageView.ScaleType::class.java }
            ?.apply { isAccessible = true }?.get(view) as? ImageView.ScaleType
    }
}
