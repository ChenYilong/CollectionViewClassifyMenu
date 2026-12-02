//
//  CYLSPMExamplePrivacyManifestTests.swift
//  CYLSPMExampleTests
//
//  [EN] Checks that the library's privacy manifest is in its package bundle under Swift Package Manager: Apple
//       reads PrivacyInfo.xcprivacy from the bundle of each package, and the library declares no tracking, no
//       tracking domains, no collected data and no required-reason API.
//  [CN] 检查库的隐私清单在 Swift Package Manager 下位于包自己的资源包中：Apple 从每个包的资源包读取
//       PrivacyInfo.xcprivacy；库声明不追踪、无追踪域名、不收集数据、不使用需说明原因的 API。
//

import XCTest
import CollectionViewClassifyMenu

final class CYLSPMExamplePrivacyManifestTests: XCTestCase {

    private func manifest() throws -> [String: Any] {
        let url = try XCTUnwrap(CYLMenuResources.bundle.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"),
                                "PrivacyInfo.xcprivacy is not in the package bundle")
        let data = try Data(contentsOf: url)
        let plist = try PropertyListSerialization.propertyList(from: data, options: [], format: nil)
        return try XCTUnwrap(plist as? [String: Any])
    }

    func testThePrivacyManifestIsInThePackageBundle() throws {
        XCTAssertFalse(try manifest().isEmpty)
    }

    func testTheManifestDeclaresNothingCollected() throws {
        let manifest = try manifest()
        XCTAssertEqual(manifest["NSPrivacyTracking"] as? Bool, false)
        XCTAssertEqual((manifest["NSPrivacyTrackingDomains"] as? [Any])?.count, 0)
        XCTAssertEqual((manifest["NSPrivacyCollectedDataTypes"] as? [Any])?.count, 0)
        XCTAssertEqual((manifest["NSPrivacyAccessedAPITypes"] as? [Any])?.count, 0)
    }
}
