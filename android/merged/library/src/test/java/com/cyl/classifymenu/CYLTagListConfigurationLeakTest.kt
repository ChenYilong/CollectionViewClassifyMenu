package com.cyl.classifymenu

import android.app.Activity
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import java.lang.ref.WeakReference

/**
 * Issue #9: a list made from a configuration with sections is freed once nothing else holds it. Three static maps kept every
 * list alive, each through a value that referred back to its key: the configuration data source (`owner`), the scroll pause
 * registry (`scrollView`) and the scroll pause callbacks in CYLDeallocBlockExecutor's registries. The many-animations example
 * leaked a whole list, its cells and their animations, at each reload.
 */
@RunWith(RobolectricTestRunner::class)
class CYLTagListConfigurationLeakTest {

    private fun makeList(activity: Activity): WeakReference<CYLTagListView> {
        val sections = listOf(mapOf(CYLTagSectionTitle to "A", CYLTagSectionItems to listOf("One", "Two")))
        val list = CYLTagListView.tagListViewWithConfiguration(activity, mapOf(CYLTagListViewSections to sections))
        assertSame("the list keeps its configuration data source", list.menuDataSource, list.configurationDataSource)
        return WeakReference(list)
    }

    @Test
    fun aListMadeFromAConfigurationIsFreed() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = makeList(activity)
        for (attempt in 0 until 10) {
            if (list.get() == null) break
            System.gc()
            Thread.sleep(20)
        }
        assertNull("the list was freed", list.get())
    }
}
