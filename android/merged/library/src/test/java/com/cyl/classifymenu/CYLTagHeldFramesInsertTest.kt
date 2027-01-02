package com.cyl.classifymenu

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * Level: the store `CYLTagHeldFrames` alone, with the same rule the list applies on an insert (`CYLTagListView.shiftSelection`
 * with `by = +1`). It does not go through the list view, whose Robolectric harness binds only the first flat tag's cell.
 */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h891dp-xxhdpi")
class CYLTagHeldFramesInsertTest {

    private fun key(item: Int, title: String) = CYLTagHeldFrames.Key(CYLIndexPath(item, 0), title, "file://$title")

    @Test
    fun aFrameSavedAfterTheInsertionPointFollowsItsTagOneIndexUp() {
        val frames = CYLTagHeldFrames()
        frames.put(key(1, "a"), CYLTagHeldFrame(0.2f, null))
        frames.put(key(3, "c"), CYLTagHeldFrame(0.6f, null))
        // An insert at position 2 (the list's shiftSelection(section 0, fromItem = 2, by = +1)).
        frames.remap { k -> if (k.indexPath.section == 0 && k.indexPath.item >= 2) k.copy(indexPath = CYLIndexPath(k.indexPath.item + 1, 0)) else k }
        assertEquals(0.2f, frames.take(key(1, "a"))!!.progress, 0.001f)
        assertNull("the tag after the insertion point is no longer at index 3", frames.take(key(3, "c")))
        assertEquals(0.6f, frames.take(key(4, "c"))!!.progress, 0.001f)
    }
}
