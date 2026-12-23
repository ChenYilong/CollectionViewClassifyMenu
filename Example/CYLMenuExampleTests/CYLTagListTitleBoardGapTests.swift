//
//  CYLTagListTitleBoardGapTests.swift
//  CYLMenuExampleTests
//
//  CYLTagListView: a list title is as close to the board below it as a section header is to its board (docs/tag-section-style.md,
//  "The list title is the header of the board below it"; Android `CYLTagTitleBoardGapTest`). The title's frame never changes.
//

import XCTest
import UIKit
import CollectionViewClassifyMenu
@testable import CYLMenuExample

final class CYLTagListTitleBoardGapTests: CYLMenuExampleTestCase {

    private let width: CGFloat = 320
    private let headerGap = CYLSectionStyleMetrics.headerBoardTitlePadding / 2 + CYLSectionStyleMetrics.headerBoardSpacing
    private let inset: CGFloat = 10

    private func shown(_ source: CYLExampleMenuSource, title: String? = "List title", sectionHeaders: Bool = false,
                       configure: (CYLMenuStyle) -> Void = { _ in }) -> CYLTagListView {
        let view = showTagList(source, width: width)
        let style = CYLMenuStyle()
        configure(style)
        view.style = style
        view.showsSectionHeaders = sectionHeaders
        view.title = title
        view.layoutIfNeeded()
        view.probe.layOut()
        return view
    }

    private func box(_ view: CYLTagListView) -> CGFloat {
        ceil(CYLTagButton.height(for: view.titleStyle, traitCollection: view.traitCollection))
    }

    private func line(_ view: CYLTagListView) -> CGFloat {
        ceil(view.titleStyle.titleFont(for: .normal, traitCollection: view.traitCollection).lineHeight)
    }

    /// Where the list (its collection view) starts, below the title area.
    private func listTop(_ view: CYLTagListView) -> CGFloat {
        view.probe.collectionView.frame.minY
    }

    /// The text line of the title ends here, in the list's coordinates (the title's box starts `inset` from the top).
    private func titleTextBottom(_ view: CYLTagListView) -> CGFloat {
        inset + (box(view) - line(view)) / 2 + line(view)
    }

    private func boardTop(_ view: CYLTagListView, section: Int = 0) -> CGFloat {
        let frame = view.probe.collectionView.collectionViewLayout.layoutAttributesForDecorationView(
            ofKind: "CYLTagListSectionCard", at: ip(0, section))?.frame ?? .null
        return listTop(view) + frame.minY
    }

    func testTheBoardFollowsTheListTitleAsCloselyAsASectionHeader() {
        let source = CYLMenuFixtures.source(itemCount: 6, sections: 1)
        let view = shown(source)
        XCTAssertEqual(boardTop(view) - titleTextBottom(view), headerGap, accuracy: 0.5, "8: half the padding plus the spacing")
        withExtendedLifetime(source) {}
    }

    func testTheTitleKeepsItsFrame() {
        let source = CYLMenuFixtures.source(itemCount: 6, sections: 1)
        let view = shown(source)
        let title = view.subviews.first { $0 is CYLTagButton }
        XCTAssertEqual(title?.frame.minY ?? -1, inset, accuracy: 0.01)
        XCTAssertEqual(title?.frame.height ?? -1, box(view), accuracy: 0.01)
        withExtendedLifetime(source) {}
    }

    func testTheListHeightFollowsTheNewTitleArea() {
        let source = CYLMenuFixtures.source(itemCount: 6, sections: 1)
        let view = shown(source)
        XCTAssertEqual(view.contentHeight, view.heightThatFitsWidth(width), accuracy: 1)
        let plain = shown(source, title: nil)
        let saved = (inset + box(view) + inset) - listTop(view)
        XCTAssertGreaterThan(saved, 0, "the title area is shorter than the old one")
        XCTAssertEqual(view.contentHeight - plain.contentHeight, listTop(view), accuracy: 1)
        withExtendedLifetime(source) {}
    }

    func testAFirstSectionWithItsOwnHeaderKeepsTheOldArea() {
        let source = CYLMenuFixtures.source(itemCount: 6, sections: 2)
        let view = shown(source, sectionHeaders: true)
        XCTAssertEqual(listTop(view), inset + box(view) + inset, accuracy: 0.01)
        withExtendedLifetime(source) {}
    }

    func testAHeaderDividerKeepsTheOldArea() {
        let source = CYLMenuFixtures.source(itemCount: 6, sections: 1)
        let view = shown(source) { $0.headerSeparatorStyle = .line }
        XCTAssertEqual(listTop(view), inset + box(view) + inset, accuracy: 0.01)
        withExtendedLifetime(source) {}
    }

    func testAStackedTitleStyleKeepsTheOldArea() {
        let source = CYLMenuFixtures.source(itemCount: 6, sections: 1)
        let view = showTagList(source, width: width)
        view.showsSectionHeaders = false
        let stacked = CYLMenuStyle()
        stacked.imagePlacement = .top
        view.titleStyle = stacked
        view.title = "List title"
        view.layoutIfNeeded()
        view.probe.layOut()
        XCTAssertEqual(listTop(view), inset + box(view) + inset, accuracy: 0.01)
        withExtendedLifetime(source) {}
    }

    func testTheGapHoldsWithLargeDynamicTypeText() throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("traitOverrides needs iOS 17") }
        let source = CYLMenuFixtures.source(itemCount: 6, sections: 1)
        let view = shown(source)
        view.traitOverrides.preferredContentSizeCategory = .accessibilityExtraLarge
        view.updateTraitsIfNeeded()
        view.reloadMenuData()
        view.layoutIfNeeded()
        view.probe.layOut()
        XCTAssertEqual(boardTop(view) - titleTextBottom(view), headerGap, accuracy: 0.5)
        withExtendedLifetime(source) { /* keeps the data source alive until the assertions are done */ }
    }

    func testTheGapHoldsRightToLeft() {
        let source = CYLMenuFixtures.source(itemCount: 6, sections: 1)
        let view = shown(source)
        view.semanticContentAttribute = .forceRightToLeft
        view.setNeedsLayout()
        view.layoutIfNeeded()
        view.probe.layOut()
        XCTAssertEqual(boardTop(view) - titleTextBottom(view), headerGap, accuracy: 0.5)
        let title = view.subviews.first { $0 is CYLTagButton }
        XCTAssertEqual(title?.frame.maxX ?? -1, width - view.style.sectionInsets.left, accuracy: 0.5, "at the leading edge")
        withExtendedLifetime(source) { /* keeps the data source alive until the assertions are done */ }
    }

    /// The decision is kept for one layout pass only: a style change before the next pass is followed.
    func testTheNextLayoutPassDecidesAgain() {
        let source = CYLMenuFixtures.source(itemCount: 6, sections: 1)
        let view = shown(source)
        let style = CYLMenuStyle()
        style.headerSeparatorStyle = .line
        view.style = style
        view.layoutIfNeeded()
        XCTAssertEqual(listTop(view), inset + box(view) + inset, accuracy: 0.01)
        withExtendedLifetime(source) { /* keeps the data source alive until the assertions are done */ }
    }

    func testLaterSectionsAreUnchanged() {
        let source = CYLMenuFixtures.source(itemCount: 6, sections: 2)
        let view = shown(source)
        let first = view.probe.collectionView.collectionViewLayout.layoutAttributesForDecorationView(
            ofKind: "CYLTagListSectionCard", at: ip(0, 0))?.frame ?? .null
        let second = view.probe.collectionView.collectionViewLayout.layoutAttributesForDecorationView(
            ofKind: "CYLTagListSectionCard", at: ip(0, 1))?.frame ?? .null
        XCTAssertEqual(second.minY - first.maxY, view.style.sectionInsets.bottom + view.style.sectionInsets.top, accuracy: 0.5)
        withExtendedLifetime(source) {}
    }
}
