package com.cyl.classifymenu.example.menu

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import android.graphics.Color
import android.graphics.Typeface
import android.os.Build
import android.os.Bundle
import android.os.Debug
import android.os.SystemClock
import android.util.Log
import android.util.TypedValue
import android.view.Choreographer
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.fragment.app.FragmentActivity
import com.cyl.classifymenu.CYLClassifyMenuViewController
import com.cyl.classifymenu.CYLCollectionViewCell
import com.cyl.classifymenu.CYLIndexPath
import com.cyl.classifymenu.CYLMenuDataSource
import kotlin.math.max

/**
 * Issue #9 (标签太多的时候卡顿): the classify menu with many tags, and its numbers. The same screen is in the iOS
 * example (CYLManyTagsPerformanceViewController.swift): the same tags, the same steps, the same formulas and the same
 * "CYLPerf" line, so the two platforms can be compared. Emulator and simulator numbers (Debug) compare the platforms
 * with each other; they are not a device's frame rate.
 */
class CYLManyTagsSource(tags: Int) : CYLMenuDataSource {
    val sections = max(1, tags / 1_000)
    val perSection = 1_000
    val count get() = sections * perSection

    override fun numberOfSectionsInMenu() = sections
    override fun menuNumberOfItemsInSection(section: Int) = perSection
    // NOLOCALIZE-BEGIN: sample data (Chinese, English, emoji and long titles), the same on iOS.
    override fun menuTitleForSection(section: Int) = "分组 $section"

    override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath): String {
        val n = indexPath.section * perSection + indexPath.item
        return when (n % 5) {
            0 -> "标签$n"
            1 -> "Tag $n"
            2 -> "🍜 美食 $n"
            3 -> "一个相当长的标签标题，用来测试宽度上限 $n"
            else -> "上海 Shanghai $n"
        }
        // NOLOCALIZE-END
    }

    override fun menuBadgeValueForItemAtIndexPath(indexPath: CYLIndexPath): String? =
        if ((indexPath.section * perSection + indexPath.item) % 7 == 0) "${indexPath.item % 100}" else null
}

/** The numbers of one run, printed as one "CYLPerf" line (the iOS example prints the same fields). */
data class CYLManyTagsResult(
    var tags: Int = 0, var loadMilliseconds: Double = 0.0, var expandMilliseconds: Double = 0.0,
    var contentHeight: Double = 0.0, var memoryMegabytes: Double = 0.0, var frames: Int = 0, var fps: Double = 0.0,
    var hitchRatio: Double = 0.0, var longestFrame: Double = 0.0, var firstDrawMilliseconds: Double = 0.0,
    /** The tag cells alive after the scroll (issue #9: only those near the screen exist). */
    var liveViews: Int = 0,
    /** The memory after the scroll, against the same start as `memoryMegabytes`. */
    var memoryAfterScrollMegabytes: Double = 0.0,
) {
    val line get() = String.format(java.util.Locale.US,
        "CYLPerf platform=android tags=%d load=%.0fms expand=%.0fms firstDraw=%.0fms contentHeight=%.0f memory=%.1fMB " +
            "frames=%d fps=%.1f hitchRatio=%.1fms/s longestFrame=%.1fms liveViews=%d memoryAfterScroll=%.1fMB",
        tags, loadMilliseconds, expandMilliseconds, firstDrawMilliseconds, contentHeight, memoryMegabytes, frames, fps,
        hitchRatio, longestFrame, liveViews, memoryAfterScrollMegabytes)
}

/**
 * Frame times of a scroll driven by Choreographer at `dpPerSecond`, down and back up, for `seconds`: the same
 * formulas as the iOS CADisplayLink driver (hitch time is each frame's time beyond the screen's frame interval).
 */
class CYLManyTagsScrollDriver(
    private val scrollView: ScrollView, private val dpPerSecond: Float = 2_000f, private val seconds: Double = 4.0,
    private val completion: (CYLManyTagsScrollDriver) -> Unit,
) : Choreographer.FrameCallback {
    private var start = 0L
    private var last = 0L
    private val created = System.nanoTime()
    private var warmup = 2
    /** From the driver's creation to the first frame after the content was drawn once (not part of the scroll numbers). */
    var firstDrawMilliseconds = 0.0
    val intervals = ArrayList<Double>()
    private val expected: Double = run {
        @Suppress("DEPRECATION")
        val rate = (scrollView.display ?: (scrollView.context as? Activity)?.windowManager?.defaultDisplay)?.refreshRate ?: 60f
        1.0 / max(rate, 1f)
    }

    fun run() = Choreographer.getInstance().postFrameCallback(this)

    override fun doFrame(frameTimeNanos: Long) {
        if (warmup > 0) {
            // The first frame draws the laid-out content; the scroll is measured from the frame after it.
            warmup -= 1
            firstDrawMilliseconds = (frameTimeNanos - created) / 1e6
            Choreographer.getInstance().postFrameCallback(this)
            return
        }
        if (start == 0L) {
            start = frameTimeNanos; last = frameTimeNanos
            Choreographer.getInstance().postFrameCallback(this)
            return
        }
        intervals.add((frameTimeNanos - last) / 1e9)
        last = frameTimeNanos
        val elapsed = (frameTimeNanos - start) / 1e9
        val child = scrollView.getChildAt(0)
        val maxOffset = max(0, (child?.height ?: 0) - scrollView.height).toFloat()
        val travel = (elapsed * dpPerSecond * scrollView.resources.displayMetrics.density).toFloat()
        val cycle = if (maxOffset > 0) travel % (2 * maxOffset) else 0f
        scrollView.scrollTo(0, (if (cycle <= maxOffset) cycle else 2 * maxOffset - cycle).toInt())
        if (elapsed >= seconds) completion(this) else Choreographer.getInstance().postFrameCallback(this)
    }

    val fps get() = if (intervals.isEmpty()) 0.0 else intervals.size / intervals.sum()
    val hitchRatio get() = intervals.sum().let { total -> if (total > 0) intervals.sumOf { max(0.0, it - expected) } * 1000 / total else 0.0 }
    val longestFrame get() = (intervals.maxOrNull() ?: 0.0) * 1000
}

/**
 * The classify menu with 1,000 or 10,000 tags: Run loads it, expands every section and scrolls it for 4 seconds;
 * the numbers are shown at the bottom and logged as a "CYLPerf" line (tag CYLPerf).
 */
class CYLManyTagsScreen(private val context: Context) : CYLMenuScreen {
    override val title: CharSequence = CYLExampleLocalizedString(context, "大量标签：滚动帧率（issue #9）")
    private val d = context.resources.displayMetrics.density
    private val container = FrameLayout(context).apply { id = View.generateViewId() }
    private val resultLabel = TextView(context).apply {
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
        typeface = Typeface.MONOSPACE
        setTextColor(Color.WHITE)
        setBackgroundColor(Color.argb(199, 0, 0, 0))
        setPadding((6 * d).toInt(), (4 * d).toInt(), (6 * d).toInt(), (4 * d).toInt())
        text = CYLExampleLocalizedString(context, "点“运行”：加载、展开全部分组、自动滚动 4 秒")
    }
    private var tags = 10_000
    private var menu: CYLClassifyMenuViewController? = null
    private var memoryBefore = 0.0
    var onFinish: ((CYLManyTagsResult) -> Unit)? = null
    private var counts: List<Button> = emptyList()
    override val view: View

    init {
        val bar = LinearLayout(context).apply { gravity = Gravity.CENTER_VERTICAL }
        val counts = listOf(1_000, 10_000).map { count ->
            Button(context).apply { text = String.format("%,d", count); setOnClickListener { tags = count; refreshCounts() }; tag = count }
        }
        counts.forEach { bar.addView(it) }
        bar.addView(Button(context).apply {
            text = CYLExampleLocalizedString(context, "运行")
            setOnClickListener { run(tags) }
        })
        val root = FrameLayout(context)
        root.addView(LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            addView(bar)
            addView(container, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        })
        root.addView(resultLabel, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.BOTTOM).apply {
            setMargins((8 * d).toInt(), 0, (8 * d).toInt(), (8 * d).toInt())
        })
        view = root
        this.counts = counts
        refreshCounts()
    }

    private fun refreshCounts() = counts.forEach { it.isSelected = it.tag == tags; it.alpha = if (it.tag == tags) 1f else 0.5f }

    private fun activity(): FragmentActivity? {
        var c: Context? = context
        while (c is ContextWrapper) { if (c is FragmentActivity) return c; c = c.baseContext }
        return null
    }

    private fun layoutNow(v: View) {
        v.measure(View.MeasureSpec.makeMeasureSpec(container.width, View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec(container.height, View.MeasureSpec.EXACTLY))
        v.layout(0, 0, container.width, container.height)
    }

    private fun memoryMegabytes(): Double = Debug.MemoryInfo().also { Debug.getMemoryInfo(it) }.totalPss / 1024.0

    /** Loads `count` tags, expands every section, then scrolls for 4 seconds. */
    fun run(count: Int) {
        val activity = activity() ?: return
        if (container.width == 0) { container.post { run(count) }; return }
        val manager = activity.supportFragmentManager
        menu?.let { manager.beginTransaction().remove(it).commitNow() }
        val result = CYLManyTagsResult(tags = count)
        val memoryBefore = memoryMegabytes()
        this.memoryBefore = memoryBefore
        val source = CYLManyTagsSource(count)
        val menu = CYLClassifyMenuViewController().also { it.menuDataSource = source }
        this.menu = menu
        val start = SystemClock.elapsedRealtimeNanos()
        manager.beginTransaction().add(container.id, menu).commitNow()
        val menuView = menu.requireView()
        layoutNow(menuView)
        result.loadMilliseconds = (SystemClock.elapsedRealtimeNanos() - start) / 1e6
        val expandStart = SystemClock.elapsedRealtimeNanos()
        for (section in 0 until source.sections) {
            menu.setSectionExpanded(section, true)
            layoutNow(menuView)
        }
        result.expandMilliseconds = (SystemClock.elapsedRealtimeNanos() - expandStart) / 1e6
        result.memoryMegabytes = memoryMegabytes() - memoryBefore
        val scroll = scroller(menuView) ?: return
        result.contentHeight = (scroll.getChildAt(0)?.height ?: 0) / d.toDouble()
        resultLabel.text = CYLExampleLocalizedString(context, "%ld 个标签：滚动中……", count)
        CYLManyTagsScrollDriver(scroll) { driver ->
            result.frames = driver.intervals.size
            result.fps = driver.fps
            result.hitchRatio = driver.hitchRatio
            result.longestFrame = driver.longestFrame
            result.firstDrawMilliseconds = driver.firstDrawMilliseconds
            finish(result)
        }.run()
    }

    private fun finish(result: CYLManyTagsResult) {
        result.liveViews = menu?.view?.let { cells(it) } ?: 0
        result.memoryAfterScrollMegabytes = memoryMegabytes() - memoryBefore
        Log.i("CYLPerf", result.line)
        resultLabel.text = String.format(java.util.Locale.US,
            "Android %s (API %d) · %d tags · contentHeight %.0f dp\nload %.0f ms · expand %.0f ms · first draw %.0f ms · memory +%.1f MB\n" +
                "scroll 4 s @ 2,000 dp/s: %d frames · %.1f fps · hitch %.1f ms/s · longest %.1f ms · %d live tag views",
            Build.VERSION.RELEASE, Build.VERSION.SDK_INT, result.tags, result.contentHeight, result.loadMilliseconds,
            result.expandMilliseconds, result.firstDrawMilliseconds, result.memoryMegabytes, result.frames, result.fps, result.hitchRatio, result.longestFrame, result.liveViews)
        onFinish?.invoke(result)
    }

    /** The tag cells in `view` (the iOS example counts the collection view's cells). */
    private fun cells(view: View): Int = when (view) {
        is CYLCollectionViewCell -> 1
        is ViewGroup -> (0 until view.childCount).sumOf { cells(view.getChildAt(it)) }
        else -> 0
    }

    /** The view that scrolls: the ScrollView with the tallest content. */
    private fun scroller(view: View): ScrollView? {
        val found = ArrayList<ScrollView>()
        fun walk(v: View) {
            if (v is ScrollView) found.add(v)
            if (v is ViewGroup) for (i in 0 until v.childCount) walk(v.getChildAt(i))
        }
        walk(view)
        return found.maxByOrNull { it.getChildAt(0)?.height ?: 0 }
    }
}

/**
 * Opens the many-tags screen on its own and runs it, for measuring from adb:
 * `adb shell am start -n com.cyl.classifymenu.example/.menu.CYLManyTagsActivity --ei tags 10000`.
 */
class CYLManyTagsActivity : AppCompatActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val screen = CYLManyTagsScreen(this)
        setContentView(screen.view)
        val tags = intent.getIntExtra("tags", 0)
        if (tags > 0) screen.view.post { screen.run(tags) }
    }
}
