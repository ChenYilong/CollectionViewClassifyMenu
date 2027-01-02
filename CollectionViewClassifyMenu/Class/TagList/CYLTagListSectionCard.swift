//
//  CYLTagListSectionCard.swift
//  CollectionViewClassifyMenu
//
//  The section card of `CYLSectionStyle.insetGrouped`: a decoration view behind the section's tags, placed by the list's
//  layout from the tags' own frames (docs/tag-section-style.md).
//

import UIKit
// CYLAnimatedItemView draws the Liquid Glass (the module choice of CYLTagButton.swift, since Swift Package Manager does not see another
// file's imports).
#if canImport(CYLAnimatedItemViews)
import CYLAnimatedItem
import CYLAnimatedItemViews
#elseif canImport(CYLAnimatedItem)
import CYLAnimatedItem
#else
import CYLTabBarController
#endif

/**
 * What the layout needs to draw one section's card.
 */
struct CYLTagListCardSpec {

    /**
     * The section column: its x and width in the layout's coordinates (y and height are 0).
     */
    let column: CGRect

    /**
     * The padding between the card and the tags, top and bottom (left and right are inside `column`).
     */
    let padding: UIEdgeInsets
    /**
     * The flat card's color, as drawn where the glass is not.
     */
    let color: UIColor
    /**
     * The glass tint: `sectionBackgroundColor` when the app set it, else `nil` (the item's default glass tint `CYLAnimatedItemView.defaultGlassTint` applies, as for a tag).
     */
    let glassTint: UIColor?
    /**
     * Whether the card is Liquid Glass (`sectionBackgroundStyle`); flat where the system draws none.
     */
    let usesGlass: Bool
    let cornerRadius: CGFloat
}

/**
 * Layout attributes of a card: its color and corner radius travel with the frame.
 */
final class CYLTagListCardAttributes: UICollectionViewLayoutAttributes {

    var color: UIColor?
    var glassTint: UIColor?
    var usesGlass = false
    var cornerRadius: CGFloat = 0

    override func copy(with zone: NSZone? = nil) -> Any {
        let copy = super.copy(with: zone)
        if let card = copy as? CYLTagListCardAttributes {
            card.color = color
            card.glassTint = glassTint
            card.usesGlass = usesGlass
            card.cornerRadius = cornerRadius
        }
        return copy
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? CYLTagListCardAttributes else {
            return false
        }
        return super.isEqual(other) && other.color == color && other.glassTint == glassTint && other.usesGlass == usesGlass
            && other.cornerRadius == cornerRadius
    }
}

/**
 * A section card. Its colors are dynamic colors, resolved with this view's own traits, so a mode change updates a shown card. A glass
 * card is the library's Liquid Glass (a `CYLAnimatedItemView` with `itemBackgroundStyle = .liquidGlass`, as the glass tags are) with the
 * card's corner radius; where the system draws no glass the card is flat.
 */
final class CYLTagListCardView: UICollectionReusableView {

    /**
     * The glass behind the card's content, hidden while the card is flat.
     */
    @objc let glassHost = CYLAnimatedItemView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        isAccessibilityElement = false
        layer.cornerCurve = .continuous
        glassHost.isHidden = true
        glassHost.isUserInteractionEnabled = false
        glassHost.isAccessibilityElement = false
        glassHost.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        glassHost.frame = bounds
        addSubview(glassHost)
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        // The glass resolves its tint with its own traits when it lays out.
        glassHost.setNeedsLayout()
    }

    override func apply(_ layoutAttributes: UICollectionViewLayoutAttributes) {
        super.apply(layoutAttributes)
        guard let card = layoutAttributes as? CYLTagListCardAttributes else {
            return
        }
        layer.cornerRadius = card.cornerRadius
        // One glass style for the board and the tag capsule, lit edge included: an unset tint (nil) takes the tags' low-alpha default tint.
        glassHost.isHidden = !card.usesGlass
        if card.usesGlass {
            glassHost.itemBackgroundStyle = .liquidGlass
            // Unset: nil, the item's default tint (the same as a tag's, CYLAnimatedItemView.defaultGlassTint); explicit: as set.
            glassHost.itemBackgroundColor = card.glassTint
            glassHost.itemGlassTintAlpha = nil
            glassHost.itemCornerRadius = card.cornerRadius
            glassHost.frame = bounds
            glassHost.layoutIfNeeded()
        }
        // Flat where the glass is not drawn.
        let drawsGlass = card.usesGlass && glassHost.drawsLiquidGlass
        glassHost.isHidden = !drawsGlass
        backgroundColor = drawsGlass ? nil : card.color
    }
}

/**
 * The left-aligned tag layout, plus one card per section behind its items.
 */
final class CYLTagListLayout: CYLCollectionViewLeftAlignedLayout {

    static let cardKind = "CYLTagListSectionCard"

    /// How far above and below a queried rect (at least) sections are looked for.
    private static let cardSearchMargin: CGFloat = 500

    /**
     * The card of a section; `nil`: none (a plain list).
     */
    var cardProvider: ((Int) -> CYLTagListCardSpec?)?

    /**
     * The width to take off the trailing side of a section's item frames (`CYLTagListView.blankItemPadding`).
     */
    var trailingPaddingProvider: ((Int) -> CGFloat)?

    override init() {
        super.init()
        register(CYLTagListCardView.self, forDecorationViewOfKind: Self.cardKind)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        register(CYLTagListCardView.self, forDecorationViewOfKind: Self.cardKind)
    }

    override func layoutAttributesForItem(at indexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        let attributes = super.layoutAttributesForItem(at: indexPath)
        if let attributes, let padding = trailingPaddingProvider?(indexPath.section), padding > 0 {
            // `attributes` is the superclass's copy. A blank tag (width 0) is not drawn or read out.
            attributes.isHidden = attributes.frame.width == 0
            attributes.frame.size.width = max(0, attributes.frame.width - padding)
        }
        return attributes
    }

    override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        guard cardProvider != nil else {
            return super.layoutAttributesForElements(in: rect)
        }
        // Only the sections with a tag or a header near `rect` can have a card in it: building the card of every section made
        // each query cost the whole list. The margin reaches a row or a header from any gap or card padding inside a section.
        // The full width too, as a narrow rect can cross a card beside the last, short row of its section.
        let margin = max(rect.height, Self.cardSearchMargin)
        var search = rect.insetBy(dx: 0, dy: -margin)
        search.origin.x = 0
        search.size.width = max(collectionView?.bounds.width ?? 0, collectionViewContentSize.width)
        guard let nearby = super.layoutAttributesForElements(in: search) else {
            return nil
        }
        var result = nearby.filter { $0.frame.intersects(rect) }
        for section in Set(nearby.map(\.indexPath.section)).sorted() {
            if let card = cardAttributes(forSection: section), card.frame.intersects(rect) {
                result.append(card)
            }
        }
        return result
    }

    override func layoutAttributesForDecorationView(ofKind elementKind: String,
                                                    at indexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        elementKind == Self.cardKind ? cardAttributes(forSection: indexPath.section) : nil
    }

    /**
     * The card spans the column; vertically it runs from the first row's top to the last row's bottom of the tags, widened
     * by the padding. A section without shown items has no card.
     */
    private func cardAttributes(forSection section: Int) -> CYLTagListCardAttributes? {
        guard let spec = cardProvider?(section), let collectionView else {
            return nil
        }
        var top = CGFloat.greatestFiniteMagnitude
        var bottom = -CGFloat.greatestFiniteMagnitude
        for item in 0..<collectionView.numberOfItems(inSection: section) {
            guard let frame = layoutAttributesForItem(at: IndexPath(item: item, section: section))?.frame, frame.width > 0 else {
                continue
            }
            top = min(top, frame.minY)
            bottom = max(bottom, frame.maxY)
        }
        guard top <= bottom else {
            return nil
        }
        let attributes = CYLTagListCardAttributes(forDecorationViewOfKind: Self.cardKind,
                                                  with: IndexPath(item: 0, section: section))
        attributes.frame = CGRect(x: spec.column.minX, y: top - spec.padding.top, width: spec.column.width,
                                  height: bottom - top + spec.padding.top + spec.padding.bottom)
        attributes.zIndex = -1
        attributes.color = spec.color
        attributes.glassTint = spec.glassTint
        attributes.usesGlass = spec.usesGlass
        attributes.cornerRadius = spec.cornerRadius
        return attributes
    }
}
