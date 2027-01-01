package com.cyl.classifymenu.example.classify

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import java.io.File
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeFalse
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * The first-load copy of the bundled places database ([ClassifyPlacesDatabase.prepare]).
 */
@RunWith(RobolectricTestRunner::class)
class ClassifyPlacesDatabaseTest {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private val file: File = context.getDatabasePath(ClassifyPlacesDatabase.FILE_NAME)
    private val bundled = context.assets.open(ClassifyPlacesDatabase.FILE_NAME).use { it.readBytes() }

    @Before
    fun setUp() {
        assertTrue(!file.exists() || file.delete())
        ClassifyPlacesDatabase.prepared = false
    }

    @Test
    fun copiesTheBundledDatabaseWhenMissing() {
        ClassifyPlacesDatabase.prepare(context)

        assertArrayEquals(bundled, file.readBytes())
        assertFalse(File(file.path + ".tmp").exists())
    }

    @Test
    fun replacesADatabaseThatDiffers() {
        // A Windows JVM's File.renameTo does not replace an existing file; Android's does.
        assumeFalse(System.getProperty("os.name").orEmpty().startsWith("Windows"))
        file.parentFile?.mkdirs()
        file.writeText("old")

        ClassifyPlacesDatabase.prepare(context)

        assertArrayEquals(bundled, file.readBytes())
    }

    @Test
    fun leavesAnIdenticalDatabaseUntouched() {
        file.parentFile?.mkdirs()
        file.writeBytes(bundled)
        assertTrue(file.setLastModified(1_000_000L))

        ClassifyPlacesDatabase.prepare(context)

        assertEquals(1_000_000L, file.lastModified())
        assertFalse(File(file.path + ".tmp").exists())
    }

    @Test
    fun opensTheCopiedDatabase() {
        val database = ClassifyPlacesDatabase(context)

        assertTrue(database.countOfTable("places") > 0)
        database.close()
    }
}
