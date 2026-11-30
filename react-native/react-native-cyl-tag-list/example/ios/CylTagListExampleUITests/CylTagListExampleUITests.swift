//
//  CylTagListExampleUITests.swift
//  CylTagListExampleUITests
//
//  The React Native example on iOS, driven through accessibility (labels and identifiers, never coordinates): the
//  playback controls, a tag tap, the classify menu with the filter, and the conditions restored after a relaunch.
//

import XCTest

final class CylTagListExampleUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        // The labels below are the English ones, whatever the simulator's language is.
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-CYLStill", "1"]
    }

    /// Text views whose label matches a format like "BEGINSWITH %@".
    private func text(_ predicate: String, _ value: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label \(predicate) %@", value)).firstMatch
    }

    /// A tag of the native list: a cell with the core's identifier `CYLTagListItem`, not a text of the places list.
    private func element(labelBeginningWith prefix: String) -> XCUIElement {
        app.cells.matching(NSPredicate(format: "identifier == 'CYLTagListItem' AND label BEGINSWITH %@", prefix)).firstMatch
    }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// A page under CYLTabBar is full screen (docs/instructions/examples.md): the tags scroll under the bar, and at
    /// the end the last one is above it. The plus button is the bar's highest part.
    private func assertTheLastTagScrollsAboveTheTabBar() {
        let plus = app.buttons["Post"].firstMatch
        XCTAssertTrue(plus.waitForExistence(timeout: 10))
        let tags = app.cells.matching(NSPredicate(format: "identifier == 'CYLTagListItem'"))
        XCTAssertTrue(tags.firstMatch.waitForExistence(timeout: 10))
        for _ in 0..<6 {
            app.swipeUp()
        }
        let bottom = tags.allElementsBoundByIndex.map(\.frame.maxY).max() ?? .infinity
        XCTAssertLessThanOrEqual(bottom, plus.frame.minY, "The last row is hidden by the tab bar")
        attach("tags-end")
    }

    func testTagListControlsAndClassifyMenu() {
        // A clean start: the conditions of earlier runs are cleared through the page's own reset below.
        app.launch()
        assertTheLastTagScrollsAboveTheTabBar()
        // Back at the top, where the controls' first tags are.
        app.terminate()
        app.launch()

        // Tags tab: the 2x step and a tag tap reaching JavaScript.
        app.buttons["speed-2"].firstMatch.tap()
        XCTAssertTrue(text("==", "Speed 2.00x").waitForExistence(timeout: 5))
        element(labelBeginningWith: "Search").tap()
        XCTAssertTrue(text("BEGINSWITH", "Selected: Search").waitForExistence(timeout: 5))
        attach("tags")

        // Classify tab (CYLTabBarController's tab bar): every place, then Sichuan.
        app.buttons["Classify"].firstMatch.tap()
        let reset = app.buttons["Reset"].firstMatch
        XCTAssertTrue(reset.waitForExistence(timeout: 10))
        reset.tap()
        XCTAssertTrue(text("==", "All · All · All · 83").waitForExistence(timeout: 5))
        // Each category shows one row; "Sichuan" is in the folded rows of "Eat".
        app.descendants(matching: .any)["Eat More"].firstMatch.tap()
        XCTAssertTrue(element(labelBeginningWith: "Sichuan").waitForExistence(timeout: 5))
        element(labelBeginningWith: "Sichuan").tap()
        XCTAssertTrue(text("ENDSWITH", " · All · All · 3").waitForExistence(timeout: 5))

        // The filter sheet: Guangzhou, then OK.
        app.buttons["Filter"].firstMatch.tap()
        let guangzhou = element(labelBeginningWith: "Guangzhou")
        XCTAssertTrue(guangzhou.waitForExistence(timeout: 5))
        guangzhou.tap()
        attach("filter-sheet")
        app.buttons["OK"].firstMatch.tap()
        XCTAssertTrue(text("ENDSWITH", " · Guangzhou · All · 1").waitForExistence(timeout: 5))
        attach("classify-filter")

        // Saved in the database: a relaunch restores the conditions.
        app.terminate()
        app.launch()
        app.buttons["Classify"].firstMatch.tap()
        XCTAssertTrue(text("ENDSWITH", " · Guangzhou · All · 1").waitForExistence(timeout: 10))
        app.buttons["Reset"].firstMatch.tap()
        XCTAssertTrue(text("==", "All · All · All · 83").waitForExistence(timeout: 5))
    }
}
