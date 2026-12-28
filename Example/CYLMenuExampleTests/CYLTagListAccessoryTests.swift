//
//  CYLTagListAccessoryTests.swift
//  CYLMenuExampleTests
//
//  CYLMenuStyle.trailingAccessoryImage: a decorative image at the trailing edge of each item.
//

import XCTest
import UIKit
import CollectionViewClassifyMenu
@testable import CYLMenuExample

final class CYLTagListAccessoryTests: CYLMenuExampleTestCase, CYLTagItemInspecting {

    private let accessory = CYLMenuFixtures.squareImage(side: 12).withRenderingMode(.alwaysTemplate)
    private let longTitle = "A title that is much too long to fit on one line of a narrow list, so it wraps or is cut"

    private func style(itemsPerRow: Int = 1, accessory: UIImage?) -> CYLMenuStyle {
        let style = CYLMenuStyle()
        style.numberOfItemsPerRow = itemsPerRow
        style.trailingAccessoryImage = accessory
        return style
    }

    private func shownAccessory(_ view: CYLTagListView, _ item: Int,
                                file: StaticString = #filePath, line: UInt = #line) throws -> (cell: CYLTagListCell, frame: CGRect) {
        let cell = try itemCell(view, item, file: file, line: line)
        let image = try XCTUnwrap(imageView(of: accessory, in: cell), "item \(item) has an accessory", file: file, line: line)
        return (cell, frame(of: image, in: cell))
    }

    func testThereIsNoAccessoryByDefault() {
        XCTAssertNil(CYLMenuStyle().trailingAccessoryImage)
        XCTAssertNil(CYLMenuStyle().trailingAccessoryColor)
    }

    func testShortAndLongRowsHaveTheAccessoryAtTheSameTrailingEdge() throws {
        let view = showItems(["A", "A much longer title"], style: style(accessory: accessory))
        let short = try shownAccessory(view, 0)
        let long = try shownAccessory(view, 1)
        XCTAssertEqual(short.frame.maxX, long.frame.maxX, accuracy: 0.5)
        let inset = view.style.normalAppearance.contentInsets.right
        XCTAssertEqual(short.frame.maxX, short.cell.button.bounds.width - inset, accuracy: 0.5)
        XCTAssertEqual(short.frame.size, CGSize(width: 12, height: 12))
        XCTAssertEqual(short.frame.midY, short.cell.button.bounds.midY, accuracy: 0.5, "centred vertically")
    }

    func testATitleIsCutBeforeTheAccessory() throws {
        let view = showItems([longTitle], style: style(accessory: accessory))
        let shown = try shownAccessory(view, 0)
        XCTAssertLessThanOrEqual(frame(of: shown.cell.button.titleLabel, in: shown.cell).maxX,
                                 shown.frame.minX - view.style.imageTitleSpacing + 0.5)
    }

    func testAWrappingTitleWrapsBeforeTheAccessoryAndTheRowGrows() throws {
        let wrapping = style(accessory: accessory)
        wrapping.titleMaxLines = CYLTagTitleMaxLines.unlimited
        let view = showItems([longTitle], style: wrapping, width: 240)
        let shown = try shownAccessory(view, 0)
        let title = shown.cell.button.titleLabel
        XCTAssertLessThanOrEqual(frame(of: title, in: shown.cell).maxX, shown.frame.minX - wrapping.imageTitleSpacing + 0.5)
        let needed = title.sizeThatFits(CGSize(width: title.bounds.width, height: .greatestFiniteMagnitude)).height
        XCTAssertGreaterThanOrEqual(title.bounds.height, needed - 0.5, "every line is shown")
        XCTAssertLessThanOrEqual(frame(of: title, in: shown.cell).maxY, shown.cell.button.bounds.maxY + 0.5)
        XCTAssertEqual(shown.frame.midY, shown.cell.button.bounds.midY, accuracy: 0.5)
        XCTAssertEqual(view.heightThatFitsWidth(240), view.contentHeight, accuracy: 0.5)
    }

    func testATagOfTheFlowLayoutMakesRoomForTheAccessory() throws {
        let plain = showItems(["Title"], style: style(itemsPerRow: 0, accessory: nil))
        let plainWidth = try itemCell(plain, 0).bounds.width
        closeHostWindow()
        let view = showItems(["Title"], style: style(itemsPerRow: 0, accessory: accessory))
        let shown = try shownAccessory(view, 0)
        XCTAssertEqual(shown.cell.bounds.width, plainWidth + 12 + view.style.imageTitleSpacing, accuracy: 1)
        XCTAssertGreaterThanOrEqual(shown.frame.minX, frame(of: shown.cell.button.titleLabel, in: shown.cell).maxX)
    }

    func testADisabledDeletableTagGivesTheAccessoryTheIndicatorsRoom() throws {
        let disabled: [String: Any] = [CYLTagItemKey.title: "Title", CYLTagItemKey.deletable: true, CYLTagItemKey.enabled: false]
        let flow = style(itemsPerRow: 0, accessory: nil)
        let without = try itemCell(showItems([disabled], style: flow), 0).bounds.width
        closeHostWindow()
        let plain = try itemCell(showItems(["Title"], style: style(itemsPerRow: 0, accessory: accessory)), 0).bounds.width
        closeHostWindow()
        let view = showItems([disabled], style: style(itemsPerRow: 0, accessory: accessory))
        let shown = try shownAccessory(view, 0)
        XCTAssertEqual(shown.cell.bounds.width, max(without, plain), accuracy: 0.5)
    }

    func testAnItemStyleRemovesOrAddsTheAccessory() throws {
        let removed: [String: Any] = [CYLTagItemKey.title: "Removed",
                                      CYLTagItemKey.style: [CYLMenuStyleKey.trailingAccessoryImage: NSNull()]]
        let view = showItems([removed, "Kept"], style: style(accessory: accessory))
        XCTAssertNil(imageView(of: accessory, in: try itemCell(view, 0)))
        _ = try shownAccessory(view, 1)
        closeHostWindow()

        let added: [String: Any] = [CYLTagItemKey.title: "Added",
                                    CYLTagItemKey.style: [CYLMenuStyleKey.trailingAccessoryImage: accessory]]
        let other = showItems([added, "Plain"], style: style(accessory: nil))
        _ = try shownAccessory(other, 0)
        XCTAssertNil(imageView(of: accessory, in: try itemCell(other, 1)))
    }

    func testASectionStyleSetsTheAccessory() throws {
        let view = CYLTagListView(configuration: [
            CYLTagListKey.style: [CYLMenuStyleKey.numberOfItemsPerRow: 1],
            CYLTagListKey.sections: [
                [CYLTagSectionKey.style: [CYLMenuStyleKey.trailingAccessoryImage: accessory], CYLTagSectionKey.items: ["a"]],
                [CYLTagSectionKey.items: ["b"]],
            ],
        ])
        show(view, size: CGSize(width: 320, height: 700))
        view.reloadMenuData()
        view.layoutIfNeeded()
        view.probe.layOut()
        let first = try XCTUnwrap(view.probe.cell(at: ip(0, 0)) as? CYLTagListCell)
        let second = try XCTUnwrap(view.probe.cell(at: ip(0, 1)) as? CYLTagListCell)
        first.layoutIfNeeded()
        second.layoutIfNeeded()
        first.button.layoutIfNeeded()
        second.button.layoutIfNeeded()
        XCTAssertNotNil(imageView(of: accessory, in: first))
        XCTAssertNil(imageView(of: accessory, in: second))
    }

    func testTheAccessoryIsHiddenWhileTheDeleteIndicatorShows() throws {
        let deletable: [String: Any] = [CYLTagItemKey.title: "Delete me", CYLTagItemKey.deletable: true]
        let view = showItems([deletable, "Keep"], style: style(accessory: accessory))
        XCTAssertTrue(try itemCell(view, 0).isDeletable)
        XCTAssertNil(imageView(of: accessory, in: try itemCell(view, 0)))
        _ = try shownAccessory(view, 1)
        closeHostWindow()

        let source = CYLMenuFixtures.source(itemCount: 2, sections: 1)
        let editable = showTagList(source, width: 320)
        editable.style = style(accessory: accessory)
        editable.reloadMenuData()
        editable.layoutIfNeeded()
        editable.probe.layOut()
        _ = try shownAccessory(editable, 0)
        editable.setEditing(true, animated: false)
        editable.layoutIfNeeded()
        editable.probe.layOut()
        XCTAssertTrue(try itemCell(editable, 0).isDeletable)
        XCTAssertNil(imageView(of: accessory, in: try itemCell(editable, 0)), "hidden while editing")
        editable.setEditing(false, animated: false)
        editable.layoutIfNeeded()
        editable.probe.layOut()
        _ = try shownAccessory(editable, 0)
        withExtendedLifetime(source) {
            // Nothing to run: the call keeps the data source, which the list holds weakly, alive up to here.
        }
    }

    func testTheAccessoryIsNotAnAccessibilityElement() throws {
        let view = showItems(["Title"], style: style(accessory: accessory))
        let cell = try itemCell(view, 0)
        let image = try XCTUnwrap(imageView(of: accessory, in: cell), "the accessory is shown")
        XCTAssertFalse(image.isAccessibilityElement)
        XCTAssertFalse(image.isUserInteractionEnabled)
        XCTAssertEqual(cell.accessibilityLabel, "Title")
        XCTAssertNil(cell.accessibilityValue)
    }

    func testTheTemplateColorIsTertiaryLabelUnlessSet() throws {
        let view = showItems(["Title"], style: style(accessory: accessory))
        let image = try XCTUnwrap(imageView(of: accessory, in: try itemCell(view, 0)), "the accessory is shown")
        XCTAssertEqual(image.tintColor.resolvedColor(with: image.traitCollection),
                       UIColor.tertiaryLabel.resolvedColor(with: image.traitCollection))
        closeHostWindow()

        let colored = style(accessory: accessory)
        colored.trailingAccessoryColor = .systemRed
        let other = showItems(["Title"], style: colored)
        let red = try XCTUnwrap(imageView(of: accessory, in: try itemCell(other, 0)), "the accessory is shown")
        XCTAssertEqual(red.tintColor.resolvedColor(with: red.traitCollection),
                       UIColor.systemRed.resolvedColor(with: red.traitCollection))
    }

    private func colors(_ cell: CYLTagListCell, file: StaticString = #filePath,
                        line: UInt = #line) throws -> (title: UIColor, subtitle: UIColor, accessory: UIColor) {
        let second = try XCTUnwrap(label("Second", in: cell), "the subtitle is shown", file: file, line: line)
        let image = try XCTUnwrap(imageView(of: accessory, in: cell), "the accessory is shown", file: file, line: line)
        let traits = cell.button.traitCollection
        return (cell.button.titleLabel.textColor.resolvedColor(with: traits), second.textColor.resolvedColor(with: traits),
                image.tintColor.resolvedColor(with: traits))
    }

    func testADisabledTagDimsTheSubtitleAndTheAccessoryAsTheTitle() throws {
        let disabled: [String: Any] = [CYLTagItemKey.title: "Title", CYLTagItemKey.subtitle: "Second", CYLTagItemKey.enabled: false]
        for setsColors in [false, true] {
            let dimmed = style(accessory: accessory)
            dimmed.showsSubtitle = true
            if setsColors {
                dimmed.subtitleTextColor = .systemRed
                dimmed.trailingAccessoryColor = .systemGreen
            }
            let view = showItems([disabled], style: dimmed)
            let shown = try colors(try itemCell(view, 0))
            XCTAssertEqual(shown.subtitle, shown.title, "colors set: \(setsColors)")
            XCTAssertEqual(shown.accessory, shown.title, "colors set: \(setsColors)")
            closeHostWindow()
        }
    }

    func testTheAccessoryOfASelectedFilledTagUsesTheTitleColorUnlessTheColorIsSet() throws {
        let extra: [String: Any] = [CYLTagListKey.selectionMode: "multiple", CYLTagListKey.selectedItems: ["0-0"]]
        let item: [String: Any] = [CYLTagItemKey.title: "Title", CYLTagItemKey.subtitle: "Second"]
        let selected = style(accessory: accessory)
        selected.showsSubtitle = true
        let view = showItems([item], style: selected, configuration: extra)
        let cell = try itemCell(view, 0)
        XCTAssertTrue(cell.button.isSelected)
        let shown = try colors(cell)
        XCTAssertEqual(shown.accessory, shown.title)
        closeHostWindow()

        selected.trailingAccessoryColor = .systemRed
        let other = showItems([item], style: selected, configuration: extra)
        let otherCell = try itemCell(other, 0)
        XCTAssertEqual(try colors(otherCell).accessory, UIColor.systemRed.resolvedColor(with: otherCell.button.traitCollection))
    }

    func testAStackedIconAndAnAccessoryLeaveTheTitleWhole() throws {
        let icon = CYLMenuFixtures.squareImage(side: 24, color: .systemBlue)
        let stacked = style(itemsPerRow: 0, accessory: accessory)
        stacked.imagePlacement = .top
        stacked.imageSize = CGSize(width: 24, height: 24)
        let title = "Reviews and ratings"
        let view = showItems([[CYLTagItemKey.title: title, CYLTagItemKey.image: icon] as [String: Any]], style: stacked)
        let shown = try shownAccessory(view, 0)
        let label = shown.cell.button.titleLabel
        let needed = (title as NSString).size(withAttributes: [.font: label.font as UIFont]).width
        XCTAssertGreaterThanOrEqual(label.frame.width, needed - 0.5)
        XCTAssertLessThanOrEqual(frame(of: label, in: shown.cell).maxX, shown.frame.minX + 0.5)
    }

    func testRightToLeftMovesTheAccessoryOfADisabledDeletableTag() throws {
        let disabled: [String: Any] = [CYLTagItemKey.title: "Title", CYLTagItemKey.deletable: true, CYLTagItemKey.enabled: false]
        let view = showItems([disabled], style: style(accessory: accessory), rightToLeft: true)
        let shown = try shownAccessory(view, 0)
        XCTAssertLessThan(shown.frame.maxX, frame(of: shown.cell.button.titleLabel, in: shown.cell).minX)
    }

    func testRightToLeftPutsTheAccessoryAtTheLeftEdge() throws {
        let leftToRight = showItems(["Title"], style: style(accessory: accessory))
        let left = try shownAccessory(leftToRight, 0).frame
        closeHostWindow()
        let view = showItems(["Title"], style: style(accessory: accessory), rightToLeft: true)
        let shown = try shownAccessory(view, 0)
        XCTAssertEqual(shown.frame.minX, shown.cell.button.bounds.width - left.maxX, accuracy: 0.5)
        XCTAssertLessThan(shown.frame.maxX, frame(of: shown.cell.button.titleLabel, in: shown.cell).minX)
    }

    func testTheAddItemTagHasNoAccessory() throws {
        let create: [String: Any] = [CYLTagItemKey.title: "New", CYLTagItemKey.type: "create"]
        let view = showItems(["Title", create], style: style(accessory: accessory))
        _ = try shownAccessory(view, 0)
        XCTAssertNil(imageView(of: accessory, in: try itemCell(view, 1)))
    }

    func testTheInlineFoldControlHasNoAccessory() throws {
        let view = showItems((0..<12).map { "Title \($0)" }, style: style(itemsPerRow: 0, accessory: accessory),
                             configuration: [CYLTagListKey.defaultVisibleRows: 1,
                                             CYLTagListKey.foldControl: [CYLMenuFoldControlKey.position: "tail"]])
        _ = try shownAccessory(view, 0)
        let folds = view.probe.collectionView.visibleCells.filter { !($0 is CYLTagListCell) }
        XCTAssertFalse(folds.isEmpty, "the inline fold control is shown")
        for cell in folds {
            cell.layoutIfNeeded()
            var views: [UIView] = [cell]
            while let next = views.popLast() {
                XCTAssertFalse((next as? UIImageView)?.image === accessory && !next.isHidden && !next.bounds.isEmpty)
                views += next.subviews
            }
        }
    }

    func testTheConfigurationKeysAndACopyKeepTheAccessory() {
        let style = CYLMenuStyle(configuration: [CYLMenuStyleKey.trailingAccessoryImage: "system:chevron.right",
                                                 CYLMenuStyleKey.trailingAccessoryColor: "#FF0000"])
        for candidate in [style, style.copy() as? CYLMenuStyle] {
            XCTAssertNotNil(candidate?.trailingAccessoryImage)
            XCTAssertEqual(CYLColorComponents(candidate?.trailingAccessoryColor), CYLColorComponents(UIColor(red: 1, green: 0, blue: 0, alpha: 1)))
        }
        style.applyConfiguration([CYLMenuStyleKey.trailingAccessoryImage: NSNull(), CYLMenuStyleKey.trailingAccessoryColor: NSNull()])
        XCTAssertNil(style.trailingAccessoryImage)
        XCTAssertNil(style.trailingAccessoryColor)
    }
}
