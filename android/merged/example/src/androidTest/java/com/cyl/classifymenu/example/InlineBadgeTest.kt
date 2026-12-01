package com.cyl.classifymenu.example

import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.widget.FrameLayout
import androidx.test.platform.app.InstrumentationRegistry
import com.cyl.animateditem.CYLSize
import com.cyl.classifymenu.CYLIndexPath
import com.cyl.classifymenu.CYLMenuStyle
import com.cyl.classifymenu.CYLTagBackgroundStyle
import com.cyl.classifymenu.CYLTagBadgePlacement
import com.cyl.classifymenu.CYLTagListView
import com.cyl.classifymenu.applyConfiguration
import com.cyl.tabbar.CYLBadgeAttributeKey
import com.cyl.tabbar.CYLEdgeInsets
import com.cyl.tabbar.CYLFont
import com.cyl.tabbar.cylBadgeState
import com.cyl.tabbar.cylRefreshBadge
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File
import kotlin.math.abs
import kotlin.math.roundToInt

/**
 * `CYLTagBadgePlacement.CYLTagBadgePlacementInline` on a device, as the iOS "HOT" tag looks: a 30 x 18 dp badge in a
 * 36 dp tag of a two-column list, after the title, 9 dp above and below. It saves a screenshot of the system's
 * appearance (light or dark) to the app's external files folder as inline-badge-light.png or inline-badge-dark.png.
 */
class InlineBadgeTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()

    @Test
    fun theBadgeSitsInsideTheTagAfterTheTitle() {
        val intent = Intent(instrumentation.targetContext, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK).putExtra(MainActivity.STILL_EXTRA, true)
        val activity = instrumentation.startActivitySync(intent) as MainActivity
        val night = activity.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        val density = activity.resources.displayMetrics.density
        fun px(dp: Float) = (dp * density).roundToInt()
        var list: CYLTagListView? = null
        instrumentation.runOnMainSync {
            val root = FrameLayout(activity)
            val plate = android.view.View(activity).apply {
                background = GradientDrawable(GradientDrawable.Orientation.TL_BR,
                    if (night) intArrayOf(Color.parseColor("#00033F"), Color.parseColor("#005B6B"))
                    else intArrayOf(Color.parseColor("#A6FFE7"), Color.parseColor("#B8B9CA")))
            }
            root.addView(plate, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
            val tags = CYLTagListView(activity)
            tags.backdropSource = plate
            tags.style = CYLMenuStyle.gridStyleWithNumberOfItemsPerRow(2).apply {
                badgePlacement = CYLTagBadgePlacement.CYLTagBadgePlacementInline
                backgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
                backgroundColor = Color.TRANSPARENT
                for (appearance in listOf(normalAppearance, selectedAppearance)) {
                    appearance.font = com.cyl.classifymenu.CYLFont(17f, Typeface.create("sans-serif-medium", Typeface.NORMAL))
                    appearance.textColor = if (night) Color.WHITE else Color.BLACK
                    appearance.backgroundColor = if (night) 0x332F6BB0 else 0x33FFFFFF
                }
                itemHeight = 36f
                lineSpacing = 16f
            }
            root.addView(tags, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT).apply { topMargin = px(96f) })
            activity.setContentView(root)
            val hot = mapOf("title" to "Spring camping gear checklist", "badgeValue" to "HOT", "badgeAttributes" to mapOf(
                CYLBadgeAttributeKey.COLOR to Color.rgb(240, 61, 61), CYLBadgeAttributeKey.TEXT_COLOR to Color.WHITE,
                CYLBadgeAttributeKey.CONTENT_INSETS to CYLEdgeInsets(0f, 0f, 0f, 0f),
                CYLBadgeAttributeKey.MINIMUM_SIZE to CYLSize(30f, 18f)))
            val titles = listOf("Full guide: turn a balcony garden", "Pour-over coffee ratios", "Pomodoro technique",
                "Low-sugar bread recipe", "Weekend road trips")
            tags.applyConfiguration(mapOf("sections" to listOf(mapOf("items" to
                listOf(hot) + titles.map { mapOf("title" to it) }))))
            list = tags
        }
        try {
            settle()
            val problems = ArrayList<String>()
            instrumentation.runOnMainSync {
                // The iOS picture has about 3 pt corners and regular 10 pt text. CYLBadge's attributes have no corner
                // radius, and their "font" is a bold size, so both are set on the badge. For this screenshot only: it is not
                // advice for apps, as a corner radius set this way stays on a reused list cell.
                list!!.tagButtonAtIndexPath(CYLIndexPath(0, 0))!!.badgeAnchorView.apply {
                    cylBadgeState.cornerRadius = 3f
                    cylBadgeState.font = CYLFont(10f)
                    cylBadgeState.badge?.badgeFont = CYLFont(10f)
                    cylBadgeState.badge?.badgeCornerRadius = 3f
                    cylBadgeState.badge?.invalidate()
                    cylRefreshBadge()
                }
            }
            settle()
            instrumentation.runOnMainSync {
                val hot = list!!.tagButtonAtIndexPath(CYLIndexPath(0, 0))!!
                val plain = list!!.tagButtonAtIndexPath(CYLIndexPath(1, 0))!!
                val badge = hot.badgeAnchorView.cylBadgeState.badge!!
                val title = hot.titleLabel
                fun near(what: String, expected: Int, actual: Int) {
                    if (abs(expected - actual) > px(1f)) problems.add("$what: expected $expected px, got $actual px")
                }
                near("tag height", px(36f), hot.height)
                near("plain tag height", hot.height, plain.height)
                near("badge width", px(30f), badge.width)
                near("badge height", px(18f), badge.height)
                near("space above the badge", px(9f), badge.top)
                near("space below the badge", px(9f), hot.height - badge.bottom)
                near("gap after the title", px(6f), badge.left - title.right)
                near("the cut title leaves the badge as far from the end as the title is from the start", title.left,
                    hot.width - badge.right)
                if (title.layout.getEllipsisCount(0) == 0) problems.add("the long title is not cut")
            }
            val shot = instrumentation.uiAutomation.takeScreenshot()
            File(instrumentation.targetContext.getExternalFilesDir(null),
                "inline-badge-${if (night) "dark" else "light"}.png").outputStream().use { shot.compress(Bitmap.CompressFormat.PNG, 100, it) }
            assertEquals(emptyList<String>(), problems)
        } finally {
            instrumentation.runOnMainSync { activity.finish() }
        }
    }

    private fun settle() {
        instrumentation.waitForIdleSync()
        Thread.sleep(SETTLE_MILLIS)
        instrumentation.waitForIdleSync()
    }

    private companion object {
        const val SETTLE_MILLIS = 1500L
    }
}
