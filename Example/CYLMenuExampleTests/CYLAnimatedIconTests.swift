//
//  CYLAnimatedIconTests.swift
//  CYLMenuExampleTests
//
//  Animated icons through CYLTabBarController's animation engine: URL options, GIF / Lottie / PAG / Rive views, the
//  animation demo and its per-section styles.
//

import CryptoKit
import XCTest
import UIKit
import CollectionViewClassifyMenu
import CYLAnimatedItem
@testable import CYLMenuExample

final class CYLAnimatedIconTests: CYLMenuExampleTestCase {

    /// The `#` and `?` forms of an animation source go through the engine's shared rules (CYLAnimationSource), as on the
    /// other platforms: the file is resolved, the options land in the fragment, an option without a value is dropped.
    func testAnimationSourceTextSplitsOptionsAsTheEngineDoes() {
        let file = "CYLMenuExample.bundle/Animations/Rive/icons.riv"
        let items: [[String: Any]] = [
            [CYLTagItemKey.title: "hash", CYLTagItemKey.animation: file + "#artboard=USER&input=active"],
            [CYLTagItemKey.title: "query", CYLTagItemKey.animation: file + "?artboard=USER&input=active"],
            [CYLTagItemKey.title: "both", CYLTagItemKey.animation: file + "?artboard=USER#input=active&novalue"],
            [CYLTagItemKey.title: "plain", CYLTagItemKey.animation: file],
        ]
        let view = CYLTagListView(configuration: [CYLTagListKey.sections: [[CYLTagSectionKey.items: items]]])
        let urls = (0..<items.count).map { view.menuDataSource?.menuAnimationURLForItem?(at: ip($0, 0)) }
        XCTAssertEqual(urls[0]?.fragment, "artboard=USER&input=active")
        XCTAssertEqual(urls[1]?.fragment, "artboard=USER&input=active", "`?options` are read as `#options`")
        XCTAssertEqual(urls[2]?.fragment, "artboard=USER&input=active", "`?` and `#` options merge, valueless ones are dropped")
        XCTAssertNil(urls[3]?.fragment)
        for url in urls {
            XCTAssertTrue(FileManager.default.fileExists(atPath: url?.path ?? ""), "The file is resolved without its options")
        }
    }

    func testAnimationOptionsAreEncodedAsCYLTabBarControllerDoes() {
        let file = URL(fileURLWithPath: "/tmp/icons.riv")
        XCTAssertEqual(file.cylAddingAnimationOptions([:]), file)
        let url = file.cylAddingAnimationOptions(["stateMachine": "State Machine 1", "artboard": "A&B", "duration": 2])
        XCTAssertEqual(url.path, file.path)
        XCTAssertEqual(url.fragment, "artboard=A%26B&duration=2&stateMachine=State%20Machine%201", "Sorted, percent-encoded")

        let items: [[String: Any]] = [
            [CYLTagItemKey.title: "a", CYLTagItemKey.animation: "CYLMenuExample.bundle/Animations/Rive/icons.riv",
             CYLTagItemKey.animationOptions: ["artboard": "CHAT", "input": "active"]],
            [CYLTagItemKey.title: "b", CYLTagItemKey.animation: "CYLMenuExample.bundle/Animations/Rive/icons.riv#artboard=USER"],
        ]
        let sections: [[String: Any]] = [[CYLTagSectionKey.items: items]]
        let view = CYLTagListView(configuration: [CYLTagListKey.sections: sections])
        let first = view.menuDataSource?.menuAnimationURLForItem?(at: ip(0, 0))
        let second = view.menuDataSource?.menuAnimationURLForItem?(at: ip(1, 0))
        XCTAssertEqual(first?.fragment, "artboard=CHAT&input=active")
        XCTAssertEqual(second?.fragment, "artboard=USER", "A fragment in a file name is kept")
        XCTAssertTrue(FileManager.default.fileExists(atPath: first?.path ?? ""))
        XCTAssertTrue(FileManager.default.fileExists(atPath: second?.path ?? ""))
        XCTAssertNotNil(UIImage(named: "img_tab_home_0"), "Lottie image assets are found by name, as in CYLTabBarController's Example")
    }

    /**
     * The five engines this example links (CYLAnimatedItem/LottieSwift, PAG, Rive, SVGA, GIF) registered themselves
     * (CYLTabBarItemAnimatorRegistry), with no conflict, and the Animated icons screen lists each one as registered.
     */
    func testEveryLinkedEngineIsRegisteredAndListed() {
        let known = (CYLAnimationKnownTypes() as? [String]) ?? []
        XCTAssertEqual(known, ["Lottie", "PAG", "Rive", "SVGA", "GIF"])
        for type in known {
            XCTAssertTrue(CYLTabBarItemAnimatorRegistry.isAnimatorRegistered(withIdentifier: type), "\(type) engine registered")
        }
        XCTAssertTrue(CYLTabBarItemAnimatorRegistry.missingKnownIdentifiers().isEmpty)
        XCTAssertTrue(CYLTabBarItemAnimatorRegistry.conflictDescriptions().isEmpty,
                      CYLTabBarItemAnimatorRegistry.conflictDescriptions().joined(separator: "; "))
        XCTAssertFalse(CYLTabBarItemAnimatorRegistry.registrationReport().isEmpty)

        let demo = CYLTagAnimationDemoViewController()
        showInNavigation(demo)
        demo.view.layoutIfNeeded()
        let status = demo.statusLabel.text ?? ""
        for type in known {
            XCTAssertTrue(status.contains("✅ " + CYLExampleLocalizedString("%@ 已接入", type)), "\(type) in: \(status)")
        }
        XCTAssertFalse(status.contains("➖"), status)
        XCTAssertEqual(CYLTagAnimationDemoViewController.engineReportLines().count, known.count + 1, "A title and one line per engine")
        captureScreen(named: "test-animation-engine-report")
    }

    func testAnimatedIconsUseCYLTabBarControllerAnimationEngine() {
        XCTAssertTrue(CYLTagButton.isAnimationEngineAvailable, "The example adds the CYLAnimatedItem engine subspecs")
        let resources = Bundle.main.resourceURL!
        let files = [
            "GIF": "CYLMenuExample.bundle/Animations/GIF/tab_star.gif",
            "Lottie": "CYLMenuExample.bundle/Animations/Lottie/tab_home_animate.json",
            "PAG": "pag-ios/0.pag",
            "Rive": "CYLMenuExample.bundle/Animations/Rive/check.riv",
            "SVGA": "CYLMenuExample.bundle/Animations/SVGA/tab_home.svga",
        ]
        for (library, path) in files {
            let url = resources.appendingPathComponent(path)
            XCTAssertTrue(FileManager.default.fileExists(atPath: url.path), "\(library) file in the app")
            let button = CYLMenuFixtures.tagButton(title: library, image: UIImage(systemName: "star"), style: CYLMenuStyle())
            button.animationURL = url
            button.layoutIfNeeded()
            XCTAssertNotNil(button.animationView, "\(library) view from CYLTabBarItemAnimationFactory")
            // `animationPlayer` is declared only when an engine is linked: read it by key.
            XCTAssertNotNil(button.value(forKey: "animationPlayer"), "\(library) player")
            XCTAssertTrue(button.imageView.isHidden, "\(library) takes the icon slot")
            let animationFrame = button.animationView?.frame ?? .zero
            // The slot of an animated icon with no animationSize: the tag's inner height (30 - 5 - 5 = 20 with the default style).
            XCTAssertEqual(animationFrame.size, button.style.resolvedAnimationSize, "\(library) \(NSCoder.string(for: animationFrame))")
            XCTAssertEqual(animationFrame.size, CGSize(width: 20, height: 20), "\(library)")
            XCTAssertEqual(button.titleLabel.frame.minX - animationFrame.maxX, button.style.imageTitleSpacing, accuracy: 0.5)
            button.isSelected = true
            button.playAnimation()
            button.isSelected = false
        }
        let missing = CYLMenuFixtures.tagButton(title: "x", image: UIImage(systemName: "star"), style: CYLMenuStyle())
        missing.animationURL = resources.appendingPathComponent("missing.json")
        XCTAssertNil(missing.animationView, "Falls back to the image")
        XCTAssertFalse(missing.imageView.isHidden)
    }

    func testAnimationDemoPlaysEveryLibraryCopiedFromCYLTabBarController() {
        for name in ["home_normal", "home_highlight", "fishpond_normal", "message_highlight", "account_normal", "post_normal",
                     "gray_tabbar_home_animation_lottie_placeholder"] {
            XCTAssertNotNil(UIImage(named: name), "\(name) from CYLTabBarController's Example images")
        }
        let demo = CYLTagAnimationDemoViewController()
        showInNavigation(demo)
        demo.view.layoutIfNeeded()
        let list: CYLTagListView = demo.tagListView
        let tags = list.probe
        let sections = CYLTagAnimationDemoViewController.sectionIdentifiers()
        XCTAssertEqual(list.sectionPageSize, 5, "The demo pages its sections")
        XCTAssertGreaterThanOrEqual(tags.collectionView.numberOfSections, 5)
        // The checks below look at every section.
        list.sectionPageSize = 0
        tags.layOut()
        XCTAssertEqual(tags.collectionView.numberOfSections, sections.count)
        XCTAssertEqual(list.selectedIndexPaths.count, sections.count, "The first tag of every section is selected")
        captureScreen(named: "test-animation-demo")
        for section in 0..<sections.count {
            let indexPath = ip(0, section)
            tags.collectionView.scrollToItem(at: indexPath, at: .centeredVertically, animated: false)
            tags.layOut()
            let button = tags.tagButton(at: indexPath)
            XCTAssertNotNil(button, sections[section])
            if sections[section] == "images" {
                XCTAssertNil(button?.animationView)
                XCTAssertEqual(button?.imageView.image, UIImage(named: "home_highlight"), "The selected image")
            } else {
                XCTAssertNotNil(button?.animationView, "\(sections[section]) animated by CYLTabBarController's engine")
            }
        }
        // The playback controls: Play all, the speed slider and the loop switch act on the list at once.
        demo.playAllAnimations()
        demo.setSpeed(1.6)
        XCTAssertEqual(list.animationSpeed ?? 0, 1.5, accuracy: 0.01, "The slider moves in steps of 0.25")
        XCTAssertEqual(demo.speedLabel.text, "1.5×")
        XCTAssertEqual(demo.speedSlider.accessibilityLabel, CYLExampleLocalizedString("倍速"))
        XCTAssertEqual(demo.speedSlider.accessibilityValue, CYLExampleLocalizedString("%@ 倍", "1.5"))
        demo.setSpeed(100)
        XCTAssertEqual(list.animationSpeed ?? 0, 4, accuracy: 0.01, "Clamped to the slider's range")
        XCTAssertEqual(list.style.animationSpeed, 1, accuracy: 0.01, "The style is not replaced: the list is not reloaded")
        demo.setLoops(true)
        XCTAssertTrue(list.animationLoops)
        let visible = tags.collectionView.visibleCells.compactMap { ($0 as? CYLTagListCell)?.button }
        XCTAssertFalse(visible.isEmpty)
        XCTAssertTrue(visible.allSatisfy { $0.animationLoops && $0.animationSpeed == 4 }, "Applied to the tags on screen")
        demo.setLoops(false)
        XCTAssertTrue(visible.allSatisfy { !$0.animationLoops })
        XCTAssertEqual(demo.loopSwitch.accessibilityLabel, CYLExampleLocalizedString("循环播放"))
        XCTAssertNil(demo.navigationItem.leftBarButtonItem, "The speed button is replaced by the slider")
        tags.tap(item: 1, section: 4)
        XCTAssertTrue(list.selectedIndexPaths.contains(ip(1, 4)))
        XCTAssertFalse(list.selectedIndexPaths.contains(ip(0, 4)), "One selected tag per section")
    }

    func testSectionStyleRestingFrameAndScrollingInTheAnimationDemo() {
        let demo = CYLTagAnimationDemoViewController()
        showInNavigation(demo)
        demo.view.layoutIfNeeded()
        let list: CYLTagListView = demo.tagListView
        let tags = list.probe
        let source = list.menuDataSource
        let sections = CYLTagAnimationDemoViewController.sectionIdentifiers()
        let riveIcons = sections.firstIndex(of: "rive-icons") ?? 0
        let pag = sections.firstIndex(of: "pag") ?? 0

        // icons.riv's white artboards on dark tags: the section's own style, over the list's.
        let dark = source?.menuStyle?(forSection: riveIcons)
        XCTAssertNotNil(dark)
        XCTAssertTrue(source?.menuStyle?(forSection: riveIcons) === dark, "The same object until the list's style changes")
        XCTAssertNil(source?.menuStyle?(forSection: pag), "Other sections use the list's style")
        XCTAssertEqual(dark?.itemHeight, list.style.itemHeight)
        list.scroll(toSection: riveIcons, animated: false)
        tags.layOut()
        let chat = ip(0, riveIcons), search = ip(1, riveIcons)
        let selected = tags.tagButton(at: chat)
        let normal = tags.tagButton(at: search)
        XCTAssertNotNil(normal?.animationView, "icons.riv artboard")
        XCTAssertEqual(CYLMenuFixtures.fillRGB(of: normal), CYLMenuFixtures.rgb(dark?.normalAppearance.backgroundColor), "Dark tag")
        XCTAssertEqual(CYLMenuFixtures.fillRGB(of: selected), CYLMenuFixtures.rgb(dark?.selectedAppearance.backgroundColor))
        XCTAssertTrue(CYLColorComponents(normal?.titleLabel.textColor).isWhite,
                      "White titles: \(String(describing: normal?.titleLabel.textColor))")
        XCTAssertTrue((tags.cell(at: chat)?.frame ?? .zero).intersects(tags.collectionView.bounds), "Scrolled to the section")
        captureScreen(named: "test-animation-dark-section")

        // 1.pag rests on its last frame; the others on their first.
        let restingItem = (source?.menuNumberOfItems(inSection: pag) ?? 0) - 1
        XCTAssertEqual(source?.menuAnimationRestingProgressForItem?(at: ip(restingItem, pag)), NSNumber(value: 1))
        XCTAssertNil(source?.menuAnimationRestingProgressForItem?(at: ip(0, pag)))
        list.scroll(toSection: pag, animated: false)
        tags.layOut()
        let resting = tags.tagButton(at: ip(restingItem, pag))
        XCTAssertEqual(resting?.animationRestingProgress ?? 0, 1, accuracy: 0.001)
        XCTAssertFalse(resting?.isSelected ?? true)
        let progress = ((resting?.value(forKey: "animationPlayer") as AnyObject?)?.value(forKey: "progress") as? NSNumber)?.doubleValue ?? 0
        XCTAssertEqual(progress, 1, accuracy: 0.01, "Shows its last frame")
        // truck.riv (rive-app/rive-ios) replaced confetti.riv, which draws nothing at rest.
        let rive = sections.firstIndex(of: "rive") ?? 0
        let truckItem = (source?.menuNumberOfItems(inSection: rive) ?? 0) - 1
        let truck = source?.menuAnimationURLForItem?(at: ip(truckItem, rive))
        XCTAssertEqual(truck?.lastPathComponent, "truck.riv")
        XCTAssertTrue(FileManager.default.fileExists(atPath: truck?.path ?? ""))
        list.scroll(toSection: rive, animated: false)
        tags.layOut()
        XCTAssertNotNil(tags.tagButton(at: ip(truckItem, rive))?.animationView, "truck.riv")
        for name in ["tab_home", "tab_health", "tab_moments", "tab_me"] {
            let path = (Bundle.main.resourcePath ?? "") + "/pag-ios/\(name).pag"
            XCTAssertTrue(FileManager.default.fileExists(atPath: path), "CYLTabBarController's PAG tab icon \(name)")
        }
    }

    /**
     * SVGA, one for one with Rive: a section of CYLTabBarController's SVGA tab icons and one on the same dark tags as
     * icons.riv; every file is in the app and gets a view from the SVGA animator.
     */
    func testSVGASectionsMirrorTheRiveSections() {
        let demo = CYLTagAnimationDemoViewController()
        showInNavigation(demo)
        demo.view.layoutIfNeeded()
        let list: CYLTagListView = demo.tagListView
        let tags = list.probe
        let source = list.menuDataSource
        let sections = CYLTagAnimationDemoViewController.sectionIdentifiers()
        guard let svga = sections.firstIndex(of: "svga"), let svgaDark = sections.firstIndex(of: "svga-dark"),
              let riveIcons = sections.firstIndex(of: "rive-icons") else {
            return XCTFail("SVGA sections in \(sections)")
        }
        XCTAssertEqual(svga, riveIcons + 1, "SVGA follows Rive")
        XCTAssertEqual(source?.numberOfSectionsInMenu(), sections.count)
        XCTAssertNil(source?.menuStyle?(forSection: svga), "The list's style")
        let dark = source?.menuStyle?(forSection: svgaDark)
        XCTAssertTrue(dark?.normalAppearance.backgroundColor.cgColor == source?.menuStyle?(forSection: riveIcons)?
            .normalAppearance.backgroundColor.cgColor, "The dark tags of icons.riv")
        for section in [svga, svgaDark] {
            let count = source?.menuNumberOfItems(inSection: section) ?? 0
            XCTAssertGreaterThan(count, 0)
            list.scroll(toSection: section, animated: false)
            tags.layOut()
            for item in 0..<count {
                let url = source?.menuAnimationURLForItem?(at: ip(item, section))
                XCTAssertEqual(url?.pathExtension, "svga")
                XCTAssertTrue(FileManager.default.fileExists(atPath: url?.path ?? ""), "\(String(describing: url))")
                XCTAssertNotNil(tags.tagButton(at: ip(item, section))?.animationView, "SVGA view for \(url?.lastPathComponent ?? "")")
            }
        }
        captureScreen(named: "test-animation-svga-sections")
    }

    /**
     * truck.riv ships with its red artboard background made transparent (alpha 0, one byte), as
     * CYLTableViewPlaceHolder's PR #22 did for CYLRefreshIcon.riv; see Animations/Rive/README.md.
     */
    func testTruckRiveDrawsNoBackgroundRectangle() throws {
        let bundle = try XCTUnwrap(Bundle.main.url(forResource: "CYLMenuExample", withExtension: "bundle"))
        let truck = bundle.appendingPathComponent("Animations/Rive/truck.riv")
        let data = try Data(contentsOf: truck)
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        XCTAssertEqual(digest, "c961c6c4853823ab058f7e114f2e3f3d6d7c9d68844a0e2e971daa2f1fa8b131", "The transparent version")
        // The artboard fill's color: property key 37 (0x25), then ARGB little-endian; the alpha byte is 0.
        XCTAssertEqual(Array(data[51...55]), [0x25, 0x60, 0x3a, 0xeb, 0x00])
    }

    /**
     * house.riv ships with its sky gradient and artboard fill made transparent (three alpha bytes), so its tag shows
     * the house without a square scene behind it; see Animations/Rive/README.md.
     */
    func testHouseRiveDrawsNoBackgroundSquare() throws {
        let bundle = try XCTUnwrap(Bundle.main.url(forResource: "CYLMenuExample", withExtension: "bundle"))
        let data = try Data(contentsOf: bundle.appendingPathComponent("Animations/Rive/house.riv"))
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        XCTAssertEqual(digest, "2e06b33ce5ff2d8863053b0dff1fcf2f62b537cc51e38c48e11a01b927e28c65", "The transparent version")
        for offset in [8770, 8780, 8795] {
            XCTAssertEqual(data[offset], 0, "alpha byte at \(offset)")
        }
    }

    /// Owner, 2026-12-09: the display mode of an animated icon is CYLTabBarController's tabBarItemAnimationViewContentMode()
    /// (default implementation: aspect fit); a controller that overrides it changes the tags inside it, on every engine.
    func testAnimatedIconContentModeFollowsTheTabBarControllerAPI() {
        let resources = Bundle.main.resourceURL!
        let files = [
            "Lottie": "CYLMenuExample.bundle/Animations/Lottie/tab_home_animate.json",
            "PAG": "pag-ios/0.pag",
            "Rive": "CYLMenuExample.bundle/Animations/Rive/check.riv",
            "SVGA": "CYLMenuExample.bundle/Animations/SVGA/tab_home.svga",
            "GIF": "CYLMenuExample.bundle/Animations/GIF/tab_star.gif",
        ]
        for (library, path) in files {
            let alone = CYLMenuFixtures.tagButton(title: library, image: UIImage(systemName: "star"), style: CYLMenuStyle())
            alone.animationURL = resources.appendingPathComponent(path)
            XCTAssertEqual(alone.tagItemAnimationViewContentMode(), .scaleAspectFit, "\(library): no tab bar controller, the default")
            XCTAssertEqual(alone.animationView?.contentMode, .scaleAspectFit, "\(library)")

            let tabs = CYLAspectFillTabBarController()
            let child = UIViewController()
            tabs.viewControllers = [child]
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
            window.rootViewController = tabs
            window.isHidden = false
            let button = CYLMenuFixtures.tagButton(title: library, image: UIImage(systemName: "star"), style: CYLMenuStyle())
            child.view.addSubview(button)
            button.animationURL = resources.appendingPathComponent(path)
            XCTAssertEqual(button.tagItemAnimationViewContentMode(), .scaleAspectFill, "\(library): the controller's override")
            XCTAssertEqual(button.animationView?.contentMode, .scaleAspectFill, "\(library) view made with the controller's mode")
            window.isHidden = true
        }
    }

    /// The owner's complaint was visual: one list per configuration name, with a wide PAG file (0.pag), a Lottie file and a
    /// GIF, saved as `issue9-animation-content-modes.png` (CYL_TEST_SCREENSHOTS_DIR) to compare fit, fill and stretch.
    func testAnimationContentModesSideBySide() {
        let board = UIView(frame: CGRect(x: 0, y: 0, width: 390, height: 3 * 180))
        board.backgroundColor = .systemBackground
        let window = UIWindow(frame: board.bounds)
        window.addSubview(board)
        window.isHidden = false
        defer { window.isHidden = true }
        for (row, name) in ["aspectFit", "aspectFill", "scaleToFill"].enumerated() {
            let items: [[String: Any]] = [
                [CYLTagItemKey.title: "PAG 0", CYLTagItemKey.animation: "pag-ios/0.pag", CYLTagItemKey.animationRestingProgress: 0.6],
                [CYLTagItemKey.title: "Lottie", CYLTagItemKey.animation: "CYLMenuExample.bundle/Animations/Lottie/tab_home_animate.json",
                 CYLTagItemKey.animationRestingProgress: 1],
                [CYLTagItemKey.title: "GIF", CYLTagItemKey.animation: "CYLMenuExample.bundle/Animations/GIF/tab_star.gif"],
            ]
            let list = CYLTagListView(configuration: [
                CYLTagListKey.style: ["animationContentMode": name, "itemHeight": 52],
                CYLTagListKey.sections: [[CYLTagSectionKey.title: "animationContentMode: \(name)", CYLTagSectionKey.items: items]],
            ])
            list.frame = CGRect(x: 0, y: CGFloat(row) * 180, width: 390, height: 180)
            board.addSubview(list)
        }
        board.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(2))
        board.layoutIfNeeded()
        _ = captureScreenshot(of: board, named: "issue9-animation-content-modes")
    }

    /// The path React Native and Flutter take: a list built from a configuration whose list style and section style carry
    /// `animationContentMode` makes its own animated tags with that mode.
    func testConfigurationContentModeReachesTheListsTags() throws {
        let file = "CYLMenuExample.bundle/Animations/Lottie/tab_home_animate.json"
        let item: [String: Any] = [CYLTagItemKey.title: "Home", CYLTagItemKey.animation: file]
        let view = CYLTagListView(configuration: [
            CYLTagListKey.style: ["animationContentMode": "aspectFill"],
            CYLTagListKey.sections: [
                [CYLTagSectionKey.items: [item]],
                [CYLTagSectionKey.items: [item], CYLTagSectionKey.style: ["animationContentMode": "scaleToFill"]],
            ],
        ])
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.addSubview(view)
        window.isHidden = false
        defer { window.isHidden = true }
        view.frame = window.bounds
        view.layoutIfNeeded()
        func tags(in root: UIView) -> [CYLTagButton] {
            root.subviews.flatMap { ($0 as? CYLTagButton).map { [$0] } ?? tags(in: $0) }
        }
        let animated = tags(in: view).filter { $0.animationView != nil }.sorted { $0.convert($0.bounds, to: view).minY < $1.convert($1.bounds, to: view).minY }
        XCTAssertEqual(animated.count, 2, "both animated tags are made")
        XCTAssertEqual(animated.first?.animationView?.contentMode, .scaleAspectFill, "the list's style")
        XCTAssertEqual(animated.last?.animationView?.contentMode, .scaleToFill, "the section's style")
    }

    /// The React Native and Flutter iOS wrappers: their list overrides `tagItemAnimationViewContentMode()` with the component's
    /// `animationContentMode`, and a change calls `reloadMenuData()`, which must remake the animated icons already on screen.
    func testHostModeChangeRemakesTheIconsAfterReload() throws {
        let file = "CYLMenuExample.bundle/Animations/Lottie/tab_home_animate.json"
        let view = CYLSettableModeTagListView(configuration: [
            CYLTagListKey.sections: [[CYLTagSectionKey.items: [[CYLTagItemKey.title: "Home", CYLTagItemKey.animation: file]]]],
        ])
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.addSubview(view)
        window.isHidden = false
        defer { window.isHidden = true }
        view.frame = window.bounds
        view.layoutIfNeeded()
        func icon() -> UIView? {
            func tags(in root: UIView) -> [CYLTagButton] {
                root.subviews.flatMap { ($0 as? CYLTagButton).map { [$0] } ?? tags(in: $0) }
            }
            return tags(in: view).compactMap(\.animationView).first
        }
        XCTAssertEqual(icon()?.contentMode, .scaleAspectFit, "unset: the default")
        view.mode = .scaleAspectFill
        view.reloadMenuData()
        view.layoutIfNeeded()
        XCTAssertEqual(icon()?.contentMode, .scaleAspectFill, "the host's new mode reaches the icon on screen")
        view.mode = nil
        view.reloadMenuData()
        view.layoutIfNeeded()
        XCTAssertEqual(icon()?.contentMode, .scaleAspectFit, "back to the default")
    }

    /// PR #74 review, item 2: a fresh cell is bound before it joins a window. Its icon must be made with the host's mode at
    /// once (asked through the list that binds it), not with aspect fit and then again on joining the window (the second
    /// icon was not started again by `playsAnimationsOnDisplay`).
    func testAFreshCellMakesItsIconOnceWithTheHostsMode() throws {
        let file = "CYLMenuExample.bundle/Animations/Lottie/tab_home_animate.json"
        let view = CYLSettableModeTagListView(configuration: [
            CYLTagListKey.sections: [[CYLTagSectionKey.items: [[CYLTagItemKey.title: "Home", CYLTagItemKey.animation: file]]]],
        ])
        view.mode = .scaleAspectFill
        view.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        view.layoutIfNeeded()
        func icon() -> UIView? {
            func tags(in root: UIView) -> [CYLTagButton] {
                root.subviews.flatMap { ($0 as? CYLTagButton).map { [$0] } ?? tags(in: $0) }
            }
            return tags(in: view).compactMap(\.animationView).first
        }
        let first = try XCTUnwrap(icon(), "the cell is bound before the list joins a window")
        XCTAssertEqual(first.contentMode, .scaleAspectFill, "off the hierarchy: the list that binds the cell answers")
        let window = UIWindow(frame: view.frame)
        window.addSubview(view)
        window.isHidden = false
        defer { window.isHidden = true }
        view.layoutIfNeeded()
        XCTAssertTrue(icon() === first, "joining the window does not make the icon again")
    }

    /// Owner, 2026-12-09: CVCM's own open API, like the tab bar's. An injected value (style or configuration key) or a host
    /// subclass overriding tagItemAnimationViewContentMode() decides; without either, the tab bar's mode, else aspect fit.
    func testAnimatedIconContentModeCanBeInjected() {
        let url = Bundle.main.resourceURL!.appendingPathComponent("CYLMenuExample.bundle/Animations/Lottie/tab_home_animate.json")
        let tabs = CYLAspectFillTabBarController()
        let child = UIViewController()
        tabs.viewControllers = [child]
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = tabs
        window.isHidden = false
        defer { window.isHidden = true }

        // A value injected in the style beats the tab bar's mode, and remakes a view made before it.
        let button = CYLMenuFixtures.tagButton(title: "A", image: UIImage(systemName: "star"), style: CYLMenuStyle())
        child.view.addSubview(button)
        button.animationURL = url
        XCTAssertEqual(button.animationView?.contentMode, .scaleAspectFill, "the tab bar's mode")
        let centered = CYLMenuStyle()
        centered.animationContentMode = .center
        button.style = centered
        XCTAssertEqual(button.tagItemAnimationViewContentMode(), .center)
        XCTAssertEqual(button.animationView?.contentMode, .center, "the view is made again with the injected mode")

        // The configuration key, as React Native and Flutter pass it.
        XCTAssertEqual(CYLMenuStyle(configuration: ["animationContentMode": "aspectFill"]).animationContentMode, .scaleAspectFill)
        XCTAssertEqual(CYLMenuStyle(configuration: ["animationContentMode": "scaleToFill"]).animationContentMode, .scaleToFill)
        XCTAssertNil(CYLMenuStyle(configuration: [:]).animationContentMode, "unset follows the tab bar")
        XCTAssertNil(CYLMenuStyle(configuration: ["animationContentMode": "center"]).animationContentMode,
                     "no name: not every engine draws center")
        XCTAssertNil(CYLMenuStyle(configuration: ["animationContentMode": 2]).animationContentMode,
                     "no numbers: they mean different modes on iOS and Android")

        // A host subclass that overrides the open method decides for the tags inside it.
        let list = CYLCenterIconTagListView(frame: CGRect(x: 0, y: 0, width: 390, height: 400))
        child.view.addSubview(list)
        let inside = CYLMenuFixtures.tagButton(title: "B", image: UIImage(systemName: "star"), style: CYLMenuStyle())
        list.addSubview(inside)
        inside.animationURL = url
        XCTAssertEqual(inside.tagItemAnimationViewContentMode(), .scaleToFill, "the host's override")
        XCTAssertEqual(inside.animationView?.contentMode, .scaleToFill)
        // The tag's own injected value (a section's style) wins over its host.
        inside.style = centered
        XCTAssertEqual(inside.tagItemAnimationViewContentMode(), .center, "the tag's own value before the host")
        XCTAssertEqual(inside.animationView?.contentMode, .center)

        // A plain list follows its own injected style, else the tab bar.
        let plain = CYLTagListView(frame: CGRect(x: 0, y: 0, width: 390, height: 400))
        child.view.addSubview(plain)
        XCTAssertEqual(plain.tagItemAnimationViewContentMode(), .scaleAspectFill, "the tab bar's mode")
        plain.style = centered
        XCTAssertEqual(plain.tagItemAnimationViewContentMode(), .center, "the list's injected style")
    }

    // MARK: - Pause while scrolling (review of PR #74)

    private func lottieURL() -> URL {
        Bundle.main.resourceURL!.appendingPathComponent("CYLMenuExample.bundle/Animations/Lottie/tab_home_animate.json")
    }

    /// A tag pauses only for the scroll view whose end of scroll it hears. An outer scroll view that moves (a pager, a
    /// page's scroll view) must not pause it: nothing would resume it when the inner list never scrolled.
    func testAnOuterScrollViewThatMovesDoesNotPauseTheIcon() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        let outer = CYLDraggingScrollView(frame: window.bounds)
        let inner = UIScrollView(frame: outer.bounds)
        let button = CYLPauseCountingTagButton(frame: CGRect(x: 0, y: 0, width: 120, height: 44))
        button.animationURL = lottieURL()
        window.addSubview(outer)
        outer.addSubview(inner)
        inner.addSubview(button)
        window.isHidden = false
        button.pauses = 0
        outer.reportsDragging = true

        button.playAnimation()

        XCTAssertEqual(button.pauses, 0, "the tag listens to the inner list, which does not scroll")

        // The scroll view it listens to: the icon waits for the end of that scroll.
        let list = CYLDraggingScrollView(frame: window.bounds)
        let listed = CYLPauseCountingTagButton(frame: CGRect(x: 0, y: 0, width: 120, height: 44))
        listed.animationURL = lottieURL()
        window.addSubview(list)
        list.addSubview(listed)
        listed.pauses = 0
        list.reportsDragging = true
        listed.playAnimation()
        XCTAssertEqual(listed.pauses, 1, "its own list scrolls: paused")
        window.isHidden = true
    }

    /// A tag paused by a scroll that left the window before the scroll ended (another tab, a pushed screen) goes on when
    /// it is back and nothing scrolls: the end of that scroll was not heard.
    /// PR #74 review (second round): an icon the app paused itself with `pauseAnimation()` stays paused when the tag comes
    /// back to its window at rest (the same path as a scroll's end); the app's `resumeAnimation()` gives it back to the scroll.
    func testAnIconTheAppPausedIsNotResumedByTheScroll() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        let list = CYLDraggingScrollView(frame: window.bounds)
        let button = CYLPauseCountingTagButton(frame: CGRect(x: 0, y: 0, width: 120, height: 44))
        button.animationURL = lottieURL()
        window.addSubview(list)
        list.addSubview(button)
        window.isHidden = false
        defer { window.isHidden = true }
        button.playAnimation()
        button.pauseAnimation() // the app's own pause

        button.resumes = 0
        list.removeFromSuperview()
        window.addSubview(list)
        XCTAssertEqual(button.resumes, 0, "back in the window at rest: the app's pause is kept")

        // A scroll does not take the icon over either: nothing is paused or resumed for it.
        button.pauses = 0
        list.removeFromSuperview()
        list.reportsDragging = true
        window.addSubview(list)
        list.removeFromSuperview()
        list.reportsDragging = false
        window.addSubview(list)
        XCTAssertEqual(button.pauses, 0)
        XCTAssertEqual(button.resumes, 0)

        // The app resumes it: from then on the scroll pauses and resumes it again.
        button.resumeAnimation()
        XCTAssertEqual(button.resumes, 1)
        list.removeFromSuperview()
        list.reportsDragging = true
        window.addSubview(list)
        XCTAssertEqual(button.pauses, 1, "the scroll pauses it")
        list.removeFromSuperview()
        list.reportsDragging = false
        window.addSubview(list)
        XCTAssertEqual(button.resumes, 2, "and resumes it")
    }

    /// The app's pause survives the animation view being built again for the same file (a new size or display mode;
    /// CYLTabBarController building a deferred view after a scroll): the base class stops the new view on itself, which
    /// must not read as the app giving the icon back to the scroll.
    func testTheAppsPauseSurvivesARebuildOfTheAnimationView() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        let list = CYLDraggingScrollView(frame: window.bounds)
        let button = CYLPauseCountingTagButton(frame: CGRect(x: 0, y: 0, width: 120, height: 44))
        button.animationURL = lottieURL()
        window.addSubview(list)
        list.addSubview(button)
        window.isHidden = false
        defer { window.isHidden = true }
        button.playAnimation()
        button.pauseAnimation()
        button.reloadAnimation()
        button.resumes = 0
        list.removeFromSuperview()
        window.addSubview(list)
        XCTAssertEqual(button.resumes, 0)
    }

    /// With `playsAnimationsOnDisplay`, a selection change plays the icon of the tag whose state changed (it showed its
    /// state's frame meanwhile), as before the rebind guard, and leaves the other tags' running icons alone.
    func testASelectionChangePlaysOnlyTheTagWhoseStateChanged() {
        let file = "CYLMenuExample.bundle/Animations/Lottie/tab_home_animate.json"
        let item: (String) -> [String: Any] = { [CYLTagItemKey.title: $0, CYLTagItemKey.animation: file] }
        let view = CYLTagListView(configuration: [
            CYLTagListKey.sections: [[CYLTagSectionKey.items: [item("Home"), item("Other")]]],
        ])
        view.animationLoops = true
        view.playsAnimationsOnDisplay = true
        var starts = 0
        let token = NotificationCenter.default.addObserver(forName: Notification.Name("cyl.animation.didStart"), object: nil,
                                                           queue: nil) { _ in starts += 1 }
        defer { NotificationCenter.default.removeObserver(token) }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.addSubview(view)
        window.isHidden = false
        defer { window.isHidden = true }
        view.frame = window.bounds
        view.layoutIfNeeded()
        let shown = starts
        XCTAssertGreaterThanOrEqual(shown, 2)
        view.toggleSelection(at: IndexPath(item: 0, section: 0))
        XCTAssertEqual(starts, shown + 1, "selected: that tag plays again, the other is not started again")
        view.toggleSelection(at: IndexPath(item: 0, section: 0))
        XCTAssertEqual(starts, shown + 2, "deselected: the same")
    }

    /// PR #74 review (second round): with `playsAnimationsOnDisplay`, a cell bound again in place (a refresh of the shown
    /// cells, as after a selection change) does not start its running icon again.
    func testPlaysOnDisplayDoesNotStartARunningIconAgain() throws {
        let file = "CYLMenuExample.bundle/Animations/Lottie/tab_home_animate.json"
        let view = CYLTagListView(configuration: [
            CYLTagListKey.sections: [[CYLTagSectionKey.items: [[CYLTagItemKey.title: "Home", CYLTagItemKey.animation: file]]]],
        ])
        view.animationLoops = true
        view.playsAnimationsOnDisplay = true
        var starts = 0
        let token = NotificationCenter.default.addObserver(forName: Notification.Name("cyl.animation.didStart"), object: nil,
                                                           queue: nil) { _ in starts += 1 }
        defer { NotificationCenter.default.removeObserver(token) }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.addSubview(view)
        window.isHidden = false
        defer { window.isHidden = true }
        view.frame = window.bounds
        view.layoutIfNeeded()
        XCTAssertGreaterThanOrEqual(starts, 1, "the icon plays when its cell appears")
        let before = starts
        view.perform(NSSelectorFromString("refreshVisibleCells"))
        view.layoutIfNeeded()
        XCTAssertEqual(starts, before, "bound again in place: not started again")
        view.reloadMenuData()
        view.layoutIfNeeded()
        XCTAssertGreaterThan(starts, before, "a reload shows the tags anew: the icon plays")
    }

    /// Play All pressed while most tags are off screen (Windows session, 2026-12-13): the cells that appear later play too,
    /// and `playsAnimationsOnDisplay = false` forgets the request.
    func testPlayAllReachesTagsThatScrollInLater() {
        let file = "CYLMenuExample.bundle/Animations/Lottie/tab_home_animate.json"
        let items = (0..<60).map { [CYLTagItemKey.title: "Tag \($0)", CYLTagItemKey.animation: file] }
        let view = CYLTagListView(configuration: [CYLTagListKey.sections: [[CYLTagSectionKey.items: items]]])
        view.animationLoops = true
        var starts = 0
        let token = NotificationCenter.default.addObserver(forName: Notification.Name("cyl.animation.didStart"), object: nil,
                                                           queue: nil) { _ in starts += 1 }
        defer { NotificationCenter.default.removeObserver(token) }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 160))
        window.addSubview(view)
        window.isHidden = false
        defer { window.isHidden = true }
        view.frame = window.bounds
        view.layoutIfNeeded()
        XCTAssertEqual(starts, 0, "nothing plays before Play All")
        view.playAllAnimations()
        let onScreen = starts
        XCTAssertGreaterThan(onScreen, 0, "the visible tags play")
        let scroll = view.subviews.compactMap { $0 as? UICollectionView }.first ?? (view.value(forKey: "collectionView") as? UICollectionView)
        scroll?.setContentOffset(CGPoint(x: 0, y: max(0, (scroll?.contentSize.height ?? 0) - 160)), animated: false)
        view.layoutIfNeeded()
        XCTAssertGreaterThan(starts, onScreen, "tags that were off screen play when they appear")
        view.playsAnimationsOnDisplay = false
        let afterOff = starts
        scroll?.setContentOffset(.zero, animated: false)
        view.layoutIfNeeded()
        XCTAssertEqual(starts, afterOff, "turning playsAnimationsOnDisplay off forgets Play All")
    }

    /// A new content mode makes the icon's view again. An icon that was playing must go on playing in the new view
    /// (PR #74 review, item 2: the reload left it at its resting frame).
    func testAPlayingIconGoesOnAfterItsContentModeChanges() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        let button = CYLTagButton(frame: CGRect(x: 0, y: 0, width: 120, height: 44))
        button.animationLoops = true
        button.animationURL = lottieURL()
        window.addSubview(button)
        window.isHidden = false
        defer { window.isHidden = true }
        var starts = 0
        let token = NotificationCenter.default.addObserver(forName: Notification.Name("cyl.animation.didStart"), object: nil,
                                                           queue: nil) { _ in starts += 1 }
        defer { NotificationCenter.default.removeObserver(token) }
        button.playAnimation()
        XCTAssertEqual(starts, 1)
        let before = button.animationView

        let style = button.style.copy() as! CYLMenuStyle
        style.animationContentMode = .scaleAspectFill
        button.style = style

        XCTAssertFalse(button.animationView === before, "the new mode makes the view again")
        XCTAssertEqual(button.animationView?.contentMode, .scaleAspectFill)
        XCTAssertEqual(starts, 2, "the icon was playing: it plays in the new view")

        // An icon that was not playing stays at rest.
        button.stopAnimation()
        let other = button.style.copy() as! CYLMenuStyle
        other.animationContentMode = .scaleAspectFit
        button.style = other
        XCTAssertEqual(starts, 2, "the icon was at rest: the new view is not started")
    }

    /// The many-tags screen's touch monitor owns a display link, which keeps its target alive. It must not keep the
    /// menu's scroll view alive, and it stops itself once that scroll view is gone (PR #74 review: the link kept ticking
    /// and kept the scroll view and its cells after the screen closed).
    func testTheTouchMonitorLetsItsScrollViewGoAndStopsItself() {
        weak var scrollView: UIScrollView?
        weak var monitor: CYLManyTagsTouchMonitor?
        autoreleasepool {
            let view = UIScrollView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
            let made = CYLManyTagsTouchMonitor(scrollView: view) { _, _, _, _ in
                // Nothing to report: this test only checks what the monitor keeps alive.
            }
            made.start()
            scrollView = view
            monitor = made
        }
        XCTAssertNil(scrollView, "the monitor holds the scroll view weakly")
        // The next frame finds no scroll view and ends the display link, the monitor's last owner.
        let gone = expectation(description: "the monitor is freed")
        func poll(_ left: Int) {
            if monitor == nil || left == 0 {
                gone.fulfill()
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { poll(left - 1) }
            }
        }
        poll(40)
        wait(for: [gone], timeout: 5)
        XCTAssertNil(monitor, "the display link stopped, so nothing keeps the monitor")
    }

    func testATagThatComesBackToTheWindowResumesWhenNothingScrolls() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        let list = CYLDraggingScrollView(frame: window.bounds)
        let button = CYLPauseCountingTagButton(frame: CGRect(x: 0, y: 0, width: 120, height: 44))
        button.animationURL = lottieURL()
        window.addSubview(list)
        list.addSubview(button)
        window.isHidden = false
        list.reportsDragging = true
        button.playAnimation()
        XCTAssertGreaterThanOrEqual(button.pauses, 1)

        list.removeFromSuperview()
        list.reportsDragging = false
        button.resumes = 0
        window.addSubview(list)

        XCTAssertEqual(button.resumes, 1, "back in the window, no scroll: the icon goes on")

        // Still scrolling when it comes back: it stays paused and the scroll's end resumes it.
        list.removeFromSuperview()
        list.reportsDragging = true
        button.resumes = 0
        window.addSubview(list)
        XCTAssertEqual(button.resumes, 0)
        window.isHidden = true
    }
}

/// A tag list that chooses the display mode of its animated icons by overriding the open method.
/// The wrappers' list: a settable mode, else the library's default.
private final class CYLSettableModeTagListView: CYLTagListView {
    var mode: UIView.ContentMode?

    override func tagItemAnimationViewContentMode() -> UIView.ContentMode {
        mode ?? super.tagItemAnimationViewContentMode()
    }
}

private final class CYLCenterIconTagListView: CYLTagListView {
    override func tagItemAnimationViewContentMode() -> UIView.ContentMode {
        .scaleToFill
    }
}

/// A tab bar controller that overrides CYLTabBarController's tabBarItemAnimationViewContentMode() (read by selector).
private final class CYLAspectFillTabBarController: UITabBarController {
    @objc func tabBarItemAnimationViewContentMode() -> UIView.ContentMode {
        .scaleAspectFill
    }
}

/// A scroll view that says it is being dragged (a test cannot start a real drag).
private final class CYLDraggingScrollView: UIScrollView {
    var reportsDragging = false
    override var isDragging: Bool { reportsDragging }
}

/// Counts the pauses and resumes the scroll rule asks for.
private final class CYLPauseCountingTagButton: CYLTagButton {
    var pauses = 0
    var resumes = 0
    override func pauseAnimation() {
        pauses += 1
        super.pauseAnimation()
    }
    override func resumeAnimation() {
        resumes += 1
        super.resumeAnimation()
    }
}
