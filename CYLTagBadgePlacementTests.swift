//
//  CYLTagBadgePlacementTests.swift
//  CollectionViewClassifyMenuTests
//
//  `CYLMenuStyle.badgePlacement` (Android's `CYLTagBadgePlacement`, CYLTagInlineBadgeTest.kt): the badge on the tag's
//  trailing top corner (the default) or inside the tag after the title, `imageTitleSpacing` away and centred on the title.
//  The badge is the base class's (`badgeValue`, drawn by CYLBadge on `badgeAnchorView`); it is reached by key here, so
//  that the test needs only this library's module.
//

import XCTest
import CollectionViewClassifyMenu

final class CYLTagBadgePlacementTests: XCTestCase {

    private let spacing: CGFloat = 6
    private var window: UIWindow?
    private var source: CYLTagDataSource?

    override func tearDown() {
        window?.isHidden = true
        window = nil
        source = nil
        super.tearDown()
    }

    private func style(_ placement: CYLTagBadgePlacement) -> CYLMenuStyle {
        let style = CYLMenuStyle()
        style.imageTitleSpacing = spacing
        style.badgePlacement = placement
        return style
    }

    /// A tag with a badge of `value` (none for nil), laid out at `size`.
    private func tag(_ title: String?, badge value: String?, _ placement: CYLTagBadgePlacement,
                     size: CGSize = CGSize(width: 240, height: 40)) -> CYLTagButton {
        let button = CYLTagButton(frame: CGRect(origin: .zero, size: size))
        button.style = style(placement)
        button.title = title
        if let value {
            button.setValue(value, forKey: "badgeValue")
        }
        button.layoutIfNeeded()
        return button
    }

    /// The same tag as wide and tall as it asks to be.
    private func fitted(_ title: String?, badge value: String?, _ placement: CYLTagBadgePlacement) -> CYLTagButton {
        let button = tag(title, badge: value, placement)
        button.frame.size = button.intrinsicContentSize
        button.layoutIfNeeded()
        return button
    }

    private func badgeView(of button: UIView) throws -> UIView {
        let anchor = try XCTUnwrap(button.value(forKey: "badgeAnchorView") as? UIView)
        return try XCTUnwrap(anchor.subviews.first { !$0.isHidden }, "the badge is shown")
    }

    private func badgeFrame(in container: UIView, of button: UIView) throws -> CGRect {
        let badge = try badgeView(of: button)
        return badge.convert(badge.bounds, to: container)
    }

    // MARK: - The style

    func testPlacementDefaultsToTopTrailingAndACopyKeepsIt() throws {
        let style = CYLMenuStyle()
        XCTAssertEqual(style.badgePlacement, .topTrailing)
        XCTAssertEqual(CYLTagBadgePlacement.topTrailing.rawValue, 0)
        XCTAssertEqual(CYLTagBadgePlacement.inline.rawValue, 1)
        style.badgePlacement = .inline
        let copy = try XCTUnwrap(style.copy() as? CYLMenuStyle)
        XCTAssertEqual(copy.badgePlacement, .inline)
        XCTAssertEqual((try XCTUnwrap(CYLMenuStyle().copy() as? CYLMenuStyle)).badgePlacement, .topTrailing)
    }

    // MARK: - The tag's size

    func testInlineTagIsWiderByTheSpacingAndTheBadgeAndNotTaller() throws {
        for value in ["HOT", "3", "99+"] {
            let plain = fitted("News", badge: nil, .topTrailing)
            let corner = fitted("News", badge: value, .topTrailing)
            let inline = fitted("News", badge: value, .inline)
            let badgeWidth = ceil(try badgeFrame(in: inline, of: inline).width)
            XCTAssertGreaterThan(badgeWidth, 0, value)
            XCTAssertEqual(inline.intrinsicContentSize.width - plain.intrinsicContentSize.width, spacing + badgeWidth,
                           accuracy: 1, "\(value): wider by the spacing and the badge")
            XCTAssertEqual(inline.intrinsicContentSize.width - corner.intrinsicContentSize.width, spacing, accuracy: 1,
                           "\(value): the corner placement already keeps the badge's width after the title")
            XCTAssertEqual(inline.intrinsicContentSize.height, plain.intrinsicContentSize.height, accuracy: 0.5,
                           "\(value): no taller")
        }
    }

    func testTopTrailingSizeIsUnchanged() throws {
        let plain = fitted("News", badge: nil, .topTrailing)
        let corner = fitted("News", badge: "HOT", .topTrailing)
        let badge = try badgeFrame(in: corner, of: corner)
        XCTAssertEqual(corner.intrinsicContentSize.width - plain.intrinsicContentSize.width, ceil(badge.width), accuracy: 1,
                       "after the title: the whole badge")
        let anchor = try XCTUnwrap(corner.value(forKey: "badgeAnchorView") as? UIView)
        XCTAssertEqual(anchor.frame.minX, corner.titleLabel.frame.minX, accuracy: 0.5, "the anchor starts at the title")
        XCTAssertEqual(anchor.frame.minY, corner.titleLabel.frame.minY, accuracy: 0.5, "and at its top: the badge sits on the corner")
        XCTAssertLessThan(badge.midY, corner.titleLabel.frame.midY, "the badge is above the middle of the title")
    }

    func testATagWithoutATitleKeepsTheCorner() throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20)).image { _ in
            // A clear picture is enough: only its size matters here.
        }
        let corner = CYLTagButton(frame: CGRect(x: 0, y: 0, width: 120, height: 40))
        corner.style = style(.topTrailing)
        corner.image = image
        corner.setValue("HOT", forKey: "badgeValue")
        let inline = CYLTagButton(frame: CGRect(x: 0, y: 0, width: 120, height: 40))
        inline.style = style(.inline)
        inline.image = image
        inline.setValue("HOT", forKey: "badgeValue")
        XCTAssertEqual(inline.intrinsicContentSize.width, corner.intrinsicContentSize.width, accuracy: 0.5)
        XCTAssertEqual(inline.intrinsicContentSize.height, corner.intrinsicContentSize.height, accuracy: 0.5)
    }

    // MARK: - The badge's position

    func testInlineBadgeLiesInsideTheTagAfterTheTitleCentredOnIt() throws {
        for value in ["HOT", "3", "99+"] {
            let button = fitted("Spring camping", badge: value, .inline)
            let badge = try badgeFrame(in: button, of: button)
            let title = button.titleLabel.frame
            XCTAssertEqual(badge.minX - title.maxX, spacing, accuracy: 1, "\(value): the spacing after the title")
            XCTAssertEqual(badge.midY, title.midY, accuracy: 1, "\(value): centred on the title")
            XCTAssertLessThanOrEqual(badge.maxX, button.bounds.width + 0.5, "\(value): inside the tag")
            XCTAssertGreaterThanOrEqual(badge.minY, -0.5, value)
            XCTAssertLessThanOrEqual(badge.maxY, button.bounds.height + 0.5, value)
            let needed = button.titleLabel.sizeThatFits(CGSize(width: 1000, height: 100)).width
            XCTAssertGreaterThanOrEqual(title.width + 0.5, needed, "\(value): the title keeps its text")
        }
    }

    func testALongTitleIsCutBeforeTheBadge() throws {
        let long = "A rather long title that does not fit in the tag at all"
        let button = tag(long, badge: "HOT", .inline, size: CGSize(width: 140, height: 40))
        let badge = try badgeFrame(in: button, of: button)
        let title = button.titleLabel.frame
        let needed = button.titleLabel.sizeThatFits(CGSize(width: 1000, height: 100)).width
        XCTAssertLessThan(title.width, needed, "the title is cut")
        XCTAssertGreaterThanOrEqual(badge.minX, title.maxX - 0.5, "the badge does not cover the title")
        XCTAssertEqual(badge.minX - title.maxX, spacing, accuracy: 1)
        XCTAssertLessThanOrEqual(badge.maxX, button.bounds.width + 0.5, "and stays inside the tag")
    }

    // MARK: - In a list

    /// A one-tag list in a window, `rightToLeft` or not, and the cell of the tag.
    private func listCell(of tag: CYLTag, _ placement: CYLTagBadgePlacement, rightToLeft: Bool = false) throws -> (CYLTagListCell, UIView) {
        let list = CYLTagListView(frame: CGRect(x: 0, y: 0, width: 320, height: 200))
        list.semanticContentAttribute = rightToLeft ? .forceRightToLeft : .forceLeftToRight
        list.style = style(placement)
        let source = CYLTagDataSource(tags: [tag])
        self.source = source
        list.menuDataSource = source
        let window: UIWindow
        if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first {
            window = UIWindow(windowScene: scene)
            window.frame = CGRect(x: 0, y: 0, width: 320, height: 400)
        } else {
            window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 400))
        }
        let controller = UIViewController()
        window.rootViewController = controller
        window.makeKeyAndVisible()
        controller.view.addSubview(list)
        self.window = window
        list.reloadMenuData()
        list.layoutIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
        list.layoutIfNeeded()
        let cell = try XCTUnwrap(Self.cells(in: list).first, "the list shows its tag")
        cell.layoutIfNeeded()
        cell.button.layoutIfNeeded()
        return (cell, list)
    }

    private static func cells(in view: UIView) -> [CYLTagListCell] {
        view.subviews.flatMap { subview -> [CYLTagListCell] in
            (subview as? CYLTagListCell).map { [$0] } ?? cells(in: subview)
        }
    }

    private func badged(_ title: String) -> CYLTag {
        let tag = CYLTag(title: title)
        tag.badgeValue = "HOT"
        return tag
    }

    func testAListMakesTheTagWiderByTheSpacingAndTheBadgeAndNotTaller() throws {
        let (plain, _) = try listCell(of: CYLTag(title: "Spring camping"), .inline)
        let plainSize = plain.frame.size
        let (corner, _) = try listCell(of: badged("Spring camping"), .topTrailing)
        let cornerSize = corner.frame.size
        let (inline, _) = try listCell(of: badged("Spring camping"), .inline)
        let badge = try badgeFrame(in: inline, of: inline.button)
        XCTAssertEqual(inline.frame.width - plainSize.width, spacing + ceil(badge.width), accuracy: 1)
        XCTAssertEqual(inline.frame.width - cornerSize.width, spacing, accuracy: 1)
        XCTAssertEqual(inline.frame.height, plainSize.height, accuracy: 0.5, "no taller than a tag without a badge")
        let title = inline.button.titleLabel.convert(inline.button.titleLabel.bounds, to: inline)
        XCTAssertEqual(badge.minX - title.maxX, spacing, accuracy: 1)
        XCTAssertEqual(badge.midY, title.midY, accuracy: 1)
        XCTAssertLessThanOrEqual(badge.maxX, inline.bounds.width + 0.5)
    }

    func testRightToLeftPutsTheBadgeBeforeTheTitle() throws {
        let (cell, _) = try listCell(of: badged("Spring camping"), .inline, rightToLeft: true)
        let badge = try badgeFrame(in: cell, of: cell.button)
        let title = cell.button.titleLabel.convert(cell.button.titleLabel.bounds, to: cell)
        XCTAssertEqual(title.minX - badge.maxX, spacing, accuracy: 1, "the spacing before the title")
        XCTAssertEqual(badge.midY, title.midY, accuracy: 1, "centred on the title")
        XCTAssertGreaterThanOrEqual(badge.minX, -0.5, "inside the tag")
    }
}
