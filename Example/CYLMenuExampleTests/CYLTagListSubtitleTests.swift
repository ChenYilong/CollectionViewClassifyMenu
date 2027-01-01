//
//  CYLTagListSubtitleTests.swift
//  CYLMenuExampleTests
//
//  CYLMenuStyle.showsSubtitle: the item's subtitle as a small second line under its title.
//

import XCTest
import UIKit
import CollectionViewClassifyMenu
@testable import CYLMenuExample

final class CYLTagListSubtitleTests: CYLMenuExampleTestCase, CYLTagItemInspecting {

    private let subtitle = "Second line"
    private let longSubtitle = "A second line that is much too long to fit on one line of a narrow list, so it wraps"

    private func item(_ title: String, _ subtitle: String?) -> [String: Any] {
        var item: [String: Any] = [CYLTagItemKey.title: title]
        item[CYLTagItemKey.subtitle] = subtitle
        return item
    }

    private func oneColumnStyle(showsSubtitle: Bool) -> CYLMenuStyle {
        let style = CYLMenuStyle()
        style.numberOfItemsPerRow = 1
        style.showsSubtitle = showsSubtitle
        return style
    }

    func testTheDefaultsShowNoSubtitle() throws {
        let defaults = CYLMenuStyle()
        XCTAssertFalse(defaults.showsSubtitle)
        XCTAssertEqual(defaults.subtitleFont, UIFont.systemFont(ofSize: 13))
        XCTAssertNil(defaults.subtitleTextColor)

        let without = showItems([item("Title", nil)], style: oneColumnStyle(showsSubtitle: false))
        let plainHeight = itemHeight(without, 0)
        closeHostWindow()
        let view = showItems([item("Title", subtitle)], style: oneColumnStyle(showsSubtitle: false))
        let cell = try itemCell(view, 0)
        XCTAssertNil(label(subtitle, in: cell))
        XCTAssertEqual(itemHeight(view, 0), plainHeight)
        XCTAssertEqual(cell.accessibilityLabel, "Title")
        XCTAssertEqual(cell.accessibilityHint, subtitle, "the subtitle stays the VoiceOver hint")
    }

    func testTheSubtitleIsASmallerGreyLineUnderTheTitle() throws {
        let view = showItems([item("Title", subtitle)], style: oneColumnStyle(showsSubtitle: true))
        let cell = try itemCell(view, 0)
        let second = try XCTUnwrap(label(subtitle, in: cell), "the subtitle is shown")
        let title = cell.button.titleLabel
        XCTAssertEqual(second.font.pointSize, 13, accuracy: 0.01)
        XCTAssertLessThan(second.font.pointSize, title.font.pointSize)
        XCTAssertEqual(second.textColor, .secondaryLabel)
        XCTAssertGreaterThanOrEqual(frame(of: second, in: cell).minY, frame(of: title, in: cell).maxY)
        XCTAssertEqual(frame(of: second, in: cell).midX, frame(of: title, in: cell).midX, accuracy: 1, "centred, as the title")
    }

    func testLeadingContentStartsBothLinesAtTheSameEdge() throws {
        let style = oneColumnStyle(showsSubtitle: true)
        style.contentAlignment = .leading
        let view = showItems([item("A much longer title", "Short")], style: style)
        let cell = try itemCell(view, 0)
        let second = try XCTUnwrap(label("Short", in: cell), "the subtitle is shown")
        XCTAssertEqual(frame(of: second, in: cell).minX, frame(of: cell.button.titleLabel, in: cell).minX, accuracy: 0.5)
    }

    func testTheRowAndTheFittingHeightGrow() throws {
        let without = showItems([item("Title", subtitle)], style: oneColumnStyle(showsSubtitle: false))
        let plainRow = itemHeight(without, 0)
        let plainFit = without.heightThatFitsWidth(320)
        closeHostWindow()
        let view = showItems([item("Title", subtitle)], style: oneColumnStyle(showsSubtitle: true))
        XCTAssertGreaterThan(itemHeight(view, 0), plainRow)
        XCTAssertGreaterThan(view.heightThatFitsWidth(320), plainFit)
        XCTAssertEqual(view.heightThatFitsWidth(320), view.contentHeight, accuracy: 0.5)
        let narrower = view.heightThatFitsWidth(240)
        view.frame.size.width = 240
        view.layoutIfNeeded()
        view.probe.layOut()
        XCTAssertEqual(narrower, view.contentHeight, accuracy: 0.5, "measured and laid out heights agree")
    }

    func testAnItemWithoutASubtitleKeepsItsHeight() throws {
        let view = showItems([item("Title", subtitle), item("Plain", nil)], style: oneColumnStyle(showsSubtitle: true))
        let plain = try itemCell(view, 1)
        XCTAssertGreaterThan(itemHeight(view, 0), itemHeight(view, 1))
        XCTAssertEqual(itemHeight(view, 1), CYLTagButton.height(for: view.style, traitCollection: view.traitCollection))
        XCTAssertEqual(plain.accessibilityLabel, "Plain")
    }

    func testANonWrappingTitleDoesNotClipTheSubtitle() throws {
        let style = oneColumnStyle(showsSubtitle: true)
        XCTAssertEqual(style.titleMaxLines, CYLTagTitleMaxLines.single)
        let view = showItems([item("Title", longSubtitle)], style: style)
        let cell = try itemCell(view, 0)
        let second = try XCTUnwrap(label(longSubtitle, in: cell), "the subtitle is shown")
        let needed = second.sizeThatFits(CGSize(width: second.bounds.width, height: .greatestFiniteMagnitude)).height
        XCTAssertGreaterThan(second.bounds.height, second.font.lineHeight * 1.5, "the subtitle wraps")
        XCTAssertGreaterThanOrEqual(second.bounds.height, needed - 0.5, "every line of the subtitle is shown")
        XCTAssertGreaterThanOrEqual(frame(of: second, in: cell).minY, frame(of: cell.button.titleLabel, in: cell).maxY)
        XCTAssertLessThanOrEqual(frame(of: second, in: cell).maxY, cell.button.bounds.maxY + 0.5)
        XCTAssertGreaterThanOrEqual(frame(of: cell.button.titleLabel, in: cell).minY, -0.5)
    }

    func testAWrappingTitleAndASubtitleBothFit() throws {
        let style = oneColumnStyle(showsSubtitle: true)
        style.titleMaxLines = CYLTagTitleMaxLines.unlimited
        let title = "A title that is much too long to fit on one line of a narrow list, so it wraps too"
        let view = showItems([item(title, longSubtitle)], style: style, width: 240)
        let cell = try itemCell(view, 0)
        let first = cell.button.titleLabel
        let second = try XCTUnwrap(label(longSubtitle, in: cell), "the subtitle is shown")
        XCTAssertGreaterThan(first.bounds.height, first.font.lineHeight * 1.5)
        XCTAssertGreaterThanOrEqual(frame(of: second, in: cell).minY, frame(of: first, in: cell).maxY)
        XCTAssertLessThanOrEqual(frame(of: second, in: cell).maxY, cell.button.bounds.maxY + 0.5)
    }

    func testATagIsAsWideAsItsLongerSubtitle() throws {
        let style = CYLMenuStyle()
        style.showsSubtitle = true
        let view = showItems([item("A", "A much longer second line")], style: style)
        let cell = try itemCell(view, 0)
        let second = try XCTUnwrap(label("A much longer second line", in: cell), "the subtitle is shown")
        XCTAssertLessThanOrEqual(second.bounds.height, second.font.lineHeight * 1.5, "one line: the tag made room")
        XCTAssertLessThanOrEqual(frame(of: second, in: cell).maxX, cell.button.bounds.maxX)
        XCTAssertGreaterThan(cell.bounds.width, second.bounds.width)
    }

    func testVoiceOverReadsTitleAndSubtitleAndVoiceControlTheTitle() throws {
        let view = showItems([item("Title", subtitle)], style: oneColumnStyle(showsSubtitle: true))
        let cell = try itemCell(view, 0)
        XCTAssertEqual(cell.accessibilityLabel, "Title, Second line")
        XCTAssertNil(cell.accessibilityHint, "the subtitle is not read twice")
        XCTAssertEqual(cell.accessibilityUserInputLabels, ["Title"])
    }

    func testBothLinesFitLargeText() throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("traitOverrides needs iOS 17") }
        let regular = showItems([item("Title", subtitle)], style: oneColumnStyle(showsSubtitle: true), category: .large)
        let regularHeight = itemHeight(regular, 0)
        closeHostWindow()
        let view = showItems([item("Title", subtitle)], style: oneColumnStyle(showsSubtitle: true),
                             category: .extraExtraExtraLarge)
        let cell = try itemCell(view, 0)
        let second = try XCTUnwrap(label(subtitle, in: cell), "the subtitle is shown")
        XCTAssertGreaterThan(second.font.pointSize, 13)
        XCTAssertGreaterThan(itemHeight(view, 0), regularHeight)
        XCTAssertGreaterThanOrEqual(second.bounds.height, second.font.lineHeight - 0.5)
        XCTAssertGreaterThanOrEqual(frame(of: second, in: cell).minY, frame(of: cell.button.titleLabel, in: cell).maxY)
        XCTAssertLessThanOrEqual(frame(of: second, in: cell).maxY, cell.button.bounds.maxY + 0.5)
    }

    func testDarkModeKeepsTheSemanticColorAndTheFrames() throws {
        let inLight = showItems([item("Title", subtitle)], style: oneColumnStyle(showsSubtitle: true), appearance: .light)
        let lightCell = try itemCell(inLight, 0)
        let light = try XCTUnwrap(label(subtitle, in: lightCell), "the subtitle is shown").frame
        closeHostWindow()
        let view = showItems([item("Title", subtitle)], style: oneColumnStyle(showsSubtitle: true), appearance: .dark)
        let cell = try itemCell(view, 0)
        let second = try XCTUnwrap(label(subtitle, in: cell), "the subtitle is shown")
        XCTAssertEqual(second.traitCollection.userInterfaceStyle, .dark, "the label itself is in dark mode")
        XCTAssertEqual(second.textColor.resolvedColor(with: second.traitCollection),
                       UIColor.secondaryLabel.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark)))
        XCTAssertEqual(second.frame, light)
    }

    func testASelectedFilledItemUsesTheTitleColorUnlessTheColorIsSet() throws {
        let extra: [String: Any] = [CYLTagListKey.selectionMode: "multiple", CYLTagListKey.selectedItems: ["0-0"]]
        let view = showItems([item("Title", subtitle)], style: oneColumnStyle(showsSubtitle: true), configuration: extra)
        let cell = try itemCell(view, 0)
        XCTAssertTrue(cell.button.isSelected)
        let second = try XCTUnwrap(label(subtitle, in: cell), "the subtitle is shown")
        XCTAssertEqual(second.textColor, cell.button.titleLabel.textColor)
        closeHostWindow()

        let style = oneColumnStyle(showsSubtitle: true)
        style.subtitleTextColor = .systemRed
        let colored = showItems([item("Title", subtitle)], style: style, configuration: extra)
        let coloredCell = try itemCell(colored, 0)
        XCTAssertEqual(try XCTUnwrap(label(subtitle, in: coloredCell)).textColor, .systemRed)
    }

    func testRightToLeftMirrorsTheSubtitle() throws {
        let style = oneColumnStyle(showsSubtitle: true)
        style.contentAlignment = .leading
        let leftToRight = showItems([item("A much longer title", "Short")], style: style)
        let leftCell = try itemCell(leftToRight, 0)
        let left = frame(of: try XCTUnwrap(label("Short", in: leftCell), "the subtitle is shown"), in: leftCell)
        closeHostWindow()
        let view = showItems([item("A much longer title", "Short")], style: style, rightToLeft: true)
        let cell = try itemCell(view, 0)
        let right = frame(of: try XCTUnwrap(label("Short", in: cell), "the subtitle is shown"), in: cell)
        XCTAssertEqual(right.minX, cell.button.bounds.width - left.maxX, accuracy: 0.5)
        XCTAssertEqual(right.maxX, frame(of: cell.button.titleLabel, in: cell).maxX, accuracy: 0.5)
    }

    func testRightToLeftAlignsBothLinesByTheSameRule() throws {
        let style = oneColumnStyle(showsSubtitle: true)
        style.contentAlignment = .leading
        style.titleMaxLines = CYLTagTitleMaxLines.unlimited
        let title = "A title that is much too long to fit on one line of a narrow list, so it wraps too"
        let view = showItems([item(title, longSubtitle), item("A much longer title", "Short")], style: style, width: 240,
                             rightToLeft: true)
        let wrapped = try itemCell(view, 0)
        let second = try XCTUnwrap(label(longSubtitle, in: wrapped), "the subtitle is shown")
        XCTAssertEqual(second.textAlignment, wrapped.button.titleLabel.textAlignment)
        let cell = try itemCell(view, 1)
        let short = try XCTUnwrap(label("Short", in: cell), "the subtitle is shown")
        XCTAssertEqual(short.textAlignment, cell.button.titleLabel.textAlignment)
        let needed = short.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: short.bounds.height)).width
        XCTAssertLessThanOrEqual(short.bounds.width, ceil(needed) + 0.5, "the frame places the line, not its alignment")
        XCTAssertEqual(frame(of: short, in: cell).maxX, frame(of: cell.button.titleLabel, in: cell).maxX, accuracy: 0.5)
    }

    func testATagCappedByMaxItemHeightCutsTheSubtitleToWhatFitsUnderTheTitle() throws {
        let view = showItems([item("Title", longSubtitle + " " + longSubtitle)], style: oneColumnStyle(showsSubtitle: true),
                             width: 240)
        let insets = view.style.normalAppearance.contentInsets
        // Room for the title and two or three lines of the subtitle, then for the title alone.
        for (height, showsSubtitle) in [(CGFloat(70), true), (CGFloat(32), false)] {
            view.maxItemHeight = height
            view.reloadMenuData()
            view.layoutIfNeeded()
            view.probe.layOut()
            let cell = try itemCell(view, 0)
            let title = frame(of: cell.button.titleLabel, in: cell)
            XCTAssertEqual(cell.button.bounds.height, height, accuracy: 0.5)
            XCTAssertGreaterThanOrEqual(title.minY, insets.top - 0.5, "\(height)")
            XCTAssertLessThanOrEqual(title.maxY, cell.button.bounds.height - insets.bottom + 0.5, "\(height)")
            let shown = label(longSubtitle + " " + longSubtitle, in: cell)
            XCTAssertEqual(shown != nil, showsSubtitle, "\(height)")
            if let shown {
                XCTAssertGreaterThanOrEqual(shown.bounds.height, shown.font.lineHeight - 0.5)
                XCTAssertLessThanOrEqual(frame(of: shown, in: cell).maxY, cell.button.bounds.height - insets.bottom + 0.5)
            }
        }
    }

    /// A list of one item with an icon, and its title and subtitle labels.
    private func withIcon(_ title: String, _ second: String, style: CYLMenuStyle, extra: [String: Any] = [:],
                          file: StaticString = #filePath, line: UInt = #line)
        throws -> (cell: CYLTagListCell, image: CGRect, title: CGRect, subtitle: CGRect) {
        var content = item(title, second)
        content[CYLTagItemKey.image] = icon
        content.merge(extra) { _, new in new }
        let view = showItems([content], style: style)
        let cell = try itemCell(view, 0, file: file, line: line)
        let image = cell.button.imageView
        XCTAssertFalse(image.frame.isEmpty, "the icon is shown", file: file, line: line)
        let label = try XCTUnwrap(label(second, in: cell), "the subtitle is shown", file: file, line: line)
        return (cell, frame(of: image, in: cell), frame(of: cell.button.titleLabel, in: cell), frame(of: label, in: cell))
    }

    private let icon = CYLMenuFixtures.squareImage(side: 24)

    private func flowStyle(_ placement: CYLTagImagePlacement) -> CYLMenuStyle {
        let style = CYLMenuStyle()
        style.showsSubtitle = true
        style.imagePlacement = placement
        style.imageSize = CGSize(width: 24, height: 24)
        return style
    }

    func testAnIconLeadsOrTrailsTheTwoLines() throws {
        let leading = try withIcon("Title", subtitle, style: flowStyle(.leading))
        XCTAssertLessThanOrEqual(leading.image.maxX, min(leading.title.minX, leading.subtitle.minX) + 0.5)
        XCTAssertEqual(leading.title.midX, leading.subtitle.midX, accuracy: 1)
        closeHostWindow()
        let trailing = try withIcon("Title", subtitle, style: flowStyle(.trailing))
        XCTAssertGreaterThanOrEqual(trailing.image.minX, max(trailing.title.maxX, trailing.subtitle.maxX) - 0.5)
    }

    func testAStackedIconKeepsTheWholeTitleAboveTheSubtitle() throws {
        for placement in [CYLTagImagePlacement.top, .bottom] {
            for title in ["I", "Reviews and ratings"] {
                let shown = try withIcon(title, "x", style: flowStyle(placement))
                let label = shown.cell.button.titleLabel
                let needed = (title as NSString).size(withAttributes: [.font: label.font as UIFont]).width
                XCTAssertGreaterThanOrEqual(shown.title.width, needed - 0.5, "\(placement.rawValue) \(title)")
                XCTAssertGreaterThanOrEqual(shown.subtitle.minY, shown.title.maxY)
                if placement == .top {
                    XCTAssertLessThanOrEqual(shown.image.maxY, shown.title.minY + 0.5)
                } else {
                    XCTAssertGreaterThanOrEqual(shown.image.minY, shown.subtitle.maxY - 0.5)
                }
                closeHostWindow()
            }
        }
    }

    func testAnEmptyIconSlotKeepsBothLinesInside() throws {
        let style = oneColumnStyle(showsSubtitle: true)
        style.layoutCentered = false
        let view = showItems([item("Title", longSubtitle)], style: style, width: 240)
        let cell = try itemCell(view, 0)
        let second = try XCTUnwrap(label(longSubtitle, in: cell), "the subtitle is shown")
        XCTAssertEqual(frame(of: second, in: cell).midX, frame(of: cell.button.titleLabel, in: cell).midX, accuracy: 1)
        XCTAssertLessThanOrEqual(frame(of: second, in: cell).maxX, cell.button.bounds.maxX + 0.5)
        XCTAssertLessThanOrEqual(frame(of: second, in: cell).maxY, cell.button.bounds.maxY + 0.5)
    }

    func testAnImageThatFillsTheTagsHeightShowsNoSubtitle() throws {
        let style = flowStyle(.leading)
        style.imageFillsTagHeight = true
        var content = item("Title", subtitle)
        content[CYLTagItemKey.image] = icon
        let view = showItems([content], style: style)
        let cell = try itemCell(view, 0)
        XCTAssertNil(label(subtitle, in: cell))
        XCTAssertEqual(cell.accessibilityLabel, "Title")
    }

    func testABadgeCoversNeitherLine() throws {
        let shown = try withIcon("Title", subtitle, style: flowStyle(.leading), extra: [CYLTagItemKey.badgeValue: "99+"])
        let badge = try XCTUnwrap(shown.cell.button.badgeAnchorView.subviews.first { !$0.isHidden })
        let covered = frame(of: badge, in: shown.cell).insetBy(dx: 0.5, dy: 0.5)
        XCTAssertFalse(covered.intersects(shown.title), "badge \(covered) title \(shown.title)")
        XCTAssertFalse(covered.intersects(shown.subtitle), "badge \(covered) subtitle \(shown.subtitle)")
    }

    func testATagBoundAgainWithoutASubtitleShowsNone() throws {
        let tag = CYLTag(title: "Title")
        tag.subtitle = subtitle
        let source = CYLTagDataSource(tags: [tag])
        let view = CYLTagListView(frame: .zero)
        view.style = oneColumnStyle(showsSubtitle: true)
        view.selectionMode = .multiple
        view.menuDataSource = source
        show(view, size: CGSize(width: 320, height: 400))
        view.reloadMenuData()
        view.layoutIfNeeded()
        view.probe.layOut()
        let cell = try itemCell(view, 0)
        XCTAssertNotNil(label(subtitle, in: cell))

        tag.subtitle = nil
        view.selectItem(at: ip(0, 0))
        cell.layoutIfNeeded()
        cell.button.layoutIfNeeded()
        XCTAssertNil(label(subtitle, in: cell), "the same cell, bound again")
        XCTAssertEqual(cell.accessibilityLabel, "Title")
        XCTAssertNil(cell.accessibilityHint)
        withExtendedLifetime(source) {
            // Nothing to run: the call keeps the data source, which the list holds weakly, alive up to here.
        }
    }

    func testTheConfigurationKeysAndACopyKeepTheSubtitleStyle() {
        let style = CYLMenuStyle(configuration: [CYLMenuStyleKey.showsSubtitle: true, CYLMenuStyleKey.subtitleFont: 11,
                                                 CYLMenuStyleKey.subtitleTextColor: "#FF0000"])
        for candidate in [style, style.copy() as? CYLMenuStyle] {
            XCTAssertEqual(candidate?.showsSubtitle, true)
            XCTAssertEqual(candidate?.subtitleFont.pointSize, 11)
            XCTAssertEqual(CYLColorComponents(candidate?.subtitleTextColor), CYLColorComponents(UIColor(red: 1, green: 0, blue: 0, alpha: 1)))
        }
        style.applyConfiguration([CYLMenuStyleKey.subtitleTextColor: NSNull()])
        XCTAssertNil(style.subtitleTextColor)
    }
}
