//
//  CYLTagListLayoutTests.swift
//  CYLMenuExampleTests
//
//  CYLTagListView: what the host adds (images, header icons, accessory views), style and Dynamic Type sizes, narrow
//  widths, the grid style and leading content.
//

import XCTest
import UIKit
import CollectionViewClassifyMenu
import CYLAnimatedItem
@testable import CYLMenuExample

final class CYLTagListLayoutTests: CYLMenuExampleTestCase {

    func testConfiguringWithoutAWidthThenLayingOutMatchesConfiguringWithOne() {
        let long = String(repeating: "A long title that wraps ", count: 8)
        let sections: [[String: Any]] = (0..<3).map { section in
            [CYLTagSectionKey.title: "Section \(section)", CYLTagSectionKey.items: [long] + (0..<12).map { "Tag \($0)" }]
        }
        let frame = CGRect(x: 0, y: 0, width: 375, height: 600)
        func list(_ start: CGRect) -> CYLTagListView {
            let view = CYLTagListView(frame: start)
            view.style.titleMaxLines = 3
            view.applyConfiguration([CYLTagListKey.sections: sections])
            view.layoutIfNeeded()
            view.frame = frame
            view.layoutIfNeeded()
            return view
        }
        let late = list(.zero)
        let direct = list(frame)
        XCTAssertEqual(late.heightThatFitsWidth(375), direct.heightThatFitsWidth(375), accuracy: 0.5)
        for section in sections.indices {
            XCTAssertEqual(late.numberOfRows(inSection: section), direct.numberOfRows(inSection: section))
        }
    }

    func testHeightWithoutAWidthCountsOneLinePerTitle() {
        func height(_ title: String) -> CGFloat {
            let view = CYLTagListView(frame: .zero)
            view.style.titleMaxLines = 3
            view.applyConfiguration([CYLTagListKey.sections: [[CYLTagSectionKey.title: "Section",
                                                               CYLTagSectionKey.items: [title, title]]]])
            return view.heightThatFitsWidth(0)
        }
        let short = height("Tag")
        XCTAssertEqual(height(String(repeating: "A long title that wraps ", count: 8)), short, accuracy: 0.5)
        XCTAssertGreaterThan(short, height(""), "shown tags have rows, blank ones none")
    }

    func testAppendSectionsMatchesConfiguringThemAllAtOnce() {
        func sections(_ range: Range<Int>) -> [[String: Any]] {
            range.map { section in
                [CYLTagSectionKey.title: "Section \(section)", CYLTagSectionKey.items: (0..<12).map { "Tag \(section) \($0)" }]
            }
        }
        func list(_ count: Int) -> CYLTagListView {
            let view = CYLTagListView(frame: CGRect(x: 0, y: 0, width: 375, height: 600))
            view.applyConfiguration([CYLTagListKey.sections: sections(0..<count)])
            view.layoutIfNeeded()
            return view
        }
        let appended = list(2)
        appended.selectItem(at: IndexPath(item: 1, section: 0))
        XCTAssertTrue(appended.appendSections(sections(2..<3)))
        appended.layoutIfNeeded()
        let whole = list(3)

        XCTAssertEqual(appended.contentHeight, whole.contentHeight, accuracy: 1)
        XCTAssertEqual(appended.selectedIndexPaths, [IndexPath(item: 1, section: 0)])
        XCTAssertFalse(CYLTagListView(frame: .zero).appendSections(sections(0..<1)))
    }

    /// Issue #13: a reused cell must take its new size, so no two tags overlap while a self-scrolling list scrolls.
    func testScrollingWithReusedCellsNeverOverlaps() throws {
        let titles = ["短", "一个非常非常非常非常非常非常非常非常非常长的标签 🧑‍🍳✨🚀", "👨‍👩‍👧‍👦🇨🇳👍🏽", "A medium length tag", "x"]
        func sections(_ range: Range<Int>) -> [[String: Any]] {
            range.map { section in
                [CYLTagSectionKey.title: "Section \(section)",
                 CYLTagSectionKey.items: (0..<30).map { "\(titles[($0 + section) % titles.count]) \($0)" }]
            }
        }
        for width in [320.0, 430.0, 1024.0] as [CGFloat] {
            let source = CYLMenuFixtures.source(itemCount: 1, sections: 1)
            let view = showTagList(source, width: width)
            view.style.titleMaxLines = 3
            view.applyConfiguration([CYLTagListKey.sections: sections(0..<2)])
            view.frame = CGRect(x: 0, y: 0, width: width, height: 400)
            view.layoutIfNeeded()
            XCTAssertTrue(view.appendSections(sections(2..<5)))
            assertNoOverlapWhileScrolling(view, "width \(width)")
            if #available(iOS 17.0, *) {
                view.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
                view.updateTraitsIfNeeded()
                view.layoutIfNeeded()
                assertNoOverlapWhileScrolling(view, "width \(width), largest text")
                view.traitOverrides.preferredContentSizeCategory = .extraSmall
                view.updateTraitsIfNeeded()
                view.layoutIfNeeded()
                assertNoOverlapWhileScrolling(view, "width \(width), smallest text")
            }
        }
    }

    /// Scrolls down and back up, so every cell is reused at least once.
    private func assertNoOverlapWhileScrolling(_ view: CYLTagListView, _ message: String,
                                               file: StaticString = #filePath, line: UInt = #line) {
        let collection = view.probe.collectionView
        collection.layoutIfNeeded()
        let end = max(0, collection.contentSize.height - collection.bounds.height)
        XCTAssertGreaterThan(end, 0, "\(message): the list scrolls", file: file, line: line)
        let down = Array(stride(from: 0, through: end, by: 150)) + [end]
        for offset in down + down.reversed() {
            collection.contentOffset.y = offset
            collection.layoutIfNeeded()
            let cells = collection.visibleCells
            for (index, cell) in cells.enumerated() {
                if let path = collection.indexPath(for: cell),
                   let frame = collection.collectionViewLayout.layoutAttributesForItem(at: path)?.frame {
                    XCTAssertEqual(cell.frame.height, frame.height, accuracy: 0.5, "\(message): stale size at \(path)", file: file, line: line)
                    XCTAssertEqual(cell.frame.width, frame.width, accuracy: 0.5, "\(message): stale size at \(path)", file: file, line: line)
                }
                for other in cells.dropFirst(index + 1) {
                    let common = cell.frame.intersection(other.frame)
                    if !common.isNull && common.width > 0.5 && common.height > 0.5 {
                        return XCTFail("\(message): tags overlap at offset \(offset): \(cell.frame) \(other.frame)", file: file, line: line)
                    }
                }
            }
        }
    }

    func testImagesHeaderIconsAndAccessoryViewsComeFromTheHost() {
        let source = CYLMenuFixtures.source(itemCount: 3, sections: 1)
        let icon = UIImage(systemName: "star.fill")
        source.sections[0].items[0].image = icon
        // Same title, so the image alone accounts for the width difference (system digits are proportional).
        source.sections[0].items[1].title = source.sections[0].items[0].title
        source.sections[0].image = icon
        let accessory = UIButton(type: .system)
        accessory.setTitle("行业: IT互联网 ▾", for: .normal)
        source.sections[0].accessoryView = accessory
        let view = showTagList(source, width: 375)
        let tags = view.probe
        tags.layOut()

        let withImage = tags.itemFrame(at: ip(0, 0))?.width ?? 0
        let withoutImage = tags.itemFrame(at: ip(1, 0))?.width ?? 0
        XCTAssertEqual(withImage - withoutImage, view.style.imageSize.width + view.style.imageTitleSpacing, accuracy: 1,
                       "The image accounts for the difference")
        XCTAssertTrue(tags.tagButton(at: ip(0, 0))?.imageView.image === icon)

        let header = tags.header(inSection: 0)
        header?.layoutIfNeeded()
        XCTAssertTrue(accessory.superview === header)
        XCTAssertLessThanOrEqual(accessory.frame.maxX, header?.bounds.width ?? 0)
        XCTAssertLessThanOrEqual(tags.headerTitleFrame(inSection: 0)?.maxX ?? .infinity, accessory.frame.minX)
        XCTAssertTrue(tags.headerIconView(inSection: 0)?.image === icon)
        captureScreen(named: "test-layout-host-images-and-accessory")
    }

    func testStyleAndDynamicTypeChangeItemSize() {
        let source = CYLMenuFixtures.source(itemCount: 40, sections: 1)
        let view = showTagList(source, width: 320)
        let style = CYLMenuStyle()
        style.itemHeight = 40
        style.normalAppearance.cornerRadius = cylAnimatedItemCornerRadiusCapsule
        view.style = style
        view.layoutIfNeeded()
        XCTAssertEqual(view.probe.itemFrame(at: ip(0, 0))?.height ?? 0, 40, accuracy: 0.5)
        style.itemHeight = 10
        XCTAssertEqual(view.style.itemHeight, 40, accuracy: 0.01, "The view keeps its own copy")

        let large = UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge)
        let largeFont = view.style.titleFont(for: .normal, traitCollection: large)
        let base = view.style.normalAppearance.font.pointSize
        XCTAssertGreaterThan(largeFont.pointSize, base)
        XCTAssertLessThanOrEqual(largeFont.pointSize, base * CYLTagMetrics.maximumFontScale + 0.01)
        let fixed = view.style.copy() as! CYLMenuStyle
        fixed.adjustsFontForContentSizeCategory = false
        XCTAssertEqual(fixed.titleFont(for: .normal, traitCollection: large).pointSize, base, accuracy: 0.01)
    }

    func testNarrowWidthsAndLongTitlesStayInside() {
        for width in [240.0, 320.0, 390.0] as [CGFloat] {
            let source = CYLMenuFixtures.source(itemCount: 25, sections: 3)
            source.sections[1].items[0].title = "一个非常非常非常非常非常非常非常非常非常长的标签 🧑‍🍳✨🚀"
            let view = showTagList(source, width: width)
            view.foldStyle = .headerButton
            view.layoutIfNeeded()
            view.assertItemsFit()
            for section in 0..<3 {
                view.setExpanded(true, forSection: section, animated: false)
            }
            view.assertItemsFit()
            XCTAssertEqual(view.contentHeight, view.heightThatFitsWidth(width), accuracy: 1)
            if width == 240 {
                captureScreen(named: "test-layout-narrow-240pt")
            }
        }
    }

    func testGridStyleGivesEqualWidthsAndTruncates() {
        let source = CYLExampleMenuSource(sections: [CYLExampleMenuSection(title: "发现", titles: [
            "短", "一个非常非常非常长的、肯定放不下的发现标题", "番茄工作法", "空气炸锅食谱",
        ])])
        let view = showTagList(source, width: 390)
        view.style = CYLMenuStyle.gridStyle(itemsPerRow: 2)
        view.selectionMode = .none
        view.reloadMenuData()
        view.layoutIfNeeded()
        let tags = view.probe
        tags.layOut()
        let frames = (0..<4).compactMap { tags.itemFrame(at: ip($0, 0)) }
        XCTAssertEqual(frames.count, 4)
        let insets = view.style.sectionInsets
        let expected = floor((390 - insets.left - insets.right - view.style.interitemSpacing) / 2)
        for frame in frames {
            XCTAssertEqual(frame.width, expected, accuracy: 0.5, "Every item the same width")
        }
        XCTAssertEqual(frames[0].minY, frames[1].minY, accuracy: 0.5, "Two per row")
        XCTAssertGreaterThan(frames[2].minY, frames[0].minY)
        XCTAssertEqual(frames[0].minX, insets.left, accuracy: 0.5)
        // The long title is truncated, not wrapped and not wider than its column.
        let long = tags.tagButton(at: ip(1, 0))
        XCTAssertNotNil(long)
        if let long {
            long.layoutIfNeeded()
            let full = long.titleLabel.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: 40)).width
            XCTAssertLessThan(long.titleLabel.frame.width, full)
            XCTAssertEqual(long.titleLabel.lineBreakMode, .byTruncatingTail)
            XCTAssertLessThanOrEqual(long.titleLabel.frame.maxX, expected + 0.5)
        }
        XCTAssertTrue(CYLMenuStyle.gridStyle(itemsPerRow: 2).normalAppearance.backgroundColor == .clear)
        captureScreen(named: "test-layout-grid-two-per-row")
        withExtendedLifetime(source) {}
    }

    func testLeadingContentPutsTheTitleFirstAndKeepsItsTrailingIconVisible() {
        let style = CYLMenuStyle.gridStyle(itemsPerRow: 2)
        XCTAssertEqual(style.contentAlignment, .leading)
        XCTAssertEqual(style.imagePlacement, .trailing, "Title on the left, icon on the right")
        let icon = CYLMenuFixtures.squareImage()
        let size = CGSize(width: 170, height: 32)
        // A short title: at the leading margin, the icon right after it (not centered, not at the far edge).
        let short = CYLMenuFixtures.tagButton(title: "番茄工作法", image: icon, style: style, size: size)
        XCTAssertEqual(short.titleLabel.frame.minX, 0, accuracy: 0.5)
        XCTAssertEqual(short.imageView.frame.minX, short.titleLabel.frame.maxX + style.imageTitleSpacing, accuracy: 1)
        XCTAssertLessThan(short.imageView.frame.maxX, 170 - 20, "The icon follows the title")
        // A long title: truncated so that the icon after it stays inside the tag.
        let long = CYLMenuFixtures.tagButton(title: "一个非常非常非常长的、肯定放不下的发现标题", image: icon, style: style, size: size)
        let full = long.titleLabel.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: 40)).width
        XCTAssertLessThan(long.titleLabel.frame.width, full, "Truncated with an ellipsis")
        XCTAssertLessThanOrEqual(long.imageView.frame.maxX, 170 + 0.5, "The icon stays visible")
        XCTAssertGreaterThan(long.imageView.frame.minX, long.titleLabel.frame.maxX)
        // A title alone: no empty icon slot before it.
        let alone = CYLMenuFixtures.tagButton(title: "自制酸奶", image: nil, style: style, size: size)
        XCTAssertEqual(alone.titleLabel.frame.minX, 0, accuracy: 0.5)
        // The default stays centered.
        XCTAssertEqual(CYLMenuStyle().contentAlignment, .center)
    }

    // MARK: Three lines, the fold control's states, accessibility sizes

    func testATitleLimitedToThreeLinesShowsThreeLinesInANarrowList() {
        let title = String(repeating: "wrapping words ", count: 30)
        let source = CYLExampleMenuSource(sections: [CYLExampleMenuSection(title: "", titles: [title, "短"])])
        let view = showTagList(source, width: 200)
        let style = CYLMenuStyle()
        style.sectionStyle = .plain
        style.titleMaxLines = 3
        view.style = style
        view.showsSectionHeaders = false
        view.reloadMenuData()
        view.layoutIfNeeded()
        view.probe.layOut()
        guard let button = view.probe.tagButton(at: ip(0, 0)) else { return XCTFail("no tag") }
        button.layoutIfNeeded()
        XCTAssertEqual(button.titleLabel.numberOfLines, 3)
        let line = button.titleLabel.font.lineHeight
        let lines = (button.titleLabel.bounds.height / line).rounded()
        XCTAssertEqual(lines, 3, "The tag is tall enough for three lines, not two (label \(button.titleLabel.bounds.height) pt, line \(line) pt)")
        // The text needs more than three lines, so the third is the last one drawn, truncated.
        let needed = (title as NSString).boundingRect(with: CGSize(width: button.titleLabel.bounds.width, height: .greatestFiniteMagnitude),
                                                      options: .usesLineFragmentOrigin, attributes: [.font: button.titleLabel.font],
                                                      context: nil).height
        XCTAssertGreaterThan(needed, 3 * line)
        let fits = button.titleLabel.sizeThatFits(CGSize(width: button.titleLabel.bounds.width, height: .greatestFiniteMagnitude))
        XCTAssertEqual(fits.height, button.titleLabel.bounds.height, accuracy: 1.5, "The label frame is the three lines it needs")
        XCTAssertGreaterThanOrEqual(view.probe.itemFrame(at: ip(0, 0))?.height ?? 0, 3 * line)
        withExtendedLifetime(source) {}
    }

    // MARK: Blank tags

    func testBlankTagsKeepTheirIndexAndTakeNoRoom() {
        let shown = (0..<12).map { "标签\($0)" }
        // Blank tags first, in the middle, side by side and last, and a section of blank tags only.
        var titles = shown
        for index in [12, 7, 7, 4, 0] {
            titles.insert("", at: index)
        }
        for alignment in [CYLTagRowAlignment.leading, .center, .trailing] {
            let plainSource = CYLExampleMenuSource(sections: [CYLExampleMenuSection(title: "组", titles: shown)])
            let source = CYLExampleMenuSource(sections: [CYLExampleMenuSection(title: "组", titles: titles),
                                                         CYLExampleMenuSection(title: "空", titles: ["", ""])])
            let plain = showTagList(plainSource, width: 260)
            let plainWindow = hostWindow
            let view = showTagList(source, width: 260)
            for list in [plain, view] {
                let style = CYLMenuStyle()
                style.rowAlignment = alignment
                list.style = style
                list.reloadMenuData()
                list.layoutIfNeeded()
                list.probe.layOut()
            }
            XCTAssertEqual(view.numberOfVisibleItems(inSection: 0), titles.count, "Every tag keeps its index")
            XCTAssertEqual(view.numberOfRows(inSection: 0), plain.numberOfRows(inSection: 0))
            XCTAssertEqual(view.numberOfRows(inSection: 1), 0)
            var next = 0
            for (item, title) in titles.enumerated() {
                let frame = view.probe.itemFrame(at: ip(item, 0))
                if title.isEmpty {
                    XCTAssertEqual(frame?.width ?? 0, 0, "item \(item)")
                } else {
                    XCTAssertEqual(frame, plain.probe.itemFrame(at: ip(next, 0)), "item \(item)")
                    next += 1
                }
            }
            withExtendedLifetime((plainSource, source, plainWindow)) {}
        }
    }

    func testABlankTagWithABackgroundImageIsKeptAndADeletableOneIsNot() {
        let painted = CYLTag(title: "")
        let style = CYLMenuStyle()
        style.normalAppearance.backgroundImage = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10)).image {
            $0.fill(CGRect(x: 0, y: 0, width: 10, height: 10))
        }
        painted.style = style
        let deletable = CYLTag(title: "")
        deletable.isDeletable = true
        let view = CYLTagListView(frame: .zero)
        show(view, size: CGSize(width: 300, height: 700))
        view.addTags([CYLTag(title: "甲"), painted, deletable])
        view.reloadMenuData()
        view.layoutIfNeeded()
        view.probe.layOut()
        XCTAssertGreaterThan(view.probe.itemFrame(at: ip(1, 0))?.width ?? 0, 0, "A background image is something to show")
        XCTAssertEqual(view.probe.itemFrame(at: ip(2, 0))?.width ?? 0, 0, "A delete button is not")
    }

    func testASubtitleOrATrailingAccessoryDoesNotShowABlankTag() {
        let accessory = CYLMenuStyle()
        accessory.showsSubtitle = true
        accessory.trailingAccessoryImage = UIImage(systemName: "chevron.right")
        let subtitled = CYLTag(title: "")
        subtitled.subtitle = "Second line"
        subtitled.style = accessory
        let chevron = CYLTag(title: "")
        chevron.style = accessory
        let view = CYLTagListView(frame: .zero)
        show(view, size: CGSize(width: 300, height: 700))
        view.addTags([CYLTag(title: "甲"), subtitled, chevron])
        view.reloadMenuData()
        view.layoutIfNeeded()
        view.probe.layOut()
        XCTAssertGreaterThan(view.probe.itemFrame(at: ip(0, 0))?.width ?? 0, 0)
        XCTAssertEqual([1, 2].map { view.probe.itemFrame(at: ip($0, 0))?.width ?? 0 }, [0, 0])
    }

    func testADeletableBlankTagShowsOnlyInEditMode() {
        let deletable = CYLTag(title: "")
        deletable.isDeletable = true
        // No delete button on a disabled tag, so it cannot be deleted.
        let disabled = CYLTag(title: "")
        disabled.isDeletable = true
        disabled.isEnabled = false
        let view = CYLTagListView(frame: .zero)
        show(view, size: CGSize(width: 300, height: 700))
        view.addTags([CYLTag(title: "甲"), deletable, CYLTag(title: ""), disabled])
        view.reloadMenuData()
        func widths() -> [CGFloat] {
            view.layoutIfNeeded()
            view.probe.layOut()
            return [1, 2, 3].map { view.probe.itemFrame(at: ip($0, 0))?.width ?? 0 }
        }
        XCTAssertEqual(widths(), [0, 0, 0], "Normal mode hides it")
        view.setEditing(true, animated: false)
        XCTAssertGreaterThan(widths()[0], 0, "Edit mode shows it, to delete it")
        XCTAssertEqual(widths()[1], 0, "A blank tag that is not deletable stays hidden")
        XCTAssertEqual(widths()[2], 0, "A disabled one has no delete button")
        view.setEditing(false, animated: false)
        XCTAssertEqual(widths(), [0, 0, 0])
    }

    func testBlankTagsDoNotChangeTheInlineFoldOrTheSectionCard() {
        let shown = (0..<30).map { "标签\($0)" }
        var titles = shown
        for index in [20, 5, 5, 3, 0] {
            titles.insert("", at: index)
        }
        for sectionStyle in [CYLSectionStyle.insetGrouped, .plain] {
            let plainSource = CYLExampleMenuSource(sections: [CYLExampleMenuSection(title: "组", titles: shown)])
            let source = CYLExampleMenuSource(sections: [CYLExampleMenuSection(title: "组", titles: titles)])
            let plain = showTagList(plainSource, width: 300)
            let plainWindow = hostWindow
            let view = showTagList(source, width: 300)
            for list in [plain, view] {
                let style = CYLMenuStyle()
                style.sectionStyle = sectionStyle
                list.style = style
                list.foldControl = CYLMenuFoldControl(position: .tail)
                list.reloadMenuData()
                list.layoutIfNeeded()
                list.probe.layOut()
            }
            func shownFrames(_ list: CYLTagListView) -> [CGRect] {
                (0..<list.probe.numberOfItems(inSection: 0))
                    .compactMap { list.probe.itemFrame(at: ip($0, 0)) }
                    .filter { $0.width > 0 }
            }
            XCTAssertEqual(view.numberOfRows(inSection: 0), plain.numberOfRows(inSection: 0))
            XCTAssertEqual(view.heightThatFitsWidth(300), plain.heightThatFitsWidth(300))
            XCTAssertEqual(view.probe.collectionView.contentSize, plain.probe.collectionView.contentSize)
            XCTAssertEqual(shownFrames(view), shownFrames(plain))
            withExtendedLifetime((plainSource, source, plainWindow)) {}
        }
    }

    func testTheFoldControlWithTitleAndIconShowsLessWhenExpanded() {
        // Merge: `.iconAndTitle` keeps only the icon when expanded (the titleAndIcon line); the always-title content is
        // `.titleAndIcon` (the section line's assertion).
        let control = CYLMenuFoldControl(position: .footer, content: .titleAndIcon)
        let button = CYLTagFoldButton(frame: CGRect(x: 0, y: 0, width: 120, height: 40))
        button.applyFoldControl(control, color: .label, expanded: false, animated: false)
        XCTAssertEqual(button.titleLabel.text, control.title)
        button.applyFoldControl(control, color: .label, expanded: true, animated: false)
        button.layoutIfNeeded()
        XCTAssertEqual(button.titleLabel.text, control.collapseTitle, "Expanded: the collapse title (Less)")
        XCTAssertNotNil(button.imageView.image, "and the icon")
        XCTAssertFalse(button.titleLabel.frame.isEmpty)
        XCTAssertFalse(button.imageView.transform.isIdentity, "turned")
        let iconOnly = CYLTagFoldButton(frame: button.frame)
        iconOnly.applyFoldControl(CYLMenuFoldControl(position: .footer, content: .icon), color: .label, expanded: true, animated: false)
        XCTAssertTrue(iconOnly.titleLabel.text?.isEmpty ?? true)
    }

    func testTheFoldControlTitleStopsGrowingAtTheAccessibilityCap() {
        // The uncapped control (the footer's) scales up to `maximumUncappedContentSizeCategory`; the size-capped ones (the
        // header controls, `.titleAndIcon`) stop at `maximumContentSizeCategory` (`.large`, see CYLTitleAndIconFoldControlTests).
        let control = CYLMenuFoldControl(position: .footer, content: .iconAndTitle)
        func size(_ category: UIContentSizeCategory) -> CGSize {
            CYLTagFoldButton.size(for: control, expanded: false,
                                  traitCollection: UITraitCollection(preferredContentSizeCategory: category))
        }
        let large = size(.large), capped = size(CYLTagFoldButton.maximumUncappedContentSizeCategory)
        XCTAssertGreaterThan(capped.width, large.width, "It still grows up to the cap")
        XCTAssertEqual(size(.accessibilityExtraExtraExtraLarge).width, capped.width, accuracy: 0.5, "and not past it")
        XCTAssertEqual(size(.accessibilityExtraExtraExtraLarge).height, capped.height, accuracy: 0.5)
    }

    func testEveryRowIsAsTallAsItsTallestTagAndMaxItemHeightLimitsIt() {
        // A tag of its own, taller style (a custom tag or icon height). A wrapping title (`titleWraps`) is as wide as the
        // content, so it never shares a row: the tall style is what makes row-mates differ.
        let view = CYLTagListView(frame: .zero)
        view.addTags((0..<12).map { CYLTag(title: "Tag \(String(format: "%02d", $0))") })
        let tall = CYLMenuStyle()
        tall.itemHeight = 80
        view.tags[1].style = tall
        show(view, size: CGSize(width: 240, height: 700))
        view.layoutIfNeeded()
        let tags = view.probe
        tags.layOut()
        XCTAssertEqual(view.maxItemHeight, CGFloat.greatestFiniteMagnitude, "No limit by default")

        func rowHeights() -> [CGFloat: Set<CGFloat>] {
            var heights: [CGFloat: Set<CGFloat>] = [:]
            for item in 0..<12 {
                if let frame = tags.itemFrame(at: ip(item, 0)) {
                    heights[frame.minY, default: []].insert(frame.height)
                }
            }
            return heights
        }
        XCTAssertTrue(rowHeights().values.allSatisfy { $0.count == 1 }, "Tags of a row share one height")
        let tallest = tags.itemFrame(at: ip(1, 0))?.height ?? 0
        XCTAssertGreaterThanOrEqual(tallest, 80, "The own style makes its tag taller")
        XCTAssertEqual(tags.itemFrame(at: ip(0, 0))?.height ?? 0, tallest, accuracy: 0.5,
                       "A short tag beside it is stretched")

        view.maxItemHeight = view.style.itemHeight
        view.layoutIfNeeded()
        tags.layOut()
        XCTAssertTrue(rowHeights().values.allSatisfy { $0 == [view.style.itemHeight] }, "Limited to maxItemHeight")
    }

    /// A host may cover the list's bottom with something UIKit does not know about (Flutter's tab bar over the native
    /// view): the list keeps its full height, and its last row scrolls above the covered part.
    func testBottomOverlayInsetKeepsTheLastRowReachable() throws {
        let source = CYLMenuFixtures.source(itemCount: 60, sections: 3)
        let view = showTagList(source, width: 320)
        view.layoutIfNeeded()
        let list = try XCTUnwrap(view.subviews.compactMap { $0 as? UICollectionView }.first)
        let safeArea = list.adjustedContentInset.bottom - list.contentInset.bottom
        let plain = (frame: list.frame, inset: list.adjustedContentInset.bottom, height: view.contentHeight)

        view.bottomOverlayInset = 83
        view.layoutIfNeeded()
        XCTAssertEqual(list.frame, plain.frame, "The list keeps its size")
        XCTAssertEqual(list.adjustedContentInset.bottom, max(83, safeArea), accuracy: 0.5, "Not added to the safe area twice")
        XCTAssertEqual(list.verticalScrollIndicatorInsets.bottom, list.contentInset.bottom, accuracy: 0.5)
        XCTAssertEqual(view.contentHeight, plain.height, accuracy: 0.5, "The covered part is not content")

        view.isScrollEnabled = false
        XCTAssertEqual(list.contentInset.bottom, 0, accuracy: 0.5, "An embedded list is laid out by its host")
        view.isScrollEnabled = true
        XCTAssertEqual(list.adjustedContentInset.bottom, max(83, safeArea), accuracy: 0.5)

        view.bottomOverlayInset = 0
        XCTAssertEqual(list.adjustedContentInset.bottom, plain.inset, accuracy: 0.5)
    }
}
