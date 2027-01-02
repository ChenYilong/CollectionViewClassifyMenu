//
//  CYLTagAnimationFrameTests.swift
//  CYLMenuExampleTests
//
//  A tag's animated icon keeps the frame it was paused on: off screen, and after its cell was reused.
//

import XCTest
import UIKit
@testable import CollectionViewClassifyMenu
import CYLAnimatedItem
@testable import CYLMenuExample

final class CYLTagAnimationFrameTests: CYLMenuExampleTestCase {

    private var list: CYLTagListView!
    private var collection: UICollectionView!

    /**
     * A fixed delay, only where `waitUntil` cannot serve: a player loading (nothing to poll before it plays), a tag that must
     * not move, or a progress window shorter than the predicate's polling interval (about a second).
     */
    private func spin(_ seconds: TimeInterval) {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
    }

    private func button(section: Int) -> CYLTagButton? {
        (collection.cellForItem(at: ip(0, section)) as? CYLTagListCell)?.button
    }

    private func scroll(to y: CGFloat) {
        collection.setContentOffset(CGPoint(x: 0, y: y), animated: false)
        list.layoutIfNeeded()
        spin(0.05)
        visibleButtons().forEach { $0.cylPauseForScroll() }
    }

    private func visibleButtons() -> [CYLTagButton] {
        collection.visibleCells.compactMap { ($0 as? CYLTagListCell)?.button }
    }

    /**
     * Pauses the first tag of every visible section of `section` onwards, scrolls far enough for its cell to be reused and
     * back: the tag goes on from the frame it was paused on.
     */
    private func checkSavedFrames(from section: Int, file: StaticString = #filePath, line: UInt = #line) throws {
        list = CYLTagListView(configuration: CYLManyAnimationsViewController.configuration(repeating: 6))
        list.animationLoops = true
        list.playsAnimationsOnDisplay = true
        show(list, size: CGSize(width: 393, height: 700))
        list.layoutIfNeeded()
        collection = try XCTUnwrap(list.value(forKey: "collectionView") as? UICollectionView)
        collection.scrollToItem(at: ip(0, section), at: .top, animated: false)
        list.layoutIfNeeded()
        let top = collection.contentOffset.y
        spin(1)
        visibleButtons().forEach { $0.cylPauseForScroll() }
        spin(0.4)
        var saved: [Int: CGFloat] = [:]
        for visible in section..<collection.numberOfSections {
            saved[visible] = button(section: visible)?.cylCurrentFrame
        }
        XCTAssertFalse(saved.isEmpty, file: file, line: line)
        for step in 1...12 { scroll(to: top + CGFloat(step) * 450) }
        for section in saved.keys {
            XCTAssertNil(button(section: section), "Section \(section) must be off screen", file: file, line: line)
        }
        for step in (0...11).reversed() { scroll(to: top + CGFloat(step) * 450) }
        spin(0.4)
        for (section, frame) in saved.sorted(by: { $0.key < $1.key }) {
            let button = try XCTUnwrap(button(section: section), file: file, line: line)
            let name = button.animationURL?.lastPathComponent ?? ""
            // A pause does not hold a PAG or SVGA player (CYLTabBarController): only its frame read at the pause is kept.
            let held = name.hasSuffix(".json")
            let shown = try XCTUnwrap(held ? button.animationPlayer?.progress : button.cylCurrentFrame)
            // The distance round the loop: a saved frame near the end may show just past the start.
            let distance = abs(shown - frame)
            // PAG and SVGA play on between the bind and the pause.
            XCTAssertLessThan(min(distance, 1 - distance), held ? 0.15 : 0.3, name, file: file, line: line)
        }
    }

    func testLottieAndPAGShowTheSavedFrameAfterTheCellIsReused() throws {
        try checkSavedFrames(from: 0)
    }

    /// A tag bound while the list scrolls holds its saved frame, and plays from it when the scroll ends.
    func testATagBoundDuringAScrollHoldsItsSavedFrameAndPlaysFromItAfterwards() throws {
        list = CYLTagListView(configuration: CYLManyAnimationsViewController.configuration(repeating: 1))
        list.animationLoops = true
        show(list, size: CGSize(width: 393, height: 700))
        list.layoutIfNeeded()
        collection = try XCTUnwrap(list.value(forKey: "collectionView") as? UICollectionView)
        spin(0.5)
        let tag = try XCTUnwrap(button(section: 0))
        tag.cylShow(savedFrame: 0.5, playing: true, scrolling: true)
        spin(0.3)
        XCTAssertEqual(try XCTUnwrap(tag.animationPlayer?.progress), 0.5, accuracy: 0.02, "Held during the scroll")
        XCTAssertEqual(try XCTUnwrap(tag.cylCurrentFrame), 0.5, accuracy: 0.001)
        tag.cylResumeAfterScroll()
        spin(0.15)
        let shown = try XCTUnwrap(tag.animationPlayer?.progress)
        XCTAssertGreaterThan(shown, 0.5, "Goes on from the saved frame")
        XCTAssertLessThan(shown, 0.9)
    }

    /// The end of a scroll does not restart a tag that left the screen; showing it again does.
    func testATagOffScreenStaysOnItsFrameWhenTheScrollEnds() throws {
        list = CYLTagListView(configuration: CYLManyAnimationsViewController.configuration(repeating: 1))
        list.animationLoops = true
        list.playsAnimationsOnDisplay = true
        show(list, size: CGSize(width: 393, height: 700))
        list.layoutIfNeeded()
        collection = try XCTUnwrap(list.value(forKey: "collectionView") as? UICollectionView)
        spin(0.5)
        let cell = try XCTUnwrap(collection.cellForItem(at: ip(0, 0)))
        let tag = try XCTUnwrap(button(section: 0))
        list.collectionView(collection, didEndDisplaying: cell, forItemAt: ip(0, 0))
        spin(0.2)
        let frame = try XCTUnwrap(tag.animationPlayer?.progress)
        tag.cylResumeAfterScroll()
        spin(0.3)
        XCTAssertEqual(try XCTUnwrap(tag.animationPlayer?.progress), frame, accuracy: 0.001)
        list.collectionView(collection, willDisplay: cell, forItemAt: ip(0, 0))
        waitUntil { tag.animationPlayer?.progress != frame }
        XCTAssertNotEqual(try XCTUnwrap(tag.animationPlayer?.progress), frame, accuracy: 0.001)
    }

    /// The first tag of the first section whose file ends in `suffix`, shown and started.
    private func startedTag(_ suffix: String, loops: Bool) throws -> CYLTagButton {
        list = CYLTagListView(configuration: CYLManyAnimationsViewController.configuration(repeating: 1))
        list.animationLoops = loops
        // The demo pages its sections; the file looked for may be past the first page.
        list.sectionPageSize = 0
        show(list, size: CGSize(width: 393, height: 700))
        list.layoutIfNeeded()
        collection = try XCTUnwrap(list.value(forKey: "collectionView") as? UICollectionView)
        let source = try XCTUnwrap(list.menuDataSource)
        let section = try XCTUnwrap((0..<source.numberOfSectionsInMenu()).first {
            source.menuAnimationURLForItem?(at: ip(0, $0))?.pathExtension == suffix
        })
        collection.scrollToItem(at: ip(0, section), at: .top, animated: false)
        list.layoutIfNeeded()
        spin(0.5)
        return try XCTUnwrap(button(section: section))
    }

    /// Bound mid-scroll: the player itself is on the saved frame, then plays from it.
    func testLottieAndPAGPlayersGoOnFromTheSavedFrame() throws {
        for suffix in ["json", "pag"] {
            let tag = try startedTag(suffix, loops: true)
            tag.cylShow(savedFrame: 0.5, playing: true, scrolling: true)
            spin(0.3)
            XCTAssertEqual(try XCTUnwrap(tag.animationPlayer?.progress), 0.5, accuracy: 0.02, suffix)
            tag.cylResumeAfterScroll()
            spin(0.15)
            let shown = try XCTUnwrap(tag.animationPlayer?.progress)
            XCTAssertGreaterThan(shown, 0.51, suffix)
            XCTAssertLessThan(shown, 0.9, suffix)
            closeHostWindow()
        }
    }

    /// An SVGA view cannot go on from a frame: a saved frame is not set on it, and it animates during the scroll as before.
    func testSVGAIgnoresTheSavedFrameAndAnimates() throws {
        let tag = try startedTag("svga", loops: true)
        tag.cylShow(savedFrame: 0.5, playing: true, scrolling: true)
        spin(0.1)
        let first = try XCTUnwrap(tag.animationPlayer?.progress)
        waitUntil { tag.animationPlayer?.progress != first }
    }

    /// An icon that plays once still reports its end after it showed a saved frame.
    func testAnIconThatPlaysOnceReportsItsEndAfterASavedFrame() throws {
        for suffix in ["json", "pag"] {
            let tag = try startedTag(suffix, loops: false)
            var ended = false
            tag.onAnimationEnd = { ended = true }
            tag.cylShow(savedFrame: 0.5, playing: true, scrolling: true)
            tag.cylResumeAfterScroll()
            waitUntil { ended }
            XCTAssertTrue(ended, suffix)
            closeHostWindow()
        }
    }
}
