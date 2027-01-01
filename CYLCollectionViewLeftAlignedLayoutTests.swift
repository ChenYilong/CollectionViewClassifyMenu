//
//  CYLCollectionViewLeftAlignedLayoutTests.swift
//  CollectionViewClassifyMenuTests
//
//  The upstream pull requests and issues of mokagio/UICollectionViewLeftAlignedLayout, one test each (or per group).
//  Rows and scores: docs/CYLCollectionViewLeftAlignedLayout.md.
//

import XCTest
import CollectionViewClassifyMenu

/// A collection view source of item sizes, with optional headers and footers.
private final class CYLLeftAlignedFixture: NSObject, UICollectionViewDataSource, UICollectionViewDelegateLeftAlignedLayout {
    var sizes: [[CGSize]] = []
    var inset = UIEdgeInsets(top: 10, left: 16, bottom: 10, right: 16)
    var spacing: CGFloat = 8
    var headerSize = CGSize.zero
    var footerSize = CGSize.zero
    var usesDelegateSizes = true

    func numberOfSections(in collectionView: UICollectionView) -> Int { sizes.count }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { sizes[section].count }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        collectionView.dequeueReusableCell(withReuseIdentifier: "cell", for: indexPath)
    }

    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String,
                        at indexPath: IndexPath) -> UICollectionReusableView {
        collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: kind, for: indexPath)
    }

    override func responds(to aSelector: Selector!) -> Bool {
        if aSelector == #selector(UICollectionViewDelegateFlowLayout.collectionView(_:layout:sizeForItemAt:)) {
            return usesDelegateSizes
        }
        return super.responds(to: aSelector)
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        sizes[indexPath.section][indexPath.item]
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                        insetForSectionAt section: Int) -> UIEdgeInsets {
        inset
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                        minimumInteritemSpacingForSectionAt section: Int) -> CGFloat {
        spacing
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                        minimumLineSpacingForSectionAt section: Int) -> CGFloat {
        spacing
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                        referenceSizeForHeaderInSection section: Int) -> CGSize {
        headerSize
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                        referenceSizeForFooterInSection section: Int) -> CGSize {
        footerSize
    }
}

/// A self-sizing cell (issues #13, #17, #18): its width depends only on its item, so the layout settles.
private final class CYLSelfSizingCell: UICollectionViewCell {
    override func preferredLayoutAttributesFitting(_ layoutAttributes: UICollectionViewLayoutAttributes)
        -> UICollectionViewLayoutAttributes {
        let attributes = layoutAttributes.copy() as! UICollectionViewLayoutAttributes
        attributes.size = CGSize(width: 40 + CGFloat(layoutAttributes.indexPath.item % 5) * 23, height: 32)
        return attributes
    }
}

private func CYLSizes(_ count: Int, _ size: (Int) -> CGSize) -> [CGSize] {
    (0..<count).map(size)
}

private let supplementaryKinds = [UICollectionView.elementKindSectionHeader, UICollectionView.elementKindSectionFooter]

final class CYLCollectionViewLeftAlignedLayoutTests: XCTestCase {

    private var window: UIWindow?

    override func tearDown() {
        window?.isHidden = true
        window = nil
        super.tearDown()
    }

    private func makeCollectionView(layout: UICollectionViewFlowLayout, fixture: CYLLeftAlignedFixture, width: CGFloat,
                                    cellClass: AnyClass = UICollectionViewCell.self) -> UICollectionView {
        let collectionView = UICollectionView(frame: CGRect(x: 0, y: 0, width: width, height: 480), collectionViewLayout: layout)
        collectionView.dataSource = fixture
        collectionView.delegate = fixture
        collectionView.register(cellClass, forCellWithReuseIdentifier: "cell")
        for kind in supplementaryKinds {
            collectionView.register(UICollectionReusableView.self, forSupplementaryViewOfKind: kind, withReuseIdentifier: kind)
        }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: max(width, 320), height: 480))
        let controller = UIViewController()
        window.rootViewController = controller
        controller.view.addSubview(collectionView)
        window.makeKeyAndVisible()
        self.window = window
        collectionView.reloadData()
        collectionView.layoutIfNeeded()
        return collectionView
    }

    private func cellAttributes(in collectionView: UICollectionView) -> [UICollectionViewLayoutAttributes] {
        let layout = collectionView.collectionViewLayout
        let all = CGRect(x: 0, y: 0, width: max(layout.collectionViewContentSize.width, 1),
                         height: max(layout.collectionViewContentSize.height, 1))
        return (layout.layoutAttributesForElements(in: all) ?? []).filter { $0.representedElementCategory == .cell }
    }

    /// No two cells overlap, every cell is inside the section insets, and the first cell of each row is at the leading inset.
    private func assertLeftAligned(_ collectionView: UICollectionView, fixture: CYLLeftAlignedFixture) {
        let cells = cellAttributes(in: collectionView)
        XCTAssertGreaterThan(cells.count, 0)
        let width = collectionView.bounds.width
        for a in cells {
            XCTAssertGreaterThanOrEqual(a.frame.minX, fixture.inset.left - 0.01, "\(a.indexPath) before the leading inset")
            XCTAssertLessThanOrEqual(a.frame.maxX, width - fixture.inset.right + 0.01, "\(a.indexPath) past the trailing inset")
            for b in cells where a !== b {
                XCTAssertFalse(a.frame.insetBy(dx: 0.01, dy: 0.01).intersects(b.frame.insetBy(dx: 0.01, dy: 0.01)),
                               "\(a.indexPath) overlaps \(b.indexPath)")
            }
        }
        var previous: UICollectionViewLayoutAttributes?
        for a in cells.sorted(by: { $0.indexPath < $1.indexPath }) {
            if let previous, previous.indexPath.section == a.indexPath.section, abs(previous.frame.midY - a.frame.midY) < 1 {
                XCTAssertEqual(a.frame.minX, previous.frame.maxX + fixture.spacing, accuracy: 0.01, "\(a.indexPath)")
            } else {
                XCTAssertEqual(a.frame.minX, fixture.inset.left, accuracy: 0.01, "\(a.indexPath) starts a row")
            }
            previous = a
        }
    }

    // MARK: PR #37, issues #7 and #30: horizontal scrolling

    func testHorizontalScrollingKeepsTheFlowLayoutFrames() {
        let fixture = CYLLeftAlignedFixture()
        fixture.sizes = [CYLSizes(30) { CGSize(width: 60 + CGFloat($0 % 3) * 20, height: 40) }]
        let layout = CYLCollectionViewLeftAlignedLayout()
        layout.scrollDirection = .horizontal
        let collectionView = makeCollectionView(layout: layout, fixture: fixture, width: 320)
        let flow = UICollectionViewFlowLayout()
        flow.scrollDirection = .horizontal
        let reference = UICollectionView(frame: collectionView.frame, collectionViewLayout: flow)
        reference.dataSource = fixture
        reference.delegate = fixture
        reference.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "cell")
        window?.rootViewController?.view.addSubview(reference)
        reference.layoutIfNeeded()
        var atZero = 0
        for item in 0..<30 {
            let indexPath = IndexPath(item: item, section: 0)
            guard let frame = layout.layoutAttributesForItem(at: indexPath)?.frame else {
                XCTFail("no attributes for item \(item)")
                continue
            }
            XCTAssertEqual(frame, flow.layoutAttributesForItem(at: indexPath)?.frame, "item \(item)")
            if frame.minX == 0 {
                atZero += 1
            }
        }
        XCTAssertEqual(atZero, 0, "x became 0 (issue #30)")
        let cells = cellAttributes(in: collectionView)
        for a in cells {
            for b in cells where a !== b {
                XCTAssertFalse(a.frame.intersects(b.frame), "cells overlap (issue #7)")
            }
        }
    }

    // MARK: PR #31, #20, issues #26, #27, #33: full-width cells, fractional origins, trailing inset

    func testFullWidthCellsWithFractionalHeightsStartTheirOwnRows() {
        let fixture = CYLLeftAlignedFixture()
        fixture.spacing = 0.333333
        fixture.sizes = [CYLSizes(12) { CGSize(width: 320 - 32, height: 33.333333 + CGFloat($0 % 2) * 0.333333) }]
        let collectionView = makeCollectionView(layout: CYLCollectionViewLeftAlignedLayout(), fixture: fixture, width: 320)
        assertLeftAligned(collectionView, fixture: fixture)
        for a in cellAttributes(in: collectionView) {
            XCTAssertEqual(a.frame.minX, 16, accuracy: 0.001, "item \(a.indexPath.item) (PR #20, #31)")
        }
    }

    func testCellsNeverPassTheTrailingInset() {
        let fixture = CYLLeftAlignedFixture()
        fixture.inset = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        fixture.sizes = [CYLSizes(25) { CGSize(width: $0 % 7 == 0 ? 300 : 37.7 + CGFloat($0 % 4) * 31.3, height: 30) }]
        for width: CGFloat in [320, 375, 414] {
            let collectionView = makeCollectionView(layout: CYLCollectionViewLeftAlignedLayout(), fixture: fixture, width: width)
            assertLeftAligned(collectionView, fixture: fixture)
        }
    }

    // MARK: PR #25, issues #9, #11, #13, #17, #18: self-sizing cells

    func testSelfSizingCellsAppearAndSettle() {
        let fixture = CYLLeftAlignedFixture()
        fixture.usesDelegateSizes = false
        fixture.sizes = [CYLSizes(40) { _ in .zero }]
        let layout = CYLCollectionViewLeftAlignedLayout()
        layout.estimatedItemSize = CGSize(width: 50, height: 32)
        let collectionView = makeCollectionView(layout: layout, fixture: fixture, width: 320, cellClass: CYLSelfSizingCell.self)
        for _ in 0..<3 {
            collectionView.layoutIfNeeded()
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        }
        XCTAssertGreaterThan(collectionView.visibleCells.count, 0, "no cells shown (issue #18)")
        XCTAssertGreaterThan(layout.collectionViewContentSize.height, 0, "content size (issue #11)")
        for cell in collectionView.visibleCells {
            let item = collectionView.indexPath(for: cell)?.item ?? 0
            XCTAssertEqual(cell.frame.width, 40 + CGFloat(item % 5) * 23, accuracy: 0.5, "self-sized width (issue #13)")
        }
        assertLeftAligned(collectionView, fixture: fixture)
    }

    // MARK: Issues #16, #22, #32: headers and footers

    func testHeadersAndFootersKeepTheFlowLayoutFrames() {
        let fixture = CYLLeftAlignedFixture()
        fixture.headerSize = CGSize(width: 0, height: 36)
        fixture.footerSize = CGSize(width: 0, height: 20)
        fixture.sizes = [CYLSizes(9) { CGSize(width: 70 + CGFloat($0) * 9, height: 30) },
                         CYLSizes(1) { _ in CGSize(width: 90, height: 30) },
                         CYLSizes(5) { _ in CGSize(width: 120, height: 44) }]
        let layout = CYLCollectionViewLeftAlignedLayout()
        let collectionView = makeCollectionView(layout: layout, fixture: fixture, width: 320)
        let flow = UICollectionViewFlowLayout()
        let reference = UICollectionView(frame: collectionView.frame, collectionViewLayout: flow)
        reference.dataSource = fixture
        reference.delegate = fixture
        reference.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "cell")
        for kind in supplementaryKinds {
            reference.register(UICollectionReusableView.self, forSupplementaryViewOfKind: kind, withReuseIdentifier: kind)
        }
        window?.rootViewController?.view.addSubview(reference)
        reference.layoutIfNeeded()
        for section in 0..<3 {
            let indexPath = IndexPath(item: 0, section: section)
            for kind in supplementaryKinds {
                let frame = layout.layoutAttributesForSupplementaryView(ofKind: kind, at: indexPath)?.frame ?? .zero
                XCTAssertEqual(frame, flow.layoutAttributesForSupplementaryView(ofKind: kind, at: indexPath)?.frame,
                               "\(kind) \(section)")
                XCTAssertGreaterThan(frame.height, 0)
            }
            let header = layout.layoutAttributesForSupplementaryView(ofKind: UICollectionView.elementKindSectionHeader,
                                                                     at: indexPath)?.frame ?? .zero
            let firstCell = layout.layoutAttributesForItem(at: indexPath)?.frame ?? .zero
            XCTAssertLessThanOrEqual(header.maxY, firstCell.minY, "header \(section) above its cells (issue #32)")
        }
        let all = CGRect(x: 0, y: 0, width: 320, height: layout.collectionViewContentSize.height)
        let supplementary = (layout.layoutAttributesForElements(in: all) ?? [])
            .filter { $0.representedElementCategory == .supplementaryView }
        XCTAssertEqual(supplementary.count, 6, "headers and footers in a rect query (issue #16)")
        assertLeftAligned(collectionView, fixture: fixture)
    }

    // MARK: Issues #10, #29: many items

    func testTwoThousandItemsLayOutQuickly() {
        let fixture = CYLLeftAlignedFixture()
        fixture.sizes = [CYLSizes(2000) { CGSize(width: 44 + CGFloat(($0 * 37) % 90), height: 30) }]
        let start = Date()
        let collectionView = makeCollectionView(layout: CYLCollectionViewLeftAlignedLayout(), fixture: fixture, width: 375)
        let maxY = collectionView.contentSize.height - collectionView.bounds.height
        var y: CGFloat = 0
        while y <= maxY {
            collectionView.setContentOffset(CGPoint(x: 0, y: y), animated: false)
            collectionView.layoutIfNeeded()
            y += 400
        }
        let elapsed = -start.timeIntervalSinceNow
        XCTAssertLessThan(elapsed, 10, "2000 items took \(elapsed) s")
        assertLeftAligned(collectionView, fixture: fixture)
    }

    // MARK: Issue #8: width change (rotation)

    func testWidthChangeRecomputesEveryFrame() {
        let fixture = CYLLeftAlignedFixture()
        fixture.sizes = [CYLSizes(20) { CGSize(width: 80 + CGFloat($0 % 4) * 15, height: 30) }]
        let layout = CYLCollectionViewLeftAlignedLayout()
        let collectionView = makeCollectionView(layout: layout, fixture: fixture, width: 320)
        for width: CGFloat in [568, 320, 414] {
            XCTAssertTrue(layout.shouldInvalidateLayout(forBoundsChange: CGRect(x: 0, y: 0, width: width, height: 480)))
            collectionView.frame = CGRect(x: 0, y: 0, width: width, height: 480)
            window?.frame = CGRect(x: 0, y: 0, width: max(width, 320), height: 480)
            collectionView.layoutIfNeeded()
            assertLeftAligned(collectionView, fixture: fixture)
        }
    }

    // MARK: Issue #4: attributes are copies

    func testReturnedAttributesAreCopies() throws {
        let fixture = CYLLeftAlignedFixture()
        fixture.sizes = [CYLSizes(6) { _ in CGSize(width: 90, height: 30) }]
        let layout = CYLCollectionViewLeftAlignedLayout()
        _ = makeCollectionView(layout: layout, fixture: fixture, width: 320)
        let indexPath = IndexPath(item: 2, section: 0)
        let first = try XCTUnwrap(layout.layoutAttributesForItem(at: indexPath))
        let frame = first.frame
        first.frame = .zero
        let second = try XCTUnwrap(layout.layoutAttributesForItem(at: indexPath))
        XCTAssertFalse(first === second)
        XCTAssertEqual(second.frame, frame, "a caller's change leaked into the layout (issue #4)")
    }

    // MARK: Issue #2: cells of different sizes

    func testCellsOfDifferentSizes() throws {
        let fixture = CYLLeftAlignedFixture()
        fixture.sizes = [CYLSizes(30) { CGSize(width: 30 + CGFloat(($0 * 53) % 200), height: 24 + CGFloat($0 % 3) * 18) }]
        for rawAlignment in 0...2 {
            let layout = CYLCollectionViewLeftAlignedLayout()
            layout.rowAlignment = try XCTUnwrap(CYLTagRowAlignment(rawValue: rawAlignment))
            let collectionView = makeCollectionView(layout: layout, fixture: fixture, width: 375)
            if rawAlignment == 0 {
                assertLeftAligned(collectionView, fixture: fixture)
            } else {
                for a in cellAttributes(in: collectionView) {
                    XCTAssertGreaterThanOrEqual(a.frame.minX, fixture.inset.left - 0.01)
                    XCTAssertLessThanOrEqual(a.frame.maxX, 375 - fixture.inset.right + 0.01)
                }
            }
        }
    }

    // MARK: Trailing rows: AndroidTagView's container_gravity="right"

    /**
     * `.trailing`: each row's first item at the trailing inset, the next ones before it with the same spacing, as
     * AndroidTagView lays out container_gravity="right" (the rows break where a leading row would).
     */
    func testTrailingRowsStartAtTheTrailingEdge() {
        let fixture = CYLLeftAlignedFixture()
        fixture.sizes = [CYLSizes(9) { CGSize(width: 60 + CGFloat($0 % 3) * 25, height: 30) }]
        let leading = CYLCollectionViewLeftAlignedLayout()
        let leadingView = makeCollectionView(layout: leading, fixture: fixture, width: 320)
        let rows = cellAttributes(in: leadingView)
        let trailing = CYLCollectionViewLeftAlignedLayout()
        trailing.rowAlignment = .trailing
        let trailingView = makeCollectionView(layout: trailing, fixture: fixture, width: 320)
        let mirrored = cellAttributes(in: trailingView)
        XCTAssertEqual(rows.count, mirrored.count)
        let right = 320 - fixture.inset.right
        for i in 0..<min(rows.count, mirrored.count) {
            let l = rows[i].frame, t = mirrored[i].frame
            XCTAssertEqual(t.minY, l.minY, accuracy: 0.5, "same row as leading, item \(i)")
            XCTAssertEqual(t.maxX, right - (l.minX - fixture.inset.left), accuracy: 0.5, "item \(i) mirrored inside its row")
            if i == 0 || l.minY > rows[i - 1].frame.minY + 0.5 {
                XCTAssertEqual(t.maxX, right, accuracy: 0.5, "a row's first item at the trailing inset")
            } else {
                XCTAssertLessThan(t.maxX, mirrored[i - 1].frame.minX, "each next item before the previous one")
            }
        }
    }

    // MARK: Issue #36: privacy manifest

    func testThePodShipsAPrivacyManifest() throws {
        // The component's resource bundle, as the library resolves it: CYLClassifyMenuResources.bundle under CocoaPods,
        // the package's Bundle.module under Swift Package Manager (the menu tests build the library as a local package).
        let manifest = try XCTUnwrap(CYLMenuResources.bundle.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
        let contents = try XCTUnwrap(NSDictionary(contentsOf: manifest))
        XCTAssertEqual(contents["NSPrivacyTracking"] as? Bool, false)
        XCTAssertEqual((contents["NSPrivacyAccessedAPITypes"] as? [Any])?.count, 0)
    }

    // MARK: CollectionViewClassifyMenu issue #12: copies from every query, with self-sizing cells and after size changes

    /**
     * CollectionViewClassifyMenu issue #12 ("the flow layout subclass is modifying attributes returned by
     * UICollectionViewFlowLayout without copying them"): with self-sizing cells and after each width change, changing the
     * attributes returned by `layoutAttributesForElements(in:)` or `layoutAttributesForItem(at:)` never reaches the
     * layout, and the next query returns new objects with the layout's own frames.
     */
    func testEveryQueryReturnsCopiesWithSelfSizingCellsAndAfterWidthChanges() throws {
        let fixture = CYLLeftAlignedFixture()
        fixture.usesDelegateSizes = false
        fixture.sizes = [CYLSizes(30) { _ in .zero }]
        let layout = CYLCollectionViewLeftAlignedLayout()
        layout.estimatedItemSize = CGSize(width: 50, height: 32)
        let collectionView = makeCollectionView(layout: layout, fixture: fixture, width: 320, cellClass: CYLSelfSizingCell.self)
        for width: CGFloat in [320, 414, 240] {
            collectionView.frame = CGRect(x: 0, y: 0, width: width, height: 480)
            for _ in 0..<3 {
                collectionView.layoutIfNeeded()
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
            }
            let returned = cellAttributes(in: collectionView)
            XCTAssertGreaterThan(returned.count, 0)
            var frames: [IndexPath: CGRect] = [:]
            for attributes in returned {
                frames[attributes.indexPath] = attributes.frame
                attributes.frame = CGRect(x: -500, y: -500, width: 1, height: 1)
                attributes.alpha = 0
            }
            for attributes in cellAttributes(in: collectionView) {
                XCTAssertFalse(returned.contains { $0 === attributes }, "a new object at width \(width)")
                XCTAssertEqual(attributes.frame, frames[attributes.indexPath],
                               "\(attributes.indexPath) at width \(width): a caller's change leaked into the layout")
                XCTAssertEqual(attributes.alpha, 1, accuracy: 0.001)
            }
            let indexPath = IndexPath(item: 7, section: 0)
            let item = try XCTUnwrap(layout.layoutAttributesForItem(at: indexPath))
            item.frame = .zero
            XCTAssertEqual(layout.layoutAttributesForItem(at: indexPath)?.frame, frames[indexPath])
            assertLeftAligned(collectionView, fixture: fixture)
        }
    }
}
