package com.cyl.classifymenu.example.menu

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.os.Bundle
import android.os.SystemClock
import android.util.Log
import android.view.Gravity
import android.view.ViewGroup
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import com.chenyilong.cyldeallocblockexecutor.LifecycleCenter
import com.chenyilong.cyldeallocblockexecutor.LifecycleEvent
import com.chenyilong.cyldeallocblockexecutor.LifecycleTiming
import com.cyl.animateditem.CYLAnimatedItemView
import com.cyl.classifymenu.CYLTagButton
import com.cyl.classifymenu.CYLTagListView
import com.cyl.classifymenu.CYLTagListViewAllowsEmptySelection
import com.cyl.classifymenu.CYLTagListViewSections
import com.cyl.classifymenu.CYLTagListViewSelectedItems
import com.cyl.classifymenu.CYLTagListViewSelectionMode
import com.cyl.classifymenu.tagListViewWithConfiguration
import org.json.JSONArray
import org.json.JSONObject
import kotlin.math.roundToInt

/**
 * Issue #9, with animated icons: the sections of the Animations screen (CYLTagAnimationScreen) read from
 * Example-Shared/Database/cyl_tag_animation_sections.json (an asset folder of this example) and repeated ×N, every engine
 * kept (Lottie, PAG, Rive, SVGA, GIF). Each icon plays as soon as its tag shows and loops. While the user scrolls, the core
 * pauses the icons (CYLTagButton.pausesAnimationWhileScrolling, through CYLDeallocBlockExecutor's scroll events) and resumes
 * them from the same frame when the scroll ends. The counter at the bottom shows how many play and how many are paused;
 * every change is logged as a "CYLAnim" line (tag CYLAnim). The iOS example has the same screen
 * (CYLManyAnimationsViewController.swift).
 */
class CYLManyAnimationsScreen(private val context: Context) {
    companion object {
        val repeatCounts = listOf(1, 10, 50, 100)
        /** For testing many tags (owner, 2026-12-09): exactly this many animated tags, the sections repeated and the last one cut. */
        val tagCounts = listOf(1_000, 10_000)
        private const val TAG = "CYLAnim"

        private fun toKotlin(value: Any?): Any? = when (value) {
            is JSONObject -> value.keys().asSequence().associateWith { toKotlin(value.get(it)) }
            is JSONArray -> (0 until value.length()).map { toKotlin(value.get(it)) }
            JSONObject.NULL -> null
            else -> value
        }

        /** The sections of the shared JSON, with their titles localized. */
        @Suppress("UNCHECKED_CAST")
        fun sections(context: Context): List<Map<String, Any?>> {
            val text = context.assets.open("cyl_tag_animation_sections.json").bufferedReader().use { it.readText() }
            val sections = toKotlin(JSONObject(text).getJSONArray("sections")) as List<Map<String, Any?>>
            return sections.map { section ->
                section.toMutableMap().apply {
                    (section["title"] as? String)?.let { put("title", CYLExampleLocalizedString(context, it)) }
                    put("items", (section["items"] as? List<Map<String, Any?>>)?.map { item ->
                        item.toMutableMap().apply { (item["title"] as? String)?.let { put("title", CYLExampleLocalizedString(context, it)) } }
                    })
                }
            }
        }

        /**
         * The Animations screen's configuration with its sections repeated `count` times (titles numbered). With `tagLimit`,
         * the sections repeat until exactly that many tags show (the last section cut).
         */
        @Suppress("UNCHECKED_CAST")
        fun configuration(context: Context, count: Int, tagLimit: Int? = null): Map<String, Any?> {
            val base = sections(context)
            val sections = ArrayList<Map<String, Any?>>()
            var tags = 0
            var round = 0
            outer@ while (base.isNotEmpty() && (tagLimit != null || round < maxOf(1, count))) {
                round++
                for (section in base) {
                    var items = section["items"] as? List<Map<String, Any?>> ?: emptyList()
                    if (tagLimit != null) {
                        if (tags >= tagLimit) break@outer
                        items = items.take(tagLimit - tags)
                    }
                    tags += items.size
                    sections.add(section.toMutableMap().apply {
                        put("title", "$round · ${section["title"] ?: ""}")
                        put("items", items)
                    })
                }
            }
            return CYLTagAnimationScreen.configuration(context).toMutableMap().apply {
                put(CYLTagListViewSections, sections)
                put(CYLTagListViewSelectedItems, emptyList<String>())
                put(CYLTagListViewAllowsEmptySelection, true)
                put(CYLTagListViewSelectionMode, "single")
            }
        }
    }

    private val d = context.resources.displayMetrics.density
    val view = FrameLayout(context)
    private val column = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
    private val listHolder = FrameLayout(context)
    private val counterLabel = TextView(context).apply {
        typeface = Typeface.MONOSPACE
        setTextSize(android.util.TypedValue.COMPLEX_UNIT_SP, 12f)
        setTextColor(Color.WHITE)
        setBackgroundColor(Color.argb(200, 0, 0, 0))
        val p = (8 * d).roundToInt()
        setPadding(p, p, p, p)
        contentDescription = "manyAnimations.counter"
    }
    var tagListView: CYLTagListView? = null
        private set
    /** The last moment of every animated tag ("playing" or "paused"); only the tags on screen (attached) are counted. */
    private val states = java.util.WeakHashMap<android.view.View, String>()
    private val playingCount get() = states.count { (view, state) -> state == "playing" && view.isAttachedToWindow }
    private val pausedCount get() = states.count { (view, state) -> state == "paused" && view.isAttachedToWindow }
    private var repeatCount = 10
    private var tagTotal = 0
    private var userScrolling = false
    private var lastLogged = ""
    private val keys = ArrayList<String>()

    init {
        val bar = LinearLayout(context).apply { gravity = Gravity.CENTER }
        for (count in repeatCounts) {
            bar.addView(Button(context).apply {
                text = "×$count"
                isAllCaps = false
                setOnClickListener { load(count) }
            })
        }
        for (tags in tagCounts) {
            bar.addView(Button(context).apply {
                text = "${tags / 1_000}k"
                isAllCaps = false
                contentDescription = "manyAnimations.tags.$tags"
                setOnClickListener { load(repeatCount, tags) }
            })
        }
        column.addView(bar, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        column.addView(listHolder, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        view.addView(column)
        view.addView(counterLabel, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT,
            Gravity.BOTTOM).apply { val m = (8 * d).roundToInt(); setMargins(m, m, m, m) })
        // The animation moments of every animated item (posted through CYLDeallocBlockExecutor), counted for this list only.
        for (name in listOf("cyl.animation.didStart", "cyl.animation.didResume", "cyl.animation.didPause", "cyl.animation.didStop")) {
            for (kind in listOf(CYLAnimatedItemView::class, CYLTagButton::class)) {
                val key = "manyAnimations.$name.${kind.simpleName}"
                keys.add(key)
                LifecycleCenter.addCustomCallback<Any>(name, kind, key) { item, _, _ -> animationChanged(name, item) }
            }
        }
        for ((event, moment) in listOf(LifecycleEvent.scrollWillBeginDragging to "scrollWillBeginDragging",
                LifecycleEvent.scrollDidEndScrolling to "scrollDidEndScrolling")) {
            val key = "manyAnimations.$moment"
            keys.add(key)
            LifecycleCenter.addCallback<Any>(event, LifecycleTiming.afterSuper, null, key) { _, _, _ ->
                userScrolling = event == LifecycleEvent.scrollWillBeginDragging
                log(moment)
                updateCounter()
            }
        }
    }

    fun release() {
        keys.forEach { LifecycleCenter.cancelCallback(null, it) }
    }

    /** Shows the sections repeated `count` times (or exactly `tagLimit` tags); every icon plays at once and loops. */
    fun load(count: Int, tagLimit: Int? = null) {
        repeatCount = count
        tagListView?.let { listHolder.removeView(it) }
        states.clear()
        val start = SystemClock.elapsedRealtimeNanos()
        val configuration = configuration(context, count, tagLimit)
        @Suppress("UNCHECKED_CAST")
        tagTotal = (configuration[CYLTagListViewSections] as? List<Map<String, Any?>>)?.sumOf { (it["items"] as? List<*>)?.size ?: 0 } ?: 0
        val list = CYLTagListView.tagListViewWithConfiguration(context, configuration)
        list.animationLoops = true
        list.playsAnimationsOnDisplay = true
        listHolder.addView(list, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        tagListView = list
        list.post {
            Log.i(TAG, String.format(java.util.Locale.US, "CYLAnim load repeat=%d tags=%d sections=%d time=%.0fms", count, tagTotal,
                (configuration[CYLTagListViewSections] as? List<*>)?.size ?: 0, (SystemClock.elapsedRealtimeNanos() - start) / 1e6))
            updateCounter()
        }
        updateCounter()
    }

    private fun animationChanged(name: String, item: Any?) {
        val itemView = item as? android.view.View ?: return
        // A cell posts didStart while it is configured, before it joins the list: items of this screen's activity count.
        if (itemView.context !== context || itemView !is CYLTagButton) return
        when (name) {
            "cyl.animation.didStart", "cyl.animation.didResume" -> states[itemView] = "playing"
            "cyl.animation.didPause" -> states[itemView] = "paused"
            else -> states.remove(itemView)
        }
        // Once per frame, not once per event: a scroll's start pauses every playing icon in one turn (44 events), and each
        // update counts the states twice and sets the label's text. Measured on the emulator (x50, three passes): pausing
        // took 94 ms with an update per event and 32-38 ms without the counter (PR #74, R3).
        if (counterUpdatePending) return
        counterUpdatePending = true
        counterLabel.post {
            counterUpdatePending = false
            updateCounter()
        }
    }

    private var counterUpdatePending = false

    private fun log(moment: String) {
        Log.i(TAG, String.format(java.util.Locale.US, "CYLAnim t=%.3f %s playing=%d paused=%d",
            SystemClock.elapsedRealtimeNanos() / 1e9, moment, playingCount, pausedCount))
    }

    private fun updateCounter() {
        val text = CYLExampleLocalizedString(context, "%ld 个标签 · 播放中 %ld · 已暂停 %ld · %@", tagTotal, playingCount, pausedCount,
            CYLExampleLocalizedString(context, if (userScrolling) "滚动中" else "已停止"))
        counterLabel.text = text
        if (text != lastLogged) {
            lastLogged = text
            log("counter")
        }
    }
}

/** The many-animations screen on its own: `adb shell am start -n …/.menu.CYLManyAnimationsActivity --ei repeat 50` (or `--ei tags 10000`). */
class CYLManyAnimationsActivity : AppCompatActivity() {
    private var screen: CYLManyAnimationsScreen? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val screen = CYLManyAnimationsScreen(this)
        this.screen = screen
        setContentView(screen.view)
        // `--ei tags 10000` shows exactly that many tags.
        val tags = intent.getIntExtra("tags", 0)
        screen.load(intent.getIntExtra("repeat", 10), tags.takeIf { it > 0 })
    }

    override fun onDestroy() {
        screen?.release()
        super.onDestroy()
    }
}
