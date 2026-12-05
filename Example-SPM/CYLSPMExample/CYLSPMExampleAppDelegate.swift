//
//  CYLSPMExampleAppDelegate.swift
//  CYLSPMExample
//
//  [EN] An app that adds CYLTabBarController and CollectionViewClassifyMenu through Swift Package Manager only (no
//       CocoaPods): a tab bar with two tabs, a tag list and a page about the integration. It shows the SwiftPM setup on
//       purpose, so it builds its tabs in code and has no plus button (the other examples use a configuration file
//       and a plus button with its own page).
//  [CN] 只通过 Swift Package Manager（不用 CocoaPods）接入 CYLTabBarController 和 CollectionViewClassifyMenu 的 App：
//       两个 Tab，一个标签列表，一个说明集成方式的页面。本示例专门演示 SwiftPM 接入，所以 Tab 在代码中创建，没有
//       PlusButton（其他示例使用配置文件和带页面的 PlusButton）。
//

import UIKit
import CYLSPMExampleTabBar

@main
final class CYLSPMExampleAppDelegate: UIResponder, UIApplicationDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        true
    }

    /**
     [EN] The tab bar: the tag list and the integration page, each in a navigation controller.
     [CN] TabBar：标签列表和集成说明页，各自放在导航控制器中。
     */
    static func makeTabBarController() -> CYLTabBarController {
        let tags = UINavigationController(rootViewController: CYLSPMExampleTagListViewController())
        let about = UINavigationController(rootViewController: CYLSPMExampleAboutViewController())
        let attributes: [[AnyHashable: Any]] = [
            [cylTabBarItemTitle: CYLSPMExampleLocalizedString("标签"),
             cylTabBarItemImage: UIImage(systemName: "tag") as Any,
             cylTabBarItemSelectedImage: UIImage(systemName: "tag.fill") as Any],
            [cylTabBarItemTitle: CYLSPMExampleLocalizedString("集成"),
             cylTabBarItemImage: UIImage(systemName: "shippingbox") as Any,
             cylTabBarItemSelectedImage: UIImage(systemName: "shippingbox.fill") as Any]
        ]
        return CYLTabBarController(viewControllers: [tags, about], tabBarItemsAttributes: attributes)
    }
}

/**
 [EN] The window of the app's scene: apps built with the iOS 27 SDK must adopt the scene lifecycle, otherwise UIKit
 stops them at launch.
 [CN] App 场景的窗口：用 iOS 27 SDK 编译的 App 必须采用场景生命周期，否则 UIKit 在启动时终止它。
 */
final class CYLSPMExampleSceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = CYLSPMExampleAppDelegate.makeTabBarController()
        window.makeKeyAndVisible()
        self.window = window
    }
}
