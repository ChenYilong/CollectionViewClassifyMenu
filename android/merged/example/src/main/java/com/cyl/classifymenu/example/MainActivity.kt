package com.cyl.classifymenu.example

import android.content.Context
import android.content.res.Configuration
import android.os.Bundle
import android.util.Log
import android.view.Gravity
import androidx.appcompat.app.ActionBar
import androidx.appcompat.widget.SwitchCompat
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import com.cyl.classifymenu.example.classify.ClassifyMainFragment
import com.cyl.classifymenu.example.classify.ClassifyPlacesDatabase
import com.cyl.classifymenu.example.classify.FilterDemoFragment
import com.cyl.classifymenu.example.tageditor.TagEditorFragment
import com.cyl.classifymenu.example.licrafter.LicrafterTagEditFragment
import com.cyl.classifymenu.example.licrafter.LicrafterTagGroupFragment
import com.cyl.tabbar.CYLTabBarConfiguration
import com.cyl.tabbar.CYLTabBarController
import com.cyl.tabbar.CYLTabBarPageRegistry
import com.cyl.tabbar.CYLTabBarScrollMode
import kotlin.concurrent.thread

/**
 * The example: a CYLTabBarController built from the configuration file `cyl_merged_tabbar.json` (assets), one tab per
 * example, the pages registered by page ID, and a raised plus button (its top above the tab bar) whose page (`plus`)
 * is the TagViewGroup editor. The iOS demo app's two features have a tab each: Classify (the single-choice classify
 * menu) and Filter (the multiple-choice filter), both linked to the local SQLite data.
 */
class MainActivity : AppCompatActivity() {

    var tabBarController: CYLTabBarController? = null
        private set

    override fun onCreate(savedInstanceState: Bundle?) {
        // The manifest starts with LaunchTheme (the launch artwork); the pages use the app theme.
        setTheme(R.style.AppTheme)
        super.onCreate(savedInstanceState)
        CYLExampleColors.night = (resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
            Configuration.UI_MODE_NIGHT_YES
        // Copies the places database off the main thread, before a screen needs it. A failure is only logged here: the
        // screen that opens the database tries again and reports it.
        val appContext = applicationContext
        thread(name = "cyl-places-copy") {
            runCatching { ClassifyPlacesDatabase.prepare(appContext) }
                .onFailure { Log.w("ClassifyDemo", "Cannot prepare the places database.", it) }
        }
        registerPages()
        val controller = CYLTabBarController.tabBarControllerWithConfigurationFile(this, CONFIGURATION_FILE)
        tabBarController = controller
        // One tab per example (more than fit side by side on a phone): the tabs scroll (Android only). The
        // configuration file also sets CYLTabBarControllerShowsAllTabs, so every tab stays in the bar, never under "More".
        controller.tabBar.cyl_scrollMode = CYLTabBarScrollMode.Scrollable
        controller.tabBarStyleType = CYLExampleLook.tabBarStyleType
        // Behind every page, and part of what the Liquid Glass tab bar samples.
        controller.pagesContainer.background =
            CYLExampleBackdrop(this, moves = !intent.getBooleanExtra(STILL_EXTRA, false))
        setContentView(controller.view)
        // Lists appear later (a tab's first selection, a pushed screen): style them as they are laid out.
        controller.view.viewTreeObserver.addOnGlobalLayoutListener { CYLExampleLook.styleTagLists(controller.view) }
        addGlassSwitch(controller)
    }

    /** The example's one switch, at the end of the action bar. */
    private fun addGlassSwitch(controller: CYLTabBarController) {
        val bar = supportActionBar ?: return
        val toggle = SwitchCompat(bar.themedContext).apply {
            id = R.id.glass_switch
            text = getString(R.string.liquid_glass)
            switchPadding = (8 * resources.displayMetrics.density).toInt()
            setPadding(0, 0, (12 * resources.displayMetrics.density).toInt(), 0)
            isChecked = CYLExampleLook.glass
            setOnCheckedChangeListener { _, checked ->
                CYLExampleLook.glass = checked
                controller.tabBarStyleType = CYLExampleLook.tabBarStyleType
                CYLExampleLook.styleTagLists(controller.view)
            }
        }
        bar.setCustomView(toggle, ActionBar.LayoutParams(ActionBar.LayoutParams.WRAP_CONTENT, ActionBar.LayoutParams.MATCH_PARENT, Gravity.END))
        bar.setDisplayShowCustomEnabled(true)
    }

    companion object {
        const val CONFIGURATION_FILE = "cyl_merged_tabbar.json"
        /** A launch extra for screenshot and test runs: the waves hold still. */
        const val STILL_EXTRA = "cylStill"
        private var registered = false

        /** The "system:…" image names of the configuration file -> drawables. */
        private val icons = mapOf(
            "tag" to R.drawable.ic_tab_tag,
            "square.grid.2x2" to R.drawable.ic_tab_grid,
            "photo" to R.drawable.ic_tab_photo,
            "info.circle" to R.drawable.ic_tab_info,
            "list.bullet.rectangle" to R.drawable.ic_tab_classify,
            "line.3.horizontal.decrease.circle" to R.drawable.ic_tab_filter,
            "tag.square" to R.drawable.ic_tab_tags,
            "tag.circle" to R.drawable.ic_tab_editor,
            "cart" to R.drawable.ic_tab_menu,
            "plus.circle.fill" to R.drawable.ic_plus_raised,
        )

        @Synchronized
        fun registerPages() {
            if (registered) return
            registered = true
            CYLTabBarConfiguration.imageResolver = CYLTabBarConfiguration.CYLTabBarImageResolver { context: Context, name: String ->
                val symbol = name.removePrefix("system:")
                icons[symbol]?.let { ContextCompat.getDrawable(context, it) }
            }
            val pages = CYLTabBarPageRegistry.sharedRegistry
            pages.registerPageProvider({ _, _ -> LicrafterTagGroupFragment() }, "licrafter")
            pages.registerPageProvider({ _, _ -> AboutFragment() }, "about")
            pages.registerPageProvider({ _, _ -> ClassifyMainFragment() }, "classify")
            pages.registerPageProvider({ _, _ -> FilterDemoFragment() }, "filter")
            pages.registerPageProvider({ _, _ -> TagEditorFragment() }, "editor")
            pages.registerPageProvider({ _, _ -> com.cyl.classifymenu.example.menu.MenuFragment() }, "menu")
            pages.registerPageProvider({ _, _ -> LicrafterTagEditFragment() }, "plus")
        }
    }
}
