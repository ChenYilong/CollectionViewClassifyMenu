//
//  CYLTagListFoldingTests.swift
//  CYLMenuExampleTests
//
//  CYLTagListView: fold styles (footer chevron, truncate, header button, inline fold cell), heights and reloads.
//

import XCTest
import UIKit
import CollectionViewClassifyMenu
@testable import CYLMenuExample

final class CYLTagListFoldingTests: CYLMenuExampleTestCase {

    func testFooterChevronFoldsAndReportsHeight() {
        let source = CYLMenuFixtures.source(itemCount: 30, sections: 1)
        let view = showTagList(source, width: 320)
        let delegate = CYLRecordingMenuDelegate()
        view.menuDelegate = delegate
        view.showsSectionHeaders = false
        view.defaultVisibleRows = 2
        view.foldStyle = .footerChevron
        view.layoutIfNeeded()
        let tags = view.probe

        XCTAssertTrue(view.canFoldSection(0))
        XCTAssertGreaterThan(view.numberOfRows(inSection: 0), 2)
        let collapsed = tags.numberOfItems(inSection: 0)
        XCTAssertLessThan(collapsed, 30)
        XCTAssertEqual(collapsed, view.numberOfVisibleItems(inSection: 0))
        let collapsedHeight = view.contentHeight
        XCTAssertEqual(collapsedHeight, view.heightThatFitsWidth(320), accuracy: 1)
        XCTAssertEqual(view.intrinsicContentSize.height, collapsedHeight, accuracy: 0.5)
        XCTAssertNotNil(tags.footer(inSection: 0))
        captureScreen(named: "test-fold-footer-chevron-folded")

        view.setExpanded(true, forSection: 0, animated: false)
        XCTAssertTrue(view.isSectionExpanded(0))
        XCTAssertEqual(tags.numberOfItems(inSection: 0), 30)
        XCTAssertGreaterThan(view.contentHeight, collapsedHeight)
        XCTAssertEqual(view.contentHeight, view.heightThatFitsWidth(320), accuracy: 1)
        XCTAssertEqual(delegate.lastHeight, view.contentHeight, accuracy: 0.5)
        view.assertItemsFit()
        captureScreen(named: "test-fold-footer-chevron-expanded")

        view.setExpanded(false, forSection: 0, animated: false)
        XCTAssertEqual(tags.numberOfItems(inSection: 0), collapsed)
        XCTAssertEqual(delegate.events, ["expand 0", "collapse 0"])
    }

    func testTruncateStyleShowsRowsWithoutControls() {
        let source = CYLMenuFixtures.source(itemCount: 30, sections: 1)
        let view = showTagList(source, width: 320)
        view.showsSectionHeaders = false
        view.defaultVisibleRows = 2
        view.foldStyle = .truncate
        view.layoutIfNeeded()
        let tags = view.probe
        XCTAssertLessThan(tags.numberOfItems(inSection: 0), 30)
        XCTAssertNil(tags.footer(inSection: 0))
        XCTAssertNil(tags.header(inSection: 0))
    }

    func testHeaderButtonFoldsEachSectionIndependently() {
        let source = CYLMenuFixtures.source(itemCount: 20, sections: 2)
        let view = showTagList(source, width: 320)
        view.foldStyle = .headerButton
        view.defaultVisibleRows = 1
        view.layoutIfNeeded()
        let tags = view.probe
        let fold = tags.headerFoldButton(inSection: 0)
        XCTAssertNotNil(fold, "The fold control is a tag view (CYLTagFoldButton)")
        XCTAssertFalse(fold?.isHidden ?? true)
        XCTAssertEqual(fold?.title, view.style.expandTitle)
        XCTAssertEqual(view.foldControl.position, .headerTrailing, "foldStyle sets foldControl")
        fold?.sendActions(for: .touchUpInside)
        XCTAssertTrue(view.isSectionExpanded(0))
        XCTAssertFalse(view.isSectionExpanded(1))
        XCTAssertEqual(tags.numberOfItems(inSection: 0), 20)
        XCTAssertLessThan(tags.numberOfItems(inSection: 1), 20)
        captureScreen(named: "test-fold-header-button")
    }

    func testReloadKeepsValidStateAndDropsStaleState() {
        let source = CYLMenuFixtures.source(itemCount: 30, sections: 2)
        let view = showTagList(source, width: 320)
        view.foldStyle = .headerButton
        view.selectedIndexPaths = [ip(1, 0), ip(20, 1)]
        view.setExpanded(true, forSection: 1, animated: false)
        source.sections = CYLMenuFixtures.source(itemCount: 5, sections: 1).sections
        view.reloadMenuData()
        XCTAssertEqual(view.selectedIndexPaths, [ip(1, 0)])
        XCTAssertFalse(view.isSectionExpanded(1))
        XCTAssertEqual(view.probe.collectionView.numberOfSections, 1)
    }

    // MARK: Inline fold cell

    func testInlineFoldCellIsAsTallAsItsRowLikeAnyOtherTag() {
        // Every tag has its own, taller style; the fold cell's natural height is the list's (30), so it is stretched.
        let view = CYLTagListView(frame: .zero)
        view.foldControl = CYLMenuFoldControl(position: .tail, content: .icon)
        view.defaultVisibleRows = 2
        view.addTags((0..<30).map { CYLTag(title: "Tag \(String(format: "%02d", $0))") })
        let tall = CYLMenuStyle()
        tall.itemHeight = 80
        view.tags.forEach { $0.style = tall }
        show(view, size: CGSize(width: 320, height: 700))
        view.layoutIfNeeded()
        let tags = view.probe
        tags.layOut()
        let visible = view.numberOfVisibleItems(inSection: 0)
        XCTAssertLessThan(visible, 30)
        let fold = tags.itemFrame(at: ip(visible, 0))
        XCTAssertGreaterThanOrEqual(fold?.height ?? 0, 80, "The fold cell is stretched like any tag of its row")
        for item in 0..<visible {
            if let frame = tags.itemFrame(at: ip(item, 0)), frame.minY == fold?.minY {
                XCTAssertEqual(frame.height, fold?.height ?? -1, accuracy: 0.5, "The fold cell's row shares one height")
            }
        }
        view.maxItemHeight = view.style.itemHeight
        view.layoutIfNeeded()
        tags.layOut()
        XCTAssertEqual(tags.itemFrame(at: ip(view.numberOfVisibleItems(inSection: 0), 0))?.height ?? 0,
                       view.style.itemHeight, accuracy: 0.5, "maxItemHeight limits the fold cell too")
    }

    /// A collapsed section whose last shown row is one tag too wide to share it with the fold cell: the tag is narrowed,
    /// so the cell trails it and the section keeps `defaultVisibleRows` rows.
    func testTheTailFoldCellTrailsAWideLastTag() {
        for wraps in [false, true] {
            assertTailFoldCellTrailsAWideLastTag(wraps: wraps)
        }
    }

    func testTheTailFoldCellTrailsAWideTallerLastTag() {
        for wraps in [false, true] {
            assertTailFoldCellTrailsAWideLastTag(wraps: wraps, lastRowHeight: 70)
        }
    }

    func testTheTailFoldCellTrailsAWideLastTagAtItsMinimumWidth() {
        for wraps in [false, true] {
            assertTailFoldCellTrailsAWideLastTag(wraps: wraps, minimumWidth: 60)
        }
    }

    func testTheTailFoldCellTrailsAWideLastTagBesideABlankTag() {
        for wraps in [false, true] {
            assertTailFoldCellTrailsAWideLastTag(wraps: wraps, blank: true)
        }
    }

    private func assertTailFoldCellTrailsAWideLastTag(wraps: Bool, lastRowHeight: CGFloat? = nil,
                                                      minimumWidth: CGFloat = 0, blank: Bool = false,
                                                      file: StaticString = #filePath, line: UInt = #line) {
        var titles = ["Compare with the system UITabBar", "Push to a system UITabBarController",
                      "Push to another CYLFlatDesignTabBarController", "Hidden one", "Hidden two"]
        if blank {
            titles.insert("", at: 3)
        }
        let view = CYLTagListView(frame: .zero)
        let control = CYLMenuFoldControl(position: .tail, content: .icon)
        control.minimumWidth = minimumWidth
        view.foldControl = control
        view.defaultVisibleRows = 3
        view.style.titleMaxLines = wraps ? CYLTagTitleMaxLines.unlimited : CYLTagTitleMaxLines.single
        view.addTags(titles.map { CYLTag(title: $0) })
        if let lastRowHeight {
            let tall = CYLMenuStyle()
            tall.itemHeight = lastRowHeight
            tall.titleMaxLines = view.style.titleMaxLines
            view.tags[2].style = tall
            view.reloadMenuData()
        }
        show(view, size: CGSize(width: 700, height: 600))
        view.layoutIfNeeded()
        view.probe.layOut()
        // The widest tag's own width, then a list just wide enough for it, not for it and the fold cell.
        guard let wide = view.probe.itemFrame(at: ip(2, 0))?.width else {
            XCTFail("The third tag is laid out", file: file, line: line)
            return
        }
        let width = ceil(wide + view.style.sectionInsets.left + view.style.sectionInsets.right
                         + view.style.sectionContentInsets.left + view.style.sectionContentInsets.right) + 8
        view.frame.size.width = width
        view.layoutIfNeeded()
        view.probe.layOut()
        XCTAssertTrue(view.canFoldSection(0), file: file, line: line)
        let visible = view.numberOfVisibleItems(inSection: 0)
        XCTAssertEqual(visible, blank ? 4 : 3, file: file, line: line)
        let shown = (0..<3).compactMap { view.probe.itemFrame(at: ip($0, 0)) }
        guard shown.count == 3, let fold = view.probe.itemFrame(at: ip(visible, 0)) else {
            XCTFail("Three tags and the fold cell are laid out", file: file, line: line)
            return
        }
        XCTAssertEqual(fold.midY, shown[2].midY, accuracy: 0.5, "The fold cell trails the last tag, wraps \(wraps)",
                       file: file, line: line)
        XCTAssertEqual(Set((shown + [fold]).map { $0.minY }).count, 3, "Three rows, wraps \(wraps)",
                       file: file, line: line)
        XCTAssertEqual(fold.height, shown[2].height, accuracy: 0.5, file: file, line: line)
        XCTAssertGreaterThanOrEqual(fold.width, fold.height - 0.5, "Round", file: file, line: line)
        XCTAssertGreaterThanOrEqual(fold.width, minimumWidth - 0.5, file: file, line: line)
        XCTAssertGreaterThanOrEqual(shown[2].height, (lastRowHeight ?? 0) - 0.5, file: file, line: line)
        XCTAssertLessThan(shown[2].width, wide, file: file, line: line)
        XCTAssertEqual(view.heightThatFitsWidth(width), view.contentHeight, accuracy: 0.5, file: file, line: line)
        view.assertItemsFit(file: file, line: line)
        captureScreen(named: "test-fold-tail-wide-last-tag-\(wraps)-\(Int(lastRowHeight ?? 0))-\(Int(minimumWidth))-\(blank)")
        // Expanded, every tag has its own width again.
        view.setExpanded(true, forSection: 0, animated: false)
        view.layoutIfNeeded()
        view.probe.layOut()
        XCTAssertGreaterThanOrEqual(view.probe.itemFrame(at: ip(2, 0))?.width ?? 0, wide - 0.5, file: file, line: line)
        view.assertItemsFit(file: file, line: line)
    }

    /// A tag that would be narrower than the control is not narrowed: it keeps its width and the control wraps.
    func testTheTailFoldCellWrapsWhenTheLastTagCannotBeNarrowed() {
        let view = CYLTagListView(frame: .zero)
        let control = CYLMenuFoldControl(position: .tail, content: .icon)
        control.minimumWidth = 200
        view.foldControl = control
        view.defaultVisibleRows = 1
        view.addTags(["Push to another CYLFlatDesignTabBarController", "Hidden one", "Hidden two"]
                        .map { CYLTag(title: $0) })
        show(view, size: CGSize(width: 360, height: 600))
        view.layoutIfNeeded()
        view.probe.layOut()
        XCTAssertEqual(view.numberOfVisibleItems(inSection: 0), 1)
        guard let tag = view.probe.itemFrame(at: ip(0, 0)), let fold = view.probe.itemFrame(at: ip(1, 0)) else {
            XCTFail("The tag and the fold cell are laid out")
            return
        }
        XCTAssertGreaterThan(tag.width, 200, "Not narrowed to make room")
        XCTAssertGreaterThanOrEqual(fold.minY, tag.maxY)
        XCTAssertEqual(fold.width, 200, accuracy: 0.5)
        view.assertItemsFit()
    }

    /// A section that does not fold has no tag narrower than the collapsed control either.
    func testNoTagIsNarrowerThanTheTailControlInASectionThatDoesNotFold() {
        let view = CYLTagListView(frame: .zero)
        let control = CYLMenuFoldControl(position: .tail, content: .icon)
        control.minimumWidth = 80
        view.foldControl = control
        view.addTags(["a", "b"].map { CYLTag(title: $0) })
        show(view, size: CGSize(width: 320, height: 300))
        view.layoutIfNeeded()
        view.probe.layOut()
        XCTAssertFalse(view.canFoldSection(0))
        XCTAssertGreaterThanOrEqual(view.probe.itemFrame(at: ip(0, 0))?.width ?? 0, 79.5)
    }

    /// The tail control is as wide as its row is high (round) at every height, `minimumWidth` only widens it, and no
    /// tag is narrower than the control's own width.
    func testInlineFoldCellWidthFollowsTheRowHeight() {
        func layout(itemHeight: CGFloat, minimumWidth: CGFloat) -> (fold: CGSize, leastTag: CGFloat) {
            let view = CYLTagListView(frame: .zero)
            let style = CYLMenuStyle()
            style.itemHeight = itemHeight
            view.style = style
            let control = CYLMenuFoldControl(position: .tail, content: .icon)
            control.minimumWidth = minimumWidth
            view.foldControl = control
            view.defaultVisibleRows = 2
            view.addTags((0..<60).map { CYLTag(title: "\($0 % 10)") })
            show(view, size: CGSize(width: 320, height: 700))
            view.layoutIfNeeded()
            view.probe.layOut()
            let visible = view.numberOfVisibleItems(inSection: 0)
            let fold = view.probe.itemFrame(at: ip(visible, 0))?.size ?? .zero
            let tags = (0..<visible).compactMap { view.probe.itemFrame(at: ip($0, 0))?.width }
            return (fold, tags.min() ?? 0)
        }
        for height in [30, 53, 70] as [CGFloat] {
            let round = layout(itemHeight: height, minimumWidth: 0)
            XCTAssertGreaterThanOrEqual(round.fold.height, height - 0.5)
            XCTAssertEqual(round.fold.width, round.fold.height, accuracy: 0.5, "Round, height \(height)")
            XCTAssertGreaterThanOrEqual(round.leastTag, round.fold.width - 0.5)
            XCTAssertEqual(layout(itemHeight: height, minimumWidth: 1).fold.width, round.fold.width, accuracy: 0.5,
                           "A smaller minimum changes nothing")
        }
        let wide = layout(itemHeight: 30, minimumWidth: 80)
        XCTAssertEqual(wide.fold.width, 80, accuracy: 0.5)
        XCTAssertGreaterThanOrEqual(wide.leastTag, 79.5, "No tag narrower than the control")
    }

    /// The list's `leading` alignment does not reach the fold control: its chevron stays centered in a wide control.
    func testInlineFoldChevronIsCenteredInALeadingList() throws {
        let view = CYLTagListView(frame: .zero)
        let style = CYLMenuStyle()
        style.contentAlignment = .leading
        style.itemHeight = 70
        view.style = style
        let control = CYLMenuFoldControl(position: .tail, content: .icon)
        control.minimumWidth = 80
        view.foldControl = control
        view.defaultVisibleRows = 2
        view.addTags((0..<30).map { CYLTag(title: "Tag \(String(format: "%02d", $0))") })
        show(view, size: CGSize(width: 320, height: 700))
        view.layoutIfNeeded()
        view.probe.layOut()
        let visible = view.numberOfVisibleItems(inSection: 0)
        let button = try XCTUnwrap((view.probe.cell(at: ip(visible, 0)) as? CYLTagFoldCell)?.foldButton)
        button.layoutIfNeeded()
        let chevron = button.imageView.convert(button.imageView.bounds, to: button)
        XCTAssertEqual(chevron.midX, button.bounds.midX, accuracy: 1)
    }

    /// The fold cell joins the last visible row first; a tag it pushes out is no member of that row, so its (taller)
    /// height no longer counts for the tags that stay, and a fold cell pushed to the next row is a member of that row.
    func testTagsPushedOutByTheInlineFoldCellDoNotSetTheRowHeight() {
        for width in stride(from: 240, through: 400, by: 7) {
            let view = CYLTagListView(frame: .zero)
            view.foldControl = CYLMenuFoldControl(position: .tail, content: .icon)
            view.defaultVisibleRows = 1
            view.addTags((0..<30).map { CYLTag(title: "Tag \(String(format: "%02d", $0))") })
            show(view, size: CGSize(width: CGFloat(width), height: 700))
            view.layoutIfNeeded()
            let visible = view.numberOfVisibleItems(inSection: 0)
            guard visible < 30 else {
                continue
            }
            // Make every hidden tag taller: none of them is shown, so no shown row may change its height.
            let tall = CYLMenuStyle()
            tall.itemHeight = 80
            let before = view.heightThatFitsWidth(CGFloat(width))
            for index in visible..<30 {
                view.tags[index].style = tall
            }
            view.reloadMenuData()
            view.layoutIfNeeded()
            XCTAssertEqual(view.numberOfVisibleItems(inSection: 0), visible, "width \(width)")
            XCTAssertEqual(view.heightThatFitsWidth(CGFloat(width)), before, accuracy: 0.5,
                           "A hidden tag sets no row height, width \(width)")
            let tags = view.probe
            tags.layOut()
            let fold = tags.itemFrame(at: ip(visible, 0))
            for item in 0..<visible {
                XCTAssertEqual(tags.itemFrame(at: ip(item, 0))?.height ?? 0, fold?.height ?? -1, accuracy: 0.5,
                               "Shown tags and the fold cell share their row's height, width \(width)")
            }
        }
    }

    func testInlineFoldCellIsTheLastTagAndTogglesTheSection() {
        let source = CYLMenuFixtures.source(itemCount: 14, sections: 1)
        let view = showTagList(source, width: 320)
        let delegate = CYLRecordingMenuDelegate()
        view.menuDelegate = delegate
        view.foldControl = CYLMenuFoldControl(position: .tail, content: .icon)
        view.defaultVisibleRows = 2
        view.reloadMenuData()
        view.layoutIfNeeded()
        let tags = view.probe
        tags.layOut()
        XCTAssertTrue(view.canFoldSection(0))
        XCTAssertFalse(view.isSectionExpanded(0))
        let visible = view.numberOfVisibleItems(inSection: 0)
        XCTAssertLessThan(visible, 14)
        // Folded: the visible tags, then the fold cell, all on the two visible rows.
        XCTAssertEqual(tags.numberOfItems(inSection: 0), visible + 1)
        let fold = tags.cell(at: ip(visible, 0))
        XCTAssertTrue(fold is CYLTagFoldCell, "The chevron is the last tag")
        XCTAssertEqual(fold?.accessibilityIdentifier, CYLTagListAccessibilityIdentifier.foldControl)
        XCTAssertTrue(fold?.accessibilityTraits.contains(.button) ?? false)
        XCTAssertEqual(fold?.accessibilityLabel, "分组 0 更多")
        XCTAssertTrue((fold as? CYLTagFoldCell)?.foldButton.foldControl?.usesDefaultImage ?? false, "The bundle's chevron")
        let rows = Set((0...visible).compactMap { tags.itemFrame(at: ip($0, 0))?.minY })
        XCTAssertEqual(rows.count, 2, "The fold cell ends the second row")
        view.assertItemsFit()
        captureScreen(named: "test-fold-inline-folded")
        // A tap on it expands: every tag, then the fold cell again.
        tags.tap(item: visible, section: 0)
        tags.layOut()
        XCTAssertTrue(view.isSectionExpanded(0))
        XCTAssertEqual(view.numberOfVisibleItems(inSection: 0), 14)
        XCTAssertEqual(tags.numberOfItems(inSection: 0), 15)
        XCTAssertTrue(tags.cell(at: ip(14, 0)) is CYLTagFoldCell)
        XCTAssertEqual(tags.cell(at: ip(14, 0))?.accessibilityLabel, "分组 0 收起")
        XCTAssertEqual(delegate.events, ["expand 0"], "The tap toggles the section, it selects no tag")
        view.assertItemsFit()
        captureScreen(named: "test-fold-inline-expanded")
        // And collapses again.
        tags.tap(item: 14, section: 0)
        XCTAssertFalse(view.isSectionExpanded(0))
        XCTAssertEqual(tags.numberOfItems(inSection: 0), visible + 1)
        XCTAssertEqual(delegate.events, ["expand 0", "collapse 0"])
        withExtendedLifetime(source) {}
    }

    func testInlineFoldCellIsHiddenWhenTagsFillExactlyTheDefaultVisibleRows() {
        // At 320 pt two of these tags fit in a row, so four tags are exactly two rows.
        let source = CYLMenuFixtures.source(itemCount: 4, sections: 1)
        let view = showTagList(source, width: 320)
        view.foldControl = CYLMenuFoldControl(position: .tail, content: .icon)
        view.defaultVisibleRows = 2
        view.reloadMenuData()
        view.layoutIfNeeded()
        XCTAssertEqual(view.numberOfRows(inSection: 0), 2, "The setup is exactly defaultVisibleRows rows")
        XCTAssertFalse(view.canFoldSection(0))
        XCTAssertEqual(view.numberOfVisibleItems(inSection: 0), 4)
        XCTAssertEqual(view.probe.numberOfItems(inSection: 0), 4, "No fold cell")
        withExtendedLifetime(source) {}
    }

    func testInlineFoldCellIsHiddenWhenEverythingFits() {
        let source = CYLMenuFixtures.source(itemCount: 2, sections: 1)
        let view = showTagList(source, width: 390)
        view.foldControl = CYLMenuFoldControl(position: .tail, content: .icon)
        view.defaultVisibleRows = 2
        view.reloadMenuData()
        view.layoutIfNeeded()
        XCTAssertFalse(view.canFoldSection(0))
        XCTAssertEqual(view.probe.numberOfItems(inSection: 0), 2, "No fold cell")
        withExtendedLifetime(source) {}
    }
}
