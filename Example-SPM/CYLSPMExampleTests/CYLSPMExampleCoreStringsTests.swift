//
//  CYLSPMExampleCoreStringsTests.swift
//  CYLSPMExampleTests
//
//  [EN] Checks that the library's localized strings load under Swift Package Manager: the core's string table
//       (<language>.lproj/CYLClassifyMenu.strings) is found in the package's bundle (Bundle.module), through the
//       public lookup only (CYLMenuLocalizedString and CYLMenuResources).
//  [CN] 检查库的本地化文字在 Swift Package Manager 下能加载：核心的字符串表（<语言>.lproj/CYLClassifyMenu.strings）
//       能在包自己的资源包（Bundle.module）中找到，只使用公开的查找接口（CYLMenuLocalizedString 与 CYLMenuResources）。
//

import XCTest
import CollectionViewClassifyMenu

final class CYLSPMExampleCoreStringsTests: XCTestCase {

    override func tearDown() {
        // [EN] The language is global state of the library: give it back. [CN] 语言是库的全局状态：测试后还原。
        CYLMenuResources.preferredLanguage = nil
        super.tearDown()
    }

    func testThePackageBundleHasTheThreeLanguages() {
        let languages = CYLMenuResources.availableLanguages
        XCTAssertTrue(languages.contains("en"), "languages: \(languages)")
        XCTAssertTrue(languages.contains("zh-Hans"), "languages: \(languages)")
        XCTAssertTrue(languages.contains("zh-Hant"), "languages: \(languages)")
    }

    func testEachLanguageReadsItsOwnString() {
        XCTAssertEqual(CYLMenuResources.localizedString(forKey: "CYLMenuExpand", language: "en"), "More")
        XCTAssertEqual(CYLMenuResources.localizedString(forKey: "CYLMenuExpand", language: "zh-Hans"), "更多")
        XCTAssertEqual(CYLMenuResources.localizedString(forKey: "CYLMenuCollapse", language: "zh-Hant"), "收合")
    }

    func testTheCoreLookupFollowsThePreferredLanguage() {
        CYLMenuResources.preferredLanguage = "zh-Hans"
        XCTAssertEqual(CYLMenuLocalizedString("CYLMenuTitle"), "分类")
        CYLMenuResources.preferredLanguage = "en"
        XCTAssertEqual(CYLMenuLocalizedString("CYLMenuTitle"), "Categories")
    }

    func testAMissingKeyComesBackAsTheKey() {
        XCTAssertEqual(CYLMenuResources.localizedString(forKey: "CYLSPMExampleNoSuchKey", language: "en"),
                       "CYLSPMExampleNoSuchKey")
    }
}
