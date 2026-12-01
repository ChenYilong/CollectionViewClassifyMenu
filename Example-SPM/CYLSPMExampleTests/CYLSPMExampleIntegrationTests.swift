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
        let titles = controller.tabBar.items?.map { $0.title ?? "" } ?? []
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
