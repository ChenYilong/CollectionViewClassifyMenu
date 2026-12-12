//
//  CYLManyTagsPerformanceViewController.swift
//  CYLMenuExample
//
//  Issue #9 (标签太多的时候卡顿): the classify menu with many tags, and its numbers. The same screen is in the Android
//  example (CYLManyTagsScreen.kt): the same tags, the same steps, the same formulas and the same "CYLPerf" line, so the
//  two platforms can be compared. Simulator and emulator numbers (Debug) compare the platforms with each other; they
//  are not a device's frame rate.
//

import UIKit
import CollectionViewClassifyMenu

/// `sections` × 1,000 tags: Chinese, English, emoji and long titles, every seventh with a badge. The Android example
/// builds the same titles (CYLManyTagsSource).
final class CYLManyTagsSource: NSObject, CYLMenuDataSource {
    let sections: Int
    let perSection = 1_000

    init(tags: Int) {
        sections = max(1, tags / 1_000)
    }

    var count: Int { sections * perSection }

    func numberOfSectionsInMenu() -> Int { sections }
    func menuNumberOfItems(inSection _: Int) -> Int { perSection }
    // NOLOCALIZE-BEGIN: sample data (Chinese, English, emoji and long titles), the same on Android.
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
        // NOLOCALIZE-END
    }

    func menuBadgeValueForItem(at indexPath: IndexPath) -> String? {
        (indexPath.section * perSection + indexPath.item) % 7 == 0 ? "\(indexPath.item % 100)" : nil
    }
}

/// The numbers of one run, printed as one "CYLPerf" line (the Android example prints the same fields).
struct CYLManyTagsResult {
    var tags = 0
    var loadMilliseconds = 0.0
    var expandMilliseconds = 0.0
    var contentHeight = 0.0
    var memoryMegabytes = 0.0
    var frames = 0
    var fps = 0.0
    var hitchRatio = 0.0
    var longestFrame = 0.0
    var firstDrawMilliseconds = 0.0
    /// Tag views alive after the scroll (cells, on screen or waiting for reuse): bounded by the screen with reuse.
    var liveViews = 0
    /// The memory after the scroll, against the same start as `memoryMegabytes`.
    var memoryAfterScrollMegabytes = 0.0

    var line: String {
        String(format: "CYLPerf platform=ios tags=%d load=%.0fms expand=%.0fms firstDraw=%.0fms contentHeight=%.0f "
               + "memory=%.1fMB frames=%d fps=%.1f hitchRatio=%.1fms/s longestFrame=%.1fms liveViews=%d "
               + "memoryAfterScroll=%.1fMB", tags, loadMilliseconds,
               expandMilliseconds, firstDrawMilliseconds, contentHeight, memoryMegabytes, frames, fps, hitchRatio,
               longestFrame, liveViews, memoryAfterScrollMegabytes)
    }
}

/// Frame times of a scroll driven by CADisplayLink at `pointsPerSecond`, down and back up, for `duration` seconds.
/// Hitch time is each frame's time beyond the screen's frame interval; the ratio is hitch milliseconds per second.
final class CYLManyTagsScrollDriver: NSObject {
    private let scrollView: UIScrollView
    private let pointsPerSecond: CGFloat
    private let duration: CFTimeInterval
    private let completion: (CYLManyTagsScrollDriver) -> Void
    private var link: CADisplayLink?
    private var start: CFTimeInterval = 0
    private var last: CFTimeInterval = 0
    private(set) var intervals: [CFTimeInterval] = []
    private var expected: CFTimeInterval = 1.0 / 60
    private let created = CACurrentMediaTime()
    private var warmup = 2
    /// From the driver's creation to the first frame after the content was drawn once (not part of the scroll numbers).
    private(set) var firstDrawMilliseconds = 0.0

    init(scrollView: UIScrollView, pointsPerSecond: CGFloat = 2_000, duration: CFTimeInterval = 4,
         completion: @escaping (CYLManyTagsScrollDriver) -> Void) {
        self.scrollView = scrollView
        self.pointsPerSecond = pointsPerSecond
        self.duration = duration
        self.completion = completion
    }

    func run() {
        let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    @objc private func tick(_ link: CADisplayLink) {
        if warmup > 0 {
            // The first frame draws the laid-out content; the scroll is measured from the frame after it.
            warmup -= 1
            firstDrawMilliseconds = (link.timestamp - created) * 1000
            return
        }
        if start == 0 {
            start = link.timestamp
            last = link.timestamp
            expected = max(1.0 / 120, link.targetTimestamp - link.timestamp)
            return
        }
        intervals.append(link.timestamp - last)
        last = link.timestamp
        let elapsed = link.timestamp - start
        let maxOffset = max(0, scrollView.contentSize.height - scrollView.bounds.height)
        let travel = CGFloat(elapsed) * pointsPerSecond
        let cycle = maxOffset > 0 ? travel.truncatingRemainder(dividingBy: 2 * maxOffset) : 0
        scrollView.contentOffset.y = cycle <= maxOffset ? cycle : 2 * maxOffset - cycle
        if elapsed >= duration {
            link.invalidate()
            self.link = nil
            completion(self)
        }
    }

    var fps: Double { intervals.isEmpty ? 0 : Double(intervals.count) / intervals.reduce(0, +) }
    var hitchRatio: Double {
        let total = intervals.reduce(0, +)
        return total > 0 ? intervals.reduce(0) { $0 + max(0, $1 - expected) } * 1000 / total : 0
    }
    var longestFrame: Double { (intervals.max() ?? 0) * 1000 }
}

/// Frame times while the user scrolls by touch (dragging or decelerating), with the formulas of the driver above. A pass
/// ends after one second without scrolling; then `report` gets that pass's frame count, fps, hitch ratio and longest frame.
final class CYLManyTagsTouchMonitor: NSObject {
    private weak var scrollView: UIScrollView?
    private let report: (_ frames: Int, _ fps: Double, _ hitchRatio: Double, _ longestFrame: Double) -> Void
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private var idleSince: CFTimeInterval = 0
    private var intervals: [CFTimeInterval] = []
    private var expected: CFTimeInterval = 1.0 / 60

    init(scrollView: UIScrollView,
         report: @escaping (_ frames: Int, _ fps: Double, _ hitchRatio: Double, _ longestFrame: Double) -> Void) {
        self.scrollView = scrollView
        self.report = report
    }

    func start() {
        let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    @objc private func tick(_ link: CADisplayLink) {
        expected = max(1.0 / 120, link.targetTimestamp - link.timestamp)
        guard let scrollView else {
            // The scroll view is gone (its screen closed): nothing left to count.
            stop()
            return
        }
        let moving = scrollView.isTracking || scrollView.isDragging || scrollView.isDecelerating
        guard moving else {
            last = 0
            if idleSince == 0 {
                idleSince = link.timestamp
            }
            if !intervals.isEmpty && link.timestamp - idleSince >= 1 {
                let total = intervals.reduce(0, +)
                let hitch = intervals.reduce(0) { $0 + max(0, $1 - expected) }
                report(intervals.count, Double(intervals.count) / total, hitch * 1000 / total, (intervals.max() ?? 0) * 1000)
                intervals.removeAll()
            }
            return
        }
        idleSince = 0
        if last > 0 {
            intervals.append(link.timestamp - last)
        }
        last = link.timestamp
    }
}

/// The memory the app uses (its physical footprint), in megabytes.
func cylManyTagsMemoryMegabytes() -> Double {
    var info = task_vm_info_data_t()
    var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
    let result = withUnsafeMutablePointer(to: &info) {
        $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
            task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
        }
    }
    return result == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576 : 0
}

/**
 * The classify menu with 1,000 or 10,000 tags: Run loads it, expands every section and scrolls it for 4 seconds;
 * the numbers are shown at the bottom and printed as a "CYLPerf" line.
 */
final class CYLManyTagsPerformanceViewController: UIViewController {
    private(set) var menu: CYLClassifyMenuViewController?
    private var source: CYLManyTagsSource?
    private var driver: CYLManyTagsScrollDriver?
    private let countControl = UISegmentedControl(items: ["1,000", "10,000"])
    private let resultLabel = UILabel()
    private(set) var lastResult: CYLManyTagsResult?
    /// Called when a run ends (tests wait for it).
    var onFinish: ((CYLManyTagsResult) -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = CYLExampleLocalizedString("大量标签：滚动帧率（issue #9）")
        view.backgroundColor = .systemBackground
        countControl.selectedSegmentIndex = 1
        countControl.accessibilityIdentifier = "manyTags.count"
        navigationItem.titleView = countControl
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: CYLExampleLocalizedString("运行"), style: .plain,
                                                            target: self, action: #selector(runTapped))
        navigationItem.rightBarButtonItem?.accessibilityIdentifier = "manyTags.run"
        resultLabel.numberOfLines = 0
        resultLabel.font = .monospacedSystemFont(ofSize: 11, weight: .medium)
        resultLabel.adjustsFontForContentSizeCategory = true
        resultLabel.textColor = .white
        resultLabel.backgroundColor = UIColor.black.withAlphaComponent(0.78)
        resultLabel.text = CYLExampleLocalizedString("点“运行”：加载、展开全部分组、自动滚动 4 秒")
        resultLabel.accessibilityIdentifier = "manyTags.result"
        resultLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(resultLabel)
        NSLayoutConstraint.activate([
            resultLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 8),
            resultLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -8),
            resultLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -8),
        ])
    }

    @objc private func runTapped() {
        run(tags: countControl.selectedSegmentIndex == 0 ? 1_000 : 10_000)
    }

    /// Loads `tags` tags, expands every section, then scrolls for 4 seconds.
    func run(tags: Int) {
        driver = nil
        touchMonitor?.stop()
        if let menu {
            menu.willMove(toParent: nil)
            menu.view.removeFromSuperview()
            menu.removeFromParent()
        }
        var result = CYLManyTagsResult()
        result.tags = tags
        let memoryBefore = cylManyTagsMemoryMegabytes()
        self.memoryBefore = memoryBefore
        let source = CYLManyTagsSource(tags: tags)
        self.source = source
        let menu = CYLClassifyMenuViewController()
        menu.menuDataSource = source
        let start = CACurrentMediaTime()
        addChild(menu)
        menu.view.frame = view.bounds
        menu.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.insertSubview(menu.view, belowSubview: resultLabel)
        menu.didMove(toParent: self)
        menu.view.layoutIfNeeded()
        result.loadMilliseconds = (CACurrentMediaTime() - start) * 1000
        let expandStart = CACurrentMediaTime()
        for section in 0..<source.sections {
            menu.setSection(section, expanded: true)
        }
        menu.view.layoutIfNeeded()
        // The menu resizes when each section's batch update completes: wait for the last one (at most 60 s).
        let deadline = Date().addingTimeInterval(60)
        while (Self.scroller(in: menu.view)?.contentSize.height ?? 0) < menu.view.bounds.height * 2 && Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.005))
        }
        result.expandMilliseconds = (CACurrentMediaTime() - expandStart) * 1000
        result.memoryMegabytes = cylManyTagsMemoryMegabytes() - memoryBefore
        self.menu = menu
        guard let scrollView = Self.scroller(in: menu.view) else {
            return
        }
        result.contentHeight = Double(scrollView.contentSize.height)
        resultLabel.text = String(format: CYLExampleLocalizedString("%ld 个标签：滚动中……"), tags)
        let driver = CYLManyTagsScrollDriver(scrollView: scrollView) { [weak self] driver in
            result.frames = driver.intervals.count
            result.fps = driver.fps
            result.hitchRatio = driver.hitchRatio
            result.longestFrame = driver.longestFrame
            result.firstDrawMilliseconds = driver.firstDrawMilliseconds
            self?.finish(result)
        }
        self.driver = driver
        driver.run()
    }

    private var memoryBefore = 0.0

    private func finish(_ result: CYLManyTagsResult) {
        var result = result
        func cells(in view: UIView) -> Int {
            view.subviews.reduce(view is UICollectionViewCell ? 1 : 0) { $0 + cells(in: $1) }
        }
        result.liveViews = menu.map { cells(in: $0.view) } ?? 0
        result.memoryAfterScrollMegabytes = cylManyTagsMemoryMegabytes() - memoryBefore
        lastResult = result
        print(result.line)
        resultLabel.text = String(format: "iOS %@ · %d tags · contentHeight %.0f pt\nload %.0f ms · expand %.0f ms · first draw %.0f ms · memory +%.1f MB\n"
                                  + "scroll 4 s @ 2,000 pt/s: %d frames · %.1f fps · hitch %.1f ms/s · longest %.1f ms · %d views",
                                  UIDevice.current.systemVersion, result.tags, result.contentHeight, result.loadMilliseconds,
                                  result.expandMilliseconds, result.firstDrawMilliseconds, result.memoryMegabytes,
                                  result.frames, result.fps,
                                  result.hitchRatio, result.longestFrame, result.liveViews)
        onFinish?(result)
        startTouchMonitor()
    }

    private var touchMonitor: CYLManyTagsTouchMonitor?

    deinit {
        // The display link keeps the monitor (and the menu's scroll view) alive: stop it with the screen.
        touchMonitor?.stop()
    }

    /// After a run, every touch-scroll pass prints a "CYLPerf touch" line (issue #9: fling frame rate by real touches).
    private func startTouchMonitor() {
        touchMonitor?.stop()
        guard let menu, let scrollView = Self.scroller(in: menu.view) else {
            return
        }
        let tags = lastResult?.tags ?? 0
        let monitor = CYLManyTagsTouchMonitor(scrollView: scrollView) { [weak self] frames, fps, hitch, longest in
            func cells(in view: UIView) -> Int {
                view.subviews.reduce(view is UICollectionViewCell ? 1 : 0) { $0 + cells(in: $1) }
            }
            let views = self?.menu.map { cells(in: $0.view) } ?? 0
            let memory = cylManyTagsMemoryMegabytes() - (self?.memoryBefore ?? 0)
            print(String(format: "CYLPerf touch platform=ios tags=%d frames=%d fps=%.1f hitchRatio=%.1fms/s longestFrame=%.1fms liveViews=%d memory=%.1fMB",
                         tags, frames, fps, hitch, longest, views, memory))
        }
        touchMonitor = monitor
        monitor.start()
    }

    /// The view that scrolls: the scroll view with scrolling enabled and the tallest content.
    static func scroller(in view: UIView) -> UIScrollView? {
        var found: [UIScrollView] = []
        func walk(_ v: UIView) {
            if let s = v as? UIScrollView, s.isScrollEnabled { found.append(s) }
            v.subviews.forEach(walk)
        }
        walk(view)
        return found.max { $0.contentSize.height < $1.contentSize.height }
    }
}
