//
//  CYLManyAnimationsViewController.swift
//  CYLMenuExample
//
//  Issue #9, with animated icons: the sections of the Animations screen (CYLTagAnimationDemoViewController) read from
//  Example-Shared/Database/cyl_tag_animation_sections.json and repeated ×N, every engine kept (Lottie, PAG, Rive, SVGA,
//  GIF). Each icon plays as soon as its tag shows and loops. While the user scrolls, the core pauses the icons
//  (CYLTagButton.pausesAnimationWhileScrolling, through CYLDeallocBlockExecutor's scroll events) and resumes them from
//  the same frame when the scroll ends. The counter at the bottom shows how many play and how many are paused; every
//  change is printed as a "CYLAnim" line with its time. The Android example has the same screen (CYLManyAnimationsScreen.kt).
//

import UIKit
import CollectionViewClassifyMenu
import CYLDeallocBlockExecutor

final class CYLManyAnimationsViewController: UIViewController {

    static let repeatCounts = [1, 10, 50, 100]

    private(set) var tagListView: CYLTagListView?
    private let countControl = UISegmentedControl(items: repeatCounts.map { "×\($0)" })
    private let counterLabel = UILabel()
    private var playing = Set<ObjectIdentifier>()
    private var paused = Set<ObjectIdentifier>()
    private var observers: [NSObjectProtocol] = []
    private(set) var repeatCount = 10
    private var isUserScrolling = false

    /// The sections of the shared JSON, with their titles localized.
    static func sections() -> [[String: Any]] {
        guard let url = Bundle.main.url(forResource: "cyl_tag_animation_sections", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let sections = root["sections"] as? [[String: Any]] else {
            return []
        }
        return sections.map { section in
            var section = section
            section["title"] = (section["title"] as? String).map { CYLExampleLocalizedString($0) }
            section["items"] = (section["items"] as? [[String: Any]])?.map { item in
                var item = item
                item["title"] = (item["title"] as? String).map { CYLExampleLocalizedString($0) }
                return item
            }
            return section
        }
    }

    /// The Animations screen's configuration with its sections repeated `count` times (titles numbered).
    static func configuration(repeating count: Int) -> [String: Any] {
        let base = sections()
        var sections: [[String: Any]] = []
        for round in 1...max(1, count) {
            for section in base {
                var copy = section
                copy["title"] = "\(round) · \(section["title"] as? String ?? "")"
                sections.append(copy)
            }
        }
        var configuration = CYLTagAnimationDemoViewController.configuration()
        configuration[CYLTagListKey.sections] = sections
        configuration[CYLTagListKey.selectedItems] = [String]()
        configuration[CYLTagListKey.allowsEmptySelection] = true
        return configuration
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = CYLExampleLocalizedString("大量动效：滚动暂停（issue #9）")
        view.backgroundColor = .systemBackground
        countControl.selectedSegmentIndex = Self.repeatCounts.firstIndex(of: repeatCount) ?? 1
        countControl.addTarget(self, action: #selector(countChanged), for: .valueChanged)
        countControl.accessibilityIdentifier = "manyAnimations.count"
        navigationItem.titleView = countControl
        counterLabel.numberOfLines = 0
        counterLabel.font = .monospacedSystemFont(ofSize: 13, weight: .semibold)
        counterLabel.adjustsFontForContentSizeCategory = true
        counterLabel.textColor = .white
        counterLabel.backgroundColor = UIColor.black.withAlphaComponent(0.78)
        counterLabel.accessibilityIdentifier = "manyAnimations.counter"
        counterLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(counterLabel)
        NSLayoutConstraint.activate([
            counterLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 8),
            counterLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -8),
            counterLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -8),
        ])
        let center = NotificationCenter.default
        for name in ["cyl.animation.didStart", "cyl.animation.didResume", "cyl.animation.didPause", "cyl.animation.didStop"] {
            observers.append(center.addObserver(forName: Notification.Name(name), object: nil, queue: .main) { [weak self] note in
                self?.animationChanged(note)
            })
        }
        load(repeating: repeatCount)
    }

    deinit {
        observers.forEach(NotificationCenter.default.removeObserver)
    }

    @objc private func countChanged() {
        load(repeating: Self.repeatCounts[countControl.selectedSegmentIndex])
    }

    /// Shows the sections repeated `count` times; every icon plays at once and loops.
    func load(repeating count: Int) {
        repeatCount = count
        countControl.selectedSegmentIndex = Self.repeatCounts.firstIndex(of: count) ?? countControl.selectedSegmentIndex
        tagListView?.removeFromSuperview()
        playing.removeAll()
        paused.removeAll()
        let start = CACurrentMediaTime()
        let list = CYLTagListView(configuration: Self.configuration(repeating: count))
        list.animationLoops = true
        list.playsAnimationsOnDisplay = true
        list.translatesAutoresizingMaskIntoConstraints = false
        view.insertSubview(list, belowSubview: counterLabel)
        NSLayoutConstraint.activate([
            list.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            list.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            list.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            list.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        tagListView = list
        view.layoutIfNeeded()
        print(String(format: "CYLAnim load repeat=%d sections=%d time=%.0fms", count,
                     list.menuDataSource?.numberOfSectionsInMenu() ?? 0, (CACurrentMediaTime() - start) * 1000))
        // The screen's own record of the scroll moments, for the log: the pause itself is the core's.
        if let collectionView = list.value(forKey: "collectionView") as? UICollectionView {
            cylObserveScrolling(of: collectionView)
            cylAddLifecycleCallback(for: .scrollWillBeginDragging, key: "manyAnimations.begin") { owner, _, _ in
                owner.isUserScrolling = true
                owner.log("scrollWillBeginDragging")
            }
            cylAddLifecycleCallback(for: .scrollDidEndScrolling, key: "manyAnimations.end") { owner, _, _ in
                owner.isUserScrolling = false
                owner.log("scrollDidEndScrolling")
            }
        }
        updateCounter()
    }

    private func animationChanged(_ note: Notification) {
        guard let item = note.object as? UIView, let list = tagListView, item.isDescendant(of: list) else { return }
        let id = ObjectIdentifier(item)
        switch note.name.rawValue {
        case "cyl.animation.didStart", "cyl.animation.didResume":
            playing.insert(id)
            paused.remove(id)
        case "cyl.animation.didPause":
            playing.remove(id)
            paused.insert(id)
        default:
            playing.remove(id)
            paused.remove(id)
        }
        updateCounter()
    }

    private func log(_ moment: String) {
        print(String(format: "CYLAnim t=%.3f %@ playing=%d paused=%d", CACurrentMediaTime(), moment, playing.count, paused.count))
    }

    private var lastLogged = ""

    private func updateCounter() {
        let text = String(format: CYLExampleLocalizedString("×%ld 分组 · 播放中 %ld · 已暂停 %ld · %@"), repeatCount,
                          playing.count, paused.count,
                          isUserScrolling ? CYLExampleLocalizedString("滚动中") : CYLExampleLocalizedString("已停止"))
        counterLabel.text = text
        if text != lastLogged {
            lastLogged = text
            log("counter")
        }
    }
}
