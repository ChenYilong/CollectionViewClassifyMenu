//
//  CYLTagButton.swift
//  CollectionViewClassifyMenu
//
//  One tag: CYLTabBarController's shared animated icon + title component, CYLAnimatedItemView (pod
//  CYLAnimatedItem, module CYLAnimatedItem, guide:
//  https://github.com/ChenYilong/CYLTabBarController/blob/feat/cross-platform-components/docs/Animated-Item.md), laid out
//  as a tag: the icon before, after, above or below the title, in a box drawn from the style's appearance for the
//  current state, with an optional delete indicator (the base class's accessory view) and an optional badge.
//  CYLTagListView puts one in every cell; the libraries built on this one (a search bar item) subclass it. The icon,
//  the title and the animated icon are the base class's: it plays any file of CYLTabBarController's animation engine
//  once the app adds an engine subspec (CYLAnimatedItem/LottieSwift, …/PAG, …/Rive, …/SVGA, …/GIF), and shows the static
//  image (or its placeholder) otherwise. The core links no engine.
//  Translated from Objective-C to Swift (2026, docs/Swift-Migration.md).
//

// CocoaPods: the CYLAnimatedItem pod. Swift Package Manager still compiles the component into the CYLTabBarController
// module (CYLTabBarController's docs/Animated-Item.md, TODO 9).
// Re-exported, as CYLTabBarController re-exports it: CYLTagButton and its subclasses (CYLIndexPathButton,
// CYLRightImageButton) are CYLAnimatedItemViews in this module's public API, so a client that imports only
// CollectionViewClassifyMenu must load the base class's module too. Without the re-export an app target that never
// imports CYLAnimatedItem itself failed with explicit modules: "cannot inherit from class
// 'CYLClassifyMenuViewController' because it has overridable members that could not be loaded" (CI on b4d0e51).
// Swift Package Manager (CYLTabBarController 4c7dc79d and later): the Swift CYLAnimatedItemView is in its own module,
// CYLAnimatedItemViews, beside the engine's CYLAnimatedItem; CocoaPods builds both into the CYLAnimatedItem module.
#if canImport(CYLAnimatedItemViews)
@_exported import CYLAnimatedItem
@_exported import CYLAnimatedItemViews
#elseif canImport(CYLAnimatedItem)
@_exported import CYLAnimatedItem
#else
@_exported import CYLTabBarController
#endif
import UIKit

/**
 * One tag: an icon and a title side by side (the icon after, above or below the title with `imagePlacement`), in a box
 * drawn from the style's appearance for the current state, with an optional delete indicator, an optional badge and an
 * optional animated icon. Use it on its own with `init(title:image:)` or `init(title:image:animationURL:)`.
 *
 * It is a `CYLAnimatedItemView`: `title`, `image`, `selectedImage`, `imageView`, `titleLabel`, `animationURL`,
 * `animationSpeed`, `animationLoops`, `animationRestingProgress`, `animationView`, `playAnimation()`,
 * `restartAnimation()`, `stopAnimation()`, the accessory (the delete indicator) and the gesture `delegate` are the base
 * class's. So is the display priority: the animation when it can play; otherwise the static `image` /
 * `selectedImage`; the component's placeholder only when there is no static image (a file that cannot play: no engine
 * or library, an unknown type, a missing, empty or corrupted file, a failed download). A tag with a title and no icon
 * never shows a placeholder. While a remote file downloads, the static image shows.
 */
open class CYLTagButton: CYLAnimatedItemView {

    private static let states: [UIControl.State] = [.normal, .selected, .disabled]

    /**
     * Pauses the playing animated icon while the user scrolls the list this tag is in, and resumes it from the same
     * frame when the scroll ends (CYLTagButton+ScrollPause.swift). True by default; false keeps it playing.
     * In a CYLTagListView an icon that leaves the screen also keeps its frame, and shows it when its tag comes back
     * (looping Lottie and PAG icons only; SVGA and icons that play once start as if no frame were kept; the PAG, SVGA and
     * Rive players do not hold the pause itself yet).
     */
    @objc open var pausesAnimationWhileScrolling = true {
        didSet {
            guard oldValue != pausesAnimationWhileScrolling else { return }
            if !pausesAnimationWhileScrolling {
                cylResumeAfterScroll()
            }
            cylUpdateScrollPause()
        }
    }

    /// Whether the scroll moments' blocks are added (CYLTagButton+ScrollPause.swift).
    var cylListensToScrolling = false

    /// The host that binds this tag, asked for the icon's display mode while the tag is not in its hierarchy yet (a fresh
    /// cell is configured before it joins the list). Without it the icon was made with aspect fit, then made again on
    /// joining the window, which also stopped an icon started by `playsAnimationsOnDisplay` (PR #74 review, item 2).
    weak var cylContentModeHost: CYLTagAnimationContentModeProviding?

    open override var animationURL: URL? {
        didSet {
            // Another file: the app's pause was of the old one.
            if oldValue != animationURL { cylPausedByApp = false }
            cylUpdateScrollPause()
        }
    }

    /**
     * True from the app's own `pauseAnimation()` until its `resumeAnimation()` or `playAnimation()`. The base class keeps
     * one paused flag for a pause by the app and a pause by a scroll, so the end of a scroll (and a tag coming back to its
     * window) resumed an icon the app had paused. The scroll's pause and resume leave such an icon alone, as on Android
     * ("one the app paused stays paused"; PR #74 review).
     */
    var cylPausedByApp = false

    /// Whether `playAnimation()` started a run that `stopAnimation()`, a new animation or the cell's reuse has not ended
    /// (Android `cylAnimationRunning`): the list does not start a running icon again when it binds the cell once more.
    var cylAnimationRunning = false

    /// The list's cell left the screen: the icon stays on its frame until the cell is shown or bound again.
    var cylIsOffScreen = false

    /// The frame (0...1) the icon was on when it was paused; nil while it plays or rests.
    var cylPausedFrame: CGFloat?
    private var cylPausedAt: CFTimeInterval = 0

    /// A saved frame the next `playAnimation()` starts from (`cylShow(savedFrame:playing:scrolling:)`).
    private var cylFrameToRestore: CGFloat?

    /// The frame to keep for this icon: the paused one, else the player's. nil without a player that reports one (GIF, Rive).
    var cylCurrentFrame: CGFloat? {
        guard animationView != nil else { return nil }
        if let waiting = cylFrameToRestore { return waiting }
        guard let paused = cylPausedFrame else { return animationPlayer?.progress }
        // The player reports the frame it shows only after the pause is committed; until then, the one read before it.
        guard cylPlayerHoldsPause, CACurrentMediaTime() - cylPausedAt > 0.1 else { return paused }
        return animationPlayer?.progress ?? paused
    }

    /// Whether the pause holds this player. CYLAnimatedItemView pauses by speed 0, which the PAG and SVGA players do not
    /// take: they play on (CYLTabBarController), so only the frame read at the pause is theirs.
    private var cylPlayerHoldsPause: Bool {
        guard let player = animationPlayer as? NSObject,
              player.responds(to: NSSelectorFromString("animationSpeed")) else { return false }
        return player.value(forKey: "animationSpeed") as? CGFloat == 0
    }

    private func cylSetFrame(_ frame: CGFloat) {
        // A selected tag rests on its last frame (`showsLastFrameWhenSelected`).
        guard !(isSelected && showsLastFrameWhenSelected), let player = animationPlayer as? NSObject,
              player.responds(to: NSSelectorFromString("setProgress:")) else { return }
        player.setValue(frame, forKey: "progress")
    }

    /**
     * An icon bound again after its cell was reused: it shows `savedFrame`, and goes on from it when `playing`. While the
     * list is `scrolling` it only shows the frame and starts when the scroll ends: a player paused in the turn it starts
     * in has no frame of its own yet.
     */
    func cylShow(savedFrame: CGFloat?, playing: Bool, scrolling: Bool) {
        cylFrameToRestore = nil
        // An icon that cannot go on from a set frame (SVGA: no `play` on its view; an icon that plays once) is left as
        // without a saved frame. A set SVGA frame stayed, often not the one that was on screen: its player takes no pause.
        let cannotGoOn = animationView.map { !animationLoops || !$0.responds(to: NSSelectorFromString("play")) } ?? false
        guard let savedFrame, !cannotGoOn else {
            if playing { playAnimation() }
            return
        }
        cylFrameToRestore = savedFrame
        if playing, !scrolling {
            playAnimation()
        } else {
            cylSetFrame(savedFrame)
            // Not playing now: the list plays it when the scroll ends, or nothing does.
            if !playing { cylFrameToRestore = nil }
        }
    }

    /// True while the scroll's own pause or resume runs, so the two overrides below do not take it for the app's.
    private var cylScrollIsCalling = false

    open override func pauseAnimation() {
        if !cylScrollIsCalling { cylPausedByApp = true }
        // Read before the pause: in the same turn as the pause Lottie reports 1.
        let frame = cylAnimationRunning && cylPausedFrame == nil ? (cylFrameToRestore ?? animationPlayer?.progress) : nil
        super.pauseAnimation()
        guard let frame else { return }
        cylPausedFrame = frame
        cylPausedAt = CACurrentMediaTime()
    }

    open override func resumeAnimation() {
        if !cylScrollIsCalling { cylPausedByApp = false }
        cylPausedFrame = nil
        super.resumeAnimation()
    }

    open override func stopAnimation() {
        // The app's pause is not cleared here: the base class also calls this on itself (the resting frame of an
        // unselected tag, after it builds the animation view again), which is not the app giving the icon back.
        cylAnimationRunning = false
        cylPausedFrame = nil
        cylFrameToRestore = nil
        super.stopAnimation()
    }

    open override func showAnimationLastFrame() {
        // A selected tag rests on its last frame (the base class calls this when the selection changes): nothing runs, so
        // `playsAnimationsOnDisplay` plays it again on the bind that follows, as before.
        cylAnimationRunning = false
        cylPausedFrame = nil
        cylFrameToRestore = nil
        super.showAnimationLastFrame()
    }

    /// The scroll's pause: not an icon the app paused (nothing to do), and it does not count as the app's pause. It goes
    /// through `pauseAnimation()`, so a subclass that overrides it still hears it.
    func cylPauseForScroll() {
        guard !cylPausedByApp else { return }
        cylScrollIsCalling = true
        defer { cylScrollIsCalling = false }
        pauseAnimation()
    }

    /// The scroll's resume (its end, or the tag back in a window at rest): an icon the app paused stays paused.
    func cylResumeAfterScroll() {
        guard !cylPausedByApp, !cylIsOffScreen else { return }
        // A tag bound during the scroll with a saved frame starts from it now.
        if cylFrameToRestore != nil {
            playAnimation()
            return
        }
        cylScrollIsCalling = true
        defer { cylScrollIsCalling = false }
        resumeAnimation()
    }

    open override func didMoveToWindow() {
        super.didMoveToWindow()
        cylUpdateScrollPause()
        // A cell configured (and started) before it joined the list: the list may already scroll.
        if window != nil {
            cylUpdateAnimationContentModeIfNeeded()
            if cylIsInUserScroll() {
                cylPauseIfScrolling()
            } else {
                // Paused by a scroll, then off screen before it ended (another tab, a pushed screen): the end of that
                // scroll was not heard, so the icon goes on now. Nothing happens to an icon that was not paused, or to one
                // the app paused itself.
                cylResumeAfterScroll()
            }
        }
    }

    open override func playAnimation() {
        cylPausedByApp = false
        cylPausedFrame = nil
        super.playAnimation()
        // The Lottie and PAG players' `play()` starts at 0 (CYLTabBarController): set the saved frame after it, then start
        // the engine's view, which goes on from its frame. Not for an icon that plays once (the view's `play` would lose
        // the player's end report), and not for a view without `play` (SVGA: a set frame would stay for good).
        if let frame = cylFrameToRestore {
            let play = NSSelectorFromString("play")
            if animationLoops, let view = animationView, view.responds(to: play) {
                cylSetFrame(frame)
                view.perform(play)
            } else {
                cylFrameToRestore = nil
            }
        }
        // Not before the pause below, which keeps this frame.
        defer { cylFrameToRestore = nil }
        cylAnimationRunning = animationView != nil
        cylPauseIfScrolling()
    }

    /**
     * The space between the border and the content, left and right, that the shape asks for: `cylAnimatedItemLiquidGlassContentInset` for a
     * Liquid Glass style where the glass is really drawn (the same condition as the capsule), else 0 (CYLAnimatedItemView's
     * `itemContentHorizontalInset` left unset gives the same). The effective inset is the larger of this and the appearance's.
     */
    static func contentInset(for style: CYLMenuStyle) -> CGFloat {
        CYLAnimatedItemView.resolvedContentHorizontalInset(nil, style: style.backgroundStyle == .liquidGlass ? .liquidGlass : .flat)
    }
    private static let disabledAnimationAlpha: CGFloat = 0.4

    /**
     * The label that draws the delete indicator (hidden unless `showsDeleteIndicator`). It is the base class's
     * `accessoryView`: a tap on it calls `CYLAnimatedItemViewDelegate.animatedItemViewDidTapAccessory(_:)`.
     */
    @objc public let deleteIndicatorLabel = UILabel()

    /**
     * The title (the base class's), shown through the style (`CYLMenuStyle.displayedTitle(forTitle:)`).
     */
    open override var title: String? {
        didSet {
            updateAppearance()
        }
    }

    /**
     * The static icon (the base class's): shown until an animation is ready, whenever none can play, and while a
     * remote file downloads.
     */
    open override var image: UIImage? {
        didSet {
            updateAppearance()
        }
    }

    /**
     * Shown while selected (the base class's); `nil` keeps `image` (as CYLFlatDesignTabBarItem.selectedImage).
     */
    open override var selectedImage: UIImage? {
        didSet {
            updateAppearance()
        }
    }

    /**
     * The playback speed of the animated icon (the base class's), applied at once, also to an animation that is
     * playing. Until it is set, the tag follows `style.animationSpeed`; `resetAnimationSpeed()` goes back to it.
     */
    open override var animationSpeed: CGFloat {
        didSet {
            if !isApplyingStyleAnimationSpeed {
                followsStyleAnimationSpeed = false
            }
        }
    }

    /**
     * Shows the style's delete indicator ("×", `CYLMenuStyle.deleteIndicatorTitle`) after the title, as
     * android-tagview's deletable tags. False by default. `CYLTagListView` turns it on for deletable items and handles
     * taps on it; a tag on its own reports them to `delegate` (`animatedItemViewDidTapAccessory(_:)`).
     */
    @objc open var showsDeleteIndicator = false {
        didSet {
            if oldValue != showsDeleteIndicator {
                updateAppearance()
            }
        }
    }

    /**
     * The area a tap on the delete indicator should cover, in the tag's coordinates: from the space before it to the
     * trailing edge, the tag's full height. `.zero` while it is hidden.
     */
    open private(set) var deleteIndicatorHitFrame: CGRect = .zero

    /**
     * Shows a rename indicator (a square and pencil) before the delete indicator, for a tag that can be renamed: the two icons are
     * then drawn by `editingIndicatorsView`. Needs `showsDeleteIndicator`. False by default; `CYLTagListView` turns it
     * on in editing mode for the items its data source can rename and handles taps on it.
     */
    @objc open var showsRenameIndicator = false {
        didSet {
            if oldValue != showsRenameIndicator {
                updateAppearance()
                setNeedsLayout()
            }
        }
    }

    /**
     * The area a tap on the rename indicator should cover, in the tag's coordinates; `.zero` while it is hidden.
     */
    open private(set) var renameIndicatorHitFrame: CGRect = .zero

    /**
     * The two editing icons while `showsRenameIndicator` (a pencil, then a cross): a horizontal
     * `CYLAnimatedItemStackView` of two icon-only `CYLAnimatedItemView`s, each as wide as the delete indicator. It only
     * draws; the list cell's controls take the taps.
     */
    /// Pins an editing icon to its slot: `side` wide, `height` high.
    private func setSlotConstraints(of icon: UIView, side: CGFloat, height: CGFloat) {
        let identifier = "CYLEditingIconSlot"
        let existing = icon.constraints.filter { $0.identifier == identifier }
        if existing.count == 2 {
            existing.first { $0.firstAttribute == .width }?.constant = side
            existing.first { $0.firstAttribute == .height }?.constant = height
            return
        }
        icon.translatesAutoresizingMaskIntoConstraints = false
        let width = icon.widthAnchor.constraint(equalToConstant: side)
        let tall = icon.heightAnchor.constraint(equalToConstant: height)
        width.identifier = identifier
        tall.identifier = identifier
        NSLayoutConstraint.activate([width, tall])
    }

    /// Whether `editingIndicatorsView` was made (it is lazy: most tags never show it).
    private var editingIndicatorsViewIsLoaded: Bool {
        subviews.contains { $0 is CYLAnimatedItemStackView }
    }

    @objc public private(set) lazy var editingIndicatorsView: CYLAnimatedItemStackView = {
        let stack = CYLAnimatedItemStackView(frame: .zero)
        stack.contentMargin = 0
        stack.stackView.axis = .horizontal
        stack.stackView.alignment = .center
        stack.stackView.distribution = .fillEqually
        // The edit icon is a square with a pencil (SF Symbols "square.and.pencil"), easier to recognize than a pencil alone.
        for symbol in ["square.and.pencil", "xmark"] {
            let icon = CYLAnimatedItemView(frame: .zero)
            icon.image = UIImage(systemName: symbol)?.withRenderingMode(.alwaysTemplate)
            icon.title = nil
            icon.isAccessibilityElement = false
            stack.append(icon, action: nil, spacingBefore: 0)
        }
        stack.isUserInteractionEnabled = false
        stack.accessibilityElementsHidden = true
        stack.isHidden = true
        addSubview(stack)
        return stack
    }()

    /**
     * The style the tag is drawn with. Setting copies it; set it again after changing it.
     */
    @objc open var style: CYLMenuStyle {
        get {
            styleStorage
        }
        set {
            styleStorage = newValue.cylCopy()
            applyStyleAnimationSpeed()
            let axis: CYLAnimatedItemAxis = styleStorage.imagePlacement.cylIsVertical ? .vertical : .horizontal
            if self.axis != axis {
                self.axis = axis
            }
            if self.iconSize != animationSize {
                // The base class makes the animation view at `iconSize`: a new size reloads it.
                self.iconSize = animationSize
            }
            // A new `animationContentMode` remakes the animation view (only when the resolved mode differs).
            cylUpdateAnimationContentModeIfNeeded()
            updateAppearance()
        }
    }

    // `isAnimationEngineAvailable` is CYLAnimatedItemView's (inherited): a runtime check for an engine in the app.

    private var styleStorage = CYLMenuStyle()
    /**
     * True for a tag made with a convenience initializer: on its own, it is an accessibility element whose traits
     * follow its state (selected, not enabled).
     */
    private var addsStateTraits = false
    private var followsStyleAnimationSpeed = true
    private var isApplyingStyleAnimationSpeed = false
    private let backgroundImageView = UIImageView()

    /**
     * The Liquid Glass layer behind the content (CYLAnimatedItemView's `itemLiquidGlassView`) while
     * `drawsLiquidGlass`; `nil` when the tag is flat.
     */
    @available(*, deprecated, renamed: "itemLiquidGlassView")
    public var liquidGlassView: UIView? {
        itemLiquidGlassView
    }
    /**
     * The cross of `CYLMenuStyle.deleteIndicatorLineWidth`.
     */
    private let crossLayer = CAShapeLayer()
    /// `CYLMenuStyle.deleteIndicatorImage`, inside the indicator label (so a tap on it still reaches the accessory).
    private let deleteIndicatorImageView = UIImageView()

    /**
     * [EN] The second line under the title, which the list sets on a tag that shows one (`CYLMenuStyle.showsSubtitle`); nil for none.
     * [CN] 标题下方的第二行，列表为需要显示的标签设置（`CYLMenuStyle.showsSubtitle`）；nil 表示没有。
     */
    var subtitle: String? {
        didSet {
            if oldValue != subtitle { updateAppearance() }
        }
    }
    private let subtitleLabel = UILabel()
    /// `CYLMenuStyle.trailingAccessoryImage`: decoration only.
    private let trailingAccessoryView = UIImageView()
    /**
     * [EN] The space between the title and the subtitle.
     * [CN] 标题与副标题之间的间距。
     */
    private static let subtitleSpacing: CGFloat = 2

    // MARK: - Initializers

    public override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    /**
     * A tag for use on its own (a search bar item, a toolbar button): a title, an icon or both, sized to fit
     * (`intrinsicContentSize`), drawn with the default style, an accessibility element with the button trait.
     */
    @objc(initWithTitle:image:)
    public convenience init(title: String?, image: UIImage?) {
        self.init(title: title, image: image, animationURL: nil)
    }

    /**
     * The same with an animated icon (Lottie, PAG, Rive, SVGA, GIF…) in the icon slot; `image` is shown while no
     * engine is in the app, while the file downloads, or when it cannot be played.
     */
    @objc(initWithTitle:image:animationURL:)
    public convenience init(title: String?, image: UIImage?, animationURL: URL?) {
        self.init(frame: .zero)
        self.title = title
        self.image = image
        self.animationURL = animationURL
        isAccessibilityElement = true
        accessibilityTraits = .button
        addsStateTraits = true
        frame.size = intrinsicContentSize
    }

    private func commonInit() {
        // A tag in a list is not an accessibility element (its cell is); the convenience initializers make it one.
        isAccessibilityElement = false
        accessibilityTraits = []
        accessibilityIdentifier = nil
        // The style scales the fonts (`CYLMenuStyle.titleFont(for:traitCollection:)`) and places the title itself.
        titleLabel.adjustsFontForContentSizeCategory = false
        titleLabel.textAlignment = .natural
        titleLabel.lineBreakMode = .byTruncatingTail
        backgroundImageView.isHidden = true
        insertSubview(backgroundImageView, at: 0)
        deleteIndicatorLabel.textAlignment = .center
        deleteIndicatorLabel.isHidden = true
        deleteIndicatorImageView.contentMode = .scaleAspectFit
        deleteIndicatorImageView.isHidden = true
        deleteIndicatorLabel.addSubview(deleteIndicatorImageView)
        subtitleLabel.numberOfLines = Self.uiKitUnlimitedLines
        subtitleLabel.lineBreakMode = .byWordWrapping
        subtitleLabel.adjustsFontForContentSizeCategory = false
        subtitleLabel.isHidden = true
        addSubview(subtitleLabel)
        trailingAccessoryView.contentMode = .scaleAspectFit
        trailingAccessoryView.isHidden = true
        addSubview(trailingAccessoryView)
        // The accessory once: the base class adds its tap recognizer each time an accessory is set.
        accessoryView = deleteIndicatorLabel
        crossLayer.fillColor = nil
        crossLayer.lineCap = .round
        layer.addSublayer(crossLayer)
        layer.masksToBounds = true
        // The animated icon's display mode follows CYLTabBarController's tabBarItemAnimationViewContentMode() (CYLTagButton+AnimationContentMode.swift).
        cylInstallAnimationContentModeSource()
        self.iconSize = animationSize
        // What the tag used to do by hand is now the item's options (the defaults of the item keep tab bar items as they were).
        itemDisabledAnimationAlpha = Self.disabledAnimationAlpha
        showsLastFrameWhenSelected = true
        respectsReduceMotion = true
        disabledWinsImage = true
        showsOutlineWhenIncreaseContrast = true
        applyStyleAnimationSpeed()
        for role in Self.indicatorRoles {
            register(role)
        }
        updateAppearance()
    }

    // MARK: - Delete indicator colors

    /**
     * The delete indicator's elements as color roles of the item (`CYLAnimatedItemColorRole`): the item resolves their colors by its one precedence chain
     * and adapts the explicit ones in dark mode on drawn glass or a flat fill (a tag without a fill is not adapted) by the role's kind (label: title 4.5:1; cross and editing icons: icon 3:1). Built-ins are not adapted.
     * Each hook takes the item as a parameter, so a role holds no reference to its tag.
     */
    private static let indicatorRoles: [CYLAnimatedItemColorRole] = [
        CYLAnimatedItemColorRole(id: "tag.deleteIndicatorLabel", kind: .title, adaptsBuiltIn: false) { item, resolved in
            (item as? CYLTagButton)?.deleteIndicatorLabel.textColor = resolved.color
        },
        CYLAnimatedItemColorRole(id: "tag.deleteIndicatorCross", kind: .icon, adaptsBuiltIn: false) { item, resolved in
            (item as? CYLTagButton)?.crossLayer.strokeColor = resolved.color?.resolvedColor(with: item.traitCollection).cgColor
        },
        // [EN] `style.deleteIndicatorImage` is a template image in a plain image view: it takes the role color (an icon, 3:1) instead of the app tint.
        // [CN] `style.deleteIndicatorImage` 是普通图片视图中的模板图片：使用角色颜色（图标，3:1），而不是应用 tint。
        CYLAnimatedItemColorRole(id: "tag.deleteIndicatorImage", kind: .icon, adaptsBuiltIn: false) { item, resolved in
            (item as? CYLTagButton)?.deleteIndicatorImageView.tintColor = resolved.color?.resolvedColor(with: item.traitCollection)
        },
        // The editing icons (rename, delete) are items themselves; they take the color as their subclass built-in.
        CYLAnimatedItemColorRole(id: "tag.editingIcons", kind: .icon, adaptsBuiltIn: false) { item, resolved in
            guard let tag = item as? CYLTagButton,
                  (tag.showsDeleteIndicator && tag.showsRenameIndicator) || tag.editingIndicatorsViewIsLoaded else { return }
            for icon in tag.editingIndicatorsView.itemViews {
                icon.applyIconTintColor(resolved.color)
            }
        },
    ]

    // MARK: - Animation

    /**
     * Builds the animation view again (a new file or size) and shows the state's frame (the base class does, `showsLastFrameWhenSelected`).
     */
    open override func reloadAnimation() {
        // A new animation view: nothing runs in it yet. The app's pause is kept: the view is also built again for the same
        // file (a new size or display mode, CYLTabBarController building a deferred view after a scroll).
        cylAnimationRunning = false
        cylPausedFrame = nil
        cylFrameToRestore = nil
        super.reloadAnimation()
        updateAppearance()
    }

    /**
     * Goes back to `style.animationSpeed` after `animationSpeed` was set.
     */
    @objc open func resetAnimationSpeed() {
        followsStyleAnimationSpeed = true
        applyStyleAnimationSpeed()
    }

    // MARK: - Measurement

    /**
     * Width a tag needs for its content in every state (so that selecting it does not resize it), before any limit on
     * the available width.
     */
    public static func width(forTitle title: String?, image: UIImage?, style: CYLMenuStyle,
                             traitCollection: UITraitCollection?) -> CGFloat {
        width(forTitle: title, iconSize: iconSize(for: image, style: style), style: style,
              traitCollection: traitCollection)
    }

    /**
     * The same for an icon of `iconSize` (`.zero` for none), e.g. an animated icon, with room for the delete indicator
     * when `showsDeleteIndicator`.
     */
    public static func width(forTitle title: String?, iconSize: CGSize, showsDeleteIndicator: Bool = false,
                             showsRenameIndicator: Bool = false,
                             style: CYLMenuStyle, traitCollection: UITraitCollection?) -> CGFloat {
        // With the rename indicator, the two editing icons (each at least a line of the title high) replace the delete
        // indicator.
        let editingIcons = showsDeleteIndicator && showsRenameIndicator
        let displayed = style.displayedTitle(forTitle: title)
        let accessory = showsDeleteIndicator ? 0 : trailingAccessoryRoom(style: style)
        if style.fillsTagHeight(withIconSize: iconSize) {
            // The image is as wide as the tag is tall, from the leading edge; the title and the indicator follow it.
            let side = height(forTitle: title, iconSize: .zero, style: style, traitCollection: traitCollection)
            return states.reduce(style.minimumTagSize.width) { width, state in
                let font = style.titleFont(for: state, traitCollection: traitCollection)
                let titleWidth = displayed.isEmpty ? 0
                    : ceil(CYLTagTextSize.size(of: displayed, font: font).width) + style.imageTitleSpacing
                let delete = editingIcons
                    ? editingIndicatorsWidth(for: state, style: style, traitCollection: traitCollection) + style.imageTitleSpacing
                    : showsDeleteIndicator
                    ? style.imageTitleSpacing + deleteIndicatorWidth(for: state, style: style, traitCollection: traitCollection)
                    : 0
                return max(width, ceil(side + titleWidth + delete + accessory
                    + max(style.appearance(for: state).contentInsets.right, contentInset(for: style))))
            }
        }
        var width = style.minimumTagSize.width
        for state in states {
            let appearance = style.appearance(for: state)
            let font = style.titleFont(for: state, traitCollection: traitCollection)
            let titleWidth = displayed.isEmpty ? 0 : ceil(CYLTagTextSize.size(of: displayed, font: font).width)
            var content = titleWidth + iconSize.width
            if style.imagePlacement.cylIsVertical {
                // Stacked: the wider of the two.
                content = max(titleWidth, iconSize.width)
            } else if titleWidth > 0 && iconSize.width > 0 {
                content += style.imageTitleSpacing
            } else if titleWidth > 0 && !style.layoutCentered && style.contentAlignment == .center {
                // The title keeps its place after an empty icon slot.
                content += style.imageSize.width + style.imageTitleSpacing
            }
            if editingIcons {
                content += style.imageTitleSpacing
                    + editingIndicatorsWidth(for: state, style: style, traitCollection: traitCollection)
            } else if showsDeleteIndicator {
                content += style.imageTitleSpacing
                    + deleteIndicatorWidth(for: state, style: style, traitCollection: traitCollection)
            }
            content += accessory
            let sideInset = contentInset(for: style)
            width = max(width, ceil(content + max(appearance.contentInsets.left, sideInset) + max(appearance.contentInsets.right, sideInset)))
        }
        return width
    }

    /**
     * Size of the icon slot for an image, or for an animated icon when `animated` and an engine is in the app; an
     * animated icon without an engine and without an image takes the size of the component's placeholder
     * (`CYLAnimatedItemView.defaultPlaceholderImage`), which the tag then shows.
     */
    public static func iconSize(for image: UIImage?, animated: Bool, style: CYLMenuStyle) -> CGSize {
        if animated && isAnimationEngineAvailable {
            return style.resolvedAnimationSize
        }
        if animated && image == nil {
            return iconSize(for: CYLAnimatedItemView.defaultPlaceholderImage, style: style)
        }
        return iconSize(for: image, style: style)
    }

    /**
     * Tag height: `style.itemHeight`, or more when a line of the title font plus the appearance's top and bottom
     * content insets needs it; with the icon above or below the title, also the icon slot and the spacing.
     */
    public static func height(for style: CYLMenuStyle, traitCollection: UITraitCollection?) -> CGFloat {
        let iconHeight = style.imagePlacement.cylIsVertical ? max(style.imageSize.height, style.resolvedAnimationSize.height) : 0
        return states.reduce(max(style.itemHeight, style.minimumTagSize.height)) { height, state in
            let insets = style.appearance(for: state).contentInsets
            let font = style.titleFont(for: state, traitCollection: traitCollection)
            let stacked = iconHeight > 0 ? iconHeight + style.imageTitleSpacing : 0
            return max(height, ceil(font.lineHeight) + stacked + insets.top + insets.bottom)
        }
    }

    /**
     * The height a tag needs for this title and an icon of `iconSize` (`.zero` for none) in every state: the tallest
     * of the two side by side, or both and the spacing when the icon is above or below the title; at least
     * `style.itemHeight`.
     */
    @objc(heightForTitle:iconSize:style:traitCollection:)
    public static func height(forTitle title: String?, iconSize: CGSize, style: CYLMenuStyle,
                              traitCollection: UITraitCollection?) -> CGFloat {
        let hasTitle = !style.displayedTitle(forTitle: title).isEmpty
        // An image that fills the tag's height takes the height of the rest.
        let iconSize = style.fillsTagHeight(withIconSize: iconSize) ? .zero : iconSize
        return states.reduce(max(style.itemHeight, style.minimumTagSize.height)) { height, state in
            let insets = style.appearance(for: state).contentInsets
            let line = hasTitle ? ceil(style.titleFont(for: state, traitCollection: traitCollection).lineHeight) : 0
            var content = max(line, iconSize.height)
            if style.imagePlacement.cylIsVertical {
                content = line + iconSize.height + (hasTitle && iconSize.height > 0 ? style.imageTitleSpacing : 0)
            }
            return max(height, ceil(content + insets.top + insets.bottom))
        }
    }

    /**
     * The height of a tag `width` wide: with `CYLMenuStyle.titleWraps`, the title wrapped to the room it has beside the
     * icon and the delete indicator; otherwise `height(forTitle:iconSize:style:traitCollection:)`.
     */
    @objc(heightForTitle:iconSize:width:showsDeleteIndicator:style:traitCollection:)
    public static func height(forTitle title: String?, iconSize: CGSize, width: CGFloat, showsDeleteIndicator: Bool,
                              style: CYLMenuStyle, traitCollection: UITraitCollection?) -> CGFloat {
        let single = height(forTitle: title, iconSize: iconSize, style: style, traitCollection: traitCollection)
        let displayed = style.displayedTitle(forTitle: title)
        guard style.titleWraps, !displayed.isEmpty, !style.imagePlacement.cylIsVertical else {
            return single
        }
        return states.reduce(single) { height, state in
            let insets = style.appearance(for: state).contentInsets
            let sideInset = contentInset(for: style)
            let left = max(insets.left, sideInset)
            var room = width - left - max(insets.right, sideInset)
            if style.fillsTagHeight(withIconSize: iconSize) {
                room -= single - left + style.imageTitleSpacing
            } else if iconSize.width > 0 {
                room -= iconSize.width + style.imageTitleSpacing
            }
            if showsDeleteIndicator {
                room -= style.imageTitleSpacing + deleteIndicatorWidth(for: state, style: style, traitCollection: traitCollection)
            } else {
                room -= trailingAccessoryRoom(style: style)
            }
            let font = style.titleFont(for: state, traitCollection: traitCollection)
            // A title that fits on one line needs no wrapping layout: most tags, and measured once already for the width.
            let oneLine = CYLTagTextSize.size(of: displayed, font: font)
            if ceil(oneLine.width) <= room && displayed.rangeOfCharacter(from: .newlines) == nil {
                return max(height, ceil(oneLine.height) + insets.top + insets.bottom)
            }
            let lines = wrappedTitleHeight(displayed, room: room, font: font, style: style)
            return max(height, ceil(lines) + insets.top + insets.bottom)
        }
    }

    /**
     * The height of `text` wrapped into `room`: at most `titleMaxLines` lines.
     */
    private static func wrappedTitleHeight(_ text: String, room: CGFloat, font: UIFont, style: CYLMenuStyle) -> CGFloat {
        // A title that fits on one line needs no wrapping layout: most tags, and measured once already for the width.
        let oneLine = CYLTagTextSize.size(of: text, font: font)
        if ceil(oneLine.width) <= room && text.rangeOfCharacter(from: .newlines) == nil {
            return oneLine.height
        }
        let text = (text as NSString).boundingRect(with: CGSize(width: max(1, room), height: .greatestFiniteMagnitude),
                                                   options: [.usesLineFragmentOrigin, .usesFontLeading],
                                                   attributes: [.font: font], context: nil)
        // The title takes at most titleMaxLines lines: the wrapped height stops there.
        // Counted in the lines the text really takes, so a line height that differs by a rounding cannot cut a line.
        let textLines = max(1, (text.height / font.lineHeight).rounded())
        return style.titleMaxLines == CYLTagTitleMaxLines.unlimited ? text.height
            : text.height * min(textLines, CGFloat(style.titleMaxLines)) / textLines
    }

    // MARK: - Subtitle and trailing accessory

    /**
     * [EN] The width `trailingAccessoryImage` takes, with `imageTitleSpacing` before it; 0 without one.
     * [CN] `trailingAccessoryImage` 占用的宽度（含其前的 `imageTitleSpacing`）；没有时为 0。
     */
    static func trailingAccessoryRoom(style: CYLMenuStyle) -> CGFloat {
        guard let image = style.trailingAccessoryImage else { return 0 }
        return ceil(image.size.width) + style.imageTitleSpacing
    }

    private static func subtitleSize(_ subtitle: String, width: CGFloat, style: CYLMenuStyle,
                                     traitCollection: UITraitCollection?) -> CGSize {
        let size = (subtitle as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: style.scaledSubtitleFont(for: traitCollection)], context: nil).size
        return CGSize(width: ceil(size.width), height: ceil(size.height))
    }

    /**
     * [EN] The width a tag needs to show `subtitle` on one line, beside the icon and the delete indicator or accessory.
     * [CN] 标签让副标题单行显示所需的宽度（含图标、删除指示器或后沿装饰图）。
     */
    static func width(forSubtitle subtitle: String, iconSize: CGSize, showsDeleteIndicator: Bool, showsRenameIndicator: Bool,
                      style: CYLMenuStyle, traitCollection: UITraitCollection?) -> CGFloat {
        let text = subtitleSize(subtitle, width: .greatestFiniteMagnitude, style: style, traitCollection: traitCollection).width
        // Before the text on its line: the icon, or the slot kept for one.
        var icon: CGFloat = 0
        if !style.imagePlacement.cylIsVertical && iconSize.width > 0 {
            icon = iconSize.width + style.imageTitleSpacing
        } else if iconSize.width == 0 && !style.layoutCentered && style.contentAlignment == .center {
            icon = style.imageSize.width + style.imageTitleSpacing
        }
        let sideInset = contentInset(for: style)
        return states.reduce(0) { width, state in
            let insets = style.appearance(for: state).contentInsets
            var trailing = trailingAccessoryRoom(style: style)
            if showsDeleteIndicator {
                let indicator = showsRenameIndicator
                    ? editingIndicatorsWidth(for: state, style: style, traitCollection: traitCollection)
                    : deleteIndicatorWidth(for: state, style: style, traitCollection: traitCollection)
                trailing = style.imageTitleSpacing + indicator
            }
            let content = style.imagePlacement.cylIsVertical ? max(text + icon, iconSize.width) : text + icon
            return max(width, ceil(content + trailing + max(insets.left, sideInset) + max(insets.right, sideInset)))
        }
    }

    /**
     * [EN] The height a tag `width` wide needs for its title, the subtitle under it and the icon, in every state.
     * [CN] 宽度为 `width` 的标签在各状态下容纳标题、其下的副标题和图标所需的高度。
     */
    static func height(forTitle title: String, subtitle: String, iconSize: CGSize, width: CGFloat, showsDeleteIndicator: Bool,
                       style: CYLMenuStyle, traitCollection: UITraitCollection?) -> CGFloat {
        let displayed = style.displayedTitle(forTitle: title)
        let sideInset = contentInset(for: style)
        let vertical = style.imagePlacement.cylIsVertical
        return states.reduce(height(for: style, traitCollection: traitCollection)) { result, state in
            let insets = style.appearance(for: state).contentInsets
            var room = width - max(insets.left, sideInset) - max(insets.right, sideInset)
            if showsDeleteIndicator {
                room -= style.imageTitleSpacing + deleteIndicatorWidth(for: state, style: style, traitCollection: traitCollection)
            } else {
                room -= trailingAccessoryRoom(style: style)
            }
            if !vertical && iconSize.width > 0 {
                room -= iconSize.width + style.imageTitleSpacing
            } else if iconSize.width == 0 && !style.layoutCentered && style.contentAlignment == .center {
                // The title keeps its place after an empty icon slot.
                room -= style.imageSize.width + style.imageTitleSpacing
            }
            let font = style.titleFont(for: state, traitCollection: traitCollection)
            let titleHeight = style.titleWraps ? wrappedTitleHeight(displayed, room: room, font: font, style: style) : font.lineHeight
            let block = ceil(titleHeight) + subtitleSpacing
                + subtitleSize(subtitle, width: max(1, room), style: style, traitCollection: traitCollection).height
            var content = max(block, iconSize.height)
            if vertical && iconSize.height > 0 {
                content = block + iconSize.height + style.imageTitleSpacing
            }
            return max(result, ceil(content + insets.top + insets.bottom))
        }
    }

    /// UIKit's `numberOfLines` value for "as many lines as it needs".
    private static let uiKitUnlimitedLines = 0

    // MARK: - Badge room

    private static let badgeRoomCache = NSCache<NSString, NSValue>()

    /**
     * What the badge of `value` needs beside its icon: `width` after the icon and `height` above it (CYLBadge's badge sits on the icon's top
     * corner and sticks out of it). Zero for no badge. Measured on a badge made the way the tag makes it.
     */
    static func badgeRoom(value: String?, attributes: [String: Any]?) -> CGSize {
        badgeMetrics(value: value, attributes: attributes).outer
    }

    /**
     * What the badge of `value` needs on a title without an icon: `width` after the title (the whole badge, so it covers no character) and
     * `height` as extra tag height (what sticks out above the title, on both sides, so the title stays centred). Zero for no badge.
     */
    static func titleBadgeSpace(value: String?, attributes: [String: Any]?) -> CGSize {
        let metrics = badgeMetrics(value: value, attributes: attributes)
        return CGSize(width: ceil(metrics.size.width), height: 2 * metrics.outer.height)
    }

    /**
     * The height of a badged tag that has a title and no icon: `base` (its height without the badge, measured at the width left beside the
     * badge), or more when the badge would not fit above the title. The badge may lie in the tag's insets, so they are not added to it.
     * `titleWidth` is the width a wrapping title has.
     */
    static func heightWithTitleBadge(_ space: CGSize, base: CGFloat, title: String, titleWidth: CGFloat, style: CYLMenuStyle,
                                     traitCollection: UITraitCollection?) -> CGFloat {
        guard space != .zero else {
            return base
        }
        let font = style.titleFont(for: .normal, traitCollection: traitCollection)
        var textHeight = font.lineHeight
        if style.titleWraps, titleWidth < .greatestFiniteMagnitude {
            let text = (style.displayedTitle(forTitle: title) as NSString)
                .boundingRect(with: CGSize(width: max(1, titleWidth), height: .greatestFiniteMagnitude),
                              options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: [.font: font], context: nil)
            let lines = max(1, (text.height / font.lineHeight).rounded())
            textHeight = style.titleMaxLines == CYLTagTitleMaxLines.unlimited ? text.height
                : text.height * min(lines, CGFloat(style.titleMaxLines)) / lines
        }
        return max(base, ceil(textHeight) + space.height)
    }

    /**
     * The width an inline badge (`CYLMenuStyle.badgePlacement`) adds to a tag of `style` that has a title (`hasTitle`) and an icon of
     * `iconSize` (`.zero` for none): `imageTitleSpacing` and the badge. Zero for the default placement, without a title, without a
     * badge, or with an image that fills the tag's height (which keeps the badge on its corner).
     */
    static func inlineBadgeSpace(style: CYLMenuStyle, hasTitle: Bool, iconSize: CGSize, value: String?,
                                 attributes: [String: Any]?) -> CGFloat {
        guard style.badgePlacement == .inline, hasTitle, !style.fillsTagHeight(withIconSize: iconSize) else {
            return 0
        }
        let badgeWidth = badgeMetrics(value: value, attributes: attributes).size.width
        return badgeWidth > 0 ? style.imageTitleSpacing + ceil(badgeWidth) : 0
    }

    /// The whole badge's height (an inline badge taller than the tag makes it taller); zero for no badge.
    static func badgeHeight(value: String?, attributes: [String: Any]?) -> CGFloat {
        ceil(badgeMetrics(value: value, attributes: attributes).size.height)
    }

    /// `outer`: what sticks out of the anchor (right and above); `size`: the whole badge.
    private static func badgeMetrics(value: String?, attributes: [String: Any]?) -> (outer: CGSize, size: CGSize) {
        guard let value else {
            return (.zero, .zero)
        }
        var attributes = attributes ?? [:]
        attributes["animation"] = nil
        let described = attributes.keys.sorted().map { "\($0)=\(String(describing: attributes[$0]!))" }.joined(separator: ";")
        let key = "\(value)|\(described)" as NSString
        if let cached = badgeRoomCache.object(forKey: key)?.cgRectValue {
            return (CGSize(width: cached.minX, height: cached.minY), cached.size)
        }
        let item = CYLAnimatedItemView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        item.image = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20)).image { _ in }
        item.layoutIfNeeded()
        item.badgeAttributes = attributes
        item.badgeValue = value
        item.layoutIfNeeded()
        let anchor = item.badgeAnchorView
        guard let badge = anchor.subviews.first(where: { !$0.isHidden }) else {
            return (.zero, .zero)
        }
        let frame = badge.frame
        let room = CGSize(width: ceil(max(0, frame.maxX - anchor.bounds.width, -frame.minX)), height: ceil(max(0, -frame.minY)))
        badgeRoomCache.setObject(NSValue(cgRect: CGRect(origin: CGPoint(x: room.width, y: room.height), size: frame.size)), forKey: key)
        return (room, frame.size)
    }

    // MARK: - Overrides

    /**
     * The size the tag needs for its title, icon (or animated icon), delete indicator and style, in every state.
     */
    open override var intrinsicContentSize: CGSize {
        var icon = animationView != nil
            ? animationSize : Self.iconSize(for: image ?? selectedImage ?? imageView.image, style: styleStorage)
        // An inline badge sits after the title: it needs no room beside the icon or above the title.
        let inline = Self.inlineBadgeSpace(style: styleStorage, hasTitle: !styleStorage.displayedTitle(forTitle: title).isEmpty,
                                           iconSize: icon, value: badgeValue, attributes: badgeAttributes)
        if icon != .zero && inline == 0 {
            let room = Self.badgeRoom(value: badgeValue, attributes: badgeAttributes)
            icon = CGSize(width: icon.width + room.width, height: icon.height + 2 * room.height)
        }
        let space = icon == .zero && !(title ?? "").isEmpty && inline == 0
            ? Self.titleBadgeSpace(value: badgeValue, attributes: badgeAttributes) : .zero
        var height = Self.heightWithTitleBadge(space, base: Self.height(forTitle: title, iconSize: icon, style: styleStorage,
                                                                        traitCollection: traitCollection),
                                               title: title ?? "", titleWidth: .greatestFiniteMagnitude,
                                               style: styleStorage, traitCollection: traitCollection)
        if inline > 0 {
            height = max(height, Self.badgeHeight(value: badgeValue, attributes: badgeAttributes))
        }
        return CGSize(width: Self.width(forTitle: title, iconSize: icon, showsDeleteIndicator: showsDeleteIndicator,
                                        style: styleStorage, traitCollection: traitCollection) + space.width + inline,
                      height: height)
    }

    open override func sizeThatFits(_ size: CGSize) -> CGSize {
        intrinsicContentSize
    }

    /**
     * The content's size without the current appearance's content insets (the base class's measuring hook).
     */
    /// The appearance's insets with left and right at least `resolvedItemContentHorizontalInset` (14 on a drawn Liquid Glass tag, 0 on flat).
    private func effectiveInsets(_ insets: UIEdgeInsets) -> UIEdgeInsets {
        let side = resolvedItemContentHorizontalInset
        return UIEdgeInsets(top: insets.top, left: max(insets.left, side), bottom: insets.bottom, right: max(insets.right, side))
    }

    open override func contentSizeThatFits(_ size: CGSize) -> CGSize {
        let insets = effectiveInsets(styleStorage.appearance(for: currentState).contentInsets)
        let size = intrinsicContentSize
        return CGSize(width: max(0, size.width - insets.left - insets.right),
                      height: max(0, size.height - insets.top - insets.bottom))
    }

    /**
     * The title (or the icon's `accessibilityLabel`) unless a label was set.
     */
    open override var accessibilityLabel: String? {
        get {
            super.accessibilityLabel ?? itemAccessibilityLabel()
        }
        set {
            super.accessibilityLabel = newValue
        }
    }

    /**
     * The title as shown, or the icon's `accessibilityLabel` for an icon-only tag.
     */
    open override func itemAccessibilityLabel() -> String? {
        let displayed = styleStorage.displayedTitle(forTitle: title)
        return displayed.isEmpty ? image?.accessibilityLabel : displayed
    }

    /**
     * The label, value and traits are computed when VoiceOver reads them (`accessibilityLabel`, `accessibilityValue`,
     * `accessibilityTraits`), so a label or traits set by the app are kept.
     */
    open override func updateItemAccessibility() {
        // Nothing to store: see the getters.
    }

    /**
     * For a tag made with a convenience initializer, the traits it was given plus selected and not enabled from its
     * state.
     */
    open override var accessibilityTraits: UIAccessibilityTraits {
        get {
            var traits = super.accessibilityTraits
            if addsStateTraits {
                if isSelected {
                    traits.insert(.selected)
                }
                if !isEnabled {
                    traits.insert(.notEnabled)
                }
            }
            return traits
        }
        set {
            super.accessibilityTraits = newValue
        }
    }

    open override var isSelected: Bool {
        didSet {
            updateAppearance()
        }
    }

    /**
     * The look of the state (selected, highlighted, enabled), from the style's appearance.
     */
    open override func itemStateDidChange() {
        super.itemStateDidChange()
        updateAppearance()
    }

    open override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateAppearance()
    }

    /**
     * CYLFlatDesignTabBarButton's `_updateLayout`, with the icon and title side by side (the base class's layout hook;
     * the insets come from the style's appearance for the current state). The image view and the animation view share
     * the icon frame: the base class shows the static image (or its placeholder) until the animation shows.
     */
    open override func layoutContent(in rect: CGRect) {
        contentLayoutDepth += 1
        defer { contentLayoutDepth -= 1 }
        layOutContentLeftToRight(in: rect)
        // [EN] Only the outermost pass mirrors. The first layout makes the badge's anchor, whose getter lays the tag out again
        //      from inside this pass: mirroring both passes put a right-to-left tag back on the left.
        // [CN] 只有最外层的一次布局做镜像。首次布局会创建角标锚点，它的 getter 在本次布局内部再次布局标签：两层都镜像会让
        //      从右到左的标签又回到左侧。
        guard mirrorsContent, contentLayoutDepth == 1 else {
            return
        }
        // The content was placed from the left edge: in a right-to-left layout it starts at the right edge.
        for view in [titleLabel, subtitleLabel, imageView, animationView, badgeAnchorViewIfBadged, trailingAccessoryView]
            .compactMap({ $0 }) where !view.frame.isEmpty {
            view.frame.origin.x = bounds.width - view.frame.maxX
        }
    }

    /// How many `layoutContent(in:)` calls are running, one inside the other.
    private var contentLayoutDepth = 0

    /// The badge's anchor, when the tag shows a badge (asking for the anchor of a tag without one would make it).
    private var badgeAnchorViewIfBadged: UIView? {
        badgeValue == nil ? nil : badgeAnchorView
    }

    /**
     * Whether the icon and the title are mirrored (placed from the right edge). The section headers set it on their title and fold
     * control while their own layout direction is right-to-left; the list sets it on its tags without editing icons.
     */
    var mirrorsContent = false {
        didSet {
            if oldValue != mirrorsContent {
                setNeedsLayout()
            }
        }
    }

    private func layOutContentLeftToRight(in rect: CGRect) {
        var width = bounds.width
        let height = bounds.height
        let style = styleStorage
        let state = currentState
        let insets = effectiveInsets(style.appearance(for: state).contentInsets)
        backgroundImageView.frame = bounds
        let deleteWidth = layOutDeleteIndicator(state: state, insets: insets)
        let indicatorFirst = showsDeleteIndicator && style.deleteIndicatorPlacement == .leading
        // The leading margin; `trailing` is the space after the content (the right inset, the delete indicator and the accessory).
        let margin = insets.left + (indicatorFirst ? deleteWidth : 0)
        let trailing = insets.right + (indicatorFirst ? 0 : deleteWidth) + layOutTrailingAccessory(insets: insets)
        let contentTop = insets.top
        let contentHeight = max(0, height - insets.top - insets.bottom)
        width -= trailing - margin
        let animated = animationView != nil
        let showsImage = animated || imageView.image != nil
        let showsTitle = !(titleLabel.text ?? "").isEmpty
        let iconSize = animated ? animationSize : Self.iconSize(for: imageView.image, style: style)
        if showsImage && style.fillsTagHeight(withIconSize: iconSize) {
            subtitleLabel.isHidden = true
            subtitleLabel.frame = .zero
            layOutTagHeightImage(showsTitle: showsTitle, margin: margin, trailing: trailing, insets: insets)
            return
        }
        // An inline badge sits after the content: its room is kept at the end, and the title is cut before it.
        let inlineSpace = Self.inlineBadgeSpace(style: style, hasTitle: showsTitle, iconSize: iconSize, value: badgeValue,
                                                attributes: badgeAttributes)
        width -= inlineSpace
        var spacing = showsImage && showsTitle ? style.imageTitleSpacing : 0
        if spacing > 0, inlineSpace == 0, !style.imagePlacement.cylIsVertical, style.imagePlacement != .trailing {
            // The badge sticks out after the icon: the title starts after it.
            spacing += Self.badgeRoom(value: badgeValue, attributes: badgeAttributes).width
        }

        // Without an icon the badge sits just after the title: that room is not the title's.
        let titleBadgeWidth = !showsImage && showsTitle && inlineSpace == 0
            ? Self.titleBadgeSpace(value: badgeValue, attributes: badgeAttributes).width : 0
        let available = max(0, width - 2 * margin - (showsImage ? iconSize.width + spacing : 0) - titleBadgeWidth)
        // A wrapping title is measured at the width it can have; otherwise on one line.
        let titleSize = showsTitle
            ? titleLabel.sizeThatFits(CGSize(width: style.titleWraps ? available : CGFloat.greatestFiniteMagnitude,
                                             height: style.titleWraps ? CGFloat.greatestFiniteMagnitude : height))
            : .zero
        var titleWidth = min(available, ceil(titleSize.width))
        let titleHeight = min(height, ceil(titleSize.height))
        // The title and the subtitle under it are one block, placed where a title alone is placed.
        var secondLine = showsTitle ? subtitle ?? "" : ""
        // The room the measurement gave the subtitle (`height(forTitle:subtitle:…)`): under a stacked icon the whole content
        // width; a title kept after an empty icon slot has that much less.
        let emptySlot = !showsImage && style.contentAlignment == .center && !style.layoutCentered
            ? style.imageSize.width + style.imageTitleSpacing : 0
        let textRoom = max(1, style.imagePlacement.cylIsVertical ? width - 2 * margin : available - emptySlot)
        var subtitleSize = secondLine.isEmpty ? .zero
            : Self.subtitleSize(secondLine, width: textRoom, style: style, traitCollection: traitCollection)
        if !secondLine.isEmpty {
            let stackedIcon = style.imagePlacement.cylIsVertical && showsImage ? iconSize.height + spacing : 0
            subtitleSize.height = fittingSubtitleHeight(subtitleSize.height,
                                                        room: contentHeight - stackedIcon - titleHeight - Self.subtitleSpacing)
            if subtitleSize.height == 0 {
                secondLine = ""
                subtitleSize = .zero
            }
        }
        var blockWidth = max(titleWidth, min(textRoom, subtitleSize.width))
        let blockHeight = titleHeight + (secondLine.isEmpty ? 0 : Self.subtitleSpacing + subtitleSize.height)

        var imageX: CGFloat = 0
        var titleX: CGFloat = 0
        var imageY = Self.centeredY(iconSize.height, contentTop: contentTop, contentHeight: contentHeight, height: height)
        var titleY = Self.centeredY(blockHeight, contentTop: contentTop, contentHeight: contentHeight, height: height)
        let leading = style.contentAlignment == .leading
        if style.imagePlacement.cylIsVertical {
            // Stacked: each centered (or at the leading margin), the group centered between the insets. The icon is not beside
            // the title, so the title has the whole content width.
            titleWidth = min(ceil(titleSize.width), max(0, width - 2 * margin))
            blockWidth = min(max(ceil(titleSize.width), subtitleSize.width), max(0, width - 2 * margin))
            imageX = leading ? margin : floor((width - iconSize.width) / 2)
            titleX = leading ? margin : floor((width - blockWidth) / 2)
            let group = (showsImage ? iconSize.height : 0) + spacing + (showsTitle ? blockHeight : 0)
            let top = Self.centeredY(group, contentTop: contentTop, contentHeight: contentHeight, height: height)
            if style.imagePlacement == .bottom {
                titleY = top
                imageY = top + (showsTitle ? blockHeight + spacing : 0)
            } else {
                imageY = top
                titleY = top + (showsImage ? iconSize.height + spacing : 0)
            }
        } else if showsImage && showsTitle {
            let group = iconSize.width + spacing + blockWidth
            // Centered, or from the leading margin (the title truncated above, so the icon after it stays visible).
            let start = leading ? margin : floor((width - group) / 2)
            if style.imagePlacement == .trailing {
                titleX = start
                imageX = titleX + blockWidth + spacing
            } else {
                imageX = start
                titleX = imageX + iconSize.width + spacing
            }
        } else if showsImage && leading {
            imageX = margin
        } else if showsTitle && leading {
            titleX = margin
            blockWidth = min(blockWidth, max(0, width - 2 * margin - titleBadgeWidth))
        } else if showsImage {
            imageX = style.layoutCentered ? floor((width - iconSize.width) / 2) : margin
        } else if showsTitle {
            titleX = style.layoutCentered ? floor((width - blockWidth - titleBadgeWidth) / 2)
                : margin + style.imageSize.width + style.imageTitleSpacing
            blockWidth = min(blockWidth, max(0, width - margin - titleX - titleBadgeWidth))
        }

        // Within the block both lines are centred, or start at its leading edge.
        let lineWidth = min(titleWidth, blockWidth)
        if showsTitle {
            titleLabel.frame = CGRect(x: titleX + (leading ? 0 : floor((blockWidth - lineWidth) / 2))
                                        + style.titlePositionAdjustment.horizontal,
                                      y: titleY + style.titlePositionAdjustment.vertical,
                                      width: lineWidth, height: titleHeight)
        } else {
            titleLabel.frame = .zero
        }
        layOutSubtitle(secondLine, under: titleLabel.frame, width: blockWidth,
                       x: titleX + style.titlePositionAdjustment.horizontal, size: subtitleSize)
        var inlineContentRight = max(titleLabel.frame.maxX, subtitleLabel.frame.maxX)
        if showsImage {
            var frame = CGRect(x: imageX + style.imagePositionAdjustment.horizontal,
                               y: imageY + style.imagePositionAdjustment.vertical,
                               width: iconSize.width, height: iconSize.height)
            // Only the size changes; x and y stay, as CYLFlatDesignTabBarItem.imageInsets.
            let imageInsets = style.imageInsets
            frame.size.width = max(0, frame.width - imageInsets.left - imageInsets.right)
            frame.size.height = max(0, frame.height - imageInsets.top - imageInsets.bottom)
            // The animation view and, under it, the static image (shown until the animation shows).
            animationView?.frame = frame
            placeImageView(frame)
            if inlineSpace == 0 {
                layOutBadge(anchor: frame)
            } else if !style.imagePlacement.cylIsVertical {
                // An icon on the same line may follow the title: the badge goes after both.
                inlineContentRight = max(inlineContentRight, frame.minX + iconSize.width)
            }
        } else {
            placeImageView(.zero)
            if inlineSpace == 0 {
                layOutBadge(anchor: showsTitle ? titleBadgeAnchor() : bounds.inset(by: insets))
            }
        }
        if inlineSpace > 0 {
            layOutInlineBadge(contentRight: inlineContentRight, style: style)
        }
        // Points, limited to half the height: 0 is square, half the height or more a capsule.
        // CYLAnimatedItemView applies it (limited to half the height) with the background and the border.
        itemCornerRadius = style.appearance(for: state).cornerRadius
        updateElevationPath()
    }

    /**
     * The height the subtitle takes: `needed`, or, in a tag too short for it (`maxItemHeight`), the whole lines that fit in
     * `room`, the height left under the title; 0 when not one does. A point short is rounding, not a cap.
     */
    private func fittingSubtitleHeight(_ needed: CGFloat, room: CGFloat) -> CGFloat {
        guard needed > room + 1 else {
            return needed
        }
        let line = styleStorage.scaledSubtitleFont(for: traitCollection).lineHeight
        return ceil(max(0, floor(room / line)) * line)
    }

    /**
     * The subtitle under `title`, in the block that starts at `x` and is `width` wide; `size` is its measured size.
     */
    private func layOutSubtitle(_ text: String, under title: CGRect, width: CGFloat, x: CGFloat, size: CGSize) {
        subtitleLabel.isHidden = text.isEmpty
        guard !text.isEmpty else {
            subtitleLabel.frame = .zero
            return
        }
        let style = styleStorage
        subtitleLabel.text = text
        subtitleLabel.font = style.scaledSubtitleFont(for: traitCollection)
        // [EN] One alignment rule for both lines. Leading: as the title, a label as wide as its one line, at the block's leading
        //      edge (the mirroring moves the frame), aligned as the title is. Centred: centred in the block.
        // [CN] 两行使用同一对齐规则。前沿对齐时与标题一致：单行标签宽度等于文字宽度，位于文本块前沿（镜像时移动 frame），对齐方式
        //      与标题相同。居中时在文本块内居中。
        let leading = style.contentAlignment == .leading
        subtitleLabel.textAlignment = leading ? titleLabel.textAlignment : .center
        let oneLine = size.height <= ceil(subtitleLabel.font.lineHeight)
        let shownWidth = leading && oneLine ? min(width, size.width) : width
        // A subtitle cut to the lines that fit ends in an ellipsis.
        let measured = Self.subtitleSize(text, width: shownWidth, style: style, traitCollection: traitCollection)
        subtitleLabel.lineBreakMode = measured.height > size.height ? .byTruncatingTail : .byWordWrapping
        subtitleLabel.textColor = decorationColor(style.subtitleTextColor, default: .secondaryLabel)
        subtitleLabel.frame = CGRect(x: x, y: title.maxY + Self.subtitleSpacing, width: shownWidth, height: size.height)
    }

    /**
     * The accessory at the trailing inset, centred vertically; returns the width it takes with the space before it
     * (0 without one or while the delete indicator shows).
     */
    private func layOutTrailingAccessory(insets: UIEdgeInsets) -> CGFloat {
        guard !showsDeleteIndicator, let image = styleStorage.trailingAccessoryImage else {
            trailingAccessoryView.frame = .zero
            return 0
        }
        let size = CGSize(width: ceil(image.size.width),
                          height: min(ceil(image.size.height), max(0, bounds.height - insets.top - insets.bottom)))
        trailingAccessoryView.frame = CGRect(x: bounds.width - insets.right - size.width, y: (bounds.height - size.height) / 2,
                                             width: size.width, height: size.height)
        trailingAccessoryView.tintColor = decorationColor(styleStorage.trailingAccessoryColor, default: .tertiaryLabel)
        // A direction-aware image (`chevron.forward`) points the other way in a mirrored tag.
        trailingAccessoryView.semanticContentAttribute = mirrorsContent ? .forceRightToLeft : .unspecified
        return Self.trailingAccessoryRoom(style: styleStorage)
    }

    /**
     * The color of the subtitle or the accessory, set or not. A disabled tag dims both with its title. A selected tag with a
     * filled background gives an unset one the title's color (the grays are unreadable there).
     */
    private func decorationColor(_ color: UIColor?, default defaultColor: UIColor) -> UIColor {
        let state = currentState
        if state == .disabled {
            return titleLabel.textColor
        }
        if let color {
            return color
        }
        let filled = state == .selected && (styleStorage.selectedAppearance.backgroundColor?.cgColor.alpha ?? 0) > 0
        return filled ? titleLabel.textColor : defaultColor
    }

    // MARK: - Private

    /**
     * The state used for the appearance: disabled wins over selected (as on UIControl).
     */
    private var currentState: UIControl.State {
        if !isEnabled {
            return .disabled
        }
        return isSelected ? .selected : .normal
    }

    private var animationSize: CGSize {
        styleStorage.resolvedAnimationSize
    }

    private static func iconSize(for image: UIImage?, style: CYLMenuStyle) -> CGSize {
        guard let image else {
            return .zero
        }
        if style.imageSize == .zero {
            return image.size
        }
        return style.imageSize
    }

    /**
     * The delete indicator's width, in a state.
     */
    /// The side of one editing icon (the edit icon or the cross), which its glyph fills: about the title's cap height
    /// (a quarter more, as SF Symbols sit beside text), so the style's spacing is exactly the space one sees.
    private static func editingIconSide(for state: UIControl.State, style: CYLMenuStyle,
                                        traitCollection: UITraitCollection?) -> CGFloat {
        ceil(style.titleFont(for: state, traitCollection: traitCollection).capHeight * 1.25)
    }

    /// The width of the two editing icons with the space between them.
    private static func editingIndicatorsWidth(for state: UIControl.State, style: CYLMenuStyle,
                                               traitCollection: UITraitCollection?) -> CGFloat {
        let insets = style.editingIndicatorInsets
        return max(0, insets.left) + 2 * editingIconSide(for: state, style: style, traitCollection: traitCollection)
            + max(0, style.editingIndicatorSpacing) + max(0, insets.right)
    }

    private static func deleteIndicatorWidth(for state: UIControl.State, style: CYLMenuStyle,
                                             traitCollection: UITraitCollection?) -> CGFloat {
        if style.deleteIndicatorWidth > 0 {
            return style.deleteIndicatorWidth
        }
        let font = style.deleteIndicatorFont(for: state, traitCollection: traitCollection)
        if style.deleteIndicatorImage != nil {
            return ceil(font.lineHeight) + 2 * style.deleteIndicatorPadding
        }
        if style.deleteIndicatorLineWidth > 0 {
            return ceil(font.lineHeight * 0.75) + 2 * style.deleteIndicatorPadding
        }
        return ceil((style.deleteIndicatorTitle as NSString).size(withAttributes: [.font: font]).width)
    }

    /**
     * The y that centers something `size` tall between the top and bottom content insets, or in the whole tag when it
     * does not fit between them.
     */
    private static func centeredY(_ size: CGFloat, contentTop: CGFloat, contentHeight: CGFloat, height: CGFloat) -> CGFloat {
        size <= contentHeight ? contentTop + floor((contentHeight - size) / 2) : floor((height - size) / 2)
    }

    /**
     * Bounds and center instead of frame, so that a transform (the fold chevron's 180° turn) is kept.
     */
    /**
     * `CYLMenuStyle.imageFillsTagHeight`: the image (or animated icon) a circle as tall as the tag at its leading edge,
     * the title after it, from the leading margin; the delete indicator is already in place.
     */
    private func layOutTagHeightImage(showsTitle: Bool, margin: CGFloat, trailing: CGFloat, insets: UIEdgeInsets) {
        let style = styleStorage
        let height = bounds.height
        let indicatorFirst = margin > insets.left
        let imageX = indicatorFirst ? margin - insets.left : 0
        let frame = CGRect(x: imageX, y: 0, width: height, height: height)
        animationView?.frame = frame
        placeImageView(frame)
        imageView.layer.cornerRadius = height / 2
        imageView.layer.masksToBounds = true
        imageView.contentMode = .scaleAspectFill
        layOutBadge(anchor: frame)
        if showsTitle {
            let x = frame.maxX + style.imageTitleSpacing
            let room = max(0, bounds.width - trailing - x)
            let size = titleLabel.sizeThatFits(CGSize(width: style.titleWraps ? room : CGFloat.greatestFiniteMagnitude,
                                                      height: style.titleWraps ? CGFloat.greatestFiniteMagnitude : height))
            let titleHeight = min(height, ceil(size.height))
            let contentHeight = max(0, height - insets.top - insets.bottom)
            titleLabel.frame = CGRect(
                x: x + style.titlePositionAdjustment.horizontal,
                y: Self.centeredY(titleHeight, contentTop: insets.top, contentHeight: contentHeight, height: height)
                    + style.titlePositionAdjustment.vertical,
                width: min(ceil(size.width), max(0, bounds.width - trailing - x)), height: titleHeight)
        } else {
            titleLabel.frame = .zero
        }
        itemCornerRadius = style.appearance(for: currentState).cornerRadius
        updateElevationPath()
    }

    /**
     * `CYLMenuStyle.elevation`: a shadow under the tag. The tag stops clipping to its bounds then (the shadow is outside
     * them); its background image clips itself to the corners instead.
     */
    private func applyElevation() {
        let elevation = styleStorage.elevation
        layer.masksToBounds = elevation <= 0
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = elevation > 0 ? 0.25 : 0
        layer.shadowOffset = CGSize(width: 0, height: elevation / 2)
        layer.shadowRadius = elevation / 2
        backgroundImageView.layer.masksToBounds = true
        updateElevationPath()
    }

    private func updateElevationPath() {
        backgroundImageView.layer.cornerRadius = layer.cornerRadius
        layer.shadowPath = styleStorage.elevation > 0
            ? UIBezierPath(roundedRect: bounds, cornerRadius: layer.cornerRadius).cgPath : nil
    }

    private func placeImageView(_ frame: CGRect) {
        imageView.bounds = CGRect(origin: .zero, size: frame.size)
        imageView.center = CGPoint(x: frame.midX, y: frame.midY)
    }

    /**
     * The delete indicator at the trailing (or leading) inset, its hit area and its cross; returns the width it takes
     * with the space before it (0 while hidden).
     */
    private func layOutDeleteIndicator(state: UIControl.State, insets: UIEdgeInsets) -> CGFloat {
        let style = styleStorage
        let width = bounds.width
        let height = bounds.height
        guard showsDeleteIndicator else {
            deleteIndicatorLabel.frame = .zero
            deleteIndicatorHitFrame = .zero
            renameIndicatorHitFrame = .zero
            crossLayer.path = nil
            return 0
        }
        let indicatorWidth = Self.deleteIndicatorWidth(for: state, style: style, traitCollection: traitCollection)
        if showsRenameIndicator {
            return layOutEditingIndicators(indicatorWidth: Self.editingIconSide(for: state, style: style, traitCollection: traitCollection),
                                           insets: insets)
        }
        renameIndicatorHitFrame = .zero
        let leadingIndicator = style.deleteIndicatorPlacement == .leading
        let indicatorX = leadingIndicator ? insets.left : max(insets.left, width - insets.right - indicatorWidth)
        let indicator = CGRect(x: indicatorX, y: insets.top, width: indicatorWidth,
                               height: max(0, height - insets.top - insets.bottom))
        deleteIndicatorLabel.frame = indicator
        if leadingIndicator {
            deleteIndicatorHitFrame = CGRect(x: 0, y: 0, width: min(width, indicator.maxX + style.imageTitleSpacing),
                                             height: height)
        } else {
            let hitX = max(0, indicatorX - style.imageTitleSpacing)
            deleteIndicatorHitFrame = CGRect(x: hitX, y: 0, width: width - hitX, height: height)
        }
        // A drawn cross: a square centered in the area, inset by the padding.
        var side = max(0, min(indicator.width, indicator.height) - 2 * style.deleteIndicatorPadding)
        if style.deleteIndicatorLineWidth > 0 && style.deleteIndicatorWidth <= 0 {
            side = max(0, indicator.width - 2 * style.deleteIndicatorPadding)
        }
        let square = CGRect(x: indicator.midX - side / 2, y: indicator.midY - side / 2, width: side, height: side)
        let cross = UIBezierPath()
        cross.move(to: square.origin)
        cross.addLine(to: CGPoint(x: square.maxX, y: square.maxY))
        cross.move(to: CGPoint(x: square.maxX, y: square.minY))
        cross.addLine(to: CGPoint(x: square.minX, y: square.maxY))
        crossLayer.frame = bounds
        crossLayer.path = cross.cgPath
        // The image: a square inside the indicator (in the label's coordinates): the padding is beside it, not above it,
        // so a one-line tag keeps the full line height for it.
        let imageSide = max(0, min(indicator.width - 2 * style.deleteIndicatorPadding, indicator.height))
        deleteIndicatorImageView.frame = CGRect(x: (indicator.width - imageSide) / 2, y: (indicator.height - imageSide) / 2,
                                                width: imageSide, height: imageSide)
        return indicatorWidth + style.imageTitleSpacing
    }

    /**
     * The pencil and the cross of `editingIndicatorsView`, each `indicatorWidth` wide, at the delete indicator's place;
     * the pencil's tap area is on its side, the cross's on the other. Returns the width they take with their spacing.
     */
    private func layOutEditingIndicators(indicatorWidth: CGFloat, insets: UIEdgeInsets) -> CGFloat {
        let style = styleStorage
        // The style's spaces: between the two icons (editingIndicatorSpacing, the stack view's spacing) and around them
        // (editingIndicatorInsets, the stack view's margins in the tag).
        let spacing = max(0, style.editingIndicatorSpacing)
        let margins = UIEdgeInsets(top: max(0, style.editingIndicatorInsets.top), left: max(0, style.editingIndicatorInsets.left),
                                   bottom: max(0, style.editingIndicatorInsets.bottom), right: max(0, style.editingIndicatorInsets.right))
        let total = margins.left + 2 * indicatorWidth + spacing + margins.right
        let leading = style.deleteIndicatorPlacement == .leading
        let x = leading ? insets.left : max(insets.left, bounds.width - insets.right - total)
        let outer = CGRect(x: x, y: insets.top, width: total, height: max(0, bounds.height - insets.top - insets.bottom))
        let area = outer.inset(by: margins)
        editingIndicatorsView.stackView.spacing = spacing
        editingIndicatorsView.frame = area
        // The glyph fills its slot: no hidden margin around it, so the spaces are the style's.
        let side = max(0, min(indicatorWidth, area.height))
        // Each icon fills its slot (the stack view otherwise keeps its own small size, centered, and the leftover width
        // shows as a gap after the cross), and the style's spacing is the space after the first icon (`append` set a
        // custom spacing of 0 there, which wins over `stackView.spacing`).
        let items = editingIndicatorsView.itemViews
        for icon in items {
            if icon.iconSize.width != side {
                icon.iconSize = CGSize(width: side, height: side)
            }
            setSlotConstraints(of: icon, side: indicatorWidth, height: area.height)
        }
        if let first = items.first {
            editingIndicatorsView.stackView.setCustomSpacing(spacing, after: first)
        }
        deleteIndicatorLabel.frame = .zero
        crossLayer.path = nil
        // The pencil first, then the cross (left to right); each tap area reaches its own edge of the tag.
        let middle = area.minX + indicatorWidth + spacing / 2
        let start = max(0, outer.minX - style.imageTitleSpacing)
        renameIndicatorHitFrame = CGRect(x: start, y: 0, width: middle - start, height: bounds.height)
        deleteIndicatorHitFrame = CGRect(x: middle, y: 0, width: bounds.width - middle, height: bounds.height)
        if leading {
            renameIndicatorHitFrame = CGRect(x: 0, y: 0, width: middle, height: bounds.height)
            deleteIndicatorHitFrame = CGRect(x: middle, y: 0, width: outer.maxX + style.imageTitleSpacing - middle, height: bounds.height)
        }
        return total + style.imageTitleSpacing
    }

    /**
     * The anchor of a tag without an icon: the title, wider by the part of the badge CYLBadge draws inside its anchor, so the whole badge
     * sits after the title.
     */
    private func titleBadgeAnchor() -> CGRect {
        var anchor = titleLabel.frame
        if badgeValue != nil {
            let metrics = Self.badgeMetrics(value: badgeValue, attributes: badgeAttributes)
            anchor.size.width += max(0, metrics.size.width - metrics.outer.width)
        }
        return anchor
    }

    /**
     * The base class's badge (CYLBadge, on `badgeAnchorView`) sits at the top trailing corner of `anchor`: the icon, or
     * the title (see `titleBadgeAnchor`) when there is no icon.
     */
    private func layOutBadge(anchor: CGRect) {
        badgeAnchorView.frame = anchor
    }

    /**
     * An inline badge (`CYLMenuStyle.badgePlacement`): `imageTitleSpacing` after `contentRight` (the content is laid out left to
     * right here; a right-to-left list mirrors it afterwards), centred on the title. CYLBadge centres its badge 2 points right of the
     * anchor's top right corner (plus the app's `centerOffset`) and shows it only on an anchor wider than 10 points, so the anchor is
     * `inlineBadgeAnchorWidth` wide, ends 2 points before the badge's centre, and has its top at the title's centre.
     */
    private func layOutInlineBadge(contentRight: CGFloat, style: CYLMenuStyle) {
        let badgeWidth = Self.badgeMetrics(value: badgeValue, attributes: badgeAttributes).size.width
        let left = contentRight + style.imageTitleSpacing
        let width = Self.inlineBadgeAnchorWidth
        layOutBadge(anchor: CGRect(x: left + badgeWidth / 2 - 2 - width, y: titleLabel.frame.midY, width: width, height: 1))
    }

    /// CYLBadge shows a badge only on an anchor wider than 10 points.
    private static let inlineBadgeAnchorWidth: CGFloat = 12

    private func applyStyleAnimationSpeed() {
        guard followsStyleAnimationSpeed else {
            return
        }
        let speed = styleStorage.animationSpeed
        isApplyingStyleAnimationSpeed = true
        animationSpeed = speed > 0 ? speed : 1
        isApplyingStyleAnimationSpeed = false
    }

    private func updateAppearance() {
        let style = styleStorage
        let state = currentState
        let appearance = style.appearance(for: state)
        // The base class chooses the icon (the image, the selected image or its placeholder; disabled wins over selected, `disabledWinsImage`),
        // dims the animation while disabled (`itemDisabledAnimationAlpha`) and shows the state's frame (`showsLastFrameWhenSelected`).
        // Colors go to the item by its channels. Precedence (the item's): its own `itemAppearance` > the style's EXPLICIT colors (`setSubclassTitleColor` /
        // `setSubclassIconColor`) > the stack's > this class's built-ins (`applyTitleTintColor` / `applyIconTintColor`: the effective colors) > the component's.
        // The item adapts the explicit ones in dark mode on drawn glass or a flat fill (and not the built-ins; a tag with no fill is not adapted). The tag never sets `animationTint` or `itemAppearance`.
        titleLabel.text = style.displayedTitle(forTitle: title)
        titleLabel.font = style.titleFont(for: state, traitCollection: traitCollection)

        // The background is CYLAnimatedItemView's: flat color, or Liquid Glass tinted with it where the system draws it. Where glass is drawn only an
        // EXPLICIT color tints it; an unset one is nil, so the item's default tint applies. The pressed color (`style.highlightedBackgroundColor`) is the
        // item's `itemHighlightedBackgroundColor`. Flat (also where the system draws no glass) keeps the effective color.
        itemBackgroundStyle = style.backgroundStyle == .liquidGlass ? .liquidGlass : .flat
        let drawsGlass = drawsLiquidGlass
        itemBackgroundColor = drawsGlass ? appearance.explicitBackgroundColor : appearance.backgroundColor
        itemHighlightedBackgroundColor = style.highlightedBackgroundColor
        // A selected Liquid Glass tag keeps its full color (tint alpha 1, still glass); the other states tint at the item's default share.
        itemGlassTintAlpha = state == .selected ? 1 : nil
        for tagState in Self.states {
            let stateAppearance = style.appearance(for: tagState)
            setSubclassTitleColor(stateAppearance.explicitTextColor, for: tagState)
            setSubclassIconColor(style.explicitIconColor(for: tagState), for: tagState)
        }
        applyTitleTintColor(appearance.textColor)
        applyIconTintColor(style.iconColor(for: state))
        // The delete indicator's elements: the style's `deleteIndicatorColor`, else the state's explicit text color, is explicit (the item adapts it in dark mode on
        // drawn glass or a flat fill); the state's text color is the built-in (as it is).
        for role in Self.indicatorRoles {
            for tagState in Self.states {
                setSubclassColor(style.deleteIndicatorColor ?? style.appearance(for: tagState).explicitTextColor, for: tagState, role: role)
            }
            applyBuiltInColor(appearance.textColor, role: role)
        }
        backgroundImageView.image = appearance.backgroundImage
        backgroundImageView.isHidden = appearance.backgroundImage == nil
            || (isHighlighted && style.highlightedBackgroundColor != nil)
        let indicatorImage = style.deleteIndicatorImage
        let drawsCross = style.deleteIndicatorLineWidth > 0 && indicatorImage == nil
        // Kept visible (and empty) under a drawn cross or an image, so that a tap on it still reaches the accessory.
        // With the rename indicator, editingIndicatorsView draws both icons instead.
        let editingIcons = showsDeleteIndicator && showsRenameIndicator
        deleteIndicatorLabel.isHidden = !showsDeleteIndicator || editingIcons
        deleteIndicatorLabel.text = showsDeleteIndicator && !drawsCross && indicatorImage == nil ? style.deleteIndicatorTitle : nil
        deleteIndicatorImageView.image = indicatorImage
        deleteIndicatorImageView.isHidden = !showsDeleteIndicator || indicatorImage == nil || editingIcons
        if editingIcons || editingIndicatorsViewIsLoaded {
            editingIndicatorsView.isHidden = !editingIcons
        }
        // A title that may wrap (CYLMenuStyle.titleMaxLines) takes that many lines (UIKit counts 0 as "as many as it needs").
        titleLabel.numberOfLines = style.titleMaxLines == CYLTagTitleMaxLines.unlimited ? Self.uiKitUnlimitedLines : style.titleMaxLines
        titleLabel.lineBreakMode = style.titleMaxLines == CYLTagTitleMaxLines.unlimited ? .byWordWrapping : .byTruncatingTail
        trailingAccessoryView.image = style.trailingAccessoryImage
        trailingAccessoryView.isHidden = style.trailingAccessoryImage == nil || showsDeleteIndicator
        applyElevation()
        deleteIndicatorLabel.accessibilityLabel = showsDeleteIndicator ? CYLMenuLocalizedString("CYLMenuDeleteTag") : nil
        let placement: CYLAnimatedItemAccessoryPlacement = style.deleteIndicatorPlacement == .leading ? .leading : .trailing
        if accessoryPlacement != placement {
            accessoryPlacement = placement
        }
        crossLayer.isHidden = !showsDeleteIndicator || !drawsCross || editingIcons
        crossLayer.lineWidth = style.deleteIndicatorLineWidth
        let imageRadius = style.imageCornerRadius
        if !style.imageFillsTagHeight {
            // (An image that fills the tag's height is a circle: layOutTagHeightImage rounds it.)
            imageView.layer.cornerRadius = imageRadius > 0
                ? min(imageRadius, min(style.imageSize.width, style.imageSize.height) / 2) : 0
            imageView.layer.masksToBounds = imageRadius > 0
            if imageRadius > 0 {
                imageView.contentMode = .scaleAspectFill
            }
        }
        deleteIndicatorLabel.font = style.deleteIndicatorFont(for: state, traitCollection: traitCollection)
        // Under drawn glass only an explicit border is handed over (the built-in one would hide the shared glass rim); flat keeps the effective border.
        let borderColor = drawsGlass ? appearance.glassBorderColor : appearance.borderColor
        let borderWidth = borderColor != nil ? (drawsGlass ? appearance.glassBorderWidth : appearance.borderWidth) : 0
        // Increase Contrast: the item draws the outline (`showsOutlineWhenIncreaseContrast`).
        itemBorderColor = borderColor
        itemBorderWidth = borderWidth
        invalidateIntrinsicContentSize()
        setNeedsLayout()
    }
}

extension CYLTagImagePlacement {

    /**
     * True for `.top` and `.bottom`: the icon and the title are stacked.
     */
    var cylIsVertical: Bool {
        self == .top || self == .bottom
    }
}

extension CYLMenuStyle {

    /**
     * Whether an icon of this size is drawn by `imageFillsTagHeight` (a leading icon beside the title).
     */
    func fillsTagHeight(withIconSize iconSize: CGSize) -> Bool {
        imageFillsTagHeight && imagePlacement == .leading && iconSize != .zero
    }
}

/**
 * The one-line size of a title in a font, kept: measuring a list asks for the same text once per control state, for the width and
 * the height, and again at every new list width.
 */
private enum CYLTagTextSize {

    private final class Key: NSObject {
        let text: String
        let font: UIFont

        init(_ text: String, _ font: UIFont) {
            self.text = text
            self.font = font
        }

        override var hash: Int {
            text.hashValue ^ font.hash
        }

        override func isEqual(_ object: Any?) -> Bool {
            guard let other = object as? Key else {
                return false
            }
            return text == other.text && font == other.font
        }
    }

    private static let cache: NSCache<Key, NSValue> = {
        let cache = NSCache<Key, NSValue>()
        cache.countLimit = 2000
        return cache
    }()

    static func size(of text: String, font: UIFont) -> CGSize {
        let key = Key(text, font)
        if let size = cache.object(forKey: key) {
            return size.cgSizeValue
        }
        let size = (text as NSString).size(withAttributes: [.font: font])
        cache.setObject(NSValue(cgSize: size), forKey: key)
        return size
    }
}
