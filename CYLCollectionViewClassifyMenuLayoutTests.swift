//
//  CYLCollectionViewClassifyMenuLayoutTests.swift
//  CollectionViewClassifyMenuTests
//
//  Core tests: they use the demo data (data.json of the host app) but no demo code. The demo app's own tests
//  (CYLMainViewController, CYLDemoLocalizedString) are in CYLClassifyMenuDemoTests.swift.
//
//  Private core state is read with key-value coding (the core keeps it `@objc private`). The Objective-C surface that
//  Swift cannot call (`@available(swift, obsoleted:)` members) is checked by selector.
//

import XCTest
import CollectionViewClassifyMenu

/// data.json's sections, read directly (the demo's CYLDBManager is app code). NSDictionary, so that an item keeps its
/// address when it is handed to the menu, whose measured widths are kept by the dictionaries' addresses.
private func CYLTestDataSource() -> [NSDictionary] {
    guard let url = Bundle.main.url(forResource: "data.json", withExtension: nil),
          let data = try? Data(contentsOf: url),
          let sections = try? JSONSerialization.jsonObject(with: data) as? NSArray else {
        return []
    }
    return sections.compactMap { $0 as? NSDictionary }
}

private func CYLTestItems(_ section: NSDictionary) -> [NSDictionary] {
    (section[CYLMenuKeys.dataSourceSectionKey] as? NSArray)?.compactMap { $0 as? NSDictionary } ?? []
}

private func CYLTestTitle(_ item: NSDictionary) -> String {
    item[CYLMenuKeys.dataSourceCellTextKey] as? String ?? ""
}

/// Every item title of data.json, in order.
private func CYLTestAllTags() -> [String] {
    CYLTestDataSource().flatMap { CYLTestItems($0).map(CYLTestTitle) }
}

private final class CYLTestMenuSource: NSObject, CYLMenuDataSource, CYLMenuDelegate {
    var sections: [[String]] = []
    var confirmed: [IndexPath]?
    var lastSelection: IndexPath?

    convenience init(sections: [[String]]) {
        self.init()
        self.sections = sections
    }

    func numberOfSectionsInMenu() -> Int { sections.count }
    func menuNumberOfItems(inSection section: Int) -> Int { sections[section].count }
    func menuTitle(forSection section: Int) -> String { "Section \(section)" }
    func menuTitleForItem(at indexPath: IndexPath) -> String { sections[indexPath.section][indexPath.item] }
    func menuItemIsExclusive(at indexPath: IndexPath) -> Bool { indexPath.item == 0 }
    func menu(_ menu: Any, didSelectItemAt indexPath: IndexPath) { lastSelection = indexPath }
    func menu(_ menu: Any, didConfirmSelectedItems indexPaths: [IndexPath]) { confirmed = indexPaths }
}

private final class CYLLayoutFixture: NSObject, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    var sections: [[String]] = []

    convenience init(sections: [[String]]) {
        self.init()
        self.sections = sections
    }

    func numberOfSections(in collectionView: UICollectionView) -> Int { sections.count }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        sections[section].count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "cell", for: indexPath)
        cell.accessibilityLabel = sections[indexPath.section][indexPath.item]
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        let title = sections[indexPath.section][indexPath.item] as NSString
        let width = ceil(title.size(withAttributes: [.font: UIFont.systemFont(ofSize: 16)]).width) + 16
        return CGSize(width: min(width, collectionView.bounds.width - 32), height: 30)
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                        insetForSectionAt section: Int) -> UIEdgeInsets {
        UIEdgeInsets(top: 12, left: 16, bottom: 10, right: 16)
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                        minimumInteritemSpacingForSectionAt section: Int) -> CGFloat {
        section == 0 ? 8 : 13
    }
}

private func CYLPath(_ item: Int, _ section: Int) -> IndexPath {
    IndexPath(item: item, section: section)
}

final class CYLCollectionViewClassifyMenuLayoutTests: XCTestCase {

    // MARK: - Helpers

    private func privateCollectionView(of controller: NSObject,
                                       file: StaticString = #filePath, line: UInt = #line) throws -> UICollectionView {
        try XCTUnwrap(controller.value(forKey: "collectionView") as? UICollectionView, file: file, line: line)
    }

    private func tagButton(in cell: UICollectionViewCell?, key: String,
                           file: StaticString = #filePath, line: UInt = #line) throws -> CYLTagButton {
        try XCTUnwrap(cell?.value(forKey: key) as? CYLTagButton, "Every tag is a CYLTagButton", file: file, line: line)
    }

    private func flowDelegate(of collectionView: UICollectionView) throws -> UICollectionViewDelegateFlowLayout {
        try XCTUnwrap(collectionView.delegate as? UICollectionViewDelegateFlowLayout)
    }

    private func itemSize(of collectionView: UICollectionView, at indexPath: IndexPath) throws -> CGSize {
        let delegate = try flowDelegate(of: collectionView)
        return try XCTUnwrap(delegate.collectionView?(collectionView, layout: collectionView.collectionViewLayout,
                                                      sizeForItemAt: indexPath))
    }

    private func longEmojiSections() -> [[String]] {
        let source = CYLTestDataSource()
        XCTAssertGreaterThan(source.count, 0)
        var index = 0
        func next(_ odd: String, _ even: String) -> String {
            defer { index += 1 }
            return index % 2 == 1 ? odd : even
        }
        var sections: [[String]] = source.map { section in
            CYLTestItems(section).map { item in
                CYLTestTitle(item) + next(" 🍜 长文字示例", " 🧑‍🍳✨ 很长的测试标签包含多个 emoji")
            }
        }
        for sourceSection in [["全部", "北京"], ["全部"] + CYLTestAllTags()] {
            sections.append(sourceSection.map { $0 + next(" 🌟 额外文本", " 🧑‍💻🍜 更长的筛选内容") })
        }
        return sections
    }

    private func assertNoOverlaps(_ collectionView: UICollectionView, fixture: CYLLayoutFixture) {
        let layout = collectionView.collectionViewLayout
        let delegate = collectionView.delegate as? UICollectionViewDelegateFlowLayout
        for section in 0..<fixture.sections.count {
            let inset = delegate?.collectionView?(collectionView, layout: layout, insetForSectionAt: section)
                ?? (layout as? UICollectionViewFlowLayout)?.sectionInset ?? .zero
            var previous: UICollectionViewLayoutAttributes?
            for item in 0..<fixture.sections[section].count {
                let indexPath = IndexPath(item: item, section: section)
                guard let attributes = layout.layoutAttributesForItem(at: indexPath) else {
                    XCTFail("Missing attributes for \(indexPath)")
                    continue
                }
                XCTAssertGreaterThan(attributes.frame.width, 0)
                XCTAssertLessThanOrEqual(attributes.frame.maxX, collectionView.bounds.width - inset.right + 0.01)
                if let previous {
                    XCTAssertFalse(previous.frame.intersects(attributes.frame),
                                   "Overlapping items \(previous.indexPath) and \(indexPath)")
                }
                let frame = attributes.frame
                attributes.frame = .zero
                XCTAssertEqual(layout.layoutAttributesForItem(at: indexPath)?.frame, frame)
                previous = layout.layoutAttributesForItem(at: indexPath)
            }
        }
    }

    private func assertVisibleCells(_ collectionView: UICollectionView, fixture: CYLLayoutFixture, buttonKey: String) throws {
        let visible = collectionView.indexPathsForVisibleItems
        XCTAssertGreaterThan(visible.count, 0)
        for indexPath in visible {
            let cell = try XCTUnwrap(collectionView.cellForItem(at: indexPath))
            let button = try tagButton(in: cell, key: buttonKey)
            cell.layoutIfNeeded()
            XCTAssertEqual(button.title, fixture.sections[indexPath.section][indexPath.item])
            XCTAssertEqual(button.frame.width, cell.contentView.bounds.width, accuracy: 0.1)
            XCTAssertEqual(button.frame.height, cell.contentView.bounds.height, accuracy: 0.1)
        }
    }

    private func scrollAndCheck(_ collectionView: UICollectionView, fixture: CYLLayoutFixture, buttonKey: String) throws {
        let maxY = max(0, collectionView.contentSize.height - collectionView.bounds.height)
        for y in stride(from: 0, through: maxY, by: 180) {
            collectionView.setContentOffset(CGPoint(x: 0, y: y), animated: false)
            collectionView.layoutIfNeeded()
            try assertVisibleCells(collectionView, fixture: fixture, buttonKey: buttonKey)
            assertNoOverlaps(collectionView, fixture: fixture)
        }
        collectionView.setContentOffset(.zero, animated: false)
        collectionView.layoutIfNeeded()
        try assertVisibleCells(collectionView, fixture: fixture, buttonKey: buttonKey)
    }

    private func hostChild(_ child: UIViewController, width: CGFloat,
                           traits: UITraitCollection) -> (parent: UIViewController, window: UIWindow) {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: width, height: 600))
        let parent = UIViewController()
        window.rootViewController = parent
        window.makeKeyAndVisible()
        parent.addChild(child)
        child.view.frame = parent.view.bounds
        child.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        parent.view.addSubview(child.view)
        child.didMove(toParent: parent)
        parent.setOverrideTraitCollection(traits, forChild: child)
        child.view.setNeedsLayout()
        child.view.layoutIfNeeded()
        return (parent, window)
    }

    private var standardTraits: UITraitCollection { UITraitCollection(preferredContentSizeCategory: .large) }

    /// Eight sections of 120 tags: several screens long.
    private func manyTags() -> [[String]] {
        (0..<8).map { section in (0..<120).map { item in "标签 \(section)-\(item)" } }
    }

    // MARK: - Tests

    func testNamespacedCategoryMethodsAndClasses() {
        let items: NSArray = ["example"]
        let dictionary: NSDictionary = ["key": "value"]
        XCTAssertTrue(items.cyl_description(withLocale: nil).contains("example"))
        XCTAssertTrue(dictionary.cyl_description(withLocale: nil).contains("value"))
        XCTAssertTrue(NSClassFromString("CYLCollectionViewLeftAlignedLayout") === CYLCollectionViewLeftAlignedLayout.self)
        XCTAssertTrue(NSClassFromString("CYLFilterBaseController") === CYLFilterBaseController.self)
        XCTAssertTrue(NSClassFromString("CYLClassifyMenuViewController") === CYLClassifyMenuViewController.self)
    }

    func testLongEmojiTitlesRemainSeparatedAfterReloadAndScrolling() {
        let fixture = CYLLayoutFixture(sections: longEmojiSections())
        XCTAssertGreaterThan(fixture.sections.count, 1)
        let layout = CYLCollectionViewLeftAlignedLayout()
        let collectionView = UICollectionView(frame: CGRect(x: 0, y: 0, width: 320, height: 240), collectionViewLayout: layout)
        collectionView.dataSource = fixture
        collectionView.delegate = fixture
        collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "cell")
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        let controller = UIViewController()
        window.rootViewController = controller
        controller.view.addSubview(collectionView)
        window.makeKeyAndVisible()

        for width: CGFloat in [320, 390, 320] {
            collectionView.frame = CGRect(x: 0, y: 0, width: width, height: 240)
            layout.invalidateLayout()
            collectionView.reloadData()
            collectionView.layoutIfNeeded()
            assertNoOverlaps(collectionView, fixture: fixture)
            let maxY = max(0, collectionView.contentSize.height - collectionView.bounds.height)
            for y in stride(from: 0, through: maxY, by: 180) {
                collectionView.setContentOffset(CGPoint(x: 0, y: y), animated: false)
                collectionView.layoutIfNeeded()
                assertNoOverlaps(collectionView, fixture: fixture)
            }
            collectionView.setContentOffset(.zero, animated: false)
            collectionView.layoutIfNeeded()
            assertNoOverlaps(collectionView, fixture: fixture)
        }
        window.isHidden = true
    }

    func testRealMenuControllersWithLongEmojiData() throws {
        let source = CYLTestDataSource()
        XCTAssertGreaterThan(source.count, 0)
        var menuData: [NSDictionary] = []
        var menuTitles: [[String]] = []
        var expanded: [Int] = []
        for original in source {
            let section = NSMutableDictionary(dictionary: original)
            var items: [NSDictionary] = []
            var titles: [String] = []
            for originalItem in CYLTestItems(original) {
                let item = NSMutableDictionary(dictionary: originalItem)
                let title = CYLTestTitle(item) + " 🧑‍🍳✨ 更长的测试标签"
                item[CYLMenuKeys.dataSourceCellTextKey] = title
                items.append(item)
                titles.append(title)
            }
            section[CYLMenuKeys.dataSourceSectionKey] = items
            menuData.append(section)
            menuTitles.append(titles)
            expanded.append(expanded.count)
        }

        let menuSource = CYLTestMenuSource(sections: menuTitles)
        let menu = CYLClassifyMenuViewController()
        menu.menuDataSource = menuSource
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        window.rootViewController = menu
        window.makeKeyAndVisible()
        menu.loadViewIfNeeded()
        menu.setValue(menuData, forKey: "dataSource")
        menu.setValue(NSMutableArray(array: expanded), forKey: "expandSectionArray")
        let menuCollection = try privateCollectionView(of: menu)
        menuCollection.frame = CGRect(x: 0, y: 0, width: 320, height: 240)
        menuCollection.reloadData()
        menuCollection.layoutIfNeeded()
        let fixture = CYLLayoutFixture(sections: menuTitles)
        assertNoOverlaps(menuCollection, fixture: fixture)
        try scrollAndCheck(menuCollection, fixture: fixture, buttonKey: "button")

        // The demo app's header at this width: testDemoHeaderFitsANarrowScreen (CYLClassifyMenuDemoTests.swift).

        let filterTitles = [["全部", "北京"], ["全部"] + CYLTestAllTags()].map { $0.map { $0 + " 🧑‍💻🍜 长筛选文字" } }
        let filterSource = CYLTestMenuSource(sections: filterTitles)
        let filterController = CYLMultipleFilterController()
        filterController.menuDataSource = filterSource
        filterController.loadViewIfNeeded()
        window.rootViewController = filterController
        let filterCollection = try privateCollectionView(of: filterController)
        filterCollection.frame = CGRect(x: 0, y: 0, width: 320, height: 240)
        filterCollection.reloadData()
        filterCollection.layoutIfNeeded()
        fixture.sections = filterTitles
        assertNoOverlaps(filterCollection, fixture: fixture)
        try scrollAndCheck(filterCollection, fixture: fixture, buttonKey: "titleButton")
        let selection = IndexPath(item: 1, section: 1)
        filterCollection.scrollToItem(at: selection, at: .centeredVertically, animated: false)
        filterCollection.layoutIfNeeded()
        XCTAssertNotNil(filterCollection.cellForItem(at: selection))
        filterCollection.delegate?.collectionView?(filterCollection, didSelectItemAt: selection)
        XCTAssertTrue(filterController.selectedIndexPaths().contains(selection))
        try scrollAndCheck(filterCollection, fixture: fixture, buttonKey: "titleButton")
        filterCollection.scrollToItem(at: selection, at: .centeredVertically, animated: false)
        filterCollection.layoutIfNeeded()
        let selectedButton = try tagButton(in: filterCollection.cellForItem(at: selection), key: "titleButton")
        XCTAssertTrue(selectedButton.isSelected)
        window.isHidden = true
    }

    func testCollapsedRowsMatchMeasuredLongEmojiItems() throws {
        let source = CYLTestDataSource()
        XCTAssertGreaterThan(source.count, 0)
        let menuData: [NSDictionary] = source.map { original in
            let section = NSMutableDictionary(dictionary: original)
            section[CYLMenuKeys.dataSourceSectionKey] = CYLTestItems(original).map { originalItem -> NSDictionary in
                let item = NSMutableDictionary(dictionary: originalItem)
                item[CYLMenuKeys.dataSourceCellTextKey] = CYLTestTitle(item) + " 🍜✨ 较长的标签"
                return item
            }
            return section
        }
        let menu = CYLClassifyMenuViewController()
        menu.loadViewIfNeeded()
        menu.setValue(menuData, forKey: "dataSource")
        for key in ["firstRowCellCountArray", "collectionHeaderMoreBtnHideBoolArray", "rowsCountPerSection",
                    "cellsCountArrayPerRowInSections"] {
            menu.setValue(nil, forKey: key)
        }
        let collectionView = try privateCollectionView(of: menu)
        collectionView.frame = CGRect(x: 0, y: 0, width: 320, height: 240)
        // The core keeps this method's Objective-C name only; Swift reaches it by selector, with its NSUInteger argument.
        let judge = NSSelectorFromString("cyl_judgeMoreButtonShowWhenDefaultRowsCount:")
        XCTAssertTrue(menu.responds(to: judge))
        typealias Judge = @convention(c) (AnyObject, Selector, UInt) -> Void
        unsafeBitCast(menu.method(for: judge), to: Judge.self)(menu, judge, 1)

        let actual = try XCTUnwrap(menu.value(forKey: "firstRowCellCountArray") as? [Int])
        for (section, sectionData) in menuData.enumerated() {
            var used: CGFloat = 0
            var expected = 0
            for item in 0..<CYLTestItems(sectionData).count {
                let width = try itemSize(of: collectionView, at: IndexPath(item: item, section: section)).width
                let next = used + (expected > 0 ? 12 : 0) + width
                if expected > 0 && next > 320 - 32 {
                    break
                }
                used = next
                expected += 1
            }
            XCTAssertEqual(actual[section], expected, "Wrong collapsed count in section \(section)")
        }
    }

    // PR #74 review, third round: the measured widths are kept by the item dictionaries' addresses. A data source set
    // directly (as these tests do) must forget them: here the same dictionary object comes back with a longer title, which
    // stands for a new dictionary that got a freed one's address.
    func testReplacingTheDataSourceForgetsTheMeasuredWidths() throws {
        let original = try XCTUnwrap(CYLTestDataSource().first)
        let item = NSMutableDictionary(object: "短", forKey: CYLMenuKeys.dataSourceCellTextKey as NSString)
        let section = NSMutableDictionary(dictionary: original)
        section[CYLMenuKeys.dataSourceSectionKey] = [item]
        let menu = CYLClassifyMenuViewController()
        menu.loadViewIfNeeded()
        let collectionView = try privateCollectionView(of: menu)
        collectionView.frame = CGRect(x: 0, y: 0, width: 320, height: 240)
        let path = IndexPath(item: 0, section: 0)

        menu.setValue([section], forKey: "dataSource")
        let shortWidth = try itemSize(of: collectionView, at: path).width
        item[CYLMenuKeys.dataSourceCellTextKey] = "一个长得多的标签标题"
        menu.setValue([section.copy()], forKey: "dataSource")
        let longWidth = try itemSize(of: collectionView, at: path).width

        XCTAssertGreaterThan(longWidth, shortWidth + 40, "The new data kept the old tag's measured width")
    }

    /// PR #74 review, item 1: the scroll observer of CYLDeallocBlockExecutor is made at the first subscription, and one made
    /// in the middle of a scroll does not report that scroll's end. So the menu and the tag list subscribe when they make
    /// their scroll view, before any animated tag exists: the observer is one more target of the pan gesture than a plain
    /// scroll view has. (The count is read with a private key, in this test only; a real drag cannot be made in a unit test.)
    func testTheListsListenToTheirScrollViewBeforeAnyAnimatedTagExists() throws {
        func targetCount(_ scrollView: UIScrollView) -> Int {
            (scrollView.panGestureRecognizer.value(forKey: "targets") as? NSArray)?.count ?? 0
        }
        let plain = targetCount(UIScrollView())
        let plainCollection = targetCount(UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewFlowLayout()))

        let source = CYLTestMenuSource(sections: [["标签 0", "标签 1"]])
        let menu = CYLClassifyMenuViewController()
        menu.menuDataSource = source
        let hosted = hostChild(menu, width: 390, traits: standardTraits)
        let menuScrollView = try XCTUnwrap(try privateCollectionView(of: menu).superview as? UIScrollView)
        XCTAssertEqual(targetCount(menuScrollView), plain + 1, "The menu does not listen to its scroll view before a tag does")

        let list = CYLTagListView(frame: CGRect(x: 0, y: 0, width: 390, height: 300))
        let listCollectionView = try XCTUnwrap(list.value(forKey: "collectionView") as? UICollectionView)
        XCTAssertEqual(targetCount(listCollectionView), plainCollection + 1,
                       "The tag list does not listen to its scroll view before a tag does")
        hosted.window.isHidden = true
    }

    // PR #74 review, third round: the collection view is a window over its content. When something scrolls the
    // collection view itself (scrollToItem here; VoiceOver and keyboard focus do the same), the menu must scroll instead,
    // so the tag is drawn where the user sees it.
    func testScrollingTheCollectionViewItselfScrollsTheMenu() throws {
        let source = CYLTestMenuSource(sections: manyTags())
        let menu = CYLClassifyMenuViewController()
        menu.menuDataSource = source
        menu.defaultVisibleRows = 1000
        let hosted = hostChild(menu, width: 390, traits: standardTraits)
        menu.reloadMenuData()
        menu.view.layoutIfNeeded()
        let collectionView = try privateCollectionView(of: menu)
        let scrollView = try XCTUnwrap(collectionView.superview as? UIScrollView)
        scrollView.layoutIfNeeded()
        XCTAssertGreaterThan(scrollView.contentSize.height, scrollView.bounds.height * 4, "The menu is not several screens long")
        XCTAssertLessThan(collectionView.bounds.height, collectionView.contentSize.height / 2, "The menu is not windowed")
        let before = scrollView.contentOffset.y

        let far = IndexPath(item: 60, section: 6)
        collectionView.scrollToItem(at: far, at: .centeredVertically, animated: false)
        scrollView.layoutIfNeeded()
        collectionView.layoutIfNeeded()

        XCTAssertGreaterThan(scrollView.contentOffset.y, before + 1000, "The menu did not follow the collection view")
        let cell = try XCTUnwrap(collectionView.cellForItem(at: far), "The tag has no cell after the scroll")
        let shown = cell.convert(cell.bounds, to: scrollView)
        XCTAssertTrue(scrollView.bounds.contains(shown), "The tag is not on screen: \(shown) in \(scrollView.bounds)")
        hosted.window.isHidden = true
    }

    // PR #74 review, third round: only the tags near the screen have a cell, so an assistive technology that moves from tag
    // to tag (VoiceOver's swipe, Switch Control) would stop at the window's last tag. The menu listens to the system's
    // focus notification and scrolls with the focus. The test moves the focus the way such a technology reports it: to
    // the last cell that exists, again and again. The focus must reach a tag far below the first window, and every focused
    // tag must be on screen. The focus then walks back up to the first tag. A focus on a tag that is fully on screen must
    // not move the menu (a finger exploring the screen would lose its place). The focused element is the one VoiceOver
    // takes: the first accessibility element of the cell.
    func testAnAccessibilityFocusThatMovesFromTagToTagScrollsTheMenu() throws {
        let source = CYLTestMenuSource(sections: manyTags())
        let menu = CYLClassifyMenuViewController()
        menu.menuDataSource = source
        menu.defaultVisibleRows = 1000
        let hosted = hostChild(menu, width: 390, traits: standardTraits)
        menu.reloadMenuData()
        menu.view.layoutIfNeeded()
        let collectionView = try privateCollectionView(of: menu)
        let scrollView = try XCTUnwrap(collectionView.superview as? UIScrollView)
        scrollView.layoutIfNeeded()
        XCTAssertLessThan(collectionView.bounds.height, collectionView.contentSize.height / 2, "The menu is not windowed")
        let before = scrollView.contentOffset.y

        func element(in view: UIView) -> UIView? {
            if view.isAccessibilityElement {
                return view
            }
            return view.subviews.lazy.compactMap { element(in: $0) }.first
        }
        func focus(_ cell: UICollectionViewCell) {
            NotificationCenter.default.post(name: UIAccessibility.elementFocusedNotification, object: nil,
                                            userInfo: [UIAccessibility.focusedElementUserInfoKey: element(in: cell) ?? cell])
            scrollView.layoutIfNeeded()
            collectionView.layoutIfNeeded()
        }
        func isShown(_ cell: UICollectionViewCell) -> Bool {
            scrollView.bounds.contains(cell.convert(cell.bounds, to: scrollView))
        }

        // A tag that is fully on screen: nothing moves.
        focus(try XCTUnwrap(collectionView.visibleCells.first(where: isShown)))
        XCTAssertEqual(scrollView.contentOffset.y, before, accuracy: 0.5, "A focus on a tag that is on screen moved the menu")

        let firstWindowEnd = try XCTUnwrap(collectionView.indexPathsForVisibleItems.max())
        XCTAssertLessThan(firstWindowEnd.section, 3, "The first window already reaches section \(firstWindowEnd.section)")

        var focused = firstWindowEnd
        for step in 0..<200 {
            focused = try XCTUnwrap(collectionView.indexPathsForVisibleItems.max())
            focus(try XCTUnwrap(collectionView.cellForItem(at: focused)))
            let cell = try XCTUnwrap(collectionView.cellForItem(at: focused), "The focused tag lost its cell at step \(step)")
            if !isShown(cell) {
                XCTFail("Step \(step): the focused tag is not on screen: \(cell.frame) in \(scrollView.bounds)")
                break
            }
            if focused.section >= 6 {
                break
            }
        }
        XCTAssertGreaterThanOrEqual(focused.section, 6, "The focus stopped at section \(focused.section) item \(focused.item) "
                                    + "(the first window ended at \(firstWindowEnd.section)-\(firstWindowEnd.item))")
        XCTAssertGreaterThan(scrollView.contentOffset.y, before + 1000, "The menu did not follow the focus")

        // Back up, tag by tag, to the first tag.
        for step in 0..<400 {
            focused = try XCTUnwrap(collectionView.indexPathsForVisibleItems.min())
            focus(try XCTUnwrap(collectionView.cellForItem(at: focused)))
            let cell = try XCTUnwrap(collectionView.cellForItem(at: focused))
            if !isShown(cell) {
                XCTFail("Going up, step \(step): the focused tag is not on screen: \(cell.frame) in \(scrollView.bounds)")
                break
            }
            if focused == CYLPath(0, 0) {
                break
            }
        }
        XCTAssertEqual(focused.section, 0, "Going up, the focus stopped at section \(focused.section) item \(focused.item)")
        XCTAssertEqual(focused.item, 0)
        hosted.window.isHidden = true
    }

    // testLargeTagSetDoesNotRecursivelyRecomputePreviousItems is in CYLLeftAlignedLayoutSwiftTests.swift.

    func testUnmeasuredMenuWidthNeverProducesNegativeItemSize() throws {
        let source = CYLTestMenuSource(sections: [["测试长文字😀"]])
        let menu = CYLClassifyMenuViewController()
        menu.menuDataSource = source
        menu.loadViewIfNeeded()
        let collectionView = try privateCollectionView(of: menu)
        collectionView.frame = CGRect(x: 0, y: 0, width: 0, height: 240)
        XCTAssertGreaterThanOrEqual(try itemSize(of: collectionView, at: CYLPath(0, 0)).width, 0)
    }

    func testExternalSourceSelectionAndResources() throws {
        let source = CYLTestMenuSource(sections: [["All", "Long external item 😀"], ["All", "Other 🍜"]])
        let controller = CYLMultipleFilterController()
        controller.menuDataSource = source
        controller.menuDelegate = source
        controller.loadViewIfNeeded()
        let collection = try XCTUnwrap(controller.collectionView)
        let item = IndexPath(item: 1, section: 0)
        collection.delegate?.collectionView?(collection, didSelectItemAt: item)
        XCTAssertEqual(source.lastSelection, item)
        XCTAssertTrue(controller.selectedIndexPaths().contains(item))
        XCTAssertFalse(controller.selectedIndexPaths().contains(CYLPath(0, 0)))
        controller.confirmButtonClicked(nil)
        XCTAssertEqual(source.confirmed, controller.selectedIndexPaths())
        controller.setSelectedIndexPaths([CYLPath(1, 1)])
        XCTAssertEqual(controller.selectedIndexPaths(), [CYLPath(1, 1)])
        XCTAssertNotNil(CYLMenuResources.image(named: "home_btn_more_normal"))
        source.sections = [["New source 🌟"]]
        controller.reloadMenuData()
        XCTAssertEqual(collection.numberOfSections, 1)
        XCTAssertEqual(collection.numberOfItems(inSection: 0), 1)
    }

    /**
     * An exclusive item selected with another one of its section raises `NSInvalidArgumentException`. Swift cannot
     * catch an Objective-C exception, so XCTest records it and the expected failure matches it. The exception ends the
     * method: nothing may follow the call that raises it.
     */
    func testExclusiveSelectionConflictRaisesInvalidArgumentException() {
        let source = CYLTestMenuSource(sections: [["All", "Long external item 😀"], ["All", "Other 🍜"]])
        let controller = CYLMultipleFilterController()
        controller.menuDataSource = source
        controller.loadViewIfNeeded()
        let options = XCTExpectedFailure.Options()
        options.issueMatcher = { issue in
            issue.type == .uncaughtException
                && issue.compactDescription.contains("NSInvalidArgumentException")
                && issue.compactDescription.contains("Exclusive selection conflicts in section 0")
        }
        XCTExpectFailure("The conflicting selection raises", options: options)
        controller.setSelectedIndexPaths([CYLPath(0, 0), CYLPath(1, 0)])
    }

    func testCoreLookupsReadTheCoreBundle() {
        let saved = CYLMenuResources.preferredLanguage
        CYLMenuResources.preferredLanguage = "en"
        // Two lookups, two bundles: the core's and the demo app's.
        XCTAssertEqual(CYLMenuResources.localizedString(forKey: "CYLMenuNewTag"), "New Tag")
        XCTAssertEqual(CYLMenuResources.localizedString(forKey: "CYLMenuNewTag", language: "en"), "New Tag")
        XCTAssertEqual(CYLMenuResources.localizedString(forKey: "重置筛选条件"), "重置筛选条件",
                       "Demo strings are not in the core bundle")
        XCTAssertNotNil(CYLMenuResources.image(named: "cyl_tag_plus"))
        // The demo app's lookup over its own bundle: testDemoLookupReadsItsOwnBundle (CYLClassifyMenuDemoTests.swift).
        CYLMenuResources.preferredLanguage = saved
    }

    /*
     * Every image the core loads comes from the folder bundle CYLClassifyMenuImages.bundle, which CocoaPods and Swift
     * Package Manager both ship; the three that were template images in the old asset catalog are still templates.
     */
    func testEveryCoreImageLoads() throws {
        let names = ["cyl_trash", "home_btn_more_normal", "home_btn_more_selected", "cyl_fold_chevron", "cyl_more",
                     "cyl_tag_plus", "home_btn_shrink", "tag_btn_background_highlighted", "btn_slide_normal",
                     "btn_slide_selected"]
        let templates = ["cyl_fold_chevron", "cyl_more", "cyl_tag_plus"]
        for name in names {
            let image = try XCTUnwrap(CYLMenuResources.image(named: name), name)
            XCTAssertGreaterThan(image.size.width, 0, name)
            if templates.contains(name) {
                XCTAssertEqual(image.renderingMode, .alwaysTemplate, name)
                XCTAssertTrue(image === CYLMenuResources.image(named: name), "\(name) is one instance")
            }
        }
    }

    func testTagListViewsHaveStableAccessibilityIdentifiers() throws {
        let source = CYLTestMenuSource(sections: [["All", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight",
                                                   "Nine"]])
        let fold = CYLMenuFoldControl(position: .footer, content: .icon)
        let list = CYLTagListView(foldControl: fold)
        list.frame = CGRect(x: 0, y: 0, width: 200, height: 400)
        list.title = "Tags"
        list.defaultVisibleRows = 1
        list.menuDataSource = source
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 400))
        window.addSubview(list)
        list.reloadMenuData()
        list.layoutIfNeeded()
        let titleView: UIView = try XCTUnwrap(list.titleView)
        XCTAssertEqual(titleView.accessibilityIdentifier, "CYLTagListTitle")
        XCTAssertTrue(titleView.isAccessibilityElement)
        XCTAssertTrue(titleView.accessibilityTraits.contains(.header))
        var stack: [UIView] = [list]
        var items: [UIView] = []
        var foldControl: UIView?
        while let view = stack.popLast() {
            // The identifiers of CYLTagListAccessibilityIdentifier, which never change.
            if view.accessibilityIdentifier == "CYLTagListItem" {
                items.append(view)
            } else if view.accessibilityIdentifier == "CYLTagListFoldControl" && !view.isHidden {
                foldControl = view
            }
            stack.append(contentsOf: view.subviews)
        }
        XCTAssertFalse(items.isEmpty)
        XCTAssertTrue(items.contains { $0.accessibilityLabel == "One" }, "Tags are found by their label")
        let found = try XCTUnwrap(foldControl, "The fold control is found by its identifier")
        XCTAssertFalse((found.accessibilityLabel ?? "").isEmpty)
        XCTAssertTrue(found.accessibilityTraits.contains(.button))
    }

    func testSectionHeaderFitsItsActualWidth() {
        let header = CYLFilterHeaderView(frame: CGRect(x: 0, y: 0, width: 320, height: 38))
        for width: CGFloat in [320, 240, 390] {
            header.frame = CGRect(x: 0, y: 0, width: width, height: 38)
            header.setNeedsLayout()
            header.layoutIfNeeded()
            XCTAssertLessThanOrEqual(header.moreButton.frame.maxX, width)
            XCTAssertLessThanOrEqual(header.titleButton.frame.maxX, header.moreButton.frame.minX)
        }
    }

    /**
     * The classify menu's tags, its header title and its "more" button are CYLTagButtons, so they place an icon and a
     * title (and an animated icon) the way every tag does: the style's spacing, the same frames on every layout pass.
     */
    func testClassifyMenuButtonsAreTagButtons() throws {
        let cell = CYLCollectionViewCell(frame: CGRect(x: 0, y: 0, width: 120, height: 30))
        let button: CYLTagButton = try XCTUnwrap(cell.button)
        button.frame = CGRect(x: 0, y: 0, width: 120, height: 30)
        button.image = CYLMenuResources.image(named: "home_btn_shrink")
        button.title = "Item 🌟"
        button.layoutIfNeeded()
        XCTAssertEqual(button.accessibilityLabel, "Item 🌟")
        let titleLabel = try XCTUnwrap(button.titleLabel)
        let imageView = try XCTUnwrap(button.imageView)
        XCTAssertEqual(titleLabel.frame.minX - imageView.frame.maxX, 5, accuracy: 0.5,
                       "CYLMenuStyle.classifyMenuTag()'s spacing")
        XCTAssertLessThanOrEqual(titleLabel.frame.maxX, button.bounds.width)
        let firstImage = imageView.frame
        let firstTitle = titleLabel.frame
        for _ in 0..<3 {
            button.setNeedsLayout()
            button.layoutIfNeeded()
        }
        XCTAssertEqual(imageView.frame, firstImage)
        XCTAssertEqual(titleLabel.frame, firstTitle)

        let header = CYLFilterHeaderView(frame: CGRect(x: 0, y: 0, width: 320, height: 38))
        let moreButton = header.moreButton
        let titleButton = header.titleButton
        moreButton.isHidden = false
        titleButton.title = "Section"
        header.layoutIfNeeded()
        titleButton.layoutIfNeeded()
        moreButton.layoutIfNeeded()
        let moreTitle = try XCTUnwrap(moreButton.titleLabel).frame
        let moreImage = try XCTUnwrap(moreButton.imageView).frame
        XCTAssertGreaterThan(moreTitle.width, 0)
        XCTAssertLessThanOrEqual(moreTitle.maxX, moreImage.minX, "The arrow after the title")
        XCTAssertLessThanOrEqual(moreImage.maxX, moreButton.bounds.width + 0.5)
        XCTAssertEqual(try XCTUnwrap(titleButton.titleLabel).frame.minX, 16, accuracy: 0.5, "The title's leading inset")
        let expand = moreButton.title
        moreButton.isSelected = true
        XCTAssertEqual(moreButton.title, moreButton.collapseTitle)
        XCTAssertNotEqual(moreButton.title, expand)
    }

    func testAccessibilityTextSizesScaleTagsWithoutOverlapOrOverflow() throws {
        let category = UIContentSizeCategory.accessibilityExtraExtraExtraLarge
        let large = UITraitCollection(preferredContentSizeCategory: category)
        let standardFont = CYLTagMetrics.titleFont(for: standardTraits)
        let largeFont = CYLTagMetrics.titleFont(for: large)
        XCTAssertEqual(standardFont.pointSize, CYLTagMetrics.titleFontSize, accuracy: 0.01)
        XCTAssertGreaterThan(largeFont.pointSize, standardFont.pointSize)
        XCTAssertLessThanOrEqual(largeFont.pointSize, CYLTagMetrics.titleFontSize * CYLTagMetrics.maximumFontScale + 0.01)
        XCTAssertGreaterThan(CYLTagMetrics.tagHeight(for: largeFont, minimumHeight: 30), 30)

        let source = CYLTestMenuSource(sections: longEmojiSections())
        let fixture = CYLLayoutFixture(sections: source.sections)
        for width: CGFloat in [320, 240] {
            let menu = CYLClassifyMenuViewController()
            menu.menuDataSource = source
            menu.defaultVisibleRows = 1000  // Show every row so all items are laid out.
            let hosted = hostChild(menu, width: width, traits: large)
            let collection = try privateCollectionView(of: menu)
            XCTAssertEqual(collection.traitCollection.preferredContentSizeCategory, category)
            collection.layoutIfNeeded()
            assertNoOverlaps(collection, fixture: fixture)
            let first = try XCTUnwrap(collection.collectionViewLayout.layoutAttributesForItem(at: CYLPath(0, 0)))
            XCTAssertEqual(first.frame.height, CYLTagMetrics.tagHeight(for: largeFont, minimumHeight: 30), accuracy: 0.5)
            // Give the collection a fixed viewport, as the other controller tests do,
            // so scrolling exercises cell reuse.
            collection.frame = CGRect(x: 0, y: 0, width: width, height: 240)
            collection.layoutIfNeeded()
            try scrollAndCheck(collection, fixture: fixture, buttonKey: "button")
            XCTAssertGreaterThan(collection.visibleCells.count, 0)
            for cell in collection.visibleCells {
                let button = try tagButton(in: cell, key: "button")
                XCTAssertEqual(try XCTUnwrap(button.titleLabel).font.pointSize, largeFont.pointSize, accuracy: 0.01)
            }
            for view in collection.visibleSupplementaryViews(ofKind: UICollectionView.elementKindSectionHeader) {
                let header = try XCTUnwrap(view as? CYLFilterHeaderView)
                XCTAssertLessThanOrEqual(header.moreButton.frame.maxX, header.bounds.width + 0.5)
            }
            hosted.window.isHidden = true
        }

        let filterTitles = [["全部", "北京"], ["全部"] + CYLTestAllTags()].map { $0.map { $0 + " 🧑‍💻🍜 长筛选文字" } }
        let filterSource = CYLTestMenuSource(sections: filterTitles)
        fixture.sections = filterTitles
        for width: CGFloat in [320, 240] {
            let filter = CYLMultipleFilterController()
            filter.menuDataSource = filterSource
            let hosted = hostChild(filter, width: width, traits: large)
            let collection = try XCTUnwrap(filter.collectionView)
            let panelWidth = collection.bounds.width
            XCTAssertLessThan(panelWidth, width)
            let restoreButton = try XCTUnwrap(filter.restoreButton)
            let okButton = try XCTUnwrap(filter.okButton)
            XCTAssertEqual(restoreButton.frame.minX, 0, accuracy: 0.5)
            XCTAssertEqual(okButton.frame.maxX, panelWidth, accuracy: 0.5)
            XCTAssertEqual(restoreButton.frame.maxX, okButton.frame.minX, accuracy: 0.5)
            XCTAssertEqual(okButton.frame.maxY, filter.view.bounds.height, accuracy: 0.5)
            collection.reloadData()
            collection.layoutIfNeeded()
            assertNoOverlaps(collection, fixture: fixture)
            let first = try XCTUnwrap(collection.collectionViewLayout.layoutAttributesForItem(at: CYLPath(0, 0)))
            XCTAssertEqual(first.frame.height, CYLTagMetrics.tagHeight(for: largeFont, minimumHeight: 30), accuracy: 0.5)
            collection.frame = CGRect(x: 0, y: 0, width: panelWidth, height: 240)
            collection.layoutIfNeeded()
            try scrollAndCheck(collection, fixture: fixture, buttonKey: "titleButton")
            for cell in collection.visibleCells {
                // VoiceOver: the filter cell is the element, labelled with its title.
                let button = try tagButton(in: cell, key: "titleButton")
                XCTAssertTrue(cell.isAccessibilityElement)
                XCTAssertEqual(cell.accessibilityLabel, button.title)
                XCTAssertEqual(cell.accessibilityTraits.contains(.selected), button.isSelected)
            }
            collection.setContentOffset(CGPoint(x: 0, y: -collection.contentInset.top), animated: false)
            collection.layoutIfNeeded()
            let headers = collection.visibleSupplementaryViews(ofKind: UICollectionView.elementKindSectionHeader)
            XCTAssertGreaterThan(headers.count, 0)
            for view in headers {
                let header = try XCTUnwrap(view as? CYLMultipleFilterHeaderView)
                header.layoutIfNeeded()
                let titleButton: CYLTagButton = try XCTUnwrap(header.titleButton)
                XCTAssertLessThanOrEqual(titleButton.frame.maxX, header.bounds.width + 0.5)
                XCTAssertFalse((titleButton.title ?? "").isEmpty)
            }
            hosted.window.isHidden = true
        }
    }

    func testMenuRemeasuresWhenTextSizeChanges() throws {
        let source = CYLTestMenuSource(sections: longEmojiSections())
        let menu = CYLClassifyMenuViewController()
        menu.menuDataSource = source
        let hosted = hostChild(menu, width: 320, traits: standardTraits)
        let collection = try privateCollectionView(of: menu)
        let standardCount = collection.numberOfItems(inSection: 0)
        let standardHeight = try XCTUnwrap(collection.collectionViewLayout.layoutAttributesForItem(at: CYLPath(0, 0))).frame.height

        let large = UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge)
        hosted.parent.setOverrideTraitCollection(large, forChild: menu)
        menu.view.setNeedsLayout()
        menu.view.layoutIfNeeded()
        collection.layoutIfNeeded()
        let largeHeight = try XCTUnwrap(collection.collectionViewLayout.layoutAttributesForItem(at: CYLPath(0, 0))).frame.height
        XCTAssertGreaterThan(largeHeight, standardHeight)
        // Larger text fits fewer tags on the first row, so the collapsed count is re-measured.
        XCTAssertLessThanOrEqual(collection.numberOfItems(inSection: 0), standardCount)
        hosted.window.isHidden = true
    }

    /**
     * Objective-C callers (a React Native wrapper, for example) see the tag list's API, not only its Swift callers:
     * the configuration, the playback options, measuring, folding, selection and the tags API. The Swift spelling is
     * called here; every Objective-C selector those callers use is checked to exist.
     */
    func testTagListViewAPIIsVisibleToObjectiveC() throws {
        for selector in ["initWithConfiguration:", "initWithFoldControl:title:titlePosition:", "configurationDataSource",
                         "selectionMode", "heightThatFitsWidth:", "contentHeight", "numberOfVisibleItemsInSection:",
                         "isSectionExpanded:", "setExpanded:forSection:animated:", "animationSpeed", "setAnimationSpeed:",
                         "animationLoops", "setAnimationLoops:", "playAllAnimations", "deselectAllItems",
                         "selectItemAtIndexPath:", "selectedTitles", "selectedIndexPaths", "applyConfiguration:",
                         "tagButtonAtIndexPath:", "addTagsWithTitles:", "addTagWithTitle:", "insertTagWithTitle:atIndex:",
                         "tagClickHandler", "setTagClickHandler:", "menuDataSource", "removeTagAtIndex:", "removeAllTags",
                         "setTagsWithTitles:", "toggleSelectionOfItemAtIndexPath:",
                         // Also used by the React Native bridge (react-native-cyl-tag-list/ios/Bridge).
                         "menuDelegate", "setMenuDelegate:", "bottomOverlayInset", "setBottomOverlayInset:",
                         "reloadMenuData", "tagItemAnimationViewContentMode"] {
            XCTAssertTrue(CYLTagListView.instancesRespond(to: NSSelectorFromString(selector)), selector)
        }
        // The protocol methods the React Native bridge implements or calls, which the core sends by selector.
        XCTAssertNotNil(protocol_getMethodDescription(CYLMenuDataSource.self,
                                                      NSSelectorFromString("menuTitleForItemAtIndexPath:"),
                                                      true, true).name)
        for selector in ["menu:didSelectItemAtIndexPath:", "menu:didLongPressItemAtIndexPath:",
                         "menu:didDeleteItemAtIndexPath:", "menu:didChangeExpanded:inSection:",
                         "menu:didChangeSelectedItems:", "menu:didChangeContentHeight:"] {
            let method = protocol_getMethodDescription(CYLMenuDelegate.self, NSSelectorFromString(selector),
                                                       false, true)
            XCTAssertNotNil(method.name, selector)
        }
        let metaclass: AnyObject = CYLTagListView.self
        for selector in ["tagListViewWithConfiguration:", "tagListViewWithFoldPosition:content:",
                         "tagListViewWithConfigurationFile:error:", "configurationWithContentsOfFile:error:"] {
            XCTAssertTrue(metaclass.responds(to: NSSelectorFromString(selector)), selector)
        }

        let configuration: [String: Any] = [
            "selectionMode": "multiple",
            "sections": [["title": "Cities", "items": ["Beijing", "Shanghai", "Hangzhou"]]],
        ]
        let list = CYLTagListView(configuration: configuration)
        XCTAssertNotNil(list.configurationDataSource)
        XCTAssertEqual(list.selectionMode, .multiple)
        list.frame = CGRect(x: 0, y: 0, width: 320, height: 200)
        let window = UIWindow(frame: list.frame)
        window.addSubview(list)
        list.layoutIfNeeded()
        XCTAssertGreaterThan(list.heightThatFitsWidth(320), 0)
        XCTAssertGreaterThanOrEqual(list.contentHeight, 0)
        let visible = list.numberOfVisibleItems(inSection: 0)
        XCTAssertTrue(visible > 0 && visible <= 3, "\(visible)")
        XCTAssertFalse(list.isSectionExpanded(0))
        list.setExpanded(true, forSection: 0, animated: false)
        XCTAssertTrue(list.isSectionExpanded(0))

        // Objective-C's animationSpeed is an NSNumber; key-value coding goes through that accessor.
        list.setValue(NSNumber(value: 2), forKey: "animationSpeed")
        XCTAssertEqual(list.value(forKey: "animationSpeed") as? NSNumber, 2, "An NSNumber in Objective-C")
        XCTAssertEqual(list.animationSpeed, 2)
        list.setValue(nil, forKey: "animationSpeed")
        XCTAssertNil(list.animationSpeed, "nil: each tag's style.animationSpeed")
        list.animationLoops = true
        list.playAllAnimations()

        list.deselectAllItems()
        list.selectItem(at: CYLPath(1, 0))
        list.selectItem(at: CYLPath(2, 0))
        XCTAssertEqual(list.selectedTitles, ["Shanghai", "Hangzhou"])
        list.deselectAllItems()
        XCTAssertEqual(list.selectedIndexPaths.count, 0)
        list.applyConfiguration(["selectionMode": "single"])
        XCTAssertEqual(list.selectionMode, .single)
        XCTAssertNotNil(list.tagButton(at: CYLPath(0, 0)))

        let tags = CYLTagListView(frame: CGRect(x: 0, y: 0, width: 320, height: 200))
        tags.addTags(withTitles: ["Swift", "Kotlin"])
        tags.addTag(withTitle: "ArkTS")
        tags.insertTag(withTitle: "Objective-C", at: 0)
        XCTAssertEqual(tags.menuDataSource?.menuNumberOfItems(inSection: 0), 4)
        XCTAssertEqual(tags.menuDataSource?.menuTitleForItem(at: CYLPath(0, 0)), "Objective-C")
        tags.removeTag(at: 0)
        XCTAssertEqual(tags.menuDataSource?.menuNumberOfItems(inSection: 0), 3)
        tags.removeAllTags()
        XCTAssertEqual(tags.menuDataSource?.menuNumberOfItems(inSection: 0), 0)

        tags.setTags(withTitles: ["One", "Two"])
        XCTAssertEqual(tags.menuDataSource?.menuNumberOfItems(inSection: 0), 2)
        tags.selectionMode = .multiple
        tags.toggleSelection(at: CYLPath(1, 0))
        XCTAssertEqual(tags.selectedTitles, ["Two"])

        // The Objective-C core's factories and initializer, kept for its Objective-C callers: the Swift initializers
        // they forward to.
        XCTAssertNotNil(CYLTagListView(configuration: configuration).configurationDataSource)
        XCTAssertNotNil(CYLTagListView(foldPosition: .footer, content: .icon).foldControl)
        let titled = CYLTagListView(foldControl: nil, title: "Tags", titlePosition: .topLeading)
        XCTAssertEqual(titled.title, "Tags")
        XCTAssertThrowsError(try CYLTagListView(configurationFile: "/no/such/tags.json"))

        XCTAssertThrowsError(try CYLTagListView.configuration(contentsOfFile: "/no/such/tags.json")) { error in
            XCTAssertEqual((error as NSError).domain, "CYLMenuConfigurationErrorDomain")
        }
        window.isHidden = true
    }

    /**
     * CYLTagButton on its own (a search bar item, a placeholder's icon): the convenience initializers, the badge, the
     * icon above the title and the measurement, and the Objective-C selectors the React Native wrappers
     * (Objective-C++) call.
     */
    func testTagButtonStandaloneAPIIsVisibleToObjectiveC() throws {
        for selector in ["initWithTitle:image:", "initWithTitle:image:animationURL:", "title", "badgeValue",
                         "setBadgeValue:", "isShowingBadge", "animationURL", "animationView", "imageView",
                         "playAnimation", "restartAnimation", "stopAnimation", "accessoryView", "deleteIndicatorLabel"] {
            XCTAssertTrue(CYLTagButton.instancesRespond(to: NSSelectorFromString(selector)), selector)
        }
        let metaclass: AnyObject = CYLTagButton.self
        XCTAssertTrue(metaclass.responds(to: NSSelectorFromString("heightForTitle:iconSize:style:traitCollection:")))

        let image = try XCTUnwrap(UIImage(systemName: "house"))
        let button = CYLTagButton(title: "Home", image: image)
        XCTAssertEqual(button.title, "Home")
        XCTAssertTrue(button.isAccessibilityElement)
        XCTAssertEqual(button.bounds.size, button.intrinsicContentSize)
        // The badge is CYLAnimatedItemView's (CYLBadge on badgeAnchorView), which the tag keeps on its icon.
        XCTAssertNil(button.value(forKey: "badgeValue"))
        XCTAssertEqual(button.value(forKey: "isShowingBadge") as? Bool, false)
        button.setValue("3", forKey: "badgeValue")
        button.layoutIfNeeded()
        // CYLBadge shows the badge on a later run loop turn while its host is not laid out yet (cyl_isReady), so wait for it.
        let deadline = Date(timeIntervalSinceNow: 5)
        while button.value(forKey: "isShowingBadge") as? Bool != true && deadline.timeIntervalSinceNow > 0 {
            RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: 0.05))
        }
        XCTAssertEqual(button.value(forKey: "isShowingBadge") as? Bool, true)
        // The value is the badge description CYLUtils localizes ("3 new messages" in English), not the bare number.
        XCTAssertTrue(button.accessibilityValue?.contains("3") ?? false, "\(button.accessibilityValue ?? "nil")")

        let url = URL(fileURLWithPath: "/no/such/file.json")
        let animated = CYLTagButton(title: nil, image: image, animationURL: url)
        XCTAssertEqual(animated.animationURL, url)
        // CYLAnimatedItemView's members, inherited by CYLTagButton, so only CollectionViewClassifyMenu is imported; no
        // engine in this project, so the static image shows and the playback methods do nothing.
        XCTAssertNil(animated.value(forKey: "animationView"))
        XCTAssertTrue(animated.imageView.image === image, "The static image, not the placeholder")
        animated.playAnimation()
        _ = animated.perform(NSSelectorFromString("restartAnimation"))
        animated.stopAnimation()
        XCTAssertTrue(animated.value(forKey: "accessoryView") as? UIView === animated.deleteIndicatorLabel,
                      "The delete indicator is the accessory")

        XCTAssertEqual(CYLTagImagePlacement.top.rawValue, 2)
        XCTAssertEqual(CYLTagImagePlacement.bottom.rawValue, 3)
        let height = CYLTagButton.height(forTitle: "Home", iconSize: CGSize(width: 24, height: 40), style: button.style,
                                         traitCollection: nil)
        XCTAssertGreaterThan(height, 40, "The taller icon and the insets")
    }

    // MARK: Issue #1: selection after scrolling; issue #13: every device width and text size

    /**
     * Every visible tag shows selected exactly when it is in `expected`, scrolling down and up three times so that cells
     * are reused for other items.
     */
    private func assertSelection(_ expected: Set<IndexPath>, in collection: UICollectionView, buttonKey: String,
                                 label: String) throws {
        for _ in 0..<3 {
            let maxY = max(0, collection.contentSize.height - collection.bounds.height)
            var offsets = Array(stride(from: 0, to: maxY, by: 150))
            offsets.append(maxY)
            offsets.append(contentsOf: stride(from: maxY, to: 0, by: -150))
            offsets.append(0)
            for offset in offsets {
                collection.setContentOffset(CGPoint(x: 0, y: offset), animated: false)
                collection.layoutIfNeeded()
                XCTAssertGreaterThan(collection.indexPathsForVisibleItems.count, 0, label)
                for indexPath in collection.indexPathsForVisibleItems {
                    let button = try tagButton(in: collection.cellForItem(at: indexPath), key: buttonKey)
                    XCTAssertEqual(button.isSelected, expected.contains(indexPath), "\(label): \(indexPath) at offset \(offset)")
                }
            }
        }
    }

    private func tapItem(_ indexPath: IndexPath, in collection: UICollectionView) {
        collection.scrollToItem(at: indexPath, at: .centeredVertically, animated: false)
        collection.layoutIfNeeded()
        XCTAssertNotNil(collection.cellForItem(at: indexPath))
        collection.delegate?.collectionView?(collection, didSelectItemAt: indexPath)
        collection.layoutIfNeeded()
    }

    /**
     * Issue #1: after one item of a section was selected, scrolling several times showed the wrong items selected (reused
     * cells kept the state of the item they showed before). Every combination in the filter: the default "All" in every
     * section, one item in every section, several in one section, taps after scrolling (select, deselect, "All", the last
     * item deselected falls back to "All"), nothing; and the classify menu's single selection.
     */
    func testIssue1EverySelectionCombinationSurvivesRepeatedScrolling() throws {
        let titles: [[String]] = (0..<6).map { section in
            ["全部"] + (1..<14).map { item in "S\(section) 标签 \(item)\(item % 3 != 0 ? "" : " 🧑‍🍳 长文字")" }
        }
        let source = CYLTestMenuSource(sections: titles)

        let filter = CYLMultipleFilterController()
        filter.menuDataSource = source
        var hosted = hostChild(filter, width: 390, traits: standardTraits)
        let collection = try XCTUnwrap(filter.collectionView)
        collection.frame = CGRect(x: 0, y: 0, width: collection.bounds.width, height: 240)
        collection.layoutIfNeeded()
        XCTAssertGreaterThan(collection.contentSize.height, 3 * collection.bounds.height, "Scrolling reuses cells")

        var expected = Set((0..<6).map { CYLPath(0, $0) })
        XCTAssertEqual(Set(filter.selectedIndexPaths()), expected)
        try assertSelection(expected, in: collection, buttonKey: "titleButton", label: "default: All in every section")

        expected = Set((0..<6).map { CYLPath(1 + ($0 * 5) % 13, $0) })
        filter.setSelectedIndexPaths(Array(expected))
        XCTAssertEqual(Set(filter.selectedIndexPaths()), expected)
        try assertSelection(expected, in: collection, buttonKey: "titleButton", label: "one item in every section")

        expected = [CYLPath(1, 2), CYLPath(4, 2), CYLPath(9, 2), CYLPath(13, 2), CYLPath(7, 5)]
        filter.setSelectedIndexPaths(Array(expected))
        try assertSelection(expected, in: collection, buttonKey: "titleButton", label: "several items in one section")

        tapItem(CYLPath(4, 2), in: collection)  // Deselects.
        tapItem(CYLPath(3, 4), in: collection)  // Selects in a section with nothing selected.
        expected.remove(CYLPath(4, 2))
        expected.insert(CYLPath(3, 4))
        XCTAssertEqual(Set(filter.selectedIndexPaths()), expected)
        try assertSelection(expected, in: collection, buttonKey: "titleButton", label: "taps after scrolling")

        tapItem(CYLPath(0, 2), in: collection)  // "All" replaces the section's items.
        tapItem(CYLPath(7, 5), in: collection)  // The section's last item: falls back to "All".
        expected = [CYLPath(0, 2), CYLPath(3, 4), CYLPath(0, 5)]
        XCTAssertEqual(Set(filter.selectedIndexPaths()), expected)
        try assertSelection(expected, in: collection, buttonKey: "titleButton", label: "All and the fallback to All")

        filter.setSelectedIndexPaths([])
        XCTAssertEqual(filter.selectedIndexPaths(), [])
        try assertSelection([], in: collection, buttonKey: "titleButton", label: "nothing selected")
        hosted.window.isHidden = true

        let menu = CYLClassifyMenuViewController()
        menu.menuDataSource = source
        menu.defaultVisibleRows = 1000
        hosted = hostChild(menu, width: 390, traits: standardTraits)
        let menuCollection = try privateCollectionView(of: menu)
        menuCollection.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        menuCollection.layoutIfNeeded()
        for selection in [CYLPath(3, 0), CYLPath(12, 3), CYLPath(1, 5)] {
            menu.selectedIndexPath = selection
            try assertSelection([selection], in: menuCollection, buttonKey: "button", label: "classify menu, \(selection)")
        }
        menu.selectedIndexPath = nil
        try assertSelection([], in: menuCollection, buttonKey: "button", label: "classify menu, nothing selected")
        hosted.window.isHidden = true
    }

    /**
     * Issue #13: cells overlapped after reuse. The classify menu and the filter with long emoji titles, on the narrowest
     * to the widest screen this project supports (320 pt to a 13-inch iPad in landscape) and at the smallest, the default,
     * the largest standard and the largest accessibility text size: no overlap, every title on its own cell after
     * scrolling through the whole list.
     */
    func testIssue13TagsStayApartOnEveryDeviceWidthAndTextSize() throws {
        let source = CYLTestMenuSource(sections: longEmojiSections())
        let fixture = CYLLayoutFixture(sections: source.sections)
        let categories: [UIContentSizeCategory] = [.extraSmall, .large, .extraExtraExtraLarge,
                                                   .accessibilityExtraExtraExtraLarge]
        // iPhone SE (1st generation) / 3.5-inch width, iPhone SE (3rd generation), iPhone 17 Pro, iPhone 17 Pro Max,
        // iPad mini in portrait, 13-inch iPad Pro in landscape.
        for width: CGFloat in [320, 375, 402, 440, 744, 1366] {
            for category in categories {
                let traits = UITraitCollection(preferredContentSizeCategory: category)
                let menu = CYLClassifyMenuViewController()
                menu.menuDataSource = source
                menu.defaultVisibleRows = 1000
                let hosted = hostChild(menu, width: width, traits: traits)
                let collection = try privateCollectionView(of: menu)
                XCTAssertEqual(collection.traitCollection.preferredContentSizeCategory, category)
                collection.frame = CGRect(x: 0, y: 0, width: width, height: 240)
                collection.layoutIfNeeded()
                assertNoOverlaps(collection, fixture: fixture)
                try scrollAndCheck(collection, fixture: fixture, buttonKey: "button")
                hosted.window.isHidden = true
            }
        }
    }
}
