//
//  CYLLeftAlignedLayoutSwiftTests.swift
//  CollectionViewClassifyMenuTests
//
//  Upstream issue #21 of mokagio/UICollectionViewLeftAlignedLayout ("a Swift port"): the layout is used from Swift
//  with non-optional types. The layout's own tests are in CYLCollectionViewLeftAlignedLayoutTests.m.
//

import XCTest
import CollectionViewClassifyMenu

private final class CYLSwiftLayoutSource: NSObject, UICollectionViewDataSource, UICollectionViewDelegateLeftAlignedLayout {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { 12 }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        collectionView.dequeueReusableCell(withReuseIdentifier: "cell", for: indexPath)
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        CGSize(width: 60 + CGFloat(indexPath.item % 4) * 25, height: 30)
    }
}

/**
 * Counts the lookups of item attributes made from outside the layout.
 */
private final class CYLCountingLayout: CYLCollectionViewLeftAlignedLayout {
    var itemLookups = 0

    override func layoutAttributesForItem(at indexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        itemLookups += 1
        return super.layoutAttributesForItem(at: indexPath)
    }
}

private final class CYLLargeLayoutSource: NSObject, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    let count: Int

    init(count: Int) {
        self.count = count
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { count }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        collectionView.dequeueReusableCell(withReuseIdentifier: "cell", for: indexPath)
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        CGSize(width: 40 + CGFloat(indexPath.item % 7) * 30, height: 30)
    }
}

final class CYLLeftAlignedLayoutSwiftTests: XCTestCase {

    /**
     * Moved from CYLCollectionViewClassifyMenuLayoutTests.m (Objective-C cannot subclass the Swift layout): one
     * lookup per item, so finding an item's row never asks the layout for the previous items again.
     */
    func testLargeTagSetDoesNotRecursivelyRecomputePreviousItems() {
        let layout = CYLCountingLayout()
        let source = CYLLargeLayoutSource(count: 1200)
        let collectionView = UICollectionView(frame: CGRect(x: 0, y: 0, width: 320, height: 240), collectionViewLayout: layout)
        collectionView.dataSource = source
        collectionView.delegate = source
        collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "cell")
        collectionView.reloadData()
        collectionView.layoutIfNeeded()
        layout.itemLookups = 0
        for item in 0..<source.count {
            XCTAssertNotNil(layout.layoutAttributesForItem(at: IndexPath(item: item, section: 0)))
        }
        XCTAssertEqual(layout.itemLookups, source.count)
        let frames = (0..<source.count).compactMap { layout.layoutAttributesForItem(at: IndexPath(item: $0, section: 0))?.frame }
        for (index, frame) in frames.enumerated().dropFirst() {
            XCTAssertFalse(frame.intersects(frames[index - 1]), "Items \(index - 1) and \(index) overlap")
        }
    }

    /// Lays `count` items of one section out and scrolls through all of them; returns the seconds it took.
    private func layOutAndScroll(count: Int) -> TimeInterval {
        let layout = CYLCollectionViewLeftAlignedLayout()
        let source = CYLLargeLayoutSource(count: count)
        let start = CACurrentMediaTime()
        let collectionView = UICollectionView(frame: CGRect(x: 0, y: 0, width: 375, height: 667), collectionViewLayout: layout)
        collectionView.dataSource = source
        collectionView.delegate = source
        collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "cell")
        collectionView.reloadData()
        collectionView.layoutIfNeeded()
        let maxY = collectionView.contentSize.height - collectionView.bounds.height
        var y: CGFloat = 0
        while y <= maxY {
            collectionView.contentOffset.y = y
            collectionView.layoutIfNeeded()
            y += 600
        }
        let elapsed = CACurrentMediaTime() - start
        XCTAssertNotNil(layout.layoutAttributesForItem(at: IndexPath(item: count - 1, section: 0)))
        return elapsed
    }

    /**
     * Upstream issue #29 ("about 2,000 items: stutters, then quits"; a stack overflow from the recursive row search):
     * one section of 10,000 items lays out and scrolls without a crash, and 10 times the items take at most about 20
     * times as long (linear, not quadratic).
     */
    func testTenThousandItemsInOneSectionGrowLinearly() {
        _ = layOutAndScroll(count: 200) // warm-up
        // The best of three for each size: one pause of a shared CI runner during a single run (another job on the host, a
        // simulator stall) must not read as quadratic growth (PR #74 review, second round).
        let small = (0..<3).map { _ in layOutAndScroll(count: 1_000) }.min() ?? 0
        let large = (0..<3).map { _ in layOutAndScroll(count: 10_000) }.min() ?? 0
        print(String(format: "CYLPerf leftAlignedLayout items=1000 time=%.3fs items=10000 time=%.3fs ratio=%.1f",
                     small, large, large / max(small, 0.001)))
        XCTAssertLessThan(large, max(small, 0.05) * 20, "1,000 items: \(small) s; 10,000 items: \(large) s")
    }

    /**
     * Upstream issue #26 and PR #31 (full-width cells on 3x screens: a fractional y put a cell on the previous row;
     * the PR adds FLT_EPSILON). Rows are found by vertical center with a tolerance instead, for every row alignment:
     * each full-width cell has a row of its own, inside the insets, with no overlap.
     */
    func testFullWidthCellsWithFractionalHeightsForEveryAlignment() {
        final class Source: NSObject, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
            func collectionView(_: UICollectionView, numberOfItemsInSection _: Int) -> Int { 12 }
            func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
                collectionView.dequeueReusableCell(withReuseIdentifier: "cell", for: indexPath)
            }
            func collectionView(_: UICollectionView, layout _: UICollectionViewLayout,
                                sizeForItemAt indexPath: IndexPath) -> CGSize {
                CGSize(width: 414 - 32, height: 44.333333 + CGFloat(indexPath.item % 3) * 0.333333)
            }
        }
        let source = Source()
        for alignment in [CYLTagRowAlignment.leading, .center, .trailing] {
            let layout = CYLCollectionViewLeftAlignedLayout()
            layout.rowAlignment = alignment
            layout.sectionInset = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)
            layout.minimumInteritemSpacing = 0.333333
            layout.minimumLineSpacing = 0.333333
            let collectionView = UICollectionView(frame: CGRect(x: 0, y: 0, width: 414, height: 896), collectionViewLayout: layout)
            collectionView.dataSource = source
            collectionView.delegate = source
            collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "cell")
            collectionView.layoutIfNeeded()
            let frames = (0..<12).compactMap { layout.layoutAttributesForItem(at: IndexPath(item: $0, section: 0))?.frame }
            XCTAssertEqual(frames.count, 12)
            for (index, frame) in frames.enumerated() {
                XCTAssertEqual(frame.minX, 16, accuracy: 0.001, "\(alignment.rawValue) item \(index)")
                XCTAssertLessThanOrEqual(frame.maxX, 414 - 16 + 0.001)
                if index > 0 {
                    XCTAssertGreaterThanOrEqual(frame.minY, frames[index - 1].maxY - 0.001,
                                                "\(alignment.rawValue): item \(index) is on the row of item \(index - 1)")
                }
            }
        }
    }

    func testLayoutIsUsableFromSwift() {
        let layout = CYLCollectionViewLeftAlignedLayout()
        layout.rowAlignment = .leading
        layout.sectionInset = UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
        layout.minimumInteritemSpacing = 6
        let source = CYLSwiftLayoutSource()
        let collectionView = UICollectionView(frame: CGRect(x: 0, y: 0, width: 320, height: 400), collectionViewLayout: layout)
        collectionView.dataSource = source
        collectionView.delegate = source
        collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "cell")
        collectionView.layoutIfNeeded()
        let frames: [CGRect] = (0..<12).compactMap { layout.layoutAttributesForItem(at: IndexPath(item: $0, section: 0))?.frame }
        XCTAssertEqual(frames.count, 12)
        XCTAssertEqual(frames.first?.minX ?? -1, 12, accuracy: 0.01)
        for (index, frame) in frames.enumerated() {
            XCTAssertLessThanOrEqual(frame.maxX, 320 - 12 + 0.01)
            if index > 0, abs(frames[index - 1].midY - frame.midY) < 1 {
                XCTAssertEqual(frame.minX, frames[index - 1].maxX + 6, accuracy: 0.01)
            } else {
                XCTAssertEqual(frame.minX, 12, accuracy: 0.01)
            }
        }
        let elements: [UICollectionViewLayoutAttributes] = layout.layoutAttributesForElements(in: collectionView.bounds) ?? []
        XCTAssertFalse(elements.isEmpty)
    }

    /// Android parity (`CYLSectionStyleMetrics.HEADER_FONT_SIZE`): the header font default is the named 17 points, semibold.
    func testHeaderFontSizeIsTheNamedDefault() {
        XCTAssertEqual(CYLSectionStyleMetrics.headerFontSize, 17)
        XCTAssertEqual(CYLMenuStyle().headerFont.pointSize, CYLSectionStyleMetrics.headerFontSize)
    }

    /// Android parity (`CYLMenuStyle.isHeaderHeightSet`): assigning the default value counts, a copy keeps the flag.
    func testIsHeaderHeightSetFollowsTheAssignment() {
        let untouched = CYLMenuStyle()
        XCTAssertFalse(untouched.isHeaderHeightSet)
        XCTAssertFalse((untouched.copy() as? CYLMenuStyle)?.isHeaderHeightSet ?? true)
        let set = CYLMenuStyle()
        set.headerHeight = untouched.headerHeight
        XCTAssertTrue(set.isHeaderHeightSet)
        XCTAssertTrue((set.copy() as? CYLMenuStyle)?.isHeaderHeightSet ?? false)
    }
}
