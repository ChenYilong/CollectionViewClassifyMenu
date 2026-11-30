//
//  CYLTagButtonStaticImageTests.swift
//  CYLTagEditorExampleTests
//
//  CYLTagButton's static image and delete indicator. The tag inherits CYLAnimatedItemView's display priority
//  (https://github.com/ChenYilong/CYLTabBarController/blob/feat/cross-platform-components/docs/Animated-Item.md).
//  The tests of an app without an animation engine were removed on 2026-11-30: this example now links the Swift Lottie
//  engine, which the flat tab bar needs (owner's decision).
//

import XCTest
import UIKit
import CYLTabBarController
import CollectionViewClassifyMenu
@testable import CYLTagEditorExample

final class CYLTagButtonStaticImageTests: CYLTagEditorTestCase {

    private func animationFile() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("cyl-tag-static.json")
        try Data(#"{"v":"5.7.0","fr":30,"ip":0,"op":30,"w":24,"h":24,"layers":[]}"#.utf8).write(to: url)
        return url
    }

    func testAStaticImageWinsAndATitleAloneShowsNoPlaceholder() throws {
        let url = try animationFile()
        let image = UIImage(systemName: "star")
        let withImage = CYLTagButton(title: "Star", image: image, animationURL: url)
        XCTAssertTrue(withImage.imageView.image === image, "A static image wins over the placeholder")
        let titleOnly = CYLTagButton(title: "Star", image: nil)
        titleOnly.layoutIfNeeded()
        XCTAssertNil(titleOnly.imageView.image, "A title without an icon never shows a placeholder")
        XCTAssertEqual(titleOnly.imageView.frame.size, .zero)
    }

    func testTheDeleteIndicatorIsTheAccessory() {
        let tag = CYLTagButton(title: "Swift", image: nil)
        XCTAssertTrue(tag.accessoryView === tag.deleteIndicatorLabel)
        XCTAssertTrue(tag.deleteIndicatorLabel.isHidden)
        tag.showsDeleteIndicator = true
        tag.frame.size = tag.intrinsicContentSize
        tag.layoutIfNeeded()
        XCTAssertFalse(tag.deleteIndicatorLabel.isHidden)
        XCTAssertGreaterThan(tag.deleteIndicatorLabel.frame.minX, tag.titleLabel.frame.maxX)
        XCTAssertNotNil(tag.deleteIndicatorLabel.accessibilityLabel, "Named for the accessory's VoiceOver action")
        XCTAssertEqual(tag.accessibilityLabel, "Swift")
    }
}
