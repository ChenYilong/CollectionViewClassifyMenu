//
//  CYLTagButton+AnimationContentMode.swift
//  CollectionViewClassifyMenu
//
//  [EN] The display mode (`contentMode`) of a tag's animated icon comes from CYLTabBarController's API
//       `-[CYLTabBarController tabBarItemAnimationViewContentMode]`, the one the tab bar's own animated icons use. Its
//       default implementation returns aspect fit; a subclass of the controller that overrides it changes the tags inside
//       it too. A tag with no tab bar controller around it uses that default. Every engine applies the mode
//       (`CYLTabBarItemAnimationFactory` sets it on the view; Lottie forwards it, PAG maps it to its scale mode). Owner,
//       2026-12-09 (issue #9 follow-up).
//  [CN] 标签动效图标的显示模式（`contentMode`）来自 CYLTabBarController 的 API `-[CYLTabBarController tabBarItemAnimationViewContentMode]`，
//       即 TabBar 自身动效图标使用的接口。其默认实现返回 aspect fit；重写它的控制器子类也会改变其中的标签。没有 TabBar 控制器包裹的标签使用
//       该默认值。每个引擎都会应用该模式（`CYLTabBarItemAnimationFactory` 设置到视图上；Lottie 转发，PAG 映射为其缩放模式）。
//
//  Swift Package Manager only: the mirror's animated item modules always build the engine there, so
//  `CYLAnimatedItemView.animationSource` exists. CocoaPods keeps the component's built-in aspect fit.
//

#if canImport(CYLAnimatedItemViews)
import UIKit
import CYLAnimatedItem
import CYLAnimatedItemViews

extension CYLTagButton {

    /**
     * The `contentMode` the tag's animated icon is made with: the hosting tab bar controller's
     * `tabBarItemAnimationViewContentMode()`, or its default implementation's aspect fit when the tag is not inside one.
     */
    @objc public var animationContentMode: UIView.ContentMode {
        Self.tabBarController(of: self).flatMap(Self.animationContentMode(of:)) ?? .scaleAspectFit
    }

    /// Installs the source once (setting it reloads the animation; a recycled cell keeps it).
    func cylInstallAnimationContentModeSource() {
        animationSource = CYLTagAnimationSource(button: self)
    }

    /// Joined a window: a tab bar controller that overrides the mode may be around it now; the view keeps its creation mode.
    func cylUpdateAnimationContentModeIfNeeded() {
        guard window != nil, let view = animationView, view.contentMode != animationContentMode else {
            return
        }
        reloadAnimation()
    }

    private static let contentModeSelector = NSSelectorFromString("tabBarItemAnimationViewContentMode")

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
    private static func animationContentMode(of controller: UITabBarController) -> UIView.ContentMode? {
        guard controller.responds(to: contentModeSelector) else {
            return nil
        }
        typealias Getter = @convention(c) (AnyObject, Selector) -> Int
        let getter = unsafeBitCast(controller.method(for: contentModeSelector), to: Getter.self)
        return UIView.ContentMode(rawValue: getter(controller, contentModeSelector))
    }
}

/// The shared factory, asked with the tag's `animationContentMode` instead of the component's fixed aspect fit.
private final class CYLTagAnimationSource: NSObject, CYLTabBarItemAnimationViewMaking {
    private weak var button: CYLTagButton?
    private var factory: CYLTabBarItemAnimationFactory { CYLTabBarItemAnimationFactory.shared() }

    init(button: CYLTagButton) {
        self.button = button
    }

    func animationView(url: URL, size: CGSize, contentMode: UIView.ContentMode) -> UIView? {
        factory.animationView(url: url, size: size, contentMode: button?.animationContentMode ?? contentMode)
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
    func cylInstallAnimationContentModeSource() {}
    func cylUpdateAnimationContentModeIfNeeded() {}
}

#endif
