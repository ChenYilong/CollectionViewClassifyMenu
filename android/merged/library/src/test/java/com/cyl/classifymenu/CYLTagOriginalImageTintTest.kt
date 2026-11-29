package com.cyl.classifymenu

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/** An icon that keeps its own colors stays unfiltered although the component tints one-color static images itself. */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34], qualifiers = "night")
class CYLTagOriginalImageTintTest {

    private val context = ApplicationProvider.getApplicationContext<android.content.Context>()

    private fun oneColor(): Bitmap = Bitmap.createBitmap(24, 24, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.RED) }

    private fun assertKeepsColors(make: () -> Drawable) {
        val style = CYLMenuStyle()
        style.normalAppearance.textColor = Color.rgb(0x3C, 0x3C, 0x43)
        val button = CYLTagButton(context, "Tag", null)
        button.layout(0, 0, 300, 100)
        button.style = style
        button.image = make()
        assertNull("after setting the image", button.imageView.colorFilter)
        // The same tag takes another image: the component re-applies its icon color on every image change.
        button.image = make()
        assertNull("after changing the image", button.imageView.colorFilter)
        button.isEnabled = false
        assertNull("disabled", button.imageView.colorFilter)
        button.isEnabled = true
        button.dispatchConfigurationChanged(context.resources.configuration)
        assertNull("after a configuration change", button.imageView.colorFilter)
    }

    @Test
    fun anOriginalImageKeepsItsColors() = assertKeepsColors { CYLOriginalImageDrawable(BitmapDrawable(context.resources, oneColor())) }

    @Test
    fun aBadgeImageKeepsItsColors() = assertKeepsColors { CYLBadgeDrawable(context.resources, oneColor(), null) }
}
