//
//  CYLLargeDataScrollTests.swift
//  CollectionViewClassifyMenuTests
//
//  Issue #9 (标签太多的时候卡顿): the classify menu and the multiple filter with a large tag set, hosted in a window.
//  C1: no tag is measured again while the list scrolls. C2: what the first layout costs (time, cells, measurements).
//  C3: the scroll's frame times, driven by CADisplayLink at a constant speed: hitch-time ratio and the longest frame.
//  The numbers are printed ("CYLPerf ...") for docs/performance.md; the thresholds are its acceptance criteria.
//

import XCTest
import CollectionViewClassifyMenu

/// `sections` × `perSection` tags: Chinese, English, emoji and long titles, every seventh with a badge.
private final class CYLLargeMenuSource: NSObject, CYLMenuDataSource {
    let sections: Int
    let perSection: Int

    init(sections: Int, perSection: Int) {
        self.sections = sections
        self.perSection = perSection
    }

    var count: Int { sections * perSection }

    func numberOfSectionsInMenu() -> Int { sections }
    func menuNumberOfItems(inSection _: Int) -> Int { perSection }
    func menuTitle(forSection section: Int) -> String { "分组 \(section)" }

    func menuTitleForItem(at indexPath: IndexPath) -> String {
        let n = indexPath.section * perSection + indexPath.item
        switch n % 5 {
        case 0: return "标签\(n)"
        case 1: return "Tag \(n)"
        case 2: return "🍜 美食 \(n)"
        case 3: return "一个相当长的标签标题，用来测试宽度上限 \(n)"
        default: return "上海 Shanghai \(n)"
        }
    }

    func menuBadgeValueForItem(at indexPath: IndexPath) -> String? {
        (indexPath.section * perSection + indexPath.item) % 7 == 0 ? "\(indexPath.item % 100)" : nil
    }
}

/// Counts the size requests and the cells the menu hands out.
private final class CYLCountingMenuController: CYLClassifyMenuViewController {
    var sizeRequests = 0
    var cellRequests = 0

    override func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                                 sizeForItemAt indexPath: IndexPath) -> CGSize {
        sizeRequests += 1
        return super.collectionView(collectionView, layout: collectionViewLayout, sizeForItemAt: indexPath)
    }

    override func collectionView(_ collectionView: UICollectionView,
                                 cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        cellRequests += 1
        return super.collectionView(collectionView, cellForItemAt: indexPath)
    }
}

private final class CYLCountingFilterController: CYLMultipleFilterController {
    var sizeRequests = 0
    var cellRequests = 0

    override func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                                 sizeForItemAt indexPath: IndexPath) -> CGSize {
        sizeRequests += 1
        return super.collectionView(collectionView, layout: collectionViewLayout, sizeForItemAt: indexPath)
    }

    override func collectionView(_ collectionView: UICollectionView,
                                 cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        cellRequests += 1
        return super.collectionView(collectionView, cellForItemAt: indexPath)
    }
}

/// Frame times of a scroll driven by CADisplayLink: each tick moves the offset by `pointsPerSecond` × the elapsed time.
private final class CYLScrollDriver: NSObject {
    private let scrollView: UIScrollView
    private let pointsPerSecond: CGFloat
    private let duration: CFTimeInterval
    private var link: CADisplayLink?
    private var start: CFTimeInterval = 0
    private var last: CFTimeInterval = 0
    private(set) var intervals: [CFTimeInterval] = []
    private(set) var expected: CFTimeInterval = 1.0 / 60
    private(set) var finished = false

    init(scrollView: UIScrollView, pointsPerSecond: CGFloat, duration: CFTimeInterval) {
        self.scrollView = scrollView
        self.pointsPerSecond = pointsPerSecond
        self.duration = duration
    }

    func run() {
        let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    @objc private func tick(_ link: CADisplayLink) {
        if start == 0 {
            start = link.timestamp
            last = link.timestamp
            expected = link.targetTimestamp - link.timestamp
            return
        }
        intervals.append(link.timestamp - last)
        last = link.timestamp
        let elapsed = link.timestamp - start
        let maxOffset = max(0, scrollView.contentSize.height - scrollView.bounds.height)
        // Down and back up: the list is scrolled through for the whole duration.
        let travel = CGFloat(elapsed) * pointsPerSecond
        let cycle = maxOffset > 0 ? travel.truncatingRemainder(dividingBy: 2 * maxOffset) : 0
        scrollView.contentOffset.y = cycle <= maxOffset ? cycle : 2 * maxOffset - cycle
        if elapsed >= duration {
            link.invalidate()
            finished = true
        }
    }

    /// Milliseconds of hitch per second of scrolling: the time each frame took beyond the expected interval.
    var hitchRatio: Double {
        let total = intervals.reduce(0, +)
        guard total > 0 else { return 0 }
        let hitch = intervals.reduce(0) { $0 + max(0, $1 - expected) }
        return hitch * 1000 / total
    }

    var longestFrame: Double { (intervals.max() ?? 0) * 1000 }
    var averageFPS: Double { intervals.isEmpty ? 0 : Double(intervals.count) / intervals.reduce(0, +) }
}

final class CYLLargeDataScrollTests: XCTestCase {

    /// 10,000 tags by default (CYL_PERF_TAGS, a multiple of 1,000): sections of 1,000, every section expanded.
    private let source: CYLLargeMenuSource = {
        let tags = Int(ProcessInfo.processInfo.environment["CYL_PERF_TAGS"] ?? "") ?? 10_000
        return CYLLargeMenuSource(sections: max(1, tags / 1_000), perSection: min(tags, 1_000))
    }()
    private var window: UIWindow!

    override func setUp() {
        super.setUp()
        // On the host app's scene: a window without one is never shown, so no layout pass runs while the driver scrolls and
        // a scroll costs nothing (issue #9, 2026-12-09: the menu's collection window stayed at the top during the drive).
        if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first {
            window = UIWindow(windowScene: scene)
            window.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        } else {
            window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        }
    }

    override func tearDown() {
        window.isHidden = true
        window = nil
        super.tearDown()
    }

    private func host(_ controller: UIViewController) {
        window.rootViewController = controller
        window.makeKeyAndVisible()
        controller.view.layoutIfNeeded()
    }

    /// The view that scrolls: the largest scroll view whose scrolling is enabled.
    private func scroller(in view: UIView) -> UIScrollView? {
        var found: [UIScrollView] = []
        func walk(_ v: UIView) {
            if let s = v as? UIScrollView, s.isScrollEnabled { found.append(s) }
            v.subviews.forEach(walk)
        }
        walk(view)
        return found.max { $0.contentSize.height < $1.contentSize.height }
    }

    private func drive(_ scrollView: UIScrollView, seconds: CFTimeInterval = 4) -> CYLScrollDriver {
        let driver = CYLScrollDriver(scrollView: scrollView, pointsPerSecond: 2_000, duration: seconds)
        driver.run()
        let deadline = Date().addingTimeInterval(seconds + 5)
        while !driver.finished && Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
        }
        return driver
    }

    /// The window with a banner of the run's numbers, saved as `name`.png in CYL_TEST_SCREENSHOTS_DIR and attached.
    private func screenshot(_ name: String, lines: [String]) {
        let banner = UILabel()
        banner.numberOfLines = 0
        banner.font = .monospacedSystemFont(ofSize: 11, weight: .medium)
        banner.textColor = .white
        banner.backgroundColor = UIColor.black.withAlphaComponent(0.78)
        let env = ProcessInfo.processInfo.environment
        let header = String(format: "iOS %@ simulator · %@ · commit %@ · %@", UIDevice.current.systemVersion,
                            env["SIMULATOR_MODEL_IDENTIFIER"] ?? UIDevice.current.model, env["CYL_PERF_COMMIT"] ?? "?",
                            ISO8601DateFormatter().string(from: Date()))
        banner.text = ([header] + lines).joined(separator: "\n")
        let width = window.bounds.width - 16
        let size = banner.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        banner.frame = CGRect(x: 8, y: window.bounds.height - size.height - 40, width: width, height: size.height)
        window.addSubview(banner)
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        banner.removeFromSuperview()
        let attachment = XCTAttachment(image: image)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let directory = env["CYL_TEST_SCREENSHOTS_DIR"], !directory.isEmpty, let data = image.pngData() {
            let folder = URL(fileURLWithPath: directory, isDirectory: true)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try? data.write(to: folder.appendingPathComponent(name).appendingPathExtension("png"))
        }
    }

    private func report(_ name: String, load: CFTimeInterval, cells: Int, sizes: Int, driver: CYLScrollDriver,
                        scrollSizes: Int, scrollCells: Int) {
        print(String(format: "CYLPerf %@ tags=%d load=%.0fms loadCells=%d loadSizeRequests=%d scrollSizeRequests=%d "
                     + "scrollCells=%d frames=%d fps=%.1f hitchRatio=%.1fms/s longestFrame=%.1fms",
                     name, source.count, load * 1000, cells, sizes, scrollSizes, scrollCells, driver.intervals.count,
                     driver.averageFPS, driver.hitchRatio, driver.longestFrame))
        screenshot("issue9-\(name)-\(source.count)", lines: [
            String(format: "%@: %d tags · load %.0f ms · %d cells at load · %d size requests at load", name,
                   source.count, load * 1000, cells, sizes),
            String(format: "scroll 4 s at 2,000 pt/s: %d frames · %.1f fps · hitch %.1f ms/s · longest %.1f ms",
                   driver.intervals.count, driver.averageFPS, driver.hitchRatio, driver.longestFrame),
            String(format: "while scrolling: %d size requests · %d new cells", scrollSizes, scrollCells),
        ])
    }

    func testClassifyMenuWithTenThousandTags() throws {
        let menu = CYLCountingMenuController()
        menu.menuDataSource = source
        let start = CACurrentMediaTime()
        host(menu)
        for section in 0..<source.sections {
            menu.setSection(section, expanded: true)
        }
        menu.view.layoutIfNeeded()
        // The menu resizes when each section's batch update completes: wait for the last one.
        let deadline = Date().addingTimeInterval(60)
        while (scroller(in: menu.view)?.contentSize.height ?? 0) < menu.view.bounds.height * 10 && Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
        }
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        let load = CACurrentMediaTime() - start
        let loadCells = menu.cellRequests
        let loadSizes = menu.sizeRequests
        let scrollView = try XCTUnwrap(scroller(in: menu.view))
        XCTAssertGreaterThan(scrollView.contentSize.height, scrollView.bounds.height * 10)
        menu.sizeRequests = 0
        menu.cellRequests = 0
        let driver = drive(scrollView)
        report("classifyMenu", load: load, cells: loadCells, sizes: loadSizes, driver: driver,
               scrollSizes: menu.sizeRequests, scrollCells: menu.cellRequests)
        // C1: scrolling measures no tag.
        XCTAssertEqual(menu.sizeRequests, 0, "tags measured while scrolling")
        XCTAssertGreaterThan(driver.intervals.count, 30)
        assertScrollFrames(driver)
        assertLoad(load, sizeRequests: loadSizes, titleMeasurements: menu.value(forKey: "titleMeasurementCount") as? Int,
                   tags: source.count)
        // Issue #9 gate (rubric "Memory", suggestion 11): the collection view is a window of the content (b52ca20), so the
        // live cells stay bounded by the screen at 10,000 tags, at load and after scrolling (without reuse: one per tag).
        XCTAssertLessThan(loadCells, 1_000, "cells made at load (one per tag without reuse)")
        // The window follows the scroll: the collection view covers the visible part of the content after the drive.
        let collection = try XCTUnwrap(collectionView(in: menu.view))
        XCTAssertTrue(collection.frame.intersects(scrollView.bounds),
                      "collection window \(collection.frame) away from the visible rect \(scrollView.bounds)")
        let liveCells = collection.subviews.filter { $0 is UICollectionViewCell && !$0.isHidden }.count
        XCTAssertGreaterThan(liveCells, 0, "the scrolled window shows cells")
        XCTAssertLessThan(liveCells, 300, "live cells after scrolling")
    }

    /// The measured sizes follow Bold Text: a cached width must not cut a bolder title off.
    func testMeasuredWidthsFollowBoldText() throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("traitOverrides needs iOS 17") }
        let small = CYLLargeMenuSource(sections: 1, perSection: 20)
        let menu = CYLCountingMenuController()
        menu.menuDataSource = small
        let filter = CYLCountingFilterController()
        filter.menuDataSource = small
        for controller in [menu, filter] as [UIViewController & UICollectionViewDelegateFlowLayout] {
            host(controller)
            (controller as? CYLMultipleFilterController)?.reloadMenuData()
            controller.view.layoutIfNeeded()
            let collectionView = try XCTUnwrap(collectionView(in: controller.view))
            let indexPath = IndexPath(item: 1, section: 0)
            func width() -> CGFloat {
                controller.collectionView?(collectionView, layout: collectionView.collectionViewLayout,
                                           sizeForItemAt: indexPath).width ?? 0
            }
            let regular = width()
            controller.traitOverrides.legibilityWeight = .bold
            controller.view.setNeedsLayout()
            controller.view.layoutIfNeeded()
            XCTAssertGreaterThan(width(), regular, "\(type(of: controller)) kept the regular width under Bold Text")
        }
    }

    private func collectionView(in view: UIView) -> UICollectionView? {
        if let collectionView = view as? UICollectionView { return collectionView }
        for subview in view.subviews {
            if let found = collectionView(in: subview) { return found }
        }
        return nil
    }

    func testMultipleFilterWithTenThousandTags() throws {
        let filter = CYLCountingFilterController()
        filter.menuDataSource = source
        let start = CACurrentMediaTime()
        host(filter)
        filter.reloadMenuData()
        filter.view.layoutIfNeeded()
        let load = CACurrentMediaTime() - start
        let loadCells = filter.cellRequests
        let loadSizes = filter.sizeRequests
        let scrollView = try XCTUnwrap(scroller(in: filter.view))
        XCTAssertGreaterThan(scrollView.contentSize.height, scrollView.bounds.height * 10)
        filter.sizeRequests = 0
        filter.cellRequests = 0
        let driver = drive(scrollView)
        report("multipleFilter", load: load, cells: loadCells, sizes: loadSizes, driver: driver,
               scrollSizes: filter.sizeRequests, scrollCells: filter.cellRequests)
        XCTAssertEqual(filter.sizeRequests, 0, "tags measured while scrolling")
        XCTAssertGreaterThan(driver.intervals.count, 30)
        assertScrollFrames(driver)
        assertLoad(load, sizeRequests: loadSizes, titleMeasurements: filter.value(forKey: "titleMeasurementCount") as? Int,
                   tags: source.count)
        // The filter is asked for each size twice at load, so the bound above holds with or without the cache: ask for
        // every size once more and check that no title is measured again.
        let collection = try XCTUnwrap(collectionView(in: filter.view))
        let measuredAtLoad = filter.value(forKey: "titleMeasurementCount") as? Int
        for section in 0..<collection.numberOfSections {
            for item in 0..<collection.numberOfItems(inSection: section) {
                _ = filter.collectionView(collection, layout: collection.collectionViewLayout,
                                          sizeForItemAt: IndexPath(item: item, section: section))
            }
        }
        XCTAssertEqual(filter.value(forKey: "titleMeasurementCount") as? Int, measuredAtLoad,
                       "titles measured again for sizes the filter already knows")
        // Reuse: the filter's collection view scrolls itself, so only the tags near the screen get cells.
        XCTAssertLessThan(loadCells, 1_000, "cells made at load (one per tag without reuse)")
    }
}

/// Issue #9 follow-up (owner, 2026-12-09): an animated icon with no `animationSize` fills the tag's inner height beside the
/// title (animation files carry transparent margins, so the static glyph's slot made them look too small).
final class CYLAnimatedIconDefaultSizeTests: XCTestCase {

    func testAnimatedIconFillsTheTagsInnerHeightBesideTheTitle() {
        let style = CYLMenuStyle()
        style.itemHeight = 44
        style.imageSize = CGSize(width: 28, height: 28)
        XCTAssertEqual(style.resolvedAnimationSize, CGSize(width: 34, height: 34), "44 - 5 - 5")
        style.animationSize = CGSize(width: 30, height: 20)
        XCTAssertEqual(style.resolvedAnimationSize, CGSize(width: 30, height: 20), "an animationSize that is set wins")
        style.animationSize = .zero
        style.imagePlacement = .top
        XCTAssertEqual(style.resolvedAnimationSize, CGSize(width: 28, height: 28), "above the title: imageSize")
        style.imagePlacement = .leading
        style.itemHeight = 30
        XCTAssertEqual(style.resolvedAnimationSize, CGSize(width: 28, height: 28), "never smaller than imageSize")
        style.itemHeight = 0
        XCTAssertEqual(style.resolvedAnimationSize, CGSize(width: 28, height: 28), "itemHeight 0: imageSize")
    }
}

/**
 * The frame-rate gate of the scroll (review of PR #74: the numbers were printed, not asserted, and 30 frames in 4 s
 * passed). Loose bounds, because a CI runner's simulator is shared and slow: the measured values are 60 fps and a
 * 16.7 ms longest frame on a local simulator (docs/issue-9-many-tags.md). A scroll that measures tags again, or makes a
 * view per tag, falls far below them. If CI fails here twice without a code cause, widen once and record the numbers.
 */
/// Load (for the menu: load and expanding every section) and the width cache (PR #74 review, item 3). The time bound is
/// loose for a shared CI runner (1.4 s and 0.7 s on a local simulator; without the caches expanding took 2.6 s for each
/// of the 10 sections). Each title is measured at most twice, however often UIKit asks for the tag's size (65,165 requests
/// for the menu's 10,000 tags): once before the menu has its width and once after, when the caches are cleared.
private func assertLoad(_ load: CFTimeInterval, sizeRequests: Int, titleMeasurements: Int?, tags: Int,
                        file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertLessThan(load, 15, "load time", file: file, line: line)
    let measured = titleMeasurements ?? -1
    print("CYLPerf titleMeasurements=\(measured) sizeRequests=\(sizeRequests) tags=\(tags)")
    XCTAssertGreaterThan(measured, 0, "no title was measured: the counter is not read", file: file, line: line)
    XCTAssertLessThanOrEqual(measured, tags * 2, "titles measured more than twice (\(sizeRequests) size requests)",
                             file: file, line: line)
}

private func assertScrollFrames(_ driver: CYLScrollDriver, file: StaticString = #filePath, line: UInt = #line) {
    let numbers = String(format: "%.1f fps, hitch %.1f ms/s, longest frame %.1f ms", driver.averageFPS, driver.hitchRatio,
                         driver.longestFrame)
    XCTAssertGreaterThan(driver.averageFPS, 30, "scroll frame rate: \(numbers)", file: file, line: line)
    XCTAssertLessThan(driver.longestFrame, 500, "longest frame of the scroll: \(numbers)", file: file, line: line)
}
