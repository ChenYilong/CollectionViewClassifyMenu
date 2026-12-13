package com.cyl.cyl_tag_list

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Shader
import android.os.Build
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ImageView
import com.cyl.classifymenu.CYLIndexPath
import com.cyl.classifymenu.CYLMenuColorFromString
import com.cyl.classifymenu.CYLMenuDelegate
import com.cyl.classifymenu.CYLRect
import com.cyl.classifymenu.CYLTagListView
import com.cyl.classifymenu.applyConfiguration
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import kotlin.math.PI
import kotlin.math.roundToInt
import kotlin.math.sin

/** Registers the platform view of `CylTagListView`: the Kotlin `CYLTagListView` of android/merged. */
class CylTagListPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        binding.platformViewRegistry.registerViewFactory(VIEW_TYPE, CylTagListViewFactory(binding.binaryMessenger, binding.flutterAssets))
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) = Unit

    companion object {
        const val VIEW_TYPE = "com.cyl.cyl_tag_list/view"
    }
}

internal class CylTagListViewFactory(
    private val messenger: BinaryMessenger,
    private val assets: FlutterPlugin.FlutterAssets,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        CylTagListPlatformView(context, viewId, args, messenger, assets)
}

/**
 * The list of a `CylTagListView` widget: its open `tagItemAnimationViewContentMode()` returns the widget's
 * `tagItemAnimationViewContentMode()` (sent as [hostContentMode]), else the library's default (the injected style value, the
 * tab bar controller's `tabBarItemAnimationViewContentMode()`, `FIT_CENTER`). A change rebinds the tags, which make their
 * animated icons again with the new mode.
 */
internal class CylHostedTagListView(context: Context) : CYLTagListView(context) {
    var hostContentMode: ImageView.ScaleType? = null
        set(value) {
            if (field == value) return
            field = value
            if (menuDataSource != null) reloadMenuData()
        }

    override fun tagItemAnimationViewContentMode(): ImageView.ScaleType = hostContentMode ?: super.tagItemAnimationViewContentMode()
}

/** A `CYLTagListView` created from the configuration map Dart sends, and the method channel that drives it. */
internal class CylTagListPlatformView(
    context: Context,
    viewId: Int,
    args: Any?,
    messenger: BinaryMessenger,
    private val assets: FlutterPlugin.FlutterAssets,
) : PlatformView, CYLMenuDelegate, MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "${CylTagListPlugin.VIEW_TYPE}/$viewId")
    private val tagList: CylHostedTagListView

    /** The platform view: the backdrop, when the configuration has one, under the tag list (siblings). */
    private val container = FrameLayout(context)
    private var backdrop: CylBackdropView? = null

    init {
        @Suppress("UNCHECKED_CAST")
        val configuration = ((args as? Map<String, Any?>)?.get("configuration") as? Map<String, Any?>).orEmpty()
        tagList = CylHostedTagListView(context)
        tagList.hostContentMode = contentMode((args as? Map<*, *>)?.get("animationContentMode"))
        tagList.applyConfiguration(resolved(configuration))
        tagList.menuDelegate = this
        tagList.bottomOverlayInset = points((args as? Map<*, *>)?.get("bottomOverlayInset"))
        container.addView(tagList, matchParent())
        showBackdrop(configuration)
        channel.setMethodCallHandler(this)
        // The height for the width Flutter gives the view, sent whenever that width changes (Dart may size the view
        // to it, so the view's own height says nothing).
        tagList.addOnLayoutChangeListener { view, left, _, right, _, oldLeft, _, oldRight, _ ->
            if (right - left != oldRight - oldLeft) sendContentHeight()
        }
    }

    private var sentHeight = -1.0

    private fun sendContentHeight() {
        val width = tagList.width / tagList.resources.displayMetrics.density
        if (width <= 0) return
        val height = tagList.heightThatFitsWidth(width).toDouble()
        if (kotlin.math.abs(height - sentHeight) < 0.5) return
        sentHeight = height
        channel.invokeMethod("onContentHeight", height)
    }

    override fun getView(): View = container

    /** A configuration name ("aspectFit", "aspectFill", "scaleToFill", any case) as a scale type; null for anything else. */
    private fun contentMode(name: Any?): ImageView.ScaleType? = when ((name as? String)?.lowercase()) {
        "aspectfit" -> ImageView.ScaleType.FIT_CENTER
        "aspectfill" -> ImageView.ScaleType.CENTER_CROP
        "scaletofill" -> ImageView.ScaleType.FIT_XY
        else -> null
    }

    private fun matchParent() =
        FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)

    /**
     * `backdrop` (`{"colors": ["#RRGGBB", ...], "stops": [...], "spansWindow": true}`, at least two colors; optional
     * `"waves": {"color": "#RRGGBB", "opacities": [first, second], "still": false}`): draws a
     * gradient (and the waves) behind the list and names it as the list's `backdropSource`, which Android's Liquid Glass needs: a view
     * behind the list that does not contain it. Flutter's own picture cannot be sampled. A configuration without the
     * key keeps the backdrop; an empty map removes it.
     */
    private fun showBackdrop(configuration: Map<String, Any?>) {
        val value = configuration["backdrop"] as? Map<*, *> ?: return
        val colors = (value["colors"] as? List<*>).orEmpty().mapNotNull { CYLMenuColorFromString(it as? String) }
        // Stops count only when there is one per color.
        val stops = (value["stops"] as? List<*>).orEmpty().mapNotNull { (it as? Number)?.toFloat() }
            .takeIf { it.size == colors.size }
        backdrop?.let { container.removeView(it) }
        val waves = (value["waves"] as? Map<*, *>)?.let { map ->
            val color = CYLMenuColorFromString(map["color"] as? String) ?: return@let null
            val opacities = (map["opacities"] as? List<*>).orEmpty().mapNotNull { (it as? Number)?.toFloat() }
            if (opacities.size < CylWave.ALL.size) null else CylWaveStyle(color, opacities, map["still"] == true)
        }
        backdrop = if (colors.size < 2) null else CylBackdropView(
            container.context, colors.toIntArray(), stops?.toFloatArray(), value["spansWindow"] == true, waves,
        )
        backdrop?.let { container.addView(it, 0, matchParent()) }
        tagList.backdropSource = backdrop
    }

    override fun dispose() {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "playAll" -> tagList.playAllAnimations()
            "setSpeed" -> tagList.animationSpeed = (call.arguments as? Number)?.toFloat()
            "setLoops" -> tagList.animationLoops = call.arguments as? Boolean ?: false
            "setBottomOverlayInset" -> tagList.bottomOverlayInset = points(call.arguments)
            "setAnimationContentMode" -> tagList.hostContentMode = contentMode(call.arguments)
            // Issue #9: with sizesToContent the list is as tall as its content and Flutter scrolls it; the Dart side reports the part
            // on screen, so the list keeps tag views there (CYLTagListView.hostVisibleRect). null: the list finds it itself.
            "setVisibleRect" -> tagList.hostVisibleRect = (call.arguments as? List<*>)?.mapNotNull { (it as? Number)?.toFloat() }
                ?.takeIf { it.size == 2 }?.let { (top, bottom) -> CYLRect(0f, top, tagList.width / tagList.resources.displayMetrics.density, bottom - top) }
            "applyConfiguration" -> {
                @Suppress("UNCHECKED_CAST")
                (call.arguments as? Map<String, Any?>)?.let {
                    tagList.applyConfiguration(resolved(it))
                    showBackdrop(it)
                }
            }
            "contentHeight" -> {
                result.success(tagList.heightThatFitsWidth(tagList.width / tagList.resources.displayMetrics.density).toDouble())
                return
            }
            "state" -> {
                val source = tagList.menuDataSource
                val tagCount = (0 until (source?.numberOfSectionsInMenu() ?: 0)).sumOf { source?.menuNumberOfItemsInSection(it) ?: 0 }
                val state = mutableMapOf<String, Any?>("loops" to tagList.animationLoops, "tagCount" to tagCount,
                    "bottomOverlayInset" to tagList.bottomOverlayInset.toDouble())
                tagList.animationSpeed?.let { state["speed"] = it.toDouble() }
                result.success(state)
                return
            }
            else -> {
                result.notImplemented()
                return
            }
        }
        result.success(null)
    }

    /** Logical pixels (Flutter) are dp. */
    private fun points(value: Any?): Float = (value as? Number)?.toFloat() ?: 0f

    override fun menuDidChangeContentHeight(menu: Any, height: Float) = sendContentHeight()

    override fun menuDidChangeSelectedItems(menu: Any, indexPaths: List<CYLIndexPath>) {
        val source = tagList.menuDataSource
        val items = indexPaths.map { mapOf("section" to it.section, "item" to it.item, "title" to source?.menuTitleForItemAtIndexPath(it).orEmpty()) }
        channel.invokeMethod("onSelectionChanged", items)
    }

    override fun menuDidSelectItemAtIndexPath(menu: Any, indexPath: CYLIndexPath) {
        val title = tagList.menuDataSource?.menuTitleForItemAtIndexPath(indexPath).orEmpty()
        channel.invokeMethod("onTap", mapOf("section" to indexPath.section, "item" to indexPath.item, "title" to title))
    }

    override fun menuDidLongPressItemAtIndexPath(menu: Any, indexPath: CYLIndexPath) {
        val title = tagList.menuDataSource?.menuTitleForItemAtIndexPath(indexPath).orEmpty()
        channel.invokeMethod("onLongPress", mapOf("section" to indexPath.section, "item" to indexPath.item, "title" to title))
    }

    override fun menuDidDeleteItemAtIndexPath(menu: Any, indexPath: CYLIndexPath) {
        channel.invokeMethod("onDelete", mapOf("section" to indexPath.section, "item" to indexPath.item))
    }

    override fun menuDidChangeExpanded(menu: Any, expanded: Boolean, inSection: Int) {
        channel.invokeMethod("onExpandedChanged", mapOf("section" to inSection, "expanded" to expanded))
    }

    /** "asset:<key>" becomes the Flutter asset inside the APK, which the core opens as file:///android_asset/… */
    @Suppress("UNCHECKED_CAST")
    private fun resolved(value: Map<String, Any?>): Map<String, Any?> = resolve(value) as Map<String, Any?>

    private fun resolve(value: Any?): Any? = when (value) {
        is String -> if (value.startsWith("asset:")) "file:///android_asset/" + assets.getAssetFilePathByName(value.removePrefix("asset:")) else value
        is Map<*, *> -> value.entries.associate { (key, item) -> key as String to resolve(item) }
        is List<*> -> value.map { resolve(it) }
        else -> value
    }
}

private class CylWaveStyle(val color: Int, val opacities: List<Float>, val still: Boolean)

/**
 * A wave: its crest line's height above the bottom of the window and its swing (dp), the seconds of one cycle and the
 * direction it travels. The example's `CylWaves` (Dart) holds the same numbers.
 */
private class CylWave(val crest: Float, val swing: Float, val seconds: Int, val direction: Int) {
    companion object {
        val ALL = listOf(CylWave(170f, 22f, 8, 1), CylWave(120f, 30f, 12, -1))
    }
}

/**
 * The backdrop of a glass tag list: a gradient of [colors] at [stops] (null: evenly spaced). With [spansWindow] it runs
 * from the window's top left to its bottom right and this view shows its own part of it, so that it continues a
 * gradient the app draws behind the whole screen; without it, it runs the same way across the view alone. With [waves]
 * it draws over the gradient the waves the app draws at the bottom of the window: the same shapes, with the phase of the
 * same wall clock.
 */
private class CylBackdropView(
    context: Context,
    private val colors: IntArray,
    private val stops: FloatArray?,
    private val spansWindow: Boolean,
    private val waves: CylWaveStyle?,
) : View(context) {
    private val wavePaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val wavePath = Path()
    private val gradient = Paint(Paint.ANTI_ALIAS_FLAG)
    private val location = IntArray(2)
    private var shaderKey: List<Int> = emptyList()

    override fun onDraw(canvas: Canvas) {
        // The rectangle the gradient runs over, from its top left to its bottom right: the window or this view.
        if (spansWindow) getLocationInWindow(location) else location.fill(0)
        val spanWidth = if (spansWindow) rootView.width else width
        val spanHeight = if (spansWindow) rootView.height else height
        val key = listOf(spanWidth, spanHeight, location[0], location[1])
        if (key != shaderKey) {
            shaderKey = key
            val left = -location[0].toFloat()
            val top = -location[1].toFloat()
            gradient.shader =
                LinearGradient(left, top, left + spanWidth, top + spanHeight, colors, stops, Shader.TileMode.CLAMP)
        }
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), gradient)
        waves?.let { drawWaves(canvas, it, spanWidth.toFloat(), spanHeight.toFloat()) }
    }

    /** Draws the waves in the span of the gradient, whose top left is at -`location` in this view. */
    private fun drawWaves(canvas: Canvas, style: CylWaveStyle, spanWidth: Float, spanHeight: Float) {
        if (spanWidth <= 0f) return
        // Still on request and while the system's animations are off; a hidden window draws no frame, so the loop of
        // frames stops by itself in the background.
        val still = style.still || (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !ValueAnimator.areAnimatorsEnabled())
        val now = if (still) 0L else System.currentTimeMillis()
        val density = resources.displayMetrics.density
        val left = -location[0].toFloat()
        val top = -location[1].toFloat()
        CylWave.ALL.forEachIndexed { index, wave ->
            val period = wave.seconds * 1000L
            val phase = (now % period).toDouble() / period
            fun y(x: Float): Float = top + spanHeight - wave.crest * density + wave.swing * density *
                sin(2 * PI * (x / spanWidth + wave.direction * phase)).toFloat()
            wavePath.rewind()
            wavePath.moveTo(left, y(0f))
            for (step in 1..48) {
                val x = spanWidth * step / 48
                wavePath.lineTo(left + x, y(x))
            }
            wavePath.lineTo(left + spanWidth, top + spanHeight)
            wavePath.lineTo(left, top + spanHeight)
            wavePath.close()
            wavePaint.color = style.color
            wavePaint.alpha = (style.opacities[index] * 255).roundToInt()
            canvas.drawPath(wavePath, wavePaint)
        }
        if (!still) postInvalidateOnAnimation()
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        super.onLayout(changed, left, top, right, bottom)
        // A view that only moved is not redrawn by itself, and its part of the window's gradient changed.
        if (changed) invalidate()
    }
}
