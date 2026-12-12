package com.cyl.classifymenu

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import android.view.View
import android.widget.ImageView
import java.lang.reflect.Method
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentManager
import com.cyl.animateditem.CYLAnimatedItemAnimationSource
import com.cyl.animateditem.CYLSize
import com.cyl.animateditem.CYLTabBarItemAnimationPlayer
import com.cyl.animateditem.CYLTabBarItemAnimationViewMaking

/**
 * [EN] A host of tags that decides the display mode of their animated icons: `CYLTagListView`, `CYLClassifyMenuViewController`
 *      and `CYLMultipleFilterController` implement it with an open default (iOS `CYLTagAnimationContentModeProviding`).
 * [CN] 决定其中标签动效图标显示模式的宿主：`CYLTagListView`、`CYLClassifyMenuViewController` 与 `CYLMultipleFilterController` 以开放的默认实现
 *      实现它（iOS `CYLTagAnimationContentModeProviding`）。
 */
fun interface CYLTagAnimationContentModeProviding {
    /**
     * The scale type of the animated icons of the tags inside: by default the injected `CYLMenuStyle.animationContentMode`,
     * else the activity's `CYLTabBarController.tabBarItemAnimationViewContentMode()`, else `FIT_CENTER`.
     */
    fun tagItemAnimationViewContentMode(): ImageView.ScaleType
}

/**
 * [EN] The display mode (scale type) of a tag's animated icon, CVCM's counterpart of CYLTabBarController's open
 *      `tabBarItemAnimationViewContentMode()` (owner, 2026-12-09, issue #9 follow-up). An app injects a mode with a value
 *      (`CYLMenuStyle.animationContentMode`, configuration key `animationContentMode`, also from React Native and Flutter) or
 *      a subclass (override the open `tagItemAnimationViewContentMode()` of a host or of `CYLTagButton`). The default: the
 *      injected value, else the tab bar controller of the view's activity, else `FIT_CENTER`. The library depends on the
 *      animated item module only, so the controller is found and asked by reflection. iOS: CYLTagButton+AnimationContentMode.swift.
 * [CN] 标签动效图标的显示模式（缩放方式），对应 CYLTabBarController 的开放接口 `tabBarItemAnimationViewContentMode()`（owner，2026-12-09，
 *      issue #9 跟进）。App 用值（`CYLMenuStyle.animationContentMode`，配置键 `animationContentMode`，React Native 与 Flutter 也可用）或子类
 *      （重写宿主或 `CYLTagButton` 的开放方法 `tagItemAnimationViewContentMode()`）注入。默认：注入的值，否则视图所在 Activity 的 TabBar 控制器，
 *      否则 `FIT_CENTER`。本库只依赖动效条目模块，因此通过反射查找并询问控制器。
 */
internal object CYLTagAnimationContentMode {
    /** The tab bar's default implementation's value (`CYLTabBarController.lottieAnimationViewContentMode()`). */
    val defaultMode: ImageView.ScaleType = ImageView.ScaleType.FIT_CENTER

    /** The configuration names, as iOS: "aspectFit", "aspectFill", "scaleToFill" (any case), the modes every engine draws. */
    val names: Map<String, ImageView.ScaleType> = mapOf(
        "aspectfit" to ImageView.ScaleType.FIT_CENTER,
        "aspectfill" to ImageView.ScaleType.CENTER_CROP,
        "scaletofill" to ImageView.ScaleType.FIT_XY,
    )

    /** The controller's three methods, looked up once: the resolver runs on every animated bind. */
    private class TabBarMethods(val active: Method, val activity: Method, val mode: Method)

    private val tabBarMethods: TabBarMethods? by lazy {
        try {
            val type = Class.forName("com.cyl.tabbar.CYLTabBarController")
            TabBarMethods(type.getMethod("cyl_activeTabBarController"), type.getMethod("getActivity"),
                type.getMethod("tabBarItemAnimationViewContentMode"))
        } catch (_: ReflectiveOperationException) {
            null
        }
    }

    /** The injected value, else the tab bar controller of the view's activity, else [defaultMode]. */
    fun defaultMode(injected: ImageView.ScaleType?, view: View?): ImageView.ScaleType =
        injected ?: view?.let { tabBarMode(it) } ?: defaultMode

    /** The nearest host: a parent view, else the fragment that holds the view or one of its parents. */
    fun hostOf(view: View): CYLTagAnimationContentModeProviding? {
        var parent = view.parent
        while (parent != null) {
            if (parent is CYLTagAnimationContentModeProviding) return parent
            parent = parent.parent
        }
        var fragment: Fragment? = try { FragmentManager.findFragment<Fragment>(view) } catch (_: IllegalStateException) { null }
        while (fragment != null) {
            if (fragment is CYLTagAnimationContentModeProviding) return fragment
            fragment = fragment.parentFragment
        }
        return null
    }

    /** The activity's tab bar controller's `tabBarItemAnimationViewContentMode()`, or null without one. */
    private fun tabBarMode(view: View): ImageView.ScaleType? {
        val methods = tabBarMethods ?: return null
        val activity = view.context.activity() ?: return null
        return try {
            val controller = methods.active.invoke(null) ?: return null
            if (methods.activity.invoke(controller) !== activity) return null
            methods.mode.invoke(controller) as? ImageView.ScaleType
        } catch (_: ReflectiveOperationException) {
            null
        }
    }

    private tailrec fun Context.activity(): Activity? = when (this) {
        is Activity -> this
        is ContextWrapper -> baseContext.activity()
        else -> null
    }
}

/** The shared engine, asked with the tag's `tagItemAnimationViewContentMode()` instead of the component's fixed `FIT_CENTER`. */
internal class CYLTagAnimationSource(private val button: CYLTagButton) : CYLTabBarItemAnimationViewMaking {
    private val shared: CYLTabBarItemAnimationViewMaking get() = CYLAnimatedItemAnimationSource.shared

    /** How many animation views this tag asked for (each one loads its file): what the tests count. */
    var makes = 0
        private set

    /** The mode the current animation view was made with (the view keeps it). */
    var madeWith: ImageView.ScaleType? = null
        private set

    override fun animationViewWithURL(context: Context, url: String, size: CYLSize, contentMode: ImageView.ScaleType): View? {
        val mode = button.tagItemAnimationViewContentMode()
        madeWith = mode
        makes++
        return shared.animationViewWithURL(context, url, size, mode)
    }

    override fun playerForView(view: View?): CYLTabBarItemAnimationPlayer? = shared.playerForView(view)

    override fun isAnimationView(view: View?): Boolean = shared.isAnimationView(view)
}
