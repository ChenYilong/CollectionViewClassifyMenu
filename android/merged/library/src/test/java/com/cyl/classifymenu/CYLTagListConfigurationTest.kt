package com.cyl.classifymenu

import android.graphics.Color
import android.net.Uri
import android.view.View
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.io.File

/**
 * The Android port of `CYLTagListView+CYLConfiguration`: the same dictionaries and files as on iOS.
 */
@RunWith(RobolectricTestRunner::class)
class CYLTagListConfigurationTest {

    private val context = ApplicationProvider.getApplicationContext<android.content.Context>()

    private fun laidOut(view: CYLTagListView, widthPx: Int = 1080): CYLTagListView {
        view.measure(View.MeasureSpec.makeMeasureSpec(widthPx, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED))
        view.layout(0, 0, view.measuredWidth, view.measuredHeight)
        return view
    }

    @Test
    fun styleReadsNumbersSizesInsetsColorsAndFonts() {
        val style = CYLMenuStyle.styleWithConfiguration(mapOf(
            CYLMenuStyleItemHeight to "36", CYLMenuStyleImageSize to 18, CYLMenuStyleSectionInsets to "{4, 8, 4, 8}",
            CYLMenuStyleBackgroundColor to "#FF0000", CYLMenuStyleHeaderFont to mapOf("size" to 20, "weight" to "bold"),
            CYLMenuStyleImagePlacement to "trailing", CYLMenuStyleLayoutCentered to "no",
            CYLMenuStyleSelected to mapOf(CYLTagAppearanceBackgroundColor to "#00FF00", CYLTagAppearanceCornerRadius to 9),
        ))
        assertEquals(36f, style.itemHeight)
        assertEquals(CYLSize(18f, 18f), style.imageSize)
        assertEquals(CYLEdgeInsets(4f, 8f, 4f, 8f), style.sectionInsets)
        assertEquals(Color.RED, style.backgroundColor)
        assertEquals(20f, style.headerFont.size)
        assertEquals(CYLTagImagePlacement.CYLTagImagePlacementTrailing, style.imagePlacement)
        assertEquals(false, style.layoutCentered)
        assertEquals(Color.GREEN, style.selectedAppearance.backgroundColor)
        assertEquals(9f, style.selectedAppearance.cornerRadius)
    }

    /** `#` and `?` forms of an animation source go through the engine's shared rules (CYLAnimatedItemSource), as on iOS. */
    @Test
    fun animationSourceTextSplitsOptionsAsTheEngineDoes() {
        val file = File(System.getProperty("java.io.tmpdir"), "icons.riv").absolutePath
        val texts = listOf("$file#artboard=USER&input=active", "$file?artboard=USER&input=active",
            "$file?artboard=USER#input=active&novalue", file)
        val items = texts.mapIndexed { index, text -> mapOf(CYLTagItemTitle to "t$index", CYLTagItemAnimation to text) }
        val list = CYLTagListView.tagListViewWithConfiguration(context, mapOf(
            CYLTagListViewSections to listOf(mapOf(CYLTagSectionItems to items))))
        val urls = texts.indices.map { list.menuDataSource!!.menuAnimationURLForItemAtIndexPath(CYLIndexPath(it, 0)) }
        assertEquals("artboard=USER&input=active", urls[0]?.fragment)
        assertEquals("artboard=USER&input=active", urls[1]?.fragment)
        assertEquals("artboard=USER&input=active", urls[2]?.fragment)
        assertNull(urls[3]?.fragment)
        // Without the leading "/": on Windows a rebuilt Uri puts one before the drive letter, Uri.fromFile does not.
        urls.forEach { assertEquals(file.removePrefix("/"), it?.path?.removePrefix("/")) }
    }

    /** With `allowsReordering` on, a list built from a configuration moves an item within its section. */
    @Test
    fun aConfigurationListMovesAnItemWithinItsSection() {
        val list = CYLTagListView.tagListViewWithConfiguration(context, mapOf(
            CYLTagListViewSections to listOf(
                mapOf(CYLTagSectionTitle to "A", CYLTagSectionItems to listOf("x", "y", "z")),
                mapOf(CYLTagSectionTitle to "B", CYLTagSectionItems to listOf("p")))))
        laidOut(list)
        list.allowsReordering = true
        // CYLIndexPath(item, section).
        list.moveItemAtIndexPath(CYLIndexPath(0, 0), CYLIndexPath(2, 0))
        fun titles(section: Int) = (0 until list.menuDataSource!!.menuNumberOfItemsInSection(section))
            .map { list.menuDataSource!!.menuTitleForItemAtIndexPath(CYLIndexPath(it, section)) }
        assertTrue(list.menuDataSource!!.supportsMovingItems())
        assertEquals(listOf("y", "z", "x"), titles(0))
        assertEquals(listOf("p"), titles(1))
    }

    @Test
    fun animationSpeedAndLoopsReachEveryTagWithoutReplacingTheStyle() {
        val list = CYLTagListView.tagListViewWithConfiguration(context, mapOf(
            CYLTagListViewSections to listOf(mapOf(CYLTagSectionTitle to "A", CYLTagSectionItems to listOf("One", "Two")))))
        list.measure(android.view.View.MeasureSpec.makeMeasureSpec(600, android.view.View.MeasureSpec.EXACTLY),
            android.view.View.MeasureSpec.makeMeasureSpec(400, android.view.View.MeasureSpec.EXACTLY))
        list.layout(0, 0, 600, 400)
        val style = list.style
        list.animationSpeed = 2.5f
        list.animationLoops = true
        val first = list.tagButtonAtIndexPath(CYLIndexPath(0, 0))!!
        val second = list.tagButtonAtIndexPath(CYLIndexPath(1, 0))!!
        assertEquals(2.5f, first.animationSpeed)
        assertEquals(true, second.animationLoops)
        assertEquals(style?.animationSpeed, list.style?.animationSpeed)
        list.playAllAnimations()
        list.animationLoops = false
        assertEquals(false, first.animationLoops)
    }

    @Test
    fun foldControlFromAPositionNameOrADictionary() {
        val bottom = CYLMenuFoldControl.foldControlWithConfiguration("footer")!!
        assertEquals(CYLMenuFoldControlPosition.FOOTER, bottom.position)
        assertEquals(CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon, bottom.content)
        val custom = CYLMenuFoldControl.foldControlWithConfiguration(mapOf(CYLMenuFoldControlKeyPosition to "headerLeft",
            CYLMenuFoldControlKeyTitle to "More", CYLMenuFoldControlKeyRotatesImage to false))!!
        assertEquals(CYLMenuFoldControlPosition.HEADER_LEADING, custom.position)
        assertEquals("More", custom.title)
        assertEquals(false, custom.rotatesImageWhenExpanded)
        assertNull(CYLMenuFoldControl.foldControlWithConfiguration(listOf(1)))
    }

    @Test
    fun titleAndIconAlwaysIsTheFourthContentAndTheOldAliasesKeepTheirMeaning() {
        fun content(name: String) = CYLMenuFoldControl.foldControlWithConfiguration(
            mapOf(CYLMenuFoldControlKeyPosition to "footer", CYLMenuFoldControlKeyContent to name))!!.content
        assertEquals(CYLMenuFoldControlContent.CYLMenuFoldControlContentTitleAndIcon, content("titleAndIconAlways"))
        assertEquals(CYLMenuFoldControlContent.CYLMenuFoldControlContentIconAndTitle, content("titleAndIcon"))
        assertEquals(CYLMenuFoldControlContent.CYLMenuFoldControlContentIconAndTitle, content("iconAndTitle"))
        assertEquals(CYLMenuFoldControlContent.CYLMenuFoldControlContentTitleAndIcon,
            CYLMenuFoldControl.foldControlWithConfiguration(mapOf(CYLMenuFoldControlKeyPosition to "footer", CYLMenuFoldControlKeyContent to 3))!!.content)
    }

    @Test
    fun theTailFoldControlDefaultsToTheChevronIconOnly() {
        // A fold control made with no content is the chevron icon only, on every platform; the title is opt-in.
        assertEquals(CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon, CYLMenuFoldControl().content)
        assertEquals(CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon,
            CYLMenuFoldControl.foldControlWithConfiguration("tail")!!.content)
        assertEquals(CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon,
            CYLMenuFoldControl.foldControlWithConfiguration(mapOf(CYLMenuFoldControlKeyPosition to "tail"))!!.content)
        // The header controls keep icon and title; an explicit content wins everywhere.
        assertEquals(CYLMenuFoldControlContent.CYLMenuFoldControlContentIconAndTitle,
            CYLMenuFoldControl.foldControlWithConfiguration(mapOf(CYLMenuFoldControlKeyPosition to "headerTrailing"))!!.content)
        assertEquals(CYLMenuFoldControlContent.CYLMenuFoldControlContentIconAndTitle,
            CYLMenuFoldControl.foldControlWithConfiguration(mapOf(CYLMenuFoldControlKeyPosition to "tail",
                CYLMenuFoldControlKeyContent to "iconAndTitle"))!!.content)
    }

    @Test
    fun animationURLCarriesSortedEncodedOptions() {
        val url = CYLMenuAnimationURLWithOptions(Uri.parse("file:///a/truck.riv"), mapOf("stateMachine" to "State Machine 1", "artboard" to "Truck"))
        assertEquals("artboard=Truck&stateMachine=State%20Machine%201", url!!.encodedFragment)
        assertNull(CYLMenuAnimationURLWithOptions(null, mapOf("a" to "b")))
    }

    @Test
    fun listAppliesSectionsSelectionAndFolding() {
        val list = CYLTagListView.tagListViewWithConfiguration(context, mapOf(
            CYLTagListViewSelectionMode to "multiple",
            CYLTagListViewFoldControl to "footer",
            CYLTagListViewDefaultVisibleRows to 1,
            CYLTagListViewTitle to "Filters",
            CYLTagListViewSections to listOf(
                mapOf(CYLTagSectionTitle to "Color", CYLTagSectionItems to listOf("Red", mapOf(CYLTagItemTitle to "Blue", CYLTagItemEnabled to false))),
                mapOf(CYLTagSectionTitle to "Size", CYLTagSectionItems to (1..30).map { "Size $it" },
                    CYLTagSectionStyle to mapOf(CYLMenuStyleItemHeight to 40)),
            ),
            CYLTagListViewSelectedItems to listOf("0-0", listOf(1, 2)),
        ))
        laidOut(list)
        assertEquals(CYLMenuSelectionMode.CYLMenuSelectionModeMultiple, list.selectionMode)
        assertEquals("Filters", list.title)
        assertNotNull(list.configurationDataSource)
        assertEquals(listOf(CYLIndexPath(0, 0), CYLIndexPath(2, 1)), list.selectedIndexPaths)
        assertEquals(listOf("Red", "Size 3"), list.selectedTitles)
        assertEquals(false, list.menuDataSource!!.menuItemIsEnabledAtIndexPath(CYLIndexPath(1, 0)))
        assertEquals(40f, list.menuDataSource!!.menuStyleForSection(1)!!.itemHeight)
        assertTrue(list.canFoldSection(1))
        assertTrue(list.numberOfVisibleItemsInSection(1) < 30)
        list.setExpanded(true, 1, false)
        assertEquals(30, list.numberOfVisibleItemsInSection(1))
        assertTrue(list.contentHeight > 0)
    }

    @Test
    fun tagsFromTitlesAndDictionaries() {
        val list = CYLTagListView.tagListViewWithConfiguration(context, mapOf(
            CYLTagListViewTags to listOf("One", mapOf(CYLTagItemTitle to "Two", CYLTagItemIdentifier to 7, CYLTagItemDeletable to true)),
        ))
        assertEquals(listOf("One", "Two"), list.tags.map { it.title })
        assertEquals(7, list.tags[1].identifier)
        assertTrue(list.tags[1].isDeletable)
    }

    @Test
    fun filesInJSONAndPropertyListFormat() {
        val folder = File(context.cacheDir, "config").apply { mkdirs() }
        val json = File(folder, "tags.json").apply { writeText("""{"title":"JSON","sections":[{"title":"A","items":["x","y"]}]}""") }
        val plist = File(folder, "tags.plist").apply {
            writeText("""<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>title</key><string>Plist</string>
                <key>defaultVisibleRows</key><integer>2</integer><key>scrollEnabled</key><false/>
                <key>tags</key><array><string>a</string><string>b</string></array></dict></plist>""")
        }
        val fromJSON = CYLTagListView.tagListViewWithConfigurationFile(context, json.absolutePath)
        assertEquals("JSON", fromJSON.title)
        assertEquals(2, fromJSON.menuDataSource!!.menuNumberOfItemsInSection(0))
        val fromPlist = CYLTagListView.tagListViewWithConfigurationFile(context, plist.absolutePath)
        assertEquals("Plist", fromPlist.title)
        assertEquals(2, fromPlist.defaultVisibleRows)
        assertEquals(false, fromPlist.isScrollEnabled)
        assertEquals(listOf("a", "b"), fromPlist.tags.map { it.title })
        try {
            CYLTagListView.configurationWithContentsOfFile(context, File(folder, "missing.json").absolutePath)
            fail("expected an error")
        } catch (e: CYLMenuConfigurationException) {
            assertEquals(CYLMenuConfigurationError.CYLMenuConfigurationErrorFileNotFound, e.error)
            assertEquals(CYLMenuConfigurationErrorDomain, e.domain)
        }
        val yaml = File(folder, "tags.yaml").apply { writeText("title: x") }
        try {
            CYLTagListView.configurationWithContentsOfFile(context, yaml.absolutePath)
            fail("expected an error")
        } catch (e: CYLMenuConfigurationException) {
            assertEquals(CYLMenuConfigurationError.CYLMenuConfigurationErrorUnsupportedFormat, e.error)
        }
    }
}
