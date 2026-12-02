//
//  CYLExampleAppearance.swift
//  The two iOS examples (CYLMenuExample, CYLTagEditorExample)
//
//  docs/instructions/examples.md, "Liquid Glass first, and an animated gradient behind the tab bar": the one switch
//  between Liquid Glass and flat for the tag lists and CYLTabBar, and the backdrop of every page, with its own colours
//  in light and in dark mode.
//

import UIKit
import CollectionViewClassifyMenu
import CYLTabBarController

enum CYLExampleAppearance {

    static let didChangeNotification = Notification.Name("CYLExampleAppearanceDidChange")

    /// The one switch of the example, on (Liquid Glass) at launch.
    static var isGlass = true {
        didSet {
            if isGlass != oldValue {
                NotificationCenter.default.post(name: didChangeNotification, object: nil)
            }
        }
    }

    static var tabBarStyle: CYLTabBarStyleType { isGlass ? .liquidGlass : .flatDesign }

    /// The switch's localized title, set by each example from its own strings.
    static var switchTitle = "Liquid Glass"

    // MARK: Pages

    /// Gives a page and its child pages the backdrop, and gives their tag lists the current look. Safe to call again.
    static func decorate(_ controller: UIViewController) {
        if let tabs = controller as? UITabBarController {
            tabs.viewControllers?.forEach(decorate)
            return
        }
        controller.loadViewIfNeeded()
        if let table = (controller as? UITableViewController)?.tableView {
            if !(table.backgroundView is CYLExampleBackdropView) {
                table.backgroundView = CYLExampleBackdropView()
                table.backgroundColor = .clear
            }
        } else if let view = controller.view, !view.subviews.contains(where: { $0 is CYLExampleBackdropView }),
                  !(controller is UINavigationController) {
            // UIKit takes a page's first subview for its main scroll view (the top inset under the navigation bar): the
            // backdrop becomes the first subview, so name the scroll view that was.
            if let scroll = view.subviews.first as? UIScrollView {
                controller.setContentScrollView(scroll)
            }
            let backdrop = CYLExampleBackdropView(frame: view.bounds)
            backdrop.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            view.insertSubview(backdrop, at: 0)
        }
        if let view = controller.viewIfLoaded {
            restyle(view)
        }
        controller.children.forEach(decorate)
    }

    /// Restyles every tag list below `view`, and clears the opaque system backgrounds that would hide the backdrop.
    static func restyle(_ view: UIView) {
        if let list = view as? CYLTagListView {
            apply(to: list)
            return
        }
        if view is UIScrollView, let color = view.backgroundColor, isSystemBackground(color) {
            view.backgroundColor = .clear
        }
        view.subviews.forEach(restyle)
    }

    /// The look of the switch: the tags' and the section cards' style, and a clear list in place of a system background.
    /// A list that sets a colour of its own keeps it.
    static func apply(to list: CYLTagListView) {
        let wanted: CYLTagBackgroundStyle = isGlass ? .liquidGlass : .flat
        let current = list.style
        let covers = isSystemBackground(current.backgroundColor)
        guard current.backgroundStyle != wanted || current.sectionBackgroundStyle != wanted || covers else {
            return
        }
        let style = current.copy() as! CYLMenuStyle
        style.backgroundStyle = wanted
        style.sectionBackgroundStyle = wanted
        if covers {
            style.backgroundColor = .clear
        }
        list.style = style
    }

    private static func isSystemBackground(_ color: UIColor) -> Bool {
        [UIColor.systemBackground, .secondarySystemBackground, .systemGroupedBackground, .white].contains(color)
    }

    // MARK: The switch

    static func makeSwitchItem() -> UIBarButtonItem {
        let label = UILabel()
        label.text = switchTitle
        label.font = .preferredFont(forTextStyle: .caption1)
        let toggle = CYLExampleGlassSwitch()
        toggle.isOn = isGlass
        toggle.accessibilityLabel = switchTitle
        toggle.accessibilityIdentifier = "glassSwitch"
        toggle.addTarget(toggle, action: #selector(CYLExampleGlassSwitch.changed), for: .valueChanged)
        let stack = UIStackView(arrangedSubviews: [label, toggle])
        stack.spacing = 6
        stack.alignment = .center
        let item = UIBarButtonItem(customView: stack)
        item.tag = switchItemTag
        return item
    }

    static let switchItemTag = 0x474C41
}

private final class CYLExampleGlassSwitch: UISwitch {
    @objc func changed() {
        // After the switch's own animation: the change rebuilds the tab bar that holds this switch.
        let on = isOn
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            CYLExampleAppearance.isGlass = on
        }
    }
}

/// A navigation controller whose pages get the example's backdrop and look; its first page carries the switch.
final class CYLExampleNavigationController: UINavigationController {

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        decoratePages()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        decoratePages()
    }

    override func pushViewController(_ viewController: UIViewController, animated: Bool) {
        CYLExampleAppearance.decorate(viewController)
        super.pushViewController(viewController, animated: animated)
        // Again once the page has built the views it only builds when it appears.
        DispatchQueue.main.async { CYLExampleAppearance.decorate(viewController) }
    }

    private func decoratePages() {
        if let root = viewControllers.first {
            var items = root.navigationItem.rightBarButtonItems ?? []
            if !items.contains(where: { $0.tag == CYLExampleAppearance.switchItemTag }) {
                items.append(CYLExampleAppearance.makeSwitchItem())
                root.navigationItem.rightBarButtonItems = items
            }
        }
        if let top = topViewController {
            CYLExampleAppearance.decorate(top)
        }
    }
}

/// The backdrop: a diagonal gradient, light or dark with the system, and two waves travelling in opposite directions.
/// The waves are still under Reduce Motion and in screenshot and test runs; Core Animation stops them in the background.
final class CYLExampleBackdropView: UIView {

    private struct Palette {
        let start: UIColor
        let end: UIColor
        /// The two waves' opacities: lower on the dark page, so that the waves do not make it read as bright.
        let waveOpacities: [CGFloat]
    }

    private static let lightPalette = Palette(start: rgb(0xA6FFE7), end: rgb(0xB8B9CA), waveOpacities: [0.25, 0.4])
    private static let darkPalette = Palette(start: rgb(0x00033F), end: rgb(0x005B6B), waveOpacities: [0.12, 0.2])
    private static let waveColor = rgb(0x00FFBC)
    private static let waveHeight: CGFloat = 240

    private static func rgb(_ value: Int) -> UIColor {
        UIColor(red: CGFloat(value >> 16 & 0xFF) / 255, green: CGFloat(value >> 8 & 0xFF) / 255,
                blue: CGFloat(value & 0xFF) / 255, alpha: 1)
    }

    private static var isStillRun: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        return arguments.contains("-CYLStill") || arguments.contains("-CYLExampleScreen")
            || arguments.contains("-CYLTagEditorScreen") || NSClassFromString("XCTestCase") != nil
    }

    private let gradient = CAGradientLayer()
    private let waves = [CAShapeLayer(), CAShapeLayer()]
    private var waveWidth: CGFloat = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true
        clipsToBounds = true
        gradient.startPoint = .zero
        gradient.endPoint = CGPoint(x: 1, y: 1)
        layer.addSublayer(gradient)
        waves.forEach(layer.addSublayer)
        updateColors()
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(restartWaves), name: UIApplication.willEnterForegroundNotification, object: nil)
        center.addObserver(self, selector: #selector(restartWaves), name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateColors()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        restartWaves()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gradient.frame = bounds
        let width = bounds.width
        for (index, wave) in waves.enumerated() {
            wave.frame = CGRect(x: 0, y: bounds.height - Self.waveHeight, width: width * 2, height: Self.waveHeight)
            wave.path = Self.wavePath(width: width, phase: index == 0 ? 0 : .pi)
        }
        CATransaction.commit()
        if width != waveWidth {
            waveWidth = width
            restartWaves()
        }
    }

    private func updateColors() {
        let palette = traitCollection.userInterfaceStyle == .dark ? Self.darkPalette : Self.lightPalette
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gradient.colors = [palette.start.cgColor, palette.end.cgColor]
        for (wave, opacity) in zip(waves, palette.waveOpacities) {
            wave.fillColor = Self.waveColor.withAlphaComponent(opacity).cgColor
        }
        CATransaction.commit()
    }

    /// Two periods side by side, one per screen width, so that moving by one width leaves no seam.
    private static func wavePath(width: CGFloat, phase: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: waveHeight))
        let steps = 96
        for step in 0...steps {
            let x = width * 2 * CGFloat(step) / CGFloat(steps)
            let angle = width > 0 ? x / width * 2 * .pi + phase : 0
            path.addLine(to: CGPoint(x: x, y: 60 + 24 * sin(angle)))
        }
        path.addLine(to: CGPoint(x: width * 2, y: waveHeight))
        path.closeSubpath()
        return path
    }

    @objc private func restartWaves() {
        waves.forEach { $0.removeAnimation(forKey: "wave") }
        guard window != nil, waveWidth > 0, !UIAccessibility.isReduceMotionEnabled, !Self.isStillRun else {
            return
        }
        for (index, wave) in waves.enumerated() {
            let animation = CABasicAnimation(keyPath: "transform.translation.x")
            animation.fromValue = index == 0 ? 0 : -waveWidth
            animation.toValue = index == 0 ? -waveWidth : 0
            animation.duration = index == 0 ? 8 : 12
            animation.repeatCount = .infinity
            animation.isRemovedOnCompletion = false
            wave.add(animation, forKey: "wave")
        }
    }
}
