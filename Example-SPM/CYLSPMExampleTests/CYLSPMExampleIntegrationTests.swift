//
//  CYLSPMExampleIntegrationTests.swift
//  CYLSPMExampleTests
//
//  [EN] Checks that the libraries added through Swift Package Manager work in the app: the tab bar has its two tabs
//       and the tag list shows its tags.
//  [CN] 检查通过 Swift Package Manager 接入的库在 App 中可用：TabBar 有两个 Tab，标签列表显示标签。
//

import XCTest
import CYLTabBarController
import CollectionViewClassifyMenu
@testable import CYLSPMExample

final class CYLSPMExampleIntegrationTests: XCTestCase {

    func testTheTabBarHasTheTagListAndTheIntegrationPage() {
        let controller = CYLSPMExampleAppDelegate.makeTabBarController()
        XCTAssertEqual(controller.viewControllers?.count, 2)
        // [EN] Each page's own tab bar item: CYLTabBarController fills the bar's items only once its view loads.
        // [CN] 每个页面自己的 TabBar item：CYLTabBarController 在视图加载后才填充 TabBar 的 items。
        let titles = controller.viewControllers?.map { $0.tabBarItem.title ?? "" } ?? []
        XCTAssertEqual(titles, [CYLSPMExampleLocalizedString("标签"), CYLSPMExampleLocalizedString("集成")])
    }

    func testTheTagListShowsItsTags() {
        let page = CYLSPMExampleTagListViewController()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = page
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        page.view.layoutIfNeeded()
        XCTAssertEqual(page.dataSource.tags.count, 6)
        XCTAssertGreaterThan(page.tagListView.heightThatFitsWidth(390), 0)
    }
}
