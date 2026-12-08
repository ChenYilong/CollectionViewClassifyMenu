package com.cyl.classifymenu

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import android.view.View
import android.widget.ImageView
import com.cyl.animateditem.CYLAnimatedItemAnimationSource
import com.cyl.animateditem.CYLSize
import com.cyl.animateditem.CYLTabBarItemAnimationPlayer
import com.cyl.animateditem.CYLTabBarItemAnimationViewMaking

/**
 * [EN] The display mode (scale type) of a tag's animated icon comes from CYLTabBarController's API
 *      `CYLTabBarController.tabBarItemAnimationViewContentMode()` (iOS `-tabBarItemAnimationViewContentMode`), the one the
 *      tab bar's own animated icons use. Its default implementation returns `FIT_CENTER` (iOS aspect fit); a subclass that
 *      overrides it changes the tags in its activity too. A tag with no tab bar controller in its activity uses that default.
 *      The library depends on the animated item module only, so the controller is found and asked by reflection.
 *      Owner, 2026-12-09 (issue #9 follow-up). iOS: CYLTagButton+AnimationContentMode.swift.
 * [CN] 标签动效图标的显示模式（缩放方式）来自 CYLTabBarController 的 API `CYLTabBarController.tabBarItemAnimationViewContentMode()`
 *      （iOS `-tabBarItemAnimationViewContentMode`），即 TabBar 自身动效图标使用的接口。其默认实现返回 `FIT_CENTER`（iOS 的 aspect fit）；
 *      重写它的子类也会改变其 Activity 中的标签。所在 Activity 没有 TabBar 控制器的标签使用该默认值。本库只依赖动效条目模块，因此通过反射查找并询问控制器。
 */
internal object CYLTagAnimationContentMode {
    /** The default implementation's value (`CYLTabBarController.lottieAnimationViewContentMode()`). */
    val defaultMode: ImageView.ScaleType = ImageView.ScaleType.FIT_CENTER

    private val controllerClass: Class<*>? by lazy {
        try { Class.forName("com.cyl.tabbar.CYLTabBarController") } catch (_: ClassNotFoundException) { null }
    }

    /** The mode for a view: its activity's tab bar controller's `tabBarItemAnimationViewContentMode()`, or [defaultMode]. */
    fun of(view: View): ImageView.ScaleType {
        val type = controllerClass ?: return defaultMode
        val activity = view.context.activity() ?: return defaultMode
        return try {
            val controller = type.getMethod("cyl_activeTabBarController").invoke(null) ?: return defaultMode
            if (type.getMethod("getActivity").invoke(controller) !== activity) return defaultMode
            type.getMethod("tabBarItemAnimationViewContentMode").invoke(controller) as? ImageView.ScaleType ?: defaultMode
        } catch (_: ReflectiveOperationException) {
            defaultMode
        }
    }

    private tailrec fun Context.activity(): Activity? = when (this) {
        is Activity -> this
        is ContextWrapper -> baseContext.activity()
        else -> null
    }
}

/** The shared engine, asked with the tag's `animationContentMode` instead of the component's fixed `FIT_CENTER`. */
internal class CYLTagAnimationSource(private val button: CYLTagButton) : CYLTabBarItemAnimationViewMaking {
    private val shared: CYLTabBarItemAnimationViewMaking get() = CYLAnimatedItemAnimationSource.shared

    /** The mode the current animation view was made with (the view keeps it). */
    var madeWith: ImageView.ScaleType? = null
        private set

    override fun animationViewWithURL(context: Context, url: String, size: CYLSize, contentMode: ImageView.ScaleType): View? {
        val mode = button.animationContentMode
        madeWith = mode
        return shared.animationViewWithURL(context, url, size, mode)
    }

    override fun playerForView(view: View?): CYLTabBarItemAnimationPlayer? = shared.playerForView(view)

    override fun isAnimationView(view: View?): Boolean = shared.isAnimationView(view)
}
