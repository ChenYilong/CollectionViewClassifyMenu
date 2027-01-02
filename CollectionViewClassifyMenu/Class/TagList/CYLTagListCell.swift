//
//  CYLTagListCell.swift
//  CollectionViewClassifyMenu
//
//  The cell of CYLTagListView: it hosts one CYLTagButton (the tag view) and is the accessibility element.
//  Translated from Objective-C to Swift (2026, docs/Swift-Migration.md).
//

import UIKit
#if canImport(CYLBadge)
import CYLBadge
#endif

/// Names a tag for its icon's saved frame: not the index path alone, which a removed or moved tag passes to another.
struct CYLTagFrameKey: Hashable {
    let section: Int
    let title: String
    let animationURL: URL
}

/**
 * The cell of `CYLTagListView`: one `CYLTagButton` (the tag view); the cell is the accessibility element, a button
 * whose label is the tag's title.
 */
open class CYLTagListCell: UICollectionViewCell {

    private static let rippleLayerName = "CYLTagRipple"

    /**
     * The tag view. The collection view handles taps, so it ignores touches.
     */
    @objc public let button = CYLTagButton(frame: .zero)

    /// The tag the list bound this cell to, for the frame its icon keeps across cell reuse.
    var cylFrameKey: CYLTagFrameKey?

    /**
     * The list's style object last applied, so that a style is copied into the button only when it changes.
     */
    open weak var appliedStyle: CYLMenuStyle?

    /**
     * Shows the delete indicator ("×") and makes it tappable; also adds a VoiceOver "Delete" action. False by default.
     */
    open var isDeletable = false {
        didSet {
            button.showsDeleteIndicator = isDeletable
            deleteControl.isHidden = !isDeletable
            updateAccessibilityActions()
            setNeedsLayout()
        }
    }

    /**
     * Called when the delete indicator is tapped (or the VoiceOver action is used).
     */
    open var deleteHandler: (() -> Void)?

    /**
     * Shows the rename indicator (a pencil before the cross, `CYLTagButton.showsRenameIndicator`) and makes it
     * tappable; also adds a VoiceOver "Edit" action. Needs `isDeletable`. False by default.
     */
    open var isRenamable = false {
        didSet {
            button.showsRenameIndicator = isRenamable
            renameControl.isHidden = !isRenamable
            titleControl.isHidden = !(renamesOnTitleTap && isRenamable)
            updateAccessibilityActions()
            setNeedsLayout()
        }
    }

    /**
     * Called when the rename indicator is tapped (or the VoiceOver action is used), and on a title tap while
     * `renamesOnTitleTap`.
     */
    open var renameHandler: (() -> Void)?

    /**
     * A tap on the title (outside the editing icons) renames too, as the pencil does. Needs `isRenamable`. False by
     * default.
     */
    open var renamesOnTitleTap = false {
        didSet {
            titleControl.isHidden = !(renamesOnTitleTap && isRenamable)
            setNeedsLayout()
        }
    }

    /**
     * Custom actions after 删除 (the list's long-press and 前移 / 后移 actions); reset on reuse.
     */
    open var additionalAccessibilityActions: [UIAccessibilityCustomAction] = [] {
        didSet {
            updateAccessibilityActions()
        }
    }

    private let deleteControl = UIControl()
    private let renameControl = UIControl()
    private let titleControl = UIControl()

    // MARK: - Initializers

    public override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        button.frame = contentView.bounds
        button.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        button.isUserInteractionEnabled = false
        contentView.addSubview(button)
        deleteControl.isHidden = true
        deleteControl.accessibilityIdentifier = CYLTagListAccessibilityIdentifier.deleteButton
        deleteControl.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)
        contentView.addSubview(deleteControl)
        renameControl.isHidden = true
        renameControl.accessibilityIdentifier = CYLTagListAccessibilityIdentifier.renameButton
        renameControl.addTarget(self, action: #selector(renameTapped), for: .touchUpInside)
        contentView.addSubview(renameControl)
        // Under the icons' controls: the title's area, for renaming by a tap on the name.
        titleControl.isHidden = true
        titleControl.isAccessibilityElement = false
        titleControl.accessibilityIdentifier = CYLTagListAccessibilityIdentifier.renameTitle
        titleControl.addTarget(self, action: #selector(renameTapped), for: .touchUpInside)
        contentView.insertSubview(titleControl, belowSubview: deleteControl)
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    // MARK: - API

    /**
     * Plays `CYLMenuStyle`'s touch ripple (`rippleColor`) from `point`, in the tag's coordinates; a touch plays it
     * too.
     */
    open func showRipple(at point: CGPoint) {
        let style = button.style
        guard let rippleColor = style.rippleColor, !UIAccessibility.isReduceMotionEnabled else {
            return
        }
        // AndroidTagView's ripple: a circle from the touch point to the farthest corner, fading out.
        let bounds = button.bounds
        let dx = max(point.x, bounds.width - point.x)
        let dy = max(point.y, bounds.height - point.y)
        let radius = (dx * dx + dy * dy).squareRoot()
        let ripple = CAShapeLayer()
        ripple.name = Self.rippleLayerName
        ripple.frame = CGRect(x: point.x - radius, y: point.y - radius, width: 2 * radius, height: 2 * radius)
        ripple.path = UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: 2 * radius, height: 2 * radius)).cgPath
        ripple.fillColor = rippleColor.cgColor
        ripple.opacity = 0
        button.layer.addSublayer(ripple)
        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 0.05
        scale.toValue = 1
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = min(1, max(0, style.rippleAlpha))
        fade.toValue = 0
        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.duration = style.rippleDuration > 0 ? style.rippleDuration : 1
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        CATransaction.begin()
        CATransaction.setCompletionBlock {
            ripple.removeFromSuperlayer()
        }
        ripple.add(group, forKey: "ripple")
        CATransaction.commit()
    }

    /// What the icon itself adds to the cell's value.
    fileprivate var iconAccessibilityValue: String?

    /**
     * Shows a tag: its title (also its accessibility label; an icon-only tag's is its icon's), icons, look and state. An
     * icon's `accessibilityLabel`, when the app gives it one (such as a "hot" icon), is read by VoiceOver as the tag's
     * value; an SF Symbol's automatic label is not (it names the glyph, in the device's language).
     */
    open func configure(title: String, image: UIImage?, selectedImage: UIImage?, animationURL: URL?,
                        style: CYLMenuStyle, isSelected: Bool, isEnabled: Bool) {
        if appliedStyle !== style {
            button.style = style
            appliedStyle = style
        }
        button.animationURL = animationURL
        // The same style object skips the style setter, but the host's `tagItemAnimationViewContentMode()` may answer
        // differently now (a reload after a host subclass changed its mode): remake the icon then. No icon, or the same
        // mode: nothing happens. A cell bound off-window (prefetch) cannot reach its host yet; it checks when it joins one
        // (`CYLTagButton.didMoveToWindow`), so the icon is not made twice.
        if button.window != nil {
            button.cylUpdateAnimationContentModeIfNeeded()
        }
        button.title = title
        button.image = image
        button.selectedImage = selectedImage
        button.isEnabled = isEnabled
        button.isSelected = isSelected
        // An icon-only tag is read by its icon's label.
        // A space (a word picker cell) is read as "Space", not as silence.
        let blank = !title.isEmpty && title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        accessibilityLabel = title.isEmpty ? image?.accessibilityLabel
            : (blank ? CYLMenuLocalizedString("CYLMenuSpaceCharacter") : title)
        // An icon with a meaning of its own (such as a "hot" icon, whose label the app sets) is read as the value. An SF
        // Symbol's automatic label only names the glyph ("house" beside "Home"), in the device's language rather than
        // the app's (CYLMenuResources.preferredLanguage), so a symbol on a titled tag adds no value.
        iconAccessibilityValue = title.isEmpty || image?.isSymbolImage == true ? nil : image?.accessibilityLabel
        accessibilityValue = iconAccessibilityValue
        accessibilityIdentifier = CYLTagListAccessibilityIdentifier.item
        accessibilityHint = nil
        var traits: UIAccessibilityTraits = .button
        if isSelected {
            traits.insert(.selected)
        }
        if !isEnabled {
            traits.insert(.notEnabled)
        }
        accessibilityTraits = traits
    }

    // MARK: - Overrides

    open override var isHighlighted: Bool {
        didSet {
            // Pressed: CYLMenuStyle.highlightedBackgroundColor.
            button.isHighlighted = isHighlighted
        }
    }

    open override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        if let touch = touches.first {
            showRipple(at: touch.location(in: button))
        }
    }

    open override func layoutSubviews() {
        super.layoutSubviews()
        button.layoutIfNeeded()
        deleteControl.frame = isDeletable ? button.convert(button.deleteIndicatorHitFrame, to: contentView) : .zero
        renameControl.frame = isRenamable ? button.convert(button.renameIndicatorHitFrame, to: contentView) : .zero
        // The title's frame, kept clear of the icons' tap areas.
        var title = button.convert(button.titleLabel.frame, to: contentView)
        if isRenamable, renamesOnTitleTap {
            let icons = renameControl.frame.union(deleteControl.frame)
            if title.maxX > icons.minX && title.minX < icons.minX {
                title.size.width = icons.minX - title.minX
            }
            titleControl.frame = title.insetBy(dx: 0, dy: -4)
        } else {
            titleControl.frame = .zero
        }
    }

    open override func prepareForReuse() {
        super.prepareForReuse()
        // A reused cell shows another tag: `playsAnimationsOnDisplay` plays its icon when it appears, as before.
        button.cylAnimationRunning = false
        deleteHandler = nil
        renameHandler = nil
        additionalAccessibilityActions = []
        renamesOnTitleTap = false
        isRenamable = false
        isDeletable = false
    }

    // MARK: - Private

    private func updateAccessibilityActions() {
        var actions: [UIAccessibilityCustomAction] = []
        if isRenamable {
            actions.append(UIAccessibilityCustomAction(name: CYLMenuLocalizedString("CYLMenuRenameTag")) { [weak self] _ in
                self?.renameHandler?()
                return true
            })
        }
        if isDeletable {
            actions.append(UIAccessibilityCustomAction(name: CYLMenuLocalizedString("CYLMenuDeleteTag")) { [weak self] _ in
                self?.deleteHandler?()
                return true
            })
        }
        actions.append(contentsOf: additionalAccessibilityActions)
        accessibilityCustomActions = actions.isEmpty ? nil : actions
    }

    @objc private func deleteTapped() {
        deleteHandler?()
    }

    @objc private func renameTapped() {
        renameHandler?()
    }
}

extension CYLTagListCell {

    /**
     * Reads the tag's badge as part of the cell's value, after the icon's own label: `label` when the data source gives one, otherwise
     * CYLBadge's localized description. Call it after the button's `badgeValue` is set.
     */
    func describeBadge(_ label: String?) {
        let badge = button.badgeValue == nil ? nil : ((label?.isEmpty == false ? label : nil) ?? button.accessibilityValue)
        let parts = [iconAccessibilityValue, badge].compactMap { $0 }.filter { !$0.isEmpty }
        accessibilityValue = parts.isEmpty ? nil : parts.joined(separator: ", ")
    }
}

#if canImport(CYLBadge)
/// The cell describes its tag's badge itself (`describeBadge`), so CYLBadge writes no second description to it.
extension CYLTagListCell: CYLBadgeHosting {

    /**
     * The view the tag's badge is drawn on.
     */
    @objc public var cylBadgeAnchorView: UIView { button.badgeAnchorView }

    /**
     * True while the tag shows a badge: the cell's `accessibilityValue` then already holds its description.
     */
    @objc public var cylBadgeHostDescribesBadge: Bool { button.badgeValue != nil }
}
#endif
