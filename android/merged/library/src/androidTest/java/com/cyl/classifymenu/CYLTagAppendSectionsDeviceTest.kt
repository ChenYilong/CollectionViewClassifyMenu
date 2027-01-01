package com.cyl.classifymenu

import android.util.Log
import android.view.View
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** On a device: `appendSections` gives the size of configuring all sections at once, and logs what each costs. */
class CYLTagAppendSectionsDeviceTest {

    private fun sections(range: IntRange): List<Map<String, Any?>> = range.map { section ->
        mapOf(CYLTagSectionTitle to "Section $section", CYLTagSectionItems to (0 until 12).map { "Tag $section $it" })
    }

    private fun lay(list: CYLTagListView) {
        list.measure(View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED))
        list.layout(0, 0, list.measuredWidth, list.measuredHeight)
    }

    @Test
    fun appendedSectionsMatchConfiguringThemAllAtOnce() {
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        instrumentation.runOnMainSync {
            val context = instrumentation.targetContext
            fun list(count: Int) = CYLTagListView(context).also {
                it.applyConfiguration(mapOf(CYLTagListViewSections to sections(0 until count)))
                lay(it)
            }
            fun timed(block: () -> Unit): Double {
                val start = System.nanoTime()
                block()
                return (System.nanoTime() - start) / 1e6
            }
            list(5) // warm up
            val all = ArrayList<Double>()
            val first = ArrayList<Double>()
            val append = ArrayList<Double>()
            var appendedHeight = 0
            var wholeHeight = 0
            repeat(5) {
                lateinit var whole: CYLTagListView
                lateinit var paged: CYLTagListView
                all.add(timed { whole = list(40) })
                first.add(timed { paged = list(5) })
                append.add(timed {
                    assertTrue(paged.appendSections(sections(5 until 10)))
                    lay(paged)
                })
                for (from in 10 until 40 step 5) paged.appendSections(sections(from until from + 5))
                lay(paged)
                appendedHeight = paged.measuredHeight
                wholeHeight = whole.measuredHeight
            }
            assertTrue(wholeHeight > 0)
            assertEquals(wholeHeight, appendedHeight)
            assertFalse(CYLTagListView(context).appendSections(sections(0 until 1)))
            fun median(values: List<Double>) = values.sorted()[values.size / 2]
            Log.i("CYLTiming", "40 sections %.1f ms, 5 sections %.1f ms, append 5 to 5 %.1f ms".format(median(all), median(first), median(append)))
        }
    }
}
