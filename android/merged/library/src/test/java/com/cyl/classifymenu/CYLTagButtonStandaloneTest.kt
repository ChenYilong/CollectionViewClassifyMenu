package com.cyl.classifymenu

import com.cyl.animateditem.CYLAnimatedItemCornerRadiusCapsule
import com.cyl.tabbar.CYLBadgeAccessibilityDescription
import com.cyl.tabbar.cylBadge
import android.graphics.Bitmap
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.view.View
import android.view.accessibility.AccessibilityNodeInfo
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * `CYLTagButton` on its own, as the one icon + title + animated icon component (a search bar item, a placeholder's
 * icon): the icon above or below the title, the badge, the convenience constructors (iOS `CYLTagButtonTests`).
 */
@RunWith(RobolectricTestRunner::class)
class CYLTagButtonStandaloneTest {

    private val context = ApplicationProvider.getApplicationContext<android.content.Context>()

    private fun icon(): Drawable = BitmapDrawable(context.resources, Bitmap.createBitmap(28, 28, Bitmap.Config.ARGB_8888))

    private fun layOut(button: CYLTagButton, widthDp: Float, heightDp: Float) {
        val density = context.resources.displayMetrics.density
        val width = (widthDp * density).toInt()
        val height = (heightDp * density).toInt()
        button.measure(View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY))
        button.layout(0, 0, width, height)
    }

    /** The tag is the host of the engine's player: it never lets the view play on selection (the Android view defaults to false, iOS to true). */
    @Test
    fun theTagDrivesItsOwnPlaybackAndTheViewNeverPlaysOnSelection() {
        val button = CYLTagButton(context, "Tag", icon())
        assertEquals(false, button.drivesAnimationPlayback)
        val token = button.animationRestartToken
        button.isSelected = true
        assertEquals(false, button.drivesAnimationPlayback)
        assertEquals("selecting does not restart", token, button.animationRestartToken)
    }

    @Test
    fun theIconCanBeAboveOrBelowTheTitle() {
        assertEquals(2, CYLTagImagePlacement.CYLTagImagePlacementTop.ordinal)
        assertEquals(3, CYLTagImagePlacement.CYLTagImagePlacementBottom.ordinal)
        assertEquals("existing values keep their place", 1, CYLTagImagePlacement.CYLTagImagePlacementTrailing.ordinal)
        val style = CYLMenuStyle()
        style.imagePlacement = CYLTagImagePlacement.CYLTagImagePlacementTop
        style.imageSize = CYLSize(24f, 24f)
        style.imageTitleSpacing = 4f
        val insets = style.normalAppearance.contentInsets
        assertTrue("the icon slot and the spacing are part of the height",
            CYLTagButton.heightForStyle(style) >= 24f + 4f + insets.top + insets.bottom)
        val titleWidth = kotlin.math.ceil(CYLTagButton.textWidth("Messages", style.titleFontForState(CYLControlState.NORMAL)))
        assertEquals("the wider of the two, not their sum",
            kotlin.math.ceil(maxOf(titleWidth, 24f) + insets.left + insets.right),
            CYLTagButton.widthForTitle("Messages", CYLSize(24f, 24f), style), 1f)
        val button = CYLTagButton(context, "Messages", icon())
        button.style = style
        val height = CYLTagButton.heightForStyle(style)
        layOut(button, 120f, height)
        val density = context.resources.displayMetrics.density
        assertTrue("the title below the icon", button.titleLabel.top >= button.imageView.bottom)
        assertEquals("imageTitleSpacing between them", 4f, (button.titleLabel.top - button.imageView.bottom) / density, 1f)
        assertEquals("the icon is centered", 60f * density, (button.imageView.left + button.imageView.right) / 2f, density)

        style.imagePlacement = CYLTagImagePlacement.CYLTagImagePlacementBottom
        button.style = style
        layOut(button, 120f, height)
        assertTrue("the icon below the title", button.imageView.top >= button.titleLabel.bottom)
    }

    @Test
    fun iconOnlyAndTitleOnlyReserveNoSpacing() {
        val style = CYLMenuStyle()
        val insets = style.normalAppearance.contentInsets
        assertEquals(style.imageSize.width + insets.left + insets.right,
            CYLTagButton.widthForTitle(null, style.imageSize, style), 0.5f)
        style.imagePlacement = CYLTagImagePlacement.CYLTagImagePlacementTop
        assertEquals("a lone title has no icon slot", CYLTagButton.heightForTitle("Home", CYLSize.ZERO, CYLMenuStyle()),
            CYLTagButton.heightForTitle("Home", CYLSize.ZERO, style), 0.5f)
    }

    /** The badge's box in the button's pixels: CYLBadge draws it in the button's overlay, from the anchor's coordinates. */
    private fun badgeBox(button: CYLTagButton): android.graphics.Rect {
        val badge = button.badgeAnchorView.cylBadge!!
        return android.graphics.Rect(badge.left, badge.top, badge.right, badge.bottom)
    }

    private fun description(button: CYLTagButton): String {
        val info = AccessibilityNodeInfo.obtain()
        button.onInitializeAccessibilityNodeInfo(info)
        return info.contentDescription?.toString().orEmpty()
    }

    /** The badge is the base class's (`badgeValue`, drawn by CYLBadge on `badgeAnchorView`), as iOS `CYLTagButtonTests`. */
    @Test
    fun theBadgeIsDrawnByCYLBadgeOnTheIconsCornerAndNotCut() {
        val button = CYLTagButton(context, "Messages", icon())
        layOut(button, 160f, 40f)
        assertNull(button.badgeValue)
        assertEquals(false, button.isShowingBadge)

        for (value in listOf("", "99+")) {
            button.badgeValue = value
            layOut(button, 160f, 40f)
            assertEquals(true, button.isShowingBadge)
            val anchor = button.badgeAnchorView
            assertEquals("the anchor is the icon", listOf(button.imageView.left, button.imageView.top, button.imageView.right, button.imageView.bottom),
                listOf(anchor.left, anchor.top, anchor.right, anchor.bottom))
            val box = badgeBox(button)
            assertTrue("it has a size: $box", box.width() > 0 && box.height() > 0)
            assertTrue("on the icon's trailing top corner: $box", box.contains(anchor.right, anchor.top + 1))
            assertTrue("inside the tag, which clips to its outline: $box in ${button.width}x${button.height}",
                box.left >= 0 && box.top >= 0 && box.right <= button.width && box.bottom <= button.height)
            assertTrue("the title starts after it: ${button.titleLabel.left} >= ${box.right}", button.titleLabel.left >= box.right)
            assertEquals("Messages, " + CYLBadgeAccessibilityDescription(context, value), description(button))
        }

        button.badgeValue = null
        layOut(button, 160f, 40f)
        assertEquals(false, button.isShowingBadge)
    }

    @Test
    fun aTagIsWiderForItsBadgeAndATitleOnlyTagAnchorsItOnTheTitle() {
        fun width(button: CYLTagButton): Int {
            button.measure(View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED), View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED))
            return button.measuredWidth
        }
        for (image in listOf(icon(), null)) {
            val button = CYLTagButton(context, "Messages", image)
            val without = width(button)
            button.badgeValue = "99+"
            assertTrue("room for the badge, icon=${image != null}: ${width(button)} > $without", width(button) > without)
            layOut(button, width(button) / context.resources.displayMetrics.density, 40f)
            // On the icon's corner; without an icon the whole badge sits after the title, so it covers no character.
            if (image != null) assertEquals(button.imageView.right, button.badgeAnchorView.right)
            else assertTrue("after the title: ${badgeBox(button)}", badgeBox(button).left >= button.titleLabel.right - 1)
            assertTrue(badgeBox(button).right <= button.width && badgeBox(button).top >= 0)
        }
    }

    /** The Android tag button does not mirror its content right to left: the badge stays on the corner it keeps room at. */
    @Test
    fun rightToLeftTheBadgeStaysInItsRoomAndIsNotCut() {
        // The direction resolves only in a window of an app that supports right-to-left.
        val activity = org.robolectric.Robolectric.buildActivity(android.app.Activity::class.java).setup().get()
        activity.applicationInfo.flags = activity.applicationInfo.flags or android.content.pm.ApplicationInfo.FLAG_SUPPORTS_RTL
        val button = CYLTagButton(activity, "Messages", icon())
        button.badgeValue = "99+"
        button.layoutDirection = View.LAYOUT_DIRECTION_RTL
        activity.setContentView(button)
        org.robolectric.Shadows.shadowOf(android.os.Looper.getMainLooper()).idle()
        layOut(button, 160f, 40f)
        assertEquals(View.LAYOUT_DIRECTION_RTL, button.layoutDirection)
        val box = badgeBox(button)
        assertTrue("on the icon's right top corner: $box, icon to ${button.imageView.right}", box.contains(button.imageView.right, button.imageView.top + 1))
        assertTrue("not over the title: $box before ${button.titleLabel.left}", box.right <= button.titleLabel.left)
        assertTrue("inside the tag: $box", box.left >= 0 && box.top >= 0 && box.right <= button.width)
    }

    @Test
    fun theConvenienceConstructorsMakeAStandaloneTag() {
        val uri = android.net.Uri.parse("file:///no/such/file.json")
        val button = CYLTagButton(context, "Home", icon(), uri)
        assertEquals("Home", button.title)
        assertEquals(uri.toString(), button.animationURL)
        assertNull("a missing file shows the image", button.animationView)
        button.measure(View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED), View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED))
        assertTrue("it measures itself", button.measuredWidth > 0 && button.measuredHeight > 0)
        assertTrue(button.isClickable)
    }

    /**
     * The display priority of CYLAnimatedItemView, inherited (https://github.com/ChenYilong/CYLTabBarController/blob/feat/cross-platform-components/docs/Animated-Item.md):
     * a file whose library is not in the app (the core adds none: no Lottie here) shows the static image, with the
     * layout of the image alone, and the playback methods do nothing.
     */
    @Test
    fun withoutTheLibraryTheStaticImageShowsAndPlaybackDoesNothing() {
        val file = java.io.File.createTempFile("cyl-tag", ".json").apply { writeText("{\"v\":\"5.7.0\",\"layers\":[]}") }
        val image = icon()
        val animated = CYLTagButton(context, "Home", image, android.net.Uri.fromFile(file))
        val plain = CYLTagButton(context, "Home", image)
        layOut(animated, 120f, 40f)
        layOut(plain, 120f, 40f)
        assertNull("no Lottie in the core: no animation view", animated.animationView)
        assertSame("the static image, not the placeholder", image, animated.imageView.drawable)
        assertEquals("the layout of the image alone", plain.imageView.left, animated.imageView.left)
        assertEquals(plain.titleLabel.left, animated.titleLabel.left)
        animated.playAnimation()
        animated.restartAnimation()
        animated.stopAnimation()
        animated.showAnimationLastFrame()
        assertEquals("the file is kept, so it plays once the library is added", android.net.Uri.fromFile(file).toString(), animated.animationURL)
        file.delete()
    }

    @Test
    fun anAnimationThatCannotPlayShowsThePlaceholderOnlyWithoutAStaticImage() {
        val missing = android.net.Uri.parse("file:///no/such/file.json")
        val image = icon()
        val withImage = CYLTagButton(context, "Home", image, missing)
        assertSame("a static image wins over the placeholder", image, withImage.imageView.drawable)
        val withoutImage = CYLTagButton(context, "Home", null, missing)
        if (com.cyl.animateditem.CYLAnimatedItemView.defaultPlaceholderImage(context) != null) {
            assertNotNull("no static image: the component's placeholder", withoutImage.imageView.drawable)
        }
        val textOnly = CYLTagButton(context, "Home", null)
        layOut(textOnly, 120f, 40f)
        assertNull("a title without an icon never shows a placeholder", textOnly.imageView.drawable)
    }

    @Test
    fun theDeleteIndicatorIsTheAccessoryWithItsOwnTap() {
        val button = CYLTagButton(context, "Home", icon())
        var tapped = 0
        button.gestureListener = object : com.cyl.animateditem.CYLAnimatedItemGestureListener {
            override fun onAccessoryTapped(item: com.cyl.animateditem.CYLAnimatedItemView) { tapped += 1 }
        }
        button.showsDeleteIndicator = true
        layOut(button, 140f, 40f)
        assertSame(button.deleteIndicatorLabel, button.accessoryView)
        assertEquals(View.VISIBLE, button.deleteIndicatorLabel.visibility)
        button.deleteIndicatorLabel.performClick()
        assertEquals(1, tapped)
        button.showsDeleteIndicator = false
        assertEquals(View.GONE, button.deleteIndicatorLabel.visibility)
    }

    // MARK: Tag background style (Liquid Glass) and minimumTagSize

    @org.junit.After
    fun resetLiquidGlass() {
        com.cyl.animateditem.CYLAnimatedItemView.liquidGlassActiveOverride = null
    }

    @Test
    fun theBackgroundStyleAndTheMinimumTagSizeAreReadFromTheConfiguration() {
        fun style(values: Map<String, Any?>) = CYLMenuStyle.styleWithConfiguration(values)
        assertEquals(CYLTagBackgroundStyle.CYLTagBackgroundStyleFlat, style(emptyMap()).backgroundStyle)
        assertEquals(CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass, style(mapOf(CYLMenuStyleBackgroundStyle to "liquidGlass")).backgroundStyle)
        assertEquals(CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass, style(mapOf(CYLMenuStyleBackgroundStyle to "LiquidGlass")).backgroundStyle)
        assertEquals(CYLTagBackgroundStyle.CYLTagBackgroundStyleFlat, style(mapOf(CYLMenuStyleBackgroundStyle to "frosted")).backgroundStyle)
        assertEquals(CYLSize(69f, 29f), style(mapOf(CYLMenuStyleMinimumTagSize to "{69, 29}")).minimumTagSize)
        assertEquals(CYLSize.ZERO, style(emptyMap()).minimumTagSize)
        val source = CYLMenuStyle()
        source.backgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
        source.minimumTagSize = CYLSize(69f, 29f)
        val copy = source.copy()
        assertEquals(CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass, copy.backgroundStyle)
        assertEquals(CYLSize(69f, 29f), copy.minimumTagSize)
    }

    @Test
    fun liquidGlassIsDrawnOnlyWhereTheDeviceDrawsIt() {
        val style = CYLMenuStyle()
        style.backgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
        com.cyl.animateditem.CYLAnimatedItemView.liquidGlassActiveOverride = false
        assertEquals(CYLTagBackgroundStyle.CYLTagBackgroundStyleFlat, style.resolvedBackgroundStyle)
        val flat = CYLTagButton(context, "Tag", icon())
        flat.style = style
        flat.layout(0, 0, 300, 100)
        assertEquals("flat: no glass layer", null, flat.liquidGlassView)

        com.cyl.animateditem.CYLAnimatedItemView.liquidGlassActiveOverride = true
        assertEquals(CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass, style.resolvedBackgroundStyle)
        val glass = CYLTagButton(context, "Tag", icon())
        glass.layout(0, 0, 300, 100)
        glass.style = style
        assertTrue("CYLAnimatedItemView draws the glass layer", glass.liquidGlassView != null)
    }

    @Test
    fun theDefaultRadiusIsTheCapsuleConstantInEveryStyleAndASetRadiusCustomizesIt() {
        com.cyl.animateditem.CYLAnimatedItemView.liquidGlassActiveOverride = true
        assertEquals(CYLAnimatedItemCornerRadiusCapsule, CYLMenuStyle().normalAppearance.cornerRadius)
        for (background in CYLTagBackgroundStyle.values()) {
            val style = CYLMenuStyle()
            style.backgroundStyle = background
            val tag = CYLTagButton(context, "Tag", icon())
            tag.style = style
            tag.layout(0, 0, 300, 100)
            assertEquals("$background: the default is the capsule constant", CYLAnimatedItemCornerRadiusCapsule, tag.itemCornerRadius)
            // A new style object: assigning the same instance again does not re-apply it.
            val customized = style.copy()
            customized.normalAppearance.cornerRadius = 6f
            tag.style = customized
            tag.layout(0, 0, 300, 100)
            assertEquals(6f, tag.itemCornerRadius)
            val square = customized.copy()
            square.normalAppearance.cornerRadius = 0f
            tag.style = square
            tag.layout(0, 0, 300, 100)
            assertEquals("0 is square", 0f, tag.itemCornerRadius)
        }
    }

    @Test
    fun aMinimumTagSizeGrowsATagThatIsSmaller() {
        val style = CYLMenuStyle()
        val plainWidth = CYLTagButton.widthForTitle("A", CYLSize.ZERO, style)
        val plainHeight = CYLTagButton.heightForTitle("A", CYLSize.ZERO, style)
        assertTrue(plainWidth < 69f)
        style.minimumTagSize = CYLSize(69f, plainHeight + 10f)
        assertEquals(69f, CYLTagButton.widthForTitle("A", CYLSize.ZERO, style))
        assertEquals(plainHeight + 10f, CYLTagButton.heightForTitle("A", CYLSize.ZERO, style))
        assertTrue("a larger tag is not shrunk", CYLTagButton.widthForTitle("wide ".repeat(20), CYLSize.ZERO, style) > 69f)
    }
}
