//
//  CYLTagItemInspecting.swift
//  CYLMenuExampleTests
//
//  A tag list built from a configuration, and what one of its tags shows: the subtitle line and the trailing accessory.
//

import XCTest
import UIKit
import CollectionViewClassifyMenu
@testable import CYLMenuExample

/**
 * Helpers of the tests of an item's subtitle and trailing accessory.
 */
protocol CYLTagItemInspecting: CYLWindowHosting {}

extension CYLTagItemInspecting {

    /**
     * A list of one section of `items` (strings, or dictionaries of `CYLTagItemKey` keys) drawn with `style`, `width`
     * points wide, loaded and laid out.
     */
    func showItems(_ items: [Any], style: CYLMenuStyle, width: CGFloat = 320, rightToLeft: Bool = false,
                   category: UIContentSizeCategory? = nil, appearance: UIUserInterfaceStyle = .unspecified,
                   configuration extra: [String: Any] = [:]) -> CYLTagListView {
        var configuration: [String: Any] = [
            CYLTagListKey.style: style,
            CYLTagListKey.sections: [[CYLTagSectionKey.title: "A", CYLTagSectionKey.items: items]],
        ]
        configuration.merge(extra) { _, new in new }
        let view = CYLTagListView(configuration: configuration)
        // `traitOverrides` needs iOS 17: a test that passes a category skips below it.
        if #available(iOS 17.0, *), let category {
            view.traitOverrides.preferredContentSizeCategory = category
        }
        view.overrideUserInterfaceStyle = appearance
        if rightToLeft {
            view.semanticContentAttribute = .forceRightToLeft
            view.probe.collectionView.semanticContentAttribute = .forceRightToLeft
        }
        show(view, size: CGSize(width: width, height: 700))
        view.reloadMenuData()
        view.layoutIfNeeded()
        view.probe.layOut()
        view.probe.collectionView.visibleCells.forEach { $0.layoutIfNeeded() }
        return view
    }

    /**
     * The cell of item `item` of the first section.
     */
    func itemCell(_ view: CYLTagListView, _ item: Int,
                  file: StaticString = #filePath, line: UInt = #line) throws -> CYLTagListCell {
        let cell = try XCTUnwrap(view.probe.cell(at: ip(item, 0)) as? CYLTagListCell, "item \(item)", file: file, line: line)
        cell.layoutIfNeeded()
        cell.button.layoutIfNeeded()
        return cell
    }

    func itemHeight(_ view: CYLTagListView, _ item: Int) -> CGFloat {
        view.probe.itemFrame(at: ip(item, 0))?.height ?? 0
    }

    /**
     * The shown label of a tag with this text, or nil.
     */
    func label(_ text: String, in cell: CYLTagListCell) -> UILabel? {
        shownViews(in: cell.button).compactMap { $0 as? UILabel }.first { $0.text == text }
    }

    /**
     * The shown image view of a tag with this image, or nil.
     */
    func imageView(of image: UIImage, in cell: CYLTagListCell) -> UIImageView? {
        shownViews(in: cell.button).compactMap { $0 as? UIImageView }.first { $0.image === image }
    }

    /**
     * The frame of `view` in the tag's coordinates.
     */
    func frame(of view: UIView, in cell: CYLTagListCell) -> CGRect {
        view.convert(view.bounds, to: cell.button)
    }

    private func shownViews(in view: UIView) -> [UIView] {
        view.subviews.filter { !$0.isHidden && !$0.bounds.isEmpty }.flatMap { [$0] + shownViews(in: $0) }
    }
}
