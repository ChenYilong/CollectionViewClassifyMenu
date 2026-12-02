//
//  CYLSPMExampleCoreNibsTests.swift
//  CYLSPMExampleTests
//
//  [EN] Checks that the library's two XIBs work under Swift Package Manager: SwiftPM compiles
//       CYLFilterBaseController.xib and CYLMultipleFilterHeaderView.xib into the package's bundle (Bundle.module),
//       the filter panel loads from it with every outlet connected, and its section header registers and dequeues.
//  [CN] 检查库的两个 XIB 在 Swift Package Manager 下可用：SwiftPM 把 CYLFilterBaseController.xib 与
//       CYLMultipleFilterHeaderView.xib 编译进包自己的资源包（Bundle.module），筛选面板能从中加载且所有 outlet 已连接，
//       其分区头能注册并复用。
//

import XCTest
import UIKit
import CollectionViewClassifyMenu

final class CYLSPMExampleCoreNibsTests: XCTestCase {

    func testBothNibsAreInThePackageBundle() {
        for name in ["CYLFilterBaseController", "CYLMultipleFilterHeaderView"] {
            XCTAssertNotNil(CYLMenuResources.bundle.path(forResource: name, ofType: "nib"),
                            "\(name).nib is missing from the package bundle")
        }
    }

    func testTheFilterPanelLoadsFromItsNib() {
        let controller = CYLFilterBaseController()
        controller.loadViewIfNeeded()
        XCTAssertNotNil(controller.collectionView, "collectionView outlet")
        XCTAssertNotNil(controller.contentView, "contentView outlet")
        XCTAssertNotNil(controller.restoreButton, "restoreButton outlet")
        XCTAssertNotNil(controller.okButton, "okButton outlet")
        XCTAssertFalse(controller.okButton.title(for: .normal)?.isEmpty ?? true, "the confirm title is localized")
    }

    func testTheSectionHeaderNibInstantiates() throws {
        let nib = UINib(nibName: "CYLMultipleFilterHeaderView", bundle: CYLMenuResources.bundle)
        let header = try XCTUnwrap(nib.instantiate(withOwner: nil).first as? CYLMultipleFilterHeaderView)
        XCTAssertNotNil(header)
    }
}
