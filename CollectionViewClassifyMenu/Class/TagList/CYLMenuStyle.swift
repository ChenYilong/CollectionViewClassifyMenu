//
//  CYLMenuStyle.swift
//  CollectionViewClassifyMenu
//
//  Appearance of CYLTagListView. Copy a preset and change what you need.
//
//  Each tag is drawn like a CYLFlatDesignTabBarItem of CYLTabBarController, laid out horizontally (icon, then title)
//  instead of vertically: per-state title text attributes and icon colors, image/title position adjustments, image
//  insets and layoutCentered for icon-only or title-only tags. Its box (background, border, corner radius, margin) is
//  configured like a CYLBadgeView, through one CYLTagAppearance per state.
//  Translated from Objective-C to Swift (2026, docs/Swift-Migration.md).
//

import UIKit
// CYLAnimatedItemView.isLiquidGlassActive() (the rule for Liquid Glass): the module choice of CYLTagButton.swift, since Swift
// Package Manager does not see another file's imports.
#if canImport(CYLAnimatedItemViews)
import CYLAnimatedItem
import CYLAnimatedItemViews
#elseif canImport(CYLAnimatedItem)
import CYLAnimatedItem
#else
import CYLTabBarController
#endif

/**
 * Where a tag's icon goes relative to its title.
 */
@objc public enum CYLTagImagePlacement: Int {
    /**
     * Icon, then title (the default).
     */
    case leading = 0
    /**
     * Title, then icon, e.g. "更多 ⌄".
     */
    case trailing
    /**
     * The icon above the title, both centered, as a tab bar item or a placeholder (raw value 2).
     */
    case top
    /**
     * The icon below the title, both centered (raw value 3).
     */
    case bottom
}

/**
 * Where a tag's content (its icon and title, in the order of `CYLTagImagePlacement`) sits in the tag.
 */
@objc public enum CYLTagContentAlignment: Int {
    /**
     * Centered in the tag (the default).
     */
    case center = 0
    /**
     * At the leading margin: the title (or the icon) starts there and the other follows it, e.g. a search suggestion
     * "苹果官方社区… [热]" whose title is truncated so the icon after it stays visible.
     */
    case leading
}

/**
 * What a tag's background is made of.
 */
@objc public enum CYLTagBackgroundStyle: Int {
    /**
     * The solid color of each state's appearance (the default).
     */
    case flat = 0
    /**
     * A Liquid Glass material behind the content, tinted with the state's EXPLICIT `backgroundColor` (an unset one is ignored: frosted default), drawn only where the system
     * draws Liquid Glass (`CYLAnimatedItemView.isLiquidGlassActive()`: iOS 26 and later, the rule of CYLTabBarController);
     * elsewhere the style is ignored and the tag stays flat.
     */
    case liquidGlass
}

/**
 * How the tags of a row line up (AndroidTagView's container_gravity).
 */
@objc public enum CYLTagRowAlignment: Int {
    /**
     * From the leading edge (the default).
     */
    case leading = 0
    /**
     * Centered.
     */
    case center
    /**
     * From the trailing edge: each row's first tag at the trailing edge, the next ones before it (AndroidTagView's
     * container_gravity="right").
     */
    case trailing
}

/**
 * Where a deletable tag's delete indicator is.
 */
@objc public enum CYLTagDeleteIndicatorPlacement: Int {
    /**
     * After the title (the default).
     */
    case trailing = 0
    /**
     * Before the content, as AndroidTagView's cross in right-to-left tags.
     */
    case leading
}

/**
 * Where a tag's badge (CYLBadge) sits.
 */
@objc public enum CYLTagBadgePlacement: Int {
    /**
     * On the trailing top corner of the icon, or of the title without one, with room above it (the default).
     */
    case topTrailing = 0
    /**
     * Inside the tag after the title (before it in a right-to-left layout), `imageTitleSpacing` away and centred on the title,
     * like a trailing "HOT" picture: the tag gets wider and no taller, and a long title is cut before the badge. A tag without
     * a title, or with an image that fills the tag's height, keeps `topTrailing`.
     */
    case inline
}

/**
 * The look of a `CYLTagListView`'s tags, section headers and fold controls. Gray bordered tags with a green selection
 * by default (`CYLMenuStyle()`); copy a preset (`tagCloud()`, `tagContainer()`, `gridStyle(itemsPerRow:)`) and change
 * what you need.
 */
@objc(CYLMenuStyle)
open class CYLMenuStyle: NSObject, NSCopying {

    private static let appTintColor = UIColor.cylAppTint
    private static let defaultDeleteIndicatorTitle = "\u{00D7}"

    // MARK: Tag box and text, per state (CYLBadgeAppearance)

    /**
     * Normal tags. The appearance objects belong to the style: change their properties.
     */
    open private(set) var normalAppearance: CYLTagAppearance

    /**
     * Selected tags.
     */
    open private(set) var selectedAppearance: CYLTagAppearance

    /**
     * Disabled tags.
     */
    open private(set) var disabledAppearance: CYLTagAppearance

    /**
     * The background of a tag while a finger is on it (as android-tagview's layoutColorPress). `nil` (the default)
     * keeps the state's background.
     */
    open var highlightedBackgroundColor: UIColor?

    /**
     * The content insets of every state's appearance at once (as android-tagview's textPadding…); reading it gives the
     * normal appearance's. {5, 10, 5, 10} by default.
     */
    open var tagContentInsets: UIEdgeInsets {
        get {
            normalAppearance.contentInsets
        }
        set {
            for appearance in allAppearances {
                appearance.contentInsets = newValue
            }
        }
    }

    // MARK: Delete indicator (deletable tags)

    /**
     * Shown after the title of a deletable tag (`menuItemIsDeletable(at:)`, `CYLTag.isDeletable`); a tap on it deletes
     * the tag. Defaults to "×" (as android-tagview's deleteIcon).
     */
    open var deleteIndicatorTitle = CYLMenuStyle.defaultDeleteIndicatorTitle

    /**
     * Its color; `nil` (the default) uses the state's text color.
     */
    open var deleteIndicatorColor: UIColor?

    /**
     * Its font; `nil` (the default) uses the state's title font. Scaled for Dynamic Type as the title is.
     */
    open var deleteIndicatorFont: UIFont?

    /**
     * Draws the delete indicator as a cross of two lines this wide instead of `deleteIndicatorTitle` (AndroidTagView's
     * tag_cross_line_width); 0 (the default) draws the title.
     */
    open var deleteIndicatorLineWidth: CGFloat = 0

    /**
     * The width of the delete indicator's area (tag_cross_width); 0 (the default) fits the title, or the font's line
     * height for a drawn cross.
     */
    open var deleteIndicatorWidth: CGFloat = 0

    /**
     * Space between the area's edges and a drawn cross (tag_cross_area_padding). 0 by default.
     */
    open var deleteIndicatorPadding: CGFloat = 0

    /**
     * The space between the two editing icons of a renamable tag in `CYLTagListView`'s editing mode (the edit icon and
     * the delete icon, `CYLTagButton.editingIndicatorsView`, a `CYLAnimatedItemStackView`). 10 points by default; a
     * negative value is 0.
     */
    @objc open var editingIndicatorSpacing: CGFloat = 10

    /**
     * The image of a section header's clear button (`CYLMenuDataSource.menuShowsClearButton(forSection:)`); nil: the
     * bundle's trash icon ("cyl_trash"), drawn as a template.
     */
    @objc open var clearButtonImage: UIImage?

    /**
     * The color of the clear button; nil: `headerTextColor`.
     */
    @objc open var clearButtonColor: UIColor?

    /**
     * The margins around the two editing icons as a whole (the stack view `CYLTagButton.editingIndicatorsView`): left
     * from the title, right to the tag's padding, top and bottom within the tag. Left 4 and right 0 points by default
     * (the tag's own padding follows the cross); negative values are 0. With `editingIndicatorSpacing` (between the
     * icons) it sets every space of the icons.
     */
    @objc open var editingIndicatorInsets = UIEdgeInsets(top: 0, left: 4, bottom: 0, right: 0)

    /**
     * After the title (the default) or before the content.
     */
    open var deleteIndicatorPlacement: CYLTagDeleteIndicatorPlacement = .trailing

    /**
     * Where the tags' badges sit: on the icon's or title's trailing top corner (the default) or inside the tag after the
     * title (`CYLTagBadgePlacement`). Used by `CYLTagListView` and `CYLTagButton`.
     */
    open var badgePlacement: CYLTagBadgePlacement = .topTrailing

    // MARK: Touch ripple (AndroidTagView)

    /**
     * A circle that grows from the touch point while a tag is pressed (tag_ripple_color); `nil` (the default) for none.
     */
    open var rippleColor: UIColor?

    /**
     * Its opacity at the start, 0...1 (tag_ripple_alpha). 0.2 by default.
     */
    open var rippleAlpha: CGFloat = 0.2

    /**
     * How long it grows, in seconds (tag_ripple_duration). 1 by default.
     */
    open var rippleDuration: TimeInterval = 1

    // MARK: Titles

    /**
     * Titles longer than this many characters are cut to this length, the last three being "..." (tag_max_length); 0 (the
     * default) keeps them.
     */
    open var maximumTitleLength = 0

    /**
     * Shows each title's characters in reverse order (AndroidTagView's tag_support_letters_rlt). False by default.
     */
    open var reversesTitleCharacters = false

    // MARK: Rows and section headers

    /**
     * How the tags of a row line up: leading (the default), centered or trailing.
     */
    open var rowAlignment: CYLTagRowAlignment = .leading

    /**
     * A bar before each section title, as in a "| 热门搜索" header; `nil` (the default) for none.
     */
    open var headerIndicatorColor: UIColor?

    /**
     * The bar's size, {3, 16} by default.
     */
    open var headerIndicatorSize = CGSize(width: 3, height: 16)

    /**
     * Rounds the icon's corners (AndroidTagView's round avatars): half the icon's size or more makes it a circle. 0 by
     * default.
     */
    open var imageCornerRadius: CGFloat = 0

    // MARK: Title and icon (CYLFlatDesignTabBarItem)

    /**
     * Space between the icon and the title, 4 by default.
     */
    open var imageTitleSpacing: CGFloat = 4

    /**
     * Icon size. `.zero` uses the image's own size. 14 × 14 by default.
     */
    open var imageSize = CGSize(width: 14, height: 14)

    /**
     * Shrinks the icon from its slot without moving it, as `CYLFlatDesignTabBarItem.imageInsets`.
     */
    open var imageInsets: UIEdgeInsets = .zero

    /**
     * Moves the title from its computed position.
     */
    open var titlePositionAdjustment: UIOffset = .zero

    /**
     * Moves the icon from its computed position.
     */
    open var imagePositionAdjustment: UIOffset = .zero

    /**
     * The icon before (default) or after the title, or above (`.top`) or below (`.bottom`) it.
     */
    open var imagePlacement: CYLTagImagePlacement = .leading

    /**
     * True: a leading image is a circle as tall as the tag, at its leading edge, and the title follows it
     * (`imageSize`, `imageInsets` and the leading content inset do not apply to it); AndroidTagView's avatar. Default false.
     */
    open var imageFillsTagHeight = false

    /**
     * The most lines a title may take: a title too wide for its tag wraps onto more lines, up to this number, and the tag
     * grows taller; beyond it the title is truncated. Default `CYLTagTitleMaxLines.single` (1, one line, truncated).
     * `CYLTagTitleMaxLines.unlimited` shows every line. The list measures the taller tag at the width it gets. The number
     * is the app's choice; a value below 1 is 1.
     */
    open var titleMaxLines = CYLTagTitleMaxLines.single {
        didSet {
            if titleMaxLines < CYLTagTitleMaxLines.single {
                titleMaxLines = CYLTagTitleMaxLines.single
            }
        }
    }

    /**
     * True: a title too wide for its row wraps onto as many lines as it needs and the tag grows taller, instead of being
     * truncated (AndroidTagView's tag_text_wrap): the same as `titleMaxLines` = `CYLTagTitleMaxLines.unlimited`; false:
     * one line. The list measures the taller tag at the width it gets. Default false.
     */
    open var titleWraps: Bool {
        get { titleMaxLines != CYLTagTitleMaxLines.single }
        set { titleMaxLines = newValue ? CYLTagTitleMaxLines.unlimited : CYLTagTitleMaxLines.single }
    }

    /**
     * A shadow under each tag, as Android's elevation in points (AndroidTagView's tag_elevation): offset down by half of
     * it and blurred by it. Default 0, no shadow.
     */
    open var elevation: CGFloat = 0

    /**
     * An image drawn as the delete indicator instead of `deleteIndicatorTitle` or the drawn cross (AndroidTagView's
     * tag_cross drawable), a square as tall as a line of the indicator font, plus `deleteIndicatorPadding` on each side.
     * Default nil.
     */
    open var deleteIndicatorImage: UIImage?

    // MARK: Subtitle and trailing accessory

    /**
     * [EN] True: an item's subtitle (`CYLTagItemKey.subtitle`, `CYLTag.subtitle`, `menuSubtitleForItem(at:)`) is also shown as a small
     * second line under its title, in `subtitleFont` and `subtitleTextColor`; the long-press callout stays as it is. VoiceOver reads
     * "title, subtitle", and Voice Control keeps the title as the item's name. Not shown under an image that fills the tag's height
     * (`imageFillsTagHeight`). Default false.
     * [CN] 为 true 时，条目的副标题（`CYLTagItemKey.subtitle`、`CYLTag.subtitle`、`menuSubtitleForItem(at:)`）同时以
     * `subtitleFont`、`subtitleTextColor` 显示为标题下方的小号第二行；长按气泡保持不变。VoiceOver 朗读“标题, 副标题”，
     * Voice Control 仍以标题作为条目名称。图片占满标签高度（`imageFillsTagHeight`）时不显示。默认 false。
     */
    @objc open var showsSubtitle = false

    /**
     * [EN] The font of the subtitle line, scaled for Dynamic Type and Bold Text as the other fonts. Default the system font of
     * 13 points. The subtitle wraps onto as many lines as it needs. In a tag that `CYLTagListView.maxItemHeight` makes too short
     * for them, it is cut to the lines that fit under the title, and is not shown when not one does.
     * [CN] 副标题行的字体，与其他字体一样随动态字体和粗体文本缩放。默认 13 号系统字体。副标题按需换行。标签被
     * `CYLTagListView.maxItemHeight` 限高而放不下时，只显示标题下方放得下的行数，一行也放不下则不显示。
     */
    @objc open var subtitleFont = UIFont.systemFont(ofSize: 13)

    /**
     * [EN] The subtitle's color. nil (the default): `UIColor.secondaryLabel`, and the title's color while the item is selected on a
     * filled background. A disabled item draws it in its title's color. A color set here is used as it is: unlike the title and
     * icon colors, it is not adapted in dark mode on glass or on a flat fill.
     * [CN] 副标题颜色。nil（默认）：`UIColor.secondaryLabel`；条目处于选中状态且有填充背景时跟随标题颜色。条目禁用时跟随标题颜色。
     * 此处设置的颜色按原样使用：与标题、图标颜色不同，深色模式下在玻璃或扁平填充上不做调整。
     */
    @objc open var subtitleTextColor: UIColor?

    /**
     * [EN] A decorative image at the item's trailing edge (a disclosure chevron), vertically centred, at its own size (scaled down
     * to fit a shorter content area); the title gets that width plus `imageTitleSpacing` less room. Hidden while the delete or
     * rename indicators show, mirrored in right-to-left, not an accessibility element. With `numberOfItemsPerRow` 1 it is the
     * row's trailing edge. Set it on the list's style, a section's or an item's (`CYLTagItemKey.style`; `NSNull` in that dictionary
     * removes it for that item). Default nil, none.
     * [CN] 位于条目后沿的装饰图片（如披露箭头），垂直居中，按自身尺寸显示（内容区较矮时等比缩小）；标题可用宽度减少图片宽度加
     * `imageTitleSpacing`。显示删除或重命名指示器时隐藏，从右到左布局中镜像，不是无障碍元素。`numberOfItemsPerRow` 为 1 时即行的
     * 后沿。可设在列表、分区或条目样式（`CYLTagItemKey.style`；字典中传 `NSNull` 为该条目去掉）。默认 nil，不显示。
     */
    @objc open var trailingAccessoryImage: UIImage?

    /**
     * [EN] The tint of a template `trailingAccessoryImage`. nil (the default): `UIColor.tertiaryLabel`, and the title's color while
     * the item is selected on a filled background. A disabled item tints it with its title's color. A color set here is used as it
     * is: it is not adapted in dark mode on glass or on a flat fill.
     * [CN] 模板类型 `trailingAccessoryImage` 的着色。nil（默认）：`UIColor.tertiaryLabel`；条目处于选中状态且有填充背景时跟随标题颜色。
     * 条目禁用时跟随标题颜色。此处设置的颜色按原样使用：深色模式下在玻璃或扁平填充上不做调整。
     */
    @objc open var trailingAccessoryColor: UIColor?

    /**
     * For a tag with only an icon or only a title: true (the default) centers it; false keeps it where it would be with
     * both, the title after an empty icon slot, the icon at the leading margin (as
     * `CYLFlatDesignTabBarItem.layoutCentered = NO`).
     */
    open var layoutCentered = true

    /**
     * Where the icon and title sit together: `.center` (the default) centers them; `.leading` puts them at the leading
     * margin, without an empty icon slot before a title alone. A title too long for the tag is truncated with an
     * ellipsis, so its icon stays visible.
     */
    open var contentAlignment: CYLTagContentAlignment = .center

    /**
     * The tag background: `.flat` (the default) is the solid color of each state's appearance; `.liquidGlass` draws a
     * Liquid Glass material behind the content, tinted with the state's explicit `backgroundColor` (an unset one is ignored, so the
     * backdrop shows through the item's low-alpha default tint `CYLAnimatedItemView.defaultGlassTint`) and clipped to the corner radius. Where the system draws no Liquid Glass the style is ignored (`resolvedBackgroundStyle`).
     */
    open var backgroundStyle: CYLTagBackgroundStyle = .flat

    /**
     * The tint alpha of the default Liquid Glass in light mode, 0.10: forwards to `CYLAnimatedItemView.defaultGlassTintAlphaLight`, which owns the default
     * (a tag or a board with no background color hands the item nil).
     */
    @available(*, deprecated, renamed: "CYLAnimatedItemView.defaultGlassTintAlphaLight")
    public static let defaultGlassTintAlphaLight: CGFloat = CYLAnimatedItemView.defaultGlassTintAlphaLight
    /**
     * The tint alpha of the default Liquid Glass in dark mode, 0.04: forwards to `CYLAnimatedItemView.defaultGlassTintAlphaDark`.
     */
    @available(*, deprecated, renamed: "CYLAnimatedItemView.defaultGlassTintAlphaDark")
    public static let defaultGlassTintAlphaDark: CGFloat = CYLAnimatedItemView.defaultGlassTintAlphaDark

    /**
     * The tint of the default Liquid Glass: forwards to `CYLAnimatedItemView.defaultGlassTint`. A tag or board with no explicit background hands the item
     * nil instead; an explicit color is never replaced by it.
     */
    @available(*, deprecated, renamed: "CYLAnimatedItemView.defaultGlassTint")
    public static var defaultGlassTint: UIColor { CYLAnimatedItemView.defaultGlassTint }

    /**
     * The background style a tag really draws: `backgroundStyle`, or `.flat` where the system draws no Liquid Glass
     * (`CYLAnimatedItemView.isLiquidGlassActive()`, the rule of CYLTabBarController).
     */
    public var resolvedBackgroundStyle: CYLTagBackgroundStyle {
        backgroundStyle == .liquidGlass && CYLAnimatedItemView.isLiquidGlassActive() ? .liquidGlass : .flat
    }

    /**
     * The smallest size of a tag: a tag narrower or shorter than it grows to it, its content staying where
     * `contentAlignment` puts it. `.zero` (the default) keeps the tag as large as its content and `itemHeight` make it.
     */
    open var minimumTagSize: CGSize = .zero

    /**
     * Size of animated icons (`menuAnimationURLForItem(at:)`). `.zero` (the default): `resolvedAnimationSize`, an
     * animated icon beside the title fills the tag's inner height.
     */
    open var animationSize: CGSize = .zero

    /**
     * The display mode of animated icons, injected (configuration key `animationContentMode`: "aspectFit", "aspectFill",
     * "scaleToFill"). nil (the default) follows the hosting tab bar controller's
     * `tabBarItemAnimationViewContentMode()`, else aspect fit. A value set here wins over the open method
     * `tagItemAnimationViewContentMode()` of the tag list, the classify menu and the multiple filter; a `CYLTagButton`
     * subclass that overrides its own method decides last.
     */
    open var animationContentMode: UIView.ContentMode?

    /**
     * The size an animated icon really gets: `animationSize`, or with `.zero` a square as tall as the tag's inner height
     * (`itemHeight` minus the normal appearance's top and bottom `contentInsets`; a 44 pt tag with the default insets
     * gets 34 pt) when the icon is beside the title, never smaller than `imageSize`; `imageSize` when `itemHeight` is 0
     * or the icon is above or below the title. Animation files carry transparent margins, so a slot as small as a
     * static glyph made them look too small (owner, 2026-12-09, issue #9).
     */
    public var resolvedAnimationSize: CGSize {
        if animationSize != .zero {
            return animationSize
        }
        guard itemHeight > 0, imagePlacement == .leading || imagePlacement == .trailing else {
            return imageSize
        }
        let insets = normalAppearance.contentInsets
        let side = floor(itemHeight - insets.top - insets.bottom)
        guard side > imageSize.height, side > imageSize.width else {
            return imageSize
        }
        return CGSize(width: side, height: side)
    }

    /**
     * Playback speed of animated icons, as `CYLTabBarController.tabBarItemAnimationSpeed`; 1 (the default) is the
     * file's own speed.
     */
    open var animationSpeed: CGFloat = 1

    /**
     * Scale the appearance fonts for Dynamic Type (capped at 2×). Defaults to true.
     */
    open var adjustsFontForContentSizeCategory = true

    /**
     * The largest content size category the fonts of this style scale to (the title never grows past what the system draws at that
     * category); `nil` (the default) leaves only `CYLTagMetrics.maximumFontScale`. The fold control sets
     * `CYLTagFoldButton.maximumContentSizeCategory`.
     */
    var maximumContentSizeCategory: UIContentSizeCategory?

    /**
     * Minimum tag height; grows with the font for large text sizes. 30 by default.
     */
    open var itemHeight: CGFloat = 30

    /**
     * Grid layout: 0 (the default) lays the tags out one after another, each as wide as its title; a number above 0
     * gives every tag the same width, that many per row (the content width minus the spacing between them, divided
     * evenly), and truncates a longer title with an ellipsis ("…"), like a search app's suggestions, two per row.
     */
    open var numberOfItemsPerRow = 0

    // MARK: Layout

    /**
     * Space between tags in a row, 10 by default.
     */
    open var interitemSpacing: CGFloat = 10

    /**
     * Space between rows, 10 by default.
     */
    open var lineSpacing: CGFloat = 10

    /**
     * Insets of every section, {10, 16, 10, 16} by default.
     */
    open var sectionInsets = UIEdgeInsets(top: 10, left: 16, bottom: 10, right: 16)

    /**
     * The list's background: `UIColor.systemBackground` by default (white in light mode, black in dark mode). Under
     * `CYLSectionStyle.insetGrouped` a list whose background the app never set shows the grouped background instead
     * (`resolvedBackgroundColor`). A color the app sets, a clear one included, wins in both modes.
     */
    open var backgroundColor = UIColor.systemBackground {
        didSet {
            backgroundColorWasSet = true
        }
    }

    /**
     * Whether the app ever assigned `backgroundColor` (the presets' own assignments count).
     */
    private(set) var backgroundColorWasSet = false

    // MARK: Section card, header band and header divider (docs/tag-section-style.md)

    /**
     * `.insetGrouped` (the default) puts each section's tags inside a rounded card, UITableView's inset grouped look, with the
     * header above it; `.plain` puts the tags on the list's background. The presets that are a complete look of their own
     * (`tagCloud()`, `tagContainer()`, `gridStyle(itemsPerRow:)`, `wordPicker()` and the tags of the classify menu and the
     * filter) are `.plain`; in a configuration: `"sectionStyle": "plain"`.
     */
    open var sectionStyle: CYLSectionStyle = .insetGrouped

    /**
     * The card's color; `nil` (the default) resolves to `UIColor.secondarySystemGroupedBackground` (white; #1C1C1E in dark mode).
     */
    open var sectionBackgroundColor: UIColor?

    /**
     * The card's background: `.flat` (the default) is the solid `sectionBackgroundColor` (or the system card color); `.liquidGlass`
     * is the library's Liquid Glass with the card's corner radius, tinted with `sectionBackgroundColor` when it is set. Where the system
     * draws no glass the card is flat (`resolvedSectionBackgroundStyle`). Independent of the tags' `backgroundStyle`.
     */
    open var sectionBackgroundStyle: CYLTagBackgroundStyle = .flat

    /**
     * The card background really drawn: `sectionBackgroundStyle`, or `.flat` where the system draws no Liquid Glass.
     */
    public var resolvedSectionBackgroundStyle: CYLTagBackgroundStyle {
        sectionBackgroundStyle == .liquidGlass && CYLAnimatedItemView.isLiquidGlassActive() ? .liquidGlass : .flat
    }

    /**
     * The card's corner radius, 10 by default (`CYLSectionStyleMetrics.cardCornerRadius`).
     */
    open var sectionCornerRadius: CGFloat = CYLSectionStyleMetrics.cardCornerRadius

    /**
     * The padding inside the card around the tags (`.insetGrouped`), 12 on every side by default. In a right-to-left layout
     * `left` is the leading side, as in `sectionInsets`.
     */
    open var sectionContentInsets = UIEdgeInsets(top: CYLSectionStyleMetrics.cardPadding, left: CYLSectionStyleMetrics.cardPadding,
                                                 bottom: CYLSectionStyleMetrics.cardPadding, right: CYLSectionStyleMetrics.cardPadding)

    /**
     * How far the board (the card) extends beyond the tag column on the left and on the right: one value for both sides. The tags
     * and the header title always share the tag column, so the board never changes the tag width. `0`: the board's edges coincide
     * with the tags' edges. `nil` (the default): `sectionContentInsets` leading / trailing (12), the board spans the section column as
     * before. A set value (0 included) overrides those two parts of `sectionContentInsets`; top and bottom still come from it.
     * Configuration key: `sectionBoardInset`.
     */
    open var sectionBoardInset: CGFloat?

    /**
     * The header band's color; `nil` (the default) draws no band. `CYLSectionStyleColors.headerBand` (#EFEFF4, with a dark variant)
     * is the usual one.
     */
    open var headerBackgroundColor: UIColor?

    /**
     * The header band's corner radius, 0 by default.
     */
    open var headerCornerRadius: CGFloat = 0

    /**
     * A plain header's title and fold control inset from the band's edges (`left` and `right` only), 12 by default; used only
     * where a band is shown.
     */
    open var headerContentInsets = UIEdgeInsets(top: 0, left: CYLSectionStyleMetrics.headerBandPadding, bottom: 0,
                                                right: CYLSectionStyleMetrics.headerBandPadding)

    /**
     * `.none` (the default) or `.line`: a line at the bottom of a section header, inside the header's height (it adds none).
     */
    open var headerSeparatorStyle: CYLHeaderSeparatorStyle = .none

    /**
     * The divider's color; `nil` (the default) resolves to `UIColor.separator` (light and dark).
     */
    open var headerSeparatorColor: UIColor?

    /**
     * The divider's thickness, 0.5 points by default (`CYLSectionStyleMetrics.separatorThickness`).
     */
    open var headerSeparatorThickness: CGFloat = CYLSectionStyleMetrics.separatorThickness

    /**
     * The divider's `left` and `right` insets from the section column's edges, 0 by default: the divider has the same edges as the
     * card and the header band (the column's), never the title's x.
     */
    open var headerSeparatorInsets = UIEdgeInsets.zero

    /**
     * Whether the sections sit in cards (`sectionStyle` is `.insetGrouped`).
     */
    public var isInsetGrouped: Bool {
        sectionStyle == .insetGrouped
    }

    /**
     * The list background as drawn: the grouped background where the style is `.insetGrouped` and the app never set `backgroundColor`.
     */
    public var resolvedBackgroundColor: UIColor {
        isInsetGrouped && !backgroundColorWasSet ? CYLSectionStyleColors.groupedBackground : backgroundColor
    }

    /**
     * The card's color as drawn.
     */
    public var resolvedSectionBackgroundColor: UIColor {
        sectionBackgroundColor ?? CYLSectionStyleColors.card
    }

    /**
     * The divider's color as drawn.
     */
    public var resolvedHeaderSeparatorColor: UIColor {
        headerSeparatorColor ?? CYLSectionStyleColors.separator
    }

    // MARK: Section headers

    /**
     * Minimum header height, 36 by default; it grows with the font.
     */
    open var headerHeight: CGFloat = 36 {
        didSet {
            headerHeightWasSet = true
        }
    }

    /**
     * Whether the app ever assigned `headerHeight`. Under `.insetGrouped` with no header divider an unset height is not a minimum:
     * the header is sized to its text.
     */
    private(set) var headerHeightWasSet = false

    /**
     * Whether the app set `headerHeight` (the default 36 does not count; setting it to 36 does).
     */
    public var isHeaderHeightSet: Bool { headerHeightWasSet }

    /**
     * The most lines a section header's title may take: a title too wide for the room left of the fold / More / clear controls
     * wraps onto more lines, up to this number, and the header grows taller (the title's height plus 12 pt, never below
     * `headerHeight`); beyond it the title is truncated. Default `CYLHeaderTitleMaxLines.unlimited`: every line shows.
     * `CYLHeaderTitleMaxLines.single` (1) is one truncated line and the header keeps its one-line frames. A value below 1 is 1.
     */
    open var headerMaxLines = CYLHeaderTitleMaxLines.unlimited {
        didSet {
            if headerMaxLines < CYLHeaderTitleMaxLines.single {
                headerMaxLines = CYLHeaderTitleMaxLines.single
            }
        }
    }

    /**
     * Header font, the system table header look by default: the system font of 17 points, semibold (scaled for Dynamic Type).
     */
    open var headerFont = UIFont.systemFont(ofSize: CYLSectionStyleMetrics.headerFontSize, weight: .semibold)

    /**
     * Header title color: the dynamic label color by default (`UIColor.label`, resolved per trait collection, so dark mode works), the one
     * tint of the list's own texts and icons together with `foldControlColor`, `moreButtonColor` and `clearButtonColor`.
     */
    open var headerTextColor = UIColor.label {
        didSet {
            headerTextColorWasSet = true
        }
    }
    private(set) var headerTextColorWasSet = false

    /**
     * Space before the header's title and after its controls, 16 by default.
     */
    open var headerHorizontalInset: CGFloat = 16

    // MARK: Fold controls

    /**
     * The fold controls' color: the dynamic label color by default (`UIColor.label`; a control's own color wins), visible in dark mode and on glass.
     */
    open var foldControlColor = UIColor.label {
        didSet {
            foldControlColorWasSet = true
        }
    }
    private(set) var foldControlColorWasSet = false

    /**
     * Defaults to the localized "More" from CYLClassifyMenuResources.bundle.
     */
    open var expandTitle = CYLMenuLocalizedString("CYLMenuExpand")

    /**
     * Footer chevron, pointing down while folded; it turns 180° when the section expands. `nil` uses the bundle's
     * chevron.
     */
    open var foldChevronImage: UIImage?

    /**
     * Defaults to the localized "Less" from CYLClassifyMenuResources.bundle.
     */
    open var collapseTitle = CYLMenuLocalizedString("CYLMenuCollapse")

    // MARK: The More button

    /**
     * The icon of the More button in a section header (`menuShowsMoreButton(inSection:)`). `nil` (the default) uses
     * the bundle's "cyl_more", three dots like the "ellipsis" icon of CYLTabBarController's More tab.
     */
    open var moreButtonImage: UIImage?

    /**
     * The color of the More button: the dynamic label color by default (`UIColor.label`).
     */
    open var moreButtonColor = UIColor.label {
        didSet {
            moreButtonColorWasSet = true
        }
    }
    private(set) var moreButtonColorWasSet = false

    // MARK: The tint of the built-in views

    /**
     * The one color of every built-in view that is not a tag: the header title, the section icon, the fold and More controls (text,
     * icon, arrow). `nil` (the default) resolves against what is behind them (`resolvedTintColor(onHeaderBand:)`). A color set here wins in
     * both modes; a `headerTextColor`, `foldControlColor`, `moreButtonColor` or `clearButtonColor` set on its own wins over it.
     */
    open var tintColor: UIColor?

    /**
     * The default tint of the built-in views, a dynamic color resolved with the traits of the view that shows it: `tintColor` when set;
     * else black or white by the luminance of the opaque background behind the view (`CYLTintContrast.luminanceThreshold`): the header
     * band's color when `onHeaderBand` and a band is shown, else the list's `resolvedBackgroundColor`; else (a transparent list) the
     * system mode, `UIColor.label`.
     */
    public func resolvedTintColor(onHeaderBand: Bool) -> UIColor {
        if let tintColor {
            return tintColor
        }
        let candidates = [onHeaderBand ? headerBackgroundColor : nil, resolvedBackgroundColor].compactMap { $0 }
        return UIColor { traits in
            for candidate in candidates {
                if let tint = CYLTintContrast.tint(on: candidate, traits: traits) {
                    return tint
                }
            }
            return UIColor.label.resolvedColor(with: traits)
        }
    }

    /**
     * The header title's (and section icon's) color as drawn.
     */
    public var resolvedHeaderTextColor: UIColor {
        headerTextColorWasSet ? headerTextColor : resolvedTintColor(onHeaderBand: true)
    }

    /**
     * The fold control's color as drawn; `inHeader` when the control sits in the section header (on the band).
     */
    public func resolvedFoldControlColor(inHeader: Bool) -> UIColor {
        foldControlColorWasSet ? foldControlColor : resolvedTintColor(onHeaderBand: inHeader)
    }

    /**
     * The More button's color as drawn (the button sits in the header).
     */
    public var resolvedMoreButtonColor: UIColor {
        moreButtonColorWasSet ? moreButtonColor : resolvedTintColor(onHeaderBand: true)
    }

    /**
     * The clear button's color as drawn: `clearButtonColor`, else the header title's (the button sits in the header).
     */
    public var resolvedClearButtonColor: UIColor {
        clearButtonColor ?? resolvedHeaderTextColor
    }

    // MARK: - Initializers

    /**
     * Gray bordered tags, green selection: the style used when no style is set.
     */
    public required override init() {
        let hairline = 1 / max(1, UIScreen.main.scale)
        normalAppearance = CYLTagAppearance()
        normalAppearance.applyBuiltInBorder(color: UIColor(white: 0.82, alpha: 1), width: hairline)
        selectedAppearance = CYLTagAppearance()
        selectedAppearance.backgroundColor = Self.appTintColor
        selectedAppearance.textColor = .white
        selectedAppearance.applyBuiltInBorder(color: Self.appTintColor, width: hairline)
        disabledAppearance = CYLTagAppearance()
        disabledAppearance.textColor = UIColor(white: 0.7, alpha: 1)
        disabledAppearance.applyBuiltInBorder(color: UIColor(white: 0.88, alpha: 1), width: hairline)
        super.init()
    }

    // MARK: - Presets

    /**
     * android-tagview's defaults (Constants): #00BFFF capsules with white 14 pt titles and no border, #88363636 while
     * pressed, 5 × 8 pt padding, 5 pt between tags and between rows, "×" for deletable tags.
     */
    open class func tagCloud() -> Self {
        let style = Self()
        let blue = UIColor(red: 0, green: 0xBF / 255, blue: 1, alpha: 1)
        for appearance in style.allAppearances {
            appearance.backgroundColor = blue
            appearance.textColor = .white
            appearance.borderWidth = 0
            // android-tagview's layoutBorderColor: a tag that sets only a border width gets a white border.
            appearance.borderColor = .white
            appearance.cornerRadius = cylAnimatedItemCornerRadiusCapsule
            appearance.font = UIFont.systemFont(ofSize: 14)
        }
        style.disabledAppearance.backgroundColor = blue.withAlphaComponent(0.4)
        style.highlightedBackgroundColor = UIColor(red: 0x36 / 255, green: 0x36 / 255, blue: 0x36 / 255, alpha: 0x88 / 255)
        style.tagContentInsets = UIEdgeInsets(top: 5, left: 8, bottom: 5, right: 8)
        style.interitemSpacing = 5
        style.lineSpacing = 5
        style.itemHeight = 0
        style.backgroundColor = .clear
        style.sectionStyle = .plain
        return style
    }

    /**
     * AndroidTagView's defaults: #33F44336 capsules with a 0.5 pt #88F44336 border and #666666 14 pt titles, #33FF7669
     * while selected, 10 × 8 pt padding, 5 pt between tags and rows, titles cut after 23 characters, and a 1 pt black
     * cross with 10 pt padding for deletable tags.
     */
    open class func tagContainer() -> Self {
        let style = Self()
        let red = UIColor(red: 0xF4 / 255, green: 0x43 / 255, blue: 0x36 / 255, alpha: 1)
        for appearance in style.allAppearances {
            appearance.backgroundColor = red.withAlphaComponent(0x33 / 255)
            appearance.borderColor = red.withAlphaComponent(0x88 / 255)
            appearance.borderWidth = 0.5
            appearance.textColor = UIColor(white: 0x66 / 255, alpha: 1)
            appearance.cornerRadius = 15
            appearance.font = UIFont.systemFont(ofSize: 14)
        }
        style.selectedAppearance.backgroundColor = UIColor(red: 1, green: 0x76 / 255, blue: 0x69 / 255, alpha: 0x33 / 255)
        style.disabledAppearance.textColor = UIColor(white: 0x66 / 255, alpha: 0.5)
        style.tagContentInsets = UIEdgeInsets(top: 8, left: 10, bottom: 8, right: 10)
        style.interitemSpacing = 5
        style.lineSpacing = 5
        style.itemHeight = 0
        style.maximumTitleLength = 23
        style.deleteIndicatorLineWidth = 1
        style.deleteIndicatorPadding = 10
        style.deleteIndicatorColor = .black
        style.rippleColor = UIColor(white: 0xEE / 255, alpha: 1)
        style.rippleAlpha = 128 / 255
        style.backgroundColor = .clear
        style.sectionStyle = .plain
        return style
    }

    /**
     * A grid of plain titles, like a search app's suggestions: `itemsPerRow` items per row (at least 1), each as wide
     * as the others, no background and no border, the content at the leading edge in the body size: the title, then its
     * icon if it has one (such as a "热" icon), the title truncated with an ellipsis.
     */
    open class func gridStyle(itemsPerRow: Int) -> Self {
        let style = Self()
        style.numberOfItemsPerRow = max(1, itemsPerRow)
        let font = UIFont.systemFont(ofSize: 17)
        for appearance in style.allAppearances {
            appearance.backgroundColor = .clear
            appearance.borderWidth = 0
            appearance.borderColor = nil
            appearance.margin = 0
            appearance.font = font
        }
        style.normalAppearance.textColor = .label
        style.selectedAppearance.textColor = .label
        style.disabledAppearance.textColor = .tertiaryLabel
        // The title at the leading edge, then its icon (such as "热"); no empty icon slot before a title alone.
        style.contentAlignment = .leading
        style.imagePlacement = .trailing
        style.imageSize = CGSize(width: 18, height: 18)
        style.imageTitleSpacing = 6
        style.itemHeight = 32
        style.interitemSpacing = 24
        style.lineSpacing = 18
        style.sectionStyle = .plain
        return style
    }

    /**
     * The word picker (选词填入, as WeChat's "涂抹选择填入词"): one character per cell, 9 equal cells per row, light gray
     * cells with small corners that turn mint green when selected, the character centered. Use it with
     * `CYLTagListView.setTags(withCharactersOf:)`, `selectionMode = .multiple` and `allowsSmearSelection = true`; the
     * picked text is `selectedText`.
     */
    open class func wordPicker() -> Self {
        let style = Self()
        style.numberOfItemsPerRow = 9
        let font = UIFont.systemFont(ofSize: 18, weight: .medium)
        for appearance in style.allAppearances {
            appearance.font = font
            appearance.cornerRadius = 3
            appearance.borderWidth = 0
            appearance.borderColor = nil
            appearance.margin = 0
            appearance.textColor = .label
            appearance.backgroundColor = .secondarySystemBackground
        }
        style.selectedAppearance.backgroundColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.13, green: 0.42, blue: 0.29, alpha: 1)
                : UIColor(red: 0.70, green: 0.92, blue: 0.81, alpha: 1)
        }
        style.disabledAppearance.textColor = .tertiaryLabel
        style.contentAlignment = .center
        style.layoutCentered = true
        style.itemHeight = 40
        style.interitemSpacing = 6
        style.lineSpacing = 10
        style.sectionInsets = UIEdgeInsets(top: 12, left: 24, bottom: 12, right: 24)
        style.backgroundColor = .clear
        style.sectionStyle = .plain
        return style
    }

    // MARK: - Looks of the classify menu and the multiple filter

    /**
     * A tag of `CYLClassifyMenuViewController`, in one of the looks its tag buttons have had
     * (`CYLCollectionCellButtonStyle`; `.chengNi`, the default, is a light green capsule that takes the app's tint while
     * selected or pressed). The tags' title font (`CYLTagMetrics.titleFontSize`, scaled like every tag), the icon 5 pt
     * before the title, a 4 pt margin at both ends.
     */
    open class func classifyMenuTag(_ look: CYLCollectionCellButtonStyle = .chengNi) -> Self {
        let style = Self.compactTagStyle()
        let green = UIColor(red: 18 / 255, green: 133 / 255, blue: 117 / 255, alpha: 1)
        switch look {
        case .general:
            for appearance in style.allAppearances {
                appearance.cornerRadius = 5
                appearance.backgroundColor = .white
                appearance.borderWidth = 1
                appearance.borderColor = .black
            }
        case .home:
            for appearance in style.allAppearances {
                appearance.textColor = green
                appearance.borderColor = green
            }
            style.selectedAppearance.textColor = green.withAlphaComponent(0.7)
            style.highlightedBackgroundColor = green
        case .red:
            let red = UIColor(red: 160 / 255, green: 15 / 255, blue: 85 / 255, alpha: 1)
            for appearance in style.allAppearances {
                appearance.textColor = red
                appearance.borderColor = red
            }
            style.highlightedBackgroundColor = green
        case .chengNi:
            let mint = UIColor(red: 230 / 255, green: 255 / 255, blue: 244 / 255, alpha: 1)
            for appearance in style.allAppearances {
                appearance.cornerRadius = 13
                appearance.backgroundColor = mint
                appearance.textColor = .cylAppTint
            }
            style.selectedAppearance.backgroundColor = .cylAppTint
            style.selectedAppearance.backgroundImage = CYLMenuResources.image(named: "tag_btn_background_highlighted")
            style.selectedAppearance.textColor = .white
            style.highlightedBackgroundColor = .cylAppTint
        }
        return style
    }

    /**
     * A tag of the multiple-choice filter (`CYLMultipleFilterController`): the filter's stretchable slide images as the
     * normal and selected backgrounds, green titles that turn white when selected, in the tags' title font.
     */
    open class func filterTag() -> Self {
        let style = Self.compactTagStyle()
        for appearance in style.allAppearances {
            appearance.backgroundColor = .clear
            appearance.cornerRadius = 0
        }
        style.normalAppearance.backgroundImage = Self.stretchableImage(named: "btn_slide_normal")
        style.normalAppearance.textColor = UIColor(red: 96 / 255, green: 147 / 255, blue: 130 / 255, alpha: 1)
        style.selectedAppearance.backgroundImage = Self.stretchableImage(named: "btn_slide_selected")
        style.selectedAppearance.textColor = .white
        return style
    }

    /**
     * A section title of a header: no background and no border, the content at the leading edge after `leadingInset`,
     * an icon 4 pt before the title, in `fontSize` and `textColor`.
     */
    open class func sectionTitle(fontSize: CGFloat = 15, textColor: UIColor = .black, leadingInset: CGFloat = 0) -> Self {
        let style = Self()
        for appearance in style.allAppearances {
            appearance.backgroundColor = .clear
            appearance.borderWidth = 0
            appearance.borderColor = nil
            appearance.cornerRadius = 0
            appearance.textColor = textColor
            appearance.font = UIFont.systemFont(ofSize: fontSize)
            appearance.contentInsets = UIEdgeInsets(top: 0, left: leadingInset, bottom: 0, right: 0)
        }
        style.contentAlignment = .leading
        style.imageSize = CGSize(width: 16, height: 16)
        style.imageTitleSpacing = 4
        style.itemHeight = 0
        style.backgroundColor = .clear
        return style
    }

    /**
     * The tags of the classify menu and the multiple filter: the tags' title font, small end margins, no border.
     */
    private class func compactTagStyle() -> Self {
        let style = Self()
        let font = UIFont.systemFont(ofSize: CYLTagMetrics.titleFontSize)
        for appearance in style.allAppearances {
            appearance.font = font
            appearance.borderWidth = 0
            appearance.contentInsets = UIEdgeInsets(top: 0, left: 4, bottom: 0, right: 4)
        }
        style.imageTitleSpacing = 5
        style.imageSize = CGSize(width: 16, height: 16)
        style.itemHeight = 30
        style.backgroundColor = .clear
        style.sectionStyle = .plain
        return style
    }

    /**
     * A bundle image stretched from its center, for backgrounds of any size.
     */
    private static func stretchableImage(named name: String) -> UIImage? {
        guard let image = CYLMenuResources.image(named: name) else {
            return nil
        }
        let insets = UIEdgeInsets(top: floor(image.size.height / 2), left: floor(image.size.width / 2),
                                  bottom: floor(image.size.height / 2), right: floor(image.size.width / 2))
        return image.resizableImage(withCapInsets: insets, resizingMode: .stretch)
    }

    // MARK: - Appearances

    /**
     * The appearance for `.normal`, `.selected` or `.disabled` (disabled wins over selected); others give normal.
     */
    open func appearance(for state: UIControl.State) -> CYLTagAppearance {
        if state.contains(.disabled) {
            return disabledAppearance
        }
        if state.contains(.selected) {
            return selectedAppearance
        }
        return normalAppearance
    }

    /**
     * Like `UITabBarItem.setTitleTextAttributes(_:for:)`: `.font` and `.foregroundColor` set the state's appearance
     * font and text color (their defaults when missing: a missing `.foregroundColor` resets the text color to unset, the class built-in).
     */
    open func setTitleTextAttributes(_ attributes: [NSAttributedString.Key: Any]?, for state: UIControl.State) {
        let appearance = appearance(for: state)
        appearance.font = attributes?[.font] as? UIFont ?? CYLTagAppearance.defaultFont
        appearance.textColor = attributes?[.foregroundColor] as? UIColor
    }

    /**
     * The state's font and text color as text attributes.
     */
    open func titleTextAttributes(for state: UIControl.State) -> [NSAttributedString.Key: Any] {
        let appearance = appearance(for: state)
        return [.font: appearance.font, .foregroundColor: appearance.textColor as UIColor]
    }

    /**
     * Tint of template icons in a state (like `UITabBarItemStateAppearance.iconColor`); `nil` uses the state's
     * text color.
     */
    open func setIconColor(_ iconColor: UIColor?, for state: UIControl.State) {
        appearance(for: state).iconColor = iconColor
    }

    /**
     * The effective icon tint for a state: the explicit icon color, else the effective text color (explicit, else the class built-in).
     */
    open func iconColor(for state: UIControl.State) -> UIColor {
        appearance(for: state).iconColor
    }

    /**
     * The icon color set for a state (`setIconColor`), nil when unset (the icon follows the text color).
     */
    open func explicitIconColor(for state: UIControl.State) -> UIColor? {
        appearance(for: state).explicitIconColor
    }

    /**
     * The title as a tag shows it: cut to `maximumTitleLength`, reversed when `reversesTitleCharacters`.
     */
    open func displayedTitle(forTitle title: String?) -> String {
        var text = title ?? ""
        if maximumTitleLength > 0 && (text as NSString).length > maximumTitleLength {
            // As AndroidTagView: the first `maximumTitleLength - 3` characters and "...", so the whole title is
            // `maximumTitleLength` characters long.
            let kept = NSRange(location: 0, length: max(0, maximumTitleLength - 3))
            text = (text as NSString).substring(with: (text as NSString).rangeOfComposedCharacterSequences(for: kept)) + "..."
        }
        if reversesTitleCharacters && text.count > 1 {
            text = String(text.reversed())
        }
        return text
    }

    // MARK: - Fonts

    /**
     * The title font of a state for the given traits: bold for the Bold Text setting, scaled for Dynamic Type when
     * `adjustsFontForContentSizeCategory` is true.
     */
    open func titleFont(for state: UIControl.State, traitCollection: UITraitCollection?) -> UIFont {
        scaledFont(appearance(for: state).font, traitCollection: traitCollection)
    }

    /**
     * The delete indicator's font for the given traits (`deleteIndicatorFont`, or the state's title font).
     */
    open func deleteIndicatorFont(for state: UIControl.State, traitCollection: UITraitCollection?) -> UIFont {
        guard let deleteIndicatorFont else {
            return titleFont(for: state, traitCollection: traitCollection)
        }
        return scaledFont(deleteIndicatorFont, traitCollection: traitCollection)
    }

    /**
     * Header font for the given traits, applying Dynamic Type when enabled.
     */
    open func headerFont(for traitCollection: UITraitCollection?) -> UIFont {
        scaledFont(headerFont, traitCollection: traitCollection)
    }

    // MARK: - NSCopying

    /**
     * An independent copy, with copies of the appearances.
     */
    open func copy(with zone: NSZone? = nil) -> Any {
        let copy = type(of: self).init()
        copy.normalAppearance = normalAppearance.copy()
        copy.selectedAppearance = selectedAppearance.copy()
        copy.disabledAppearance = disabledAppearance.copy()
        copy.imageTitleSpacing = imageTitleSpacing
        copy.imageSize = imageSize
        copy.imageInsets = imageInsets
        copy.titlePositionAdjustment = titlePositionAdjustment
        copy.imagePositionAdjustment = imagePositionAdjustment
        copy.imagePlacement = imagePlacement
        copy.imageFillsTagHeight = imageFillsTagHeight
        copy.titleMaxLines = titleMaxLines
        copy.elevation = elevation
        copy.deleteIndicatorImage = deleteIndicatorImage
        copy.showsSubtitle = showsSubtitle
        copy.subtitleFont = subtitleFont
        copy.subtitleTextColor = subtitleTextColor
        copy.trailingAccessoryImage = trailingAccessoryImage
        copy.trailingAccessoryColor = trailingAccessoryColor
        copy.layoutCentered = layoutCentered
        copy.animationSize = animationSize
        copy.animationContentMode = animationContentMode
        copy.animationSpeed = animationSpeed
        copy.adjustsFontForContentSizeCategory = adjustsFontForContentSizeCategory
        copy.maximumContentSizeCategory = maximumContentSizeCategory
        copy.itemHeight = itemHeight
        copy.interitemSpacing = interitemSpacing
        copy.lineSpacing = lineSpacing
        copy.sectionInsets = sectionInsets
        copy.backgroundColor = backgroundColor
        copy.backgroundColorWasSet = backgroundColorWasSet
        copy.sectionStyle = sectionStyle
        copy.sectionBackgroundColor = sectionBackgroundColor
        copy.sectionBackgroundStyle = sectionBackgroundStyle
        copy.sectionCornerRadius = sectionCornerRadius
        copy.sectionContentInsets = sectionContentInsets
        copy.sectionBoardInset = sectionBoardInset
        copy.headerBackgroundColor = headerBackgroundColor
        copy.headerCornerRadius = headerCornerRadius
        copy.headerContentInsets = headerContentInsets
        copy.headerSeparatorStyle = headerSeparatorStyle
        copy.headerSeparatorColor = headerSeparatorColor
        copy.headerSeparatorThickness = headerSeparatorThickness
        copy.headerSeparatorInsets = headerSeparatorInsets
        copy.headerHeight = headerHeight
        copy.headerHeightWasSet = headerHeightWasSet
        copy.headerMaxLines = headerMaxLines
        copy.headerFont = headerFont
        copy.headerTextColor = headerTextColor
        copy.headerTextColorWasSet = headerTextColorWasSet
        copy.tintColor = tintColor
        copy.headerHorizontalInset = headerHorizontalInset
        copy.foldControlColor = foldControlColor
        copy.foldControlColorWasSet = foldControlColorWasSet
        copy.foldChevronImage = foldChevronImage
        copy.expandTitle = expandTitle
        copy.collapseTitle = collapseTitle
        copy.numberOfItemsPerRow = numberOfItemsPerRow
        copy.contentAlignment = contentAlignment
        copy.backgroundStyle = backgroundStyle
        copy.minimumTagSize = minimumTagSize
        copy.moreButtonImage = moreButtonImage
        copy.moreButtonColor = moreButtonColor
        copy.moreButtonColorWasSet = moreButtonColorWasSet
        copy.highlightedBackgroundColor = highlightedBackgroundColor
        copy.deleteIndicatorTitle = deleteIndicatorTitle
        copy.deleteIndicatorColor = deleteIndicatorColor
        copy.deleteIndicatorFont = deleteIndicatorFont
        copy.deleteIndicatorLineWidth = deleteIndicatorLineWidth
        copy.deleteIndicatorWidth = deleteIndicatorWidth
        copy.deleteIndicatorPadding = deleteIndicatorPadding
        copy.editingIndicatorSpacing = editingIndicatorSpacing
        copy.clearButtonImage = clearButtonImage
        copy.clearButtonColor = clearButtonColor
        copy.editingIndicatorInsets = editingIndicatorInsets
        copy.deleteIndicatorPlacement = deleteIndicatorPlacement
        copy.badgePlacement = badgePlacement
        copy.rippleColor = rippleColor
        copy.rippleAlpha = rippleAlpha
        copy.rippleDuration = rippleDuration
        copy.maximumTitleLength = maximumTitleLength
        copy.reversesTitleCharacters = reversesTitleCharacters
        copy.rowAlignment = rowAlignment
        copy.headerIndicatorColor = headerIndicatorColor
        copy.headerIndicatorSize = headerIndicatorSize
        copy.imageCornerRadius = imageCornerRadius
        return copy
    }

    // MARK: - Private

    private var allAppearances: [CYLTagAppearance] {
        [normalAppearance, selectedAppearance, disabledAppearance]
    }

    /**
     * [EN] `subtitleFont` for the given traits: scaled and bold as the other fonts.
     * [CN] 给定 traits 下的 `subtitleFont`：与其他字体一样缩放和加粗。
     */
    func scaledSubtitleFont(for traitCollection: UITraitCollection?) -> UIFont {
        scaledFont(subtitleFont, traitCollection: traitCollection)
    }

    private func scaledFont(_ font: UIFont, traitCollection: UITraitCollection?) -> UIFont {
        var font = font
        let effective = traitCollection ?? UITraitCollection.current
        if effective.legibilityWeight == .bold,
           let bold = font.fontDescriptor.withSymbolicTraits(font.fontDescriptor.symbolicTraits.union(.traitBold)) {
            // Bold Text accessibility setting.
            font = UIFont(descriptor: bold, size: font.pointSize)
        }
        guard adjustsFontForContentSizeCategory else {
            return font
        }
        var maximumPointSize = font.pointSize * CYLTagMetrics.maximumFontScale
        if let category = maximumContentSizeCategory {
            let capped = UIFontMetrics.default.scaledValue(for: font.pointSize,
                                                           compatibleWith: UITraitCollection(preferredContentSizeCategory: category))
            maximumPointSize = min(maximumPointSize, capped)
        }
        return UIFontMetrics.default.scaledFont(for: font, maximumPointSize: maximumPointSize, compatibleWith: traitCollection)
    }
}

extension CYLMenuStyle {

    /**
     * A typed copy (`NSCopying` returns `Any`).
     */
    func cylCopy() -> CYLMenuStyle {
        guard let copy = copy() as? CYLMenuStyle else {
            preconditionFailure("CYLMenuStyle copies itself")
        }
        return copy
    }
}

public extension UIColor {

    /**
     * The library's tint color (42, 185, 160): selected tags and the classify menu's titles (Android `CYLColor.APP_TINT`).
     */
    @objc(cyl_appTintColor)
    static let cylAppTint = UIColor(red: 42 / 255, green: 185 / 255, blue: 160 / 255, alpha: 1)
}

/**
 * How a section's tags sit in the list (`CYLMenuStyle.sectionStyle`).
 */
@objc public enum CYLSectionStyle: Int {
    /**
     * The tags sit on the list's background (the opt-out of the default card).
     */
    case plain = 0
    /**
     * The tags sit inside a rounded card, UITableView's inset grouped look, the header above it (the default).
     */
    case insetGrouped
}

/**
 * The line at the bottom of a section header (`CYLMenuStyle.headerSeparatorStyle`).
 */
@objc public enum CYLHeaderSeparatorStyle: Int {
    /**
     * No line (the default).
     */
    case none = 0
    /**
     * A line at the header's bottom edge.
     */
    case line
}

/**
 * The contrast rule of the default tint: black on a light background, white on a dark one (WCAG relative luminance).
 */
public enum CYLTintContrast {

    /**
     * The WCAG relative luminance (0 black, 1 white; sRGB linearised) above which a background counts as light and gets the dark
     * tint: 0.179, where black and white have the same contrast ratio (the value HarmonyOS, Android and the mini program use).
     */
    public static let luminanceThreshold: CGFloat = 0.179

    /**
     * The WCAG relative luminance of an sRGB color.
     */
    public static func relativeLuminance(red: CGFloat, green: CGFloat, blue: CGFloat) -> CGFloat {
        func linear(_ value: CGFloat) -> CGFloat {
            let clamped = min(max(value, 0), 1)
            return clamped <= 0.03928 ? clamped / 12.92 : pow((clamped + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /**
     * Black or white for `background` resolved with `traits`; `nil` when the background is not opaque (it shows what is behind it).
     */
    static func tint(on background: UIColor, traits: UITraitCollection) -> UIColor? {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        guard background.resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha), alpha >= 1 else {
            return nil
        }
        return relativeLuminance(red: red, green: green, blue: blue) > luminanceThreshold ? .black : .white
    }
}

/**
 * The named lengths of the section style, in points.
 */
public enum CYLSectionStyleMetrics {

    /**
     * The corner radius of a section card.
     */
    public static let cardCornerRadius: CGFloat = 10

    /**
     * The padding between a section card and its tags.
     */
    public static let cardPadding: CGFloat = 12

    /**
     * The padding between a header band and its title, leading and trailing.
     */
    public static let headerBandPadding: CGFloat = 12

    /**
     * The thickness of the header divider: one hairline.
     */
    public static let separatorThickness: CGFloat = 0.5

    /**
     * The default size of a section header title, 17 points (the table header look; its weight is semibold).
     */
    public static let headerFontSize: CGFloat = 17

    /**
     * The padding around a header title that is sized to its text (4 above, 4 below), under `.insetGrouped` with no divider.
     */
    public static let headerBoardTitlePadding: CGFloat = 8

    /**
     * The gap between such a header and the board.
     */
    public static let headerBoardSpacing: CGFloat = 4
}

/**
 * The colors of the section style: dynamic colors, resolved with the traits of the view that shows them.
 */
public enum CYLSectionStyleColors {

    /**
     * The section card: white; #1C1C1E in dark mode.
     */
    public static let card = UIColor.secondarySystemGroupedBackground

    /**
     * The header band: #EFEFF4 (the TagCollectionView header); #2C2C2E in dark mode.
     */
    public static let headerBand = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0x2C / 255, green: 0x2C / 255, blue: 0x2E / 255, alpha: 1)
            : UIColor(red: 0xEF / 255, green: 0xEF / 255, blue: 0xF4 / 255, alpha: 1)
    }

    /**
     * The list background under `.insetGrouped`: #F2F2F7; black in dark mode.
     */
    public static let groupedBackground = UIColor.systemGroupedBackground

    /**
     * The header divider: the system separator color.
     */
    public static let separator = UIColor.separator
}

/**
 * The line limits of a tag's title (`CYLMenuStyle.titleMaxLines`): named values, never a literal at a call site.
 */
public enum CYLTagTitleMaxLines {

    /**
     * One line, the default: a title too wide for its tag is truncated.
     */
    public static let single = 1

    /**
     * No limit: a title wraps onto as many lines as it needs (the MAX of the line counts).
     */
    public static let unlimited = Int.max
}

/**
 * The line limits of a section header's title (`CYLMenuStyle.headerMaxLines`): named values, never a literal at a call site.
 */
public enum CYLHeaderTitleMaxLines {

    /**
     * One line, the default: a title too wide for its header is truncated.
     */
    public static let single = 1

    /**
     * No limit: a title wraps onto as many lines as it needs.
     */
    public static let unlimited = Int.max
}
