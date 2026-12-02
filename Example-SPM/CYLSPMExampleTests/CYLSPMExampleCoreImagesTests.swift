//
//  CYLSPMExampleCoreImagesTests.swift
//  CYLSPMExampleTests
//
//  [EN] Checks that the library's images load under Swift Package Manager: the folder bundle
//       CYLClassifyMenuImages.bundle is copied into the package's bundle (Bundle.module) and its files are found
//       through the public lookups (CYLMenuResources.imagesBundle and CYLMenuResources.image(named:)).
//  [CN] 检查库的图片在 Swift Package Manager 下能加载：文件夹资源包 CYLClassifyMenuImages.bundle 被复制进包自己的
//       资源包（Bundle.module），其中的文件能通过公开的查找接口（CYLMenuResources.imagesBundle 与
//       CYLMenuResources.image(named:)）找到。
//

import XCTest
import UIKit
import CollectionViewClassifyMenu

final class CYLSPMExampleCoreImagesTests: XCTestCase {

    func testTheImagesFolderBundleIsInThePackageBundle() throws {
        let imagesBundle = try XCTUnwrap(CYLMenuResources.imagesBundle, "CYLClassifyMenuImages.bundle is missing")
        let parent = imagesBundle.bundleURL.deletingLastPathComponent().resolvingSymlinksInPath().path
        XCTAssertEqual(parent, CYLMenuResources.bundle.bundleURL.resolvingSymlinksInPath().path)
    }

    func testTheCoreImagesLoad() throws {
        for name in ["cyl_trash", "home_btn_more_normal", "home_btn_more_selected"] {
            let image = try XCTUnwrap(CYLMenuResources.image(named: name), "image \(name) did not load")
            XCTAssertGreaterThan(image.size.width, 0, name)
            XCTAssertGreaterThan(image.size.height, 0, name)
        }
    }

    func testAnUnknownImageIsNil() {
        XCTAssertNil(CYLMenuResources.image(named: "cyl_spm_example_no_such_image"))
    }
}
