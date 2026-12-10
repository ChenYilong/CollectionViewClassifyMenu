//
//  CYLTagButton+AnimationContentMode.swift
//  CollectionViewClassifyMenu
//
//  [EN] The display mode (`contentMode`) of a tag's animated icon, CVCM's counterpart of CYLTabBarController's open
//       `tabBarItemAnimationViewContentMode()` (owner, 2026-12-09, issue #9 follow-up). An app injects a mode in two ways:
//       - a value: `CYLMenuStyle.animationContentMode` (configuration key `animationContentMode`, also from React Native
//         and Flutter);
//       - a subclass: override the open `tagItemAnimationViewContentMode()` of `CYLTagListView`,
//         `CYLClassifyMenuViewController`, `CYLMultipleFilterController` or `CYLTagButton`.
//       The default implementation: the injected value, else the hosting tab bar controller's
//       `tabBarItemAnimationViewContentMode()`, else aspect fit. A tag uses the value injected in its own style first (a
//       section's style can differ from its list's), then asks its nearest host (the responder chain), then the default.
//  [CN] 标签动效图标的显示模式（`contentMode`），对应 CYLTabBarController 的开放接口 `tabBarItemAnimationViewContentMode()`（owner，
//       2026-12-09，issue #9 跟进）。App 有两种注入方式：值注入 `CYLMenuStyle.animationContentMode`（配置键 `animationContentMode`，
//       React Native 与 Flutter 也可用）；子类注入：重写 `CYLTagListView`、`CYLClassifyMenuViewController`、`CYLMultipleFilterController`
//       或 `CYLTagButton` 的开放方法 `tagItemAnimationViewContentMode()`。默认实现：注入的值，否则宿主 TabBar 控制器的
//       `tabBarItemAnimationViewContentMode()`，否则 aspect fit。标签询问最近的宿主（响应链）；没有宿主的标签自己解析默认值。
//
//  Where it applies: CYLAnimatedItemView's `animationSource` (where the mode reaches the engines) exists only with the
//  animation engine. Swift Package Manager always builds it (the mirror's CYLAnimatedItemViews module), and the CocoaPods
//  spec depends on `CYLAnimatedItem/Engine` and sets CYL_ANIMATION_ENGINE_AVAILABLE on this pod. A build without the
//  engine compiles the no-op branch and the icons keep CYLAnimatedItemView's fixed aspect fit.
//

import UIKit

/**
 * A host of tags that decides the display mode of their animated icons: `CYLTagListView`, `CYLClassifyMenuViewController`
 * and `CYLMultipleFilterController` adopt it with an open default implementation.
 */
@objc public protocol CYLTagAnimationContentModeProviding: AnyObject {
    /**
     * The `contentMode` of the animated icons of the tags inside: by default the injected `CYLMenuStyle.animationContentMode`,
     * else the hosting tab bar controller's `tabBarItemAnimationViewContentMode()`, else aspect fit.
     */
    func tagItemAnimationViewContentMode() -> UIView.ContentMode
}

/// The default implementation shared by the hosts and the tags.
enum CYLTagAnimationContentModeResolver {
    private static let tabBarSelector = NSSelectorFromString("tabBarItemAnimationViewContentMode")

    /// The injected value, else the tab bar controller around `view`, else aspect fit.
    static func defaultMode(style: CYLMenuStyle?, around view: UIView?) -> UIView.ContentMode {
        if let mode = style?.animationContentMode {
            return mode
        }
        if let view, let controller = tabBarController(of: view), let mode = tabBarMode(of: controller) {
            return mode
        }
        return .scaleAspectFit
    }

    /// The nearest host above `view` in the responder chain.
    static func host(of view: UIView) -> CYLTagAnimationContentModeProviding? {
        var responder = view.next
        while let current = responder {
            if let host = current as? CYLTagAnimationContentModeProviding {
                return host
            }
            responder = current.next
        }
        return nil
    }

    /// The configuration names, the modes every engine draws (Lottie, PAG, Rive, SVGA, GIF): "aspectFit", "aspectFill",
    /// "scaleToFill" (any case). PAG and Android's GIF and Rive draw `.center` as aspect fit, so it has no name.
    static let names: [String: Int] = [
        "aspectfit": UIView.ContentMode.scaleAspectFit.rawValue,
        "aspectfill": UIView.ContentMode.scaleAspectFill.rawValue,
        "scaletofill": UIView.ContentMode.scaleToFill.rawValue,
    ]

    /// The nearest tab bar controller in the responder chain (CYLTabBarController is one).
    private static func tabBarController(of view: UIView) -> UITabBarController? {
        var responder: UIResponder? = view
        while let current = responder {
            if let controller = current as? UIViewController {
                return (controller as? UITabBarController) ?? controller.tabBarController
            }
            responder = current.next
        }
        return nil
    }

    /// `tabBarItemAnimationViewContentMode()` read by selector: the core links only the animated item modules.
    private static func tabBarMode(of controller: UITabBarController) -> UIView.ContentMode? {
        guard controller.responds(to: tabBarSelector) else {
            return nil
        }
        typealias Getter = @convention(c) (AnyObject, Selector) -> Int
        let getter = unsafeBitCast(controller.method(for: tabBarSelector), to: Getter.self)
        return UIView.ContentMode(rawValue: getter(controller, tabBarSelector))
    }
}

extension CYLTagButton {

    /**
     * The `contentMode` this tag's animated icon is made with: the value injected in its style (a section's style can differ
     * from its list's), else its host's `tagItemAnimationViewContentMode()` (the nearest host above it; before it joins the
     * hierarchy, the list that binds it), else the tab bar controller's
     * `tabBarItemAnimationViewContentMode()`, else aspect fit. Override it to choose the mode of one kind of tag. It may run
     * while the tag is being made (the animation view is made in init).
     */
    @objc open func tagItemAnimationViewContentMode() -> UIView.ContentMode {
        if let mode = style.animationContentMode {
            return mode
        }
        if let host = CYLTagAnimationContentModeResolver.host(of: self) ?? cylContentModeHost {
            return host.tagItemAnimationViewContentMode()
        }
        return CYLTagAnimationContentModeResolver.defaultMode(style: style, around: self)
    }
}

extension CYLTagListView: CYLTagAnimationContentModeProviding {
    /**
     * The `contentMode` of this list's animated icons: by default the injected `style.animationContentMode`, else the
     * hosting tab bar controller's `tabBarItemAnimationViewContentMode()`, else aspect fit.
     */
    @objc open func tagItemAnimationViewContentMode() -> UIView.ContentMode {
        CYLTagAnimationContentModeResolver.defaultMode(style: style, around: self)
    }
}

extension CYLClassifyMenuViewController: CYLTagAnimationContentModeProviding {
    /**
     * The `contentMode` of this menu's animated icons: by default the hosting tab bar controller's
     * `tabBarItemAnimationViewContentMode()`, else aspect fit.
     */
    @objc open func tagItemAnimationViewContentMode() -> UIView.ContentMode {
        CYLTagAnimationContentModeResolver.defaultMode(style: nil, around: view)
    }
}

extension CYLMultipleFilterController: CYLTagAnimationContentModeProviding {
    /**
     * The `contentMode` of this filter's animated icons: by default the hosting tab bar controller's
     * `tabBarItemAnimationViewContentMode()`, else aspect fit.
     */
    @objc open func tagItemAnimationViewContentMode() -> UIView.ContentMode {
        CYLTagAnimationContentModeResolver.defaultMode(style: nil, around: view)
    }
}

#if canImport(CYLAnimatedItemViews) || CYL_ANIMATION_ENGINE_AVAILABLE
#if canImport(CYLAnimatedItemViews)
import CYLAnimatedItem
import CYLAnimatedItemViews
#else
import CYLAnimatedItem
#endif

extension CYLTagButton {

    /// Installs the source once (setting it reloads the animation; a recycled cell keeps it).
    func cylInstallAnimationContentModeSource() {
        animationSource = CYLTagAnimationSource(button: self)
    }

    /// A new window, host or style may choose another mode; the view keeps the mode it was made with.
    func cylUpdateAnimationContentModeIfNeeded() {
        guard let view = animationView, view.contentMode != tagItemAnimationViewContentMode() else {
            return
        }
        // The reload makes a new view at its resting frame: an icon that was playing goes on (PR #74 review, item 2).
        let wasRunning = cylAnimationRunning
        reloadAnimation()
        if wasRunning {
            playAnimation()
        }
    }
}

/// The shared factory, asked with the tag's `tagItemAnimationViewContentMode()` instead of the component's fixed aspect fit.
private final class CYLTagAnimationSource: NSObject, CYLTabBarItemAnimationViewMaking {
    private weak var button: CYLTagButton?
    private var factory: CYLTabBarItemAnimationFactory { CYLTabBarItemAnimationFactory.shared() }

    init(button: CYLTagButton) {
        self.button = button
    }

    func animationView(url: URL, size: CGSize, contentMode: UIView.ContentMode) -> UIView? {
        factory.animationView(url: url, size: size, contentMode: button?.tagItemAnimationViewContentMode() ?? contentMode)
    }

    func player(for view: UIView?) -> CYLTabBarItemAnimationPlayer? {
        factory.player(for: view)
    }

    func isAnimationView(_ view: UIView?) -> Bool {
        factory.isAnimationView(view)
    }
}

#else

extension CYLTagButton {
    func cylInstallAnimationContentModeSource() {
        // No animation engine in this build: CYLAnimatedItemView has no `animationSource` to install.
    }

    func cylUpdateAnimationContentModeIfNeeded() {
        // No animation engine in this build: the component's built-in aspect fit is the only mode.
    }
}

#endif
