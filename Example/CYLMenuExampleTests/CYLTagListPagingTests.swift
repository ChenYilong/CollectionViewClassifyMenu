//
//  CYLTagListPagingTests.swift
//  CYLMenuExampleTests
//
//  Section paging of the tag list (`sectionPageSize`), and no measuring before the list has a width.
//

import XCTest
import UIKit
import CollectionViewClassifyMenu

/// `sections` sections of `items` tags; counts the measurements of each section (the image is asked for on each).
private final class CYLPagingSource: NSObject, CYLMenuDataSource {
    var sections: [Int]
    var measured: [Int: Int] = [:]
    var blank: Set<IndexPath> = []

    init(sections: Int, items: Int) {
        self.sections = Array(repeating: items, count: sections)
    }

    func numberOfSectionsInMenu() -> Int { sections.count }
    func menuNumberOfItems(inSection section: Int) -> Int { sections[section] }
    func menuTitle(forSection section: Int) -> String { "Section \(section)" }
    func menuTitleForItem(at indexPath: IndexPath) -> String {
        blank.contains(indexPath) ? "" : "Tag \(indexPath.section)-\(indexPath.item)"
    }

    func menuImageForItem(at indexPath: IndexPath) -> UIImage? {
        measured[indexPath.section, default: 0] += 1
        return nil
    }

    func menuItemIsDeletable(at indexPath: IndexPath) -> Bool { true }
    func menuRemoveItem(at indexPath: IndexPath) { sections[indexPath.section] -= 1 }
}

private final class CYLPagingDelegate: NSObject, CYLMenuDelegate {
    var heights: [CGFloat] = []
    func menu(_ menu: Any, didChangeContentHeight height: CGFloat) { heights.append(height) }
}

/// A server: keeps each request so the test answers it.
private final class CYLPagingServer: NSObject, CYLMenuDelegate {
    var requests: [(count: Int, completion: (Bool) -> Void)] = []
    func menu(_ menu: Any, loadMoreSectionsAfter count: Int, completion: @escaping (Bool) -> Void) {
        requests.append((count, completion))
    }
}

/// A host that answers each request at once: it appends one short section with `appendSections`, then completes.
private final class CYLAppendingHost: NSObject, CYLMenuDelegate {
    var requests: [Int] = []
    func menu(_ menu: Any, loadMoreSectionsAfter count: Int, completion: @escaping (Bool) -> Void) {
        requests.append(count)
        let more = requests.count < 3
        (menu as? CYLTagListView)?.appendSections([cylPagingSection(count, items: 2)])
        completion(more)
    }
}

/// As `CYLAppendingHost`, but it completes first and appends afterwards.
private final class CYLLateAppendingHost: NSObject, CYLMenuDelegate {
    var requests: [Int] = []
    func menu(_ menu: Any, loadMoreSectionsAfter count: Int, completion: @escaping (Bool) -> Void) {
        requests.append(count)
        completion(requests.count < 3)
        (menu as? CYLTagListView)?.appendSections([cylPagingSection(count, items: 2)])
    }
}

private func cylPagingSection(_ section: Int, items: Int) -> [String: Any] {
    [CYLTagSectionKey.title: "Section \(section)",
     CYLTagSectionKey.items: (0..<items).map { [CYLTagItemKey.title: "Tag \(section)-\($0)"] }]
}

final class CYLTagListPagingTests: CYLMenuExampleTestCase {

    /// A list in a 320 × 700 window, every row shown.
    private func makeList(_ source: CYLPagingSource, pageSize: Int, scrolls: Bool = true) -> CYLTagListView {
        let list = CYLTagListView(frame: .zero)
        list.defaultVisibleRows = 0
        list.isScrollEnabled = scrolls
        list.sectionPageSize = pageSize
        list.menuDataSource = source
        show(list, size: CGSize(width: 320, height: 700))
        list.reloadMenuData()
        list.layoutIfNeeded()
        return list
    }

    private func collectionView(of list: CYLTagListView) -> UICollectionView {
        list.value(forKey: "collectionView") as! UICollectionView
    }

    func testAppendSectionsInsertsOnlyThePagesAlreadyRequested() {
        let list = CYLTagListView(configuration: [CYLTagListKey.sectionPageSize: 5,
                                                  CYLTagListKey.sections: (0..<3).map { cylPagingSection($0, items: 30) }])
        list.defaultVisibleRows = 0
        show(list, size: CGSize(width: 320, height: 700))
        list.layoutIfNeeded()
        XCTAssertEqual(list.loadedSectionCount, 3)
        XCTAssertTrue(list.appendSections((3..<14).map { cylPagingSection($0, items: 30) }))
        list.layoutIfNeeded()
        XCTAssertEqual(list.loadedSectionCount, 5, "the first page, filled from the appended sections")
        XCTAssertEqual(collectionView(of: list).numberOfSections, 5)
        list.loadMoreSections()
        XCTAssertEqual(list.loadedSectionCount, 10)
        XCTAssertTrue(list.appendSections([cylPagingSection(14, items: 30)]))
        list.layoutIfNeeded()
        XCTAssertEqual(list.loadedSectionCount, 10, "appending asks for no further page")
        XCTAssertEqual(collectionView(of: list).numberOfSections, 10)
    }

    /// The list is not full, so nothing can be scrolled: it has to ask again by itself.
    func testAppendSectionsThenCompletionAsksAgain() {
        let host = CYLAppendingHost()
        let list = CYLTagListView(configuration: [CYLTagListKey.sectionPageSize: 5,
                                                  CYLTagListKey.sections: [cylPagingSection(0, items: 2)]])
        list.defaultVisibleRows = 0
        list.menuDelegate = host
        show(list, size: CGSize(width: 320, height: 700))
        list.layoutIfNeeded()
        waitUntil { host.requests.count == 3 }
        XCTAssertEqual(host.requests, [1, 2, 3])
        XCTAssertEqual(list.loadedSectionCount, 4)
    }

    func testCompletionThenAppendSectionsAsksAgain() {
        let host = CYLLateAppendingHost()
        let list = CYLTagListView(configuration: [CYLTagListKey.sectionPageSize: 5,
                                                  CYLTagListKey.sections: [cylPagingSection(0, items: 2)]])
        list.defaultVisibleRows = 0
        list.menuDelegate = host
        show(list, size: CGSize(width: 320, height: 700))
        list.layoutIfNeeded()
        waitUntil { host.requests.count == 3 }
        XCTAssertEqual(host.requests, [1, 2, 3])
        XCTAssertEqual(list.loadedSectionCount, 4)
    }

    func testZeroPageSizeShowsEverySection() {
        let source = CYLPagingSource(sections: 12, items: 20)
        let list = makeList(source, pageSize: 0)
        XCTAssertEqual(collectionView(of: list).numberOfSections, 12)
        XCTAssertEqual(list.loadedSectionCount, 12)
        XCTAssertFalse(list.hasMoreSections)
    }

    func testShowsAndMeasuresTheFirstPageOnly() {
        let source = CYLPagingSource(sections: 30, items: 30)
        let list = makeList(source, pageSize: 5)
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        XCTAssertEqual(list.loadedSectionCount, 5)
        XCTAssertEqual(collectionView(of: list).numberOfSections, 5)
        XCTAssertTrue(list.hasMoreSections)
        XCTAssertNil(source.measured[5], "no later section is measured")
    }

    func testLoadMoreInsertsTheNextPageAndMeasuresOnlyIt() {
        let source = CYLPagingSource(sections: 12, items: 30)
        let list = makeList(source, pageSize: 5)
        let before = list.contentHeight
        source.measured = [:]
        list.loadMoreSections()
        list.layoutIfNeeded()
        XCTAssertEqual(list.loadedSectionCount, 10)
        XCTAssertEqual(collectionView(of: list).numberOfSections, 10)
        XCTAssertGreaterThan(list.contentHeight, before)
        XCTAssertEqual(list.contentHeight, list.heightThatFitsWidth(320), accuracy: 1)
        XCTAssertNotNil(source.measured[5])
        list.loadMoreSections()
        XCTAssertEqual(list.loadedSectionCount, 12)
        XCTAssertFalse(list.hasMoreSections)
        list.loadMoreSections()
        XCTAssertEqual(list.loadedSectionCount, 12)
    }

    func testScrollingNearTheEndLoadsTheNextPage() {
        let source = CYLPagingSource(sections: 30, items: 30)
        let list = makeList(source, pageSize: 5)
        let scroller = collectionView(of: list)
        scroller.setContentOffset(CGPoint(x: 0, y: scroller.contentSize.height - scroller.bounds.height), animated: false)
        waitUntil { list.loadedSectionCount == 10 }
        XCTAssertEqual(scroller.numberOfSections, 10)
    }

    func testShortPagesLoadUntilTheListIsFilled() {
        let source = CYLPagingSource(sections: 60, items: 2)
        let list = makeList(source, pageSize: 2)
        let scroller = collectionView(of: list)
        waitUntil { scroller.contentSize.height > scroller.bounds.height }
        XCTAssertLessThan(list.loadedSectionCount, 60)
    }

    func testAListThatDoesNotScrollShowsEverySection() {
        let source = CYLPagingSource(sections: 12, items: 20)
        let list = makeList(source, pageSize: 5, scrolls: false)
        XCTAssertEqual(list.loadedSectionCount, 12)
        XCTAssertEqual(collectionView(of: list).numberOfSections, 12)
    }

    func testSelectionInAnUnloadedSectionIsKept() {
        let source = CYLPagingSource(sections: 12, items: 30)
        let list = makeList(source, pageSize: 5)
        list.selectionMode = .multiple
        list.selectedIndexPaths = [ip(3, 11)]
        XCTAssertEqual(list.selectedIndexPaths, [ip(3, 11)])
        list.scroll(toSection: 11, animated: false)
        list.layoutIfNeeded()
        XCTAssertEqual(list.loadedSectionCount, 12)
        XCTAssertEqual(list.tagButton(at: ip(3, 11))?.isSelected, true)
    }

    func testReloadKeepsTheLoadedSections() {
        let source = CYLPagingSource(sections: 30, items: 30)
        let list = makeList(source, pageSize: 5)
        list.loadMoreSections()
        list.deleteItem(at: ip(0, 7))
        list.layoutIfNeeded()
        XCTAssertEqual(list.loadedSectionCount, 10)
        XCTAssertEqual(collectionView(of: list).numberOfItems(inSection: 7), 29)
        list.sectionPageSize = 3
        XCTAssertEqual(list.loadedSectionCount, 3, "a new page size starts again")
    }

    func testExpandingAnUnloadedSectionShowsItExpanded() {
        let source = CYLPagingSource(sections: 12, items: 30)
        let list = makeList(source, pageSize: 5)
        list.defaultVisibleRows = 1
        list.layoutIfNeeded()
        list.setExpanded(true, forSection: 11, animated: false)
        XCTAssertTrue(list.isSectionExpanded(11))
        list.scrollToItem(at: ip(29, 11), animated: false)
        XCTAssertEqual(list.numberOfVisibleItems(inSection: 11), 30)
    }

    func testConfigurationKeySetsThePageSize() {
        let sections = (0..<12).map { section in
            [CYLTagSectionKey.title: "Section \(section)",
             CYLTagSectionKey.items: (0..<20).map { [CYLTagItemKey.title: "Tag \($0)"] }] as [String: Any]
        }
        let list = CYLTagListView(configuration: [CYLTagListKey.sectionPageSize: 5, CYLTagListKey.sections: sections])
        XCTAssertEqual(list.sectionPageSize, 5)
        XCTAssertEqual(list.loadedSectionCount, 5)
    }

    private func makeServedList(_ source: CYLPagingSource, _ server: CYLPagingServer) -> CYLTagListView {
        let list = makeList(source, pageSize: 5)
        list.menuDelegate = server
        return list
    }

    func testNoSecondRequestWhileLoading() {
        let source = CYLPagingSource(sections: 3, items: 30)
        let server = CYLPagingServer()
        let list = makeServedList(source, server)
        XCTAssertTrue(list.hasMoreSections)
        list.loadMoreSections()
        list.loadMoreSections()
        XCTAssertEqual(server.requests.map { $0.count }, [3])
        source.sections += Array(repeating: 30, count: 8)
        server.requests[0].completion(true)
        list.layoutIfNeeded()
        XCTAssertEqual(list.loadedSectionCount, 8, "one page of the new sections")
        XCTAssertEqual(collectionView(of: list).numberOfSections, 8)
        XCTAssertNil(source.measured[8])
        server.requests[0].completion(true)
        XCTAssertEqual(list.loadedSectionCount, 8, "a second answer to one request is ignored")
    }

    func testRemoteCompletionFalseEndsPaging() {
        let source = CYLPagingSource(sections: 3, items: 30)
        let server = CYLPagingServer()
        let list = makeServedList(source, server)
        list.loadMoreSections()
        source.sections.append(30)
        server.requests[0].completion(false)
        list.layoutIfNeeded()
        XCTAssertEqual(collectionView(of: list).numberOfSections, 4)
        XCTAssertFalse(list.hasMoreSections)
        list.loadMoreSections()
        XCTAssertEqual(server.requests.count, 1)
        list.reloadMenuData()
        XCTAssertTrue(list.hasMoreSections, "a reload asks again")
    }

    func testScrollingToTheEndAsksTheDelegate() {
        let source = CYLPagingSource(sections: 5, items: 30)
        let server = CYLPagingServer()
        let list = makeServedList(source, server)
        let scroller = collectionView(of: list)
        scroller.setContentOffset(CGPoint(x: 0, y: scroller.contentSize.height - scroller.bounds.height), animated: false)
        waitUntil { server.requests.count == 1 }
        XCTAssertEqual(server.requests.first?.count, 5)
    }

    func testPageSizeZeroNeverAsksTheDelegate() {
        let source = CYLPagingSource(sections: 3, items: 2)
        let server = CYLPagingServer()
        let list = makeList(source, pageSize: 0)
        list.menuDelegate = server
        list.loadMoreSections()
        list.setNeedsLayout()
        list.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        XCTAssertTrue(server.requests.isEmpty)
        XCTAssertFalse(list.hasMoreSections)
    }

    /// A blank tag on a later page takes no room, as on the first.
    func testBlankTagOnALaterPageTakesNoRoom() {
        let source = CYLPagingSource(sections: 12, items: 30)
        source.blank = [ip(1, 7)]
        let list = makeList(source, pageSize: 5)
        list.loadMoreSections()
        list.layoutIfNeeded()
        let layout = collectionView(of: list).collectionViewLayout
        XCTAssertEqual(layout.layoutAttributesForItem(at: ip(1, 7))?.frame.width ?? 0, 0, accuracy: 0.5)
        let before = layout.layoutAttributesForItem(at: ip(0, 7))?.frame ?? .zero
        let after = layout.layoutAttributesForItem(at: ip(2, 7))?.frame ?? .zero
        XCTAssertEqual(after.minX - before.maxX, list.style.interitemSpacing, accuracy: 0.5)
    }

    func testNothingIsMeasuredBeforeTheListHasAWidth() {
        let source = CYLPagingSource(sections: 3, items: 10)
        let delegate = CYLPagingDelegate()
        let list = CYLTagListView(frame: .zero)
        list.menuDelegate = delegate
        list.menuDataSource = source
        list.reloadMenuData()
        XCTAssertTrue(source.measured.isEmpty)
        XCTAssertEqual(list.contentHeight, 0)
        XCTAssertTrue(delegate.heights.isEmpty)
        show(list, size: CGSize(width: 320, height: 700))
        list.layoutIfNeeded()
        XCTAssertFalse(source.measured.isEmpty)
        XCTAssertGreaterThan(list.contentHeight, 0)
        XCTAssertEqual(list.contentHeight, list.heightThatFitsWidth(320), accuracy: 1)
        XCTAssertEqual(delegate.heights.last, list.contentHeight)
    }
}
