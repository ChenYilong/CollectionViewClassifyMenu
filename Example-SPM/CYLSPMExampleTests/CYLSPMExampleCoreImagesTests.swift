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
        let names = ["cyl_trash", "home_btn_more_normal", "home_btn_more_selected", "cyl_fold_chevron", "cyl_more",
                     "cyl_tag_plus", "home_btn_shrink", "tag_btn_background_highlighted", "btn_slide_normal",
                     "btn_slide_selected"]
        for name in names {
            let image = try XCTUnwrap(CYLMenuResources.image(named: name), "image \(name) did not load")
            XCTAssertGreaterThan(image.size.width, 0, name)
            XCTAssertGreaterThan(image.size.height, 0, name)
        }
    }

    func testTheCatalogTemplateImagesStayTemplates() throws {
        for name in ["cyl_fold_chevron", "cyl_more", "cyl_tag_plus"] {
            let image = try XCTUnwrap(CYLMenuResources.image(named: name), name)
            XCTAssertEqual(image.renderingMode, .alwaysTemplate, name)
        }
    }

    func testAnUnknownImageIsNil() {
        XCTAssertNil(CYLMenuResources.image(named: "cyl_spm_example_no_such_image"))
    }
}
