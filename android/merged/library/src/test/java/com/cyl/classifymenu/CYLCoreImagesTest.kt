package com.cyl.classifymenu

import android.content.res.Resources
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.GraphicsMode
import kotlin.math.roundToInt

/**
 * The core ships the iOS core's images (docs/instructions/resources.md; `scripts/sync-core-images.py --check` compares the
 * bytes): every name the iOS core looks up, at the iOS size in points.
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLCoreImagesTest {

    @Test
    fun everyCoreImageLoadsAtItsIosSize() {
        val points = mapOf("cyl_fold_chevron" to 16, "cyl_more" to 22, "cyl_tag_plus" to 16, "cyl_trash" to 20,
            "home_btn_more_normal" to 0, "home_btn_more_selected" to 0, "tag_btn_background_highlighted" to 0, "home_btn_shrink" to 0)
        for ((name, side) in points) {
            val image = CYLMenuImage(name)
            assertNotNull(name, image)
            if (side > 0) {
                assertEquals(name, side, (image!!.intrinsicWidth / Resources.getSystem().displayMetrics.density).roundToInt())
            }
        }
    }
}
