import Flutter
import UIKit
import XCTest

// If your plugin has been explicitly set to "type: .dynamic" in the Package.swift,
// you will need to add your plugin as a dependency of RunnerTests within Xcode.

@testable import cyl_collection_view_classify_menu

// The plugin has no `getPlatformVersion` call (the Flutter template's test): its platform view is made by Flutter with a
// frame and a registrar, so a unit test here pins only the name of its view type, which the Dart side must match.
class RunnerTests: XCTestCase {

  func testThePlatformViewTypeIsNamed() {
    XCTAssertFalse(CylTagListPlugin.viewType.isEmpty)
  }

}
