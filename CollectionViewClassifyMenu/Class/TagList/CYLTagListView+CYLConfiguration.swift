//
//  CYLTagListView+CYLConfiguration.swift
//  CollectionViewClassifyMenu
//
//  Creating a tag list from one dictionary (a map) or a configuration file, the way CYLTabBarController is created
//  with init(configuration:) and init(configurationFile:). In code, values have their usual types; in a file, strings
//  work for every key (colors "#RRGGBB", images "system:star", insets "{top, left, bottom, right}" or arrays, enum
//  names...).
//
//      let tags = CYLTagListView(configuration: [
//          CYLTagListKey.selectionMode: "multiple",
//          CYLTagListKey.foldStyle: "footerChevron",
//          CYLTagListKey.style: [CYLMenuStyleKey.normal: [CYLTagAppearanceKey.cornerRadius: 0]],
//          CYLTagListKey.sections: [[CYLTagSectionKey.title: "Tabs",
//                                    CYLTagSectionKey.items: [[CYLTagItemKey.title: "Home",
//                                                              CYLTagItemKey.image: "system:house",
//                                                              CYLTagItemKey.animation: "tab_home.json"]]]],
//      ])
//      let fromFile = try CYLTagListView(configurationFile: "tags.json")
//
//  Translated from Objective-C to Swift (2026, docs/Swift-Migration.md).
//

import UIKit
// CYLAnimationSource (the engine's shared source parser): in Swift Package Manager it is the `CYLAnimatedItemSwift`
// target, in CocoaPods and the framework the `CYLAnimatedItem` module (as CYLTagButton.swift imports it).
#if canImport(CYLAnimatedItemSwift)
import CYLAnimatedItemSwift
#elseif canImport(CYLAnimatedItem)
import CYLAnimatedItem
#else
import CYLTabBarController
#endif

// MARK: - Keys

/**
 * The keys of a tag list configuration (`CYLTagListView(configuration:)`).
 */
public enum CYLTagListKey {

    /**
     * An array of section dictionaries (`CYLTagSectionKey`).
     */
    public static let sections = "sections"

    /**
     * A `CYLMenuStyle`, or a dictionary of `CYLMenuStyleKey` keys.
     */
    public static let style = "style"

    /**
     * A `CYLMenuSelectionMode` raw value, or "none", "single", "multiple".
     */
    public static let selectionMode = "selectionMode"

    /**
     * A `CYLMenuFoldStyle` raw value, or "none", "headerButton", "footerChevron", "truncate".
     */
    public static let foldStyle = "foldStyle"

    /**
     * A Boolean, or "true" / "false".
     */
    public static let allowsEmptySelection = "allowsEmptySelection"

    /**
     * A Boolean, or "true" / "false".
     */
    public static let showsSectionHeaders = "showsSectionHeaders"

    /**
     * What a long press does: "reorder", "callout", "report" or "none", or an array of them (the first that can begin
     * wins). A list without "none" and without "report" also reports the long press where no listed action takes it.
     */
    public static let longPressAction = "longPressAction"

    /**
     * A Boolean, or "true" / "false".
     */
    public static let scrollEnabled = "scrollEnabled"

    /**
     * A number.
     */
    public static let defaultVisibleRows = "defaultVisibleRows"

    /**
     * A number: `sectionPageSize`, the sections shown at a time (0, the default, shows every section).
     */
    public static let sectionPageSize = "sectionPageSize"

    /**
     * An array of index paths, "section-item" strings or [section, item] arrays.
     */
    public static let selectedItems = "selectedItems"

    /**
     * A `CYLMenuFoldControl`, a position name ("footer", "headerTrailing"…), or a dictionary of `CYLMenuFoldControlKey`
     * keys. Applied after `foldStyle`.
     */
    public static let foldControl = "foldControl"

    /**
     * A string: the list's title, above every section.
     */
    public static let title = "title"

    /**
     * A `CYLMenuTitlePosition` raw value, or "topLeading" ("leading", "left"), "topCenter" ("center").
     */
    public static let titlePosition = "titlePosition"

    /**
     * A `UIImage`, or an image name, "system:<SF Symbol>" or a file path: the title's icon.
     */
    public static let titleImage = "titleImage"

    /**
     * A `CYLMenuStyle`, or a dictionary of `CYLMenuStyleKey` keys applied over `CYLTagListView.defaultTitleStyle`
     * (e.g. {normal: {textColor: "#07C160", iconColor: "#07C160"}}).
     */
    public static let titleStyle = "titleStyle"

    /**
     * An array of tags, as android-tagview's addTags(): strings (titles) or dictionaries of `CYLTagItemKey` keys
     * (title, image, id, deletable, enabled, style…). Replaces the list's tags (`addTags(_:)`, `tagDataSource`).
     */
    public static let tags = "tags"

    /**
     * A number: `CYLTagListView.maxItemHeight`, the tallest a tag may be; missing for no limit.
     */
    public static let maxItemHeight = "maxItemHeight"
}

/**
 * The keys of a fold control configuration (`CYLMenuFoldControl(configuration:)`).
 */
public enum CYLMenuFoldControlKey {

    /**
     * A `CYLMenuFoldControlPosition` raw value, or "none", "footer", "headerTrailing" ("headerRight"), "headerLeading"
     * ("headerLeft"), "tail" (the last item of the tags).
     */
    public static let position = "position"

    /**
     * A `CYLMenuFoldControlContent` raw value, or "iconAndTitle" ("titleAndIcon"), "title", "icon",
     * "titleAndIconAlways" (`.titleAndIcon`: the title and the icon in both states).
     */
    public static let content = "content"

    /**
     * A string.
     */
    public static let title = "title"

    /**
     * A string.
     */
    public static let collapseTitle = "collapseTitle"

    /**
     * A `UIImage`, or an image name, "system:<SF Symbol>" or a file path.
     */
    public static let image = "image"

    /**
     * A `UIColor` or a color string.
     */
    public static let color = "color"

    /**
     * A number of points: the least width of the tail control (`CYLMenuFoldControl.minimumWidth`).
     */
    public static let minimumWidth = "minimumWidth"

    /**
     * A `UIFont`, a point size, or {size:, weight:, name:, italic:}.
     */
    public static let font = "font"

    /**
     * A Boolean, or "true" / "false".
     */
    public static let rotatesImage = "rotatesImageWhenExpanded"
}

/**
 * The keys of a section dictionary (`CYLTagListKey.sections`).
 */
public enum CYLTagSectionKey {

    /**
     * A string.
     */
    public static let title = "title"

    /**
     * A `UIImage`, or an image name, "system:<SF Symbol>" or a file path.
     */
    public static let image = "image"

    /**
     * An array of item dictionaries (`CYLTagItemKey`), or of strings (titles).
     */
    public static let items = "items"

    /**
     * A `CYLMenuStyle`, or a dictionary of `CYLMenuStyleKey` keys applied over the list's style: the look of this
     * section's tags (see `menuStyle(forSection:)`), e.g. dark tags for white icons.
     */
    public static let style = "style"
}

/**
 * The keys of an item dictionary (`CYLTagSectionKey.items`, `CYLTagListKey.tags`).
 */
public enum CYLTagItemKey {

    /**
     * A string.
     */
    public static let title = "title"

    /**
     * A string: a longer description, shown in a callout on a long press (`longPressAction` "callout").
     */
    public static let subtitle = "subtitle"

    /**
     * A `UIImage`, or an image name, "system:<SF Symbol>" or a file path.
     */
    public static let image = "image"

    /**
     * A `UIImage`, or an image name, "system:<SF Symbol>" or a file path.
     */
    public static let selectedImage = "selectedImage"

    /**
     * A `URL`, or a URL string, a file path or a file name (in the main bundle, or next to the configuration file): a
     * Lottie .json, .pag, .riv, .svga or .gif animated icon.
     */
    public static let animation = "animation"

    /**
     * A dictionary of strings (numbers are converted): options read by the animation's library, written into the
     * animation URL with `URL.cylAddingAnimationOptions(_:)`. For Rive, as in CYLTabBarController: "artboard",
     * "stateMachine", "input", "triggerInput", "animation", "duration", "legacy"...
     */
    public static let animationOptions = "animationOptions"

    /**
     * A number 0...1: the frame shown while not selected (see `menuAnimationRestingProgressForItem(at:)`).
     */
    public static let animationRestingProgress = "animationRestingProgress"

    /**
     * A string: the badge on the item's icon (CYLTabBarController's `CYLAnimatedItemView.badgeValue`). Absent (the default) no badge, "" a
     * dot, otherwise the text. The tag draws it on its icon itself: pass the plain icon, never an image with a badge drawn into it.
     */
    public static let badgeValue = "badgeValue"

    /**
     * A dictionary: the badge's style, the keys of CYLTabBarController's `CYLBadgeAttributeKey` (`animation`, `color`, `radius`,
     * `centerOffset`, `textColor`...). `color`, `textColor` and `borderColor` may also be colour strings such as "#FF0000".
     */
    public static let badgeAttributes = "badgeAttributes"

    /**
     * A Boolean, or "true" / "false". True: the icon is shown at the image's own size, not at the style's `imageSize` (for example an icon
     * whose badge has to stay readable). False by default.
     */
    public static let keepsImageSize = "keepsImageSize"

    /**
     * A Boolean, or "true" / "false". True by default.
     */
    public static let enabled = "enabled"

    /**
     * A Boolean, or "true" / "false". False by default.
     */
    public static let exclusive = "exclusive"

    /**
     * A `CYLMenuItemType` raw value, or "tag" (default), "create" ("+ 新建标签"; its title is the name to create).
     */
    public static let type = "type"

    /**
     * A Boolean, or "true" / "false": shows the delete indicator ("×"); a tap removes the item. False by default.
     */
    public static let deletable = "deletable"

    /**
     * A number: `CYLTag.identifier` (`CYLTagListKey.tags` only).
     */
    public static let identifier = "id"

    /**
     * A `CYLMenuStyle`, or a dictionary of `CYLMenuStyleKey` keys applied over the section's style: this item's own
     * look.
     */
    public static let style = "style"
}

/**
 * The keys of a style dictionary (`CYLMenuStyle(configuration:)`).
 */
public enum CYLMenuStyleKey {

    /**
     * A dictionary of `CYLTagAppearanceKey` keys for the normal state.
     */
    public static let normal = "normal"

    /**
     * A dictionary of `CYLTagAppearanceKey` keys for the selected state.
     */
    public static let selected = "selected"

    /**
     * A dictionary of `CYLTagAppearanceKey` keys for the disabled state.
     */
    public static let disabled = "disabled"

    /**
     * A number.
     */
    public static let imageTitleSpacing = "imageTitleSpacing"

    /**
     * A number.
     */
    public static let itemHeight = "itemHeight"

    /**
     * The most lines a title may take: a whole number, or "unlimited". Default 1.
     */
    public static let titleMaxLines = "titleMaxLines"

    /**
     * The grid's items per row (`CYLMenuStyle.numberOfItemsPerRow`); 0 for the flow layout.
     */
    public static let numberOfItemsPerRow = "itemsPerRow"

    /**
     * A number.
     */
    public static let interitemSpacing = "interitemSpacing"

    /**
     * A number.
     */
    public static let lineSpacing = "lineSpacing"

    /**
     * A number.
     */
    public static let headerHeight = "headerHeight"

    /**
     * The most lines a section header's title may take: a whole number, or "unlimited". Default 1.
     */
    public static let headerMaxLines = "headerMaxLines"

    /**
     * A number.
     */
    public static let animationSpeed = "animationSpeed"

    /**
     * A size: an `NSValue`, "{width, height}", [w, h] or {width:, height:}.
     */
    public static let imageSize = "imageSize"

    /**
     * A size: an `NSValue`, "{width, height}", [w, h] or {width:, height:}.
     */
    public static let animationSize = "animationSize"

    /**
     * The display mode of animated icons: "aspectFit", "aspectFill" or "scaleToFill" (`CYLMenuStyle.animationContentMode`;
     * unset follows the tab bar controller's `tabBarItemAnimationViewContentMode()`, else aspect fit).
     */
    public static let animationContentMode = "animationContentMode"

    /**
     * Insets: an `NSValue`, "{top, left, bottom, right}", [t, l, b, r] or {top:, left:, bottom:, right:}.
     */
    public static let imageInsets = "imageInsets"

    /**
     * Insets: an `NSValue`, "{top, left, bottom, right}", [t, l, b, r] or {top:, left:, bottom:, right:}.
     */
    public static let sectionInsets = "sectionInsets"

    /**
     * A `CYLSectionStyle` raw value, or "plain" / "insetGrouped" (case-insensitive).
     */
    public static let sectionStyle = "sectionStyle"

    /**
     * A color; absent keeps the system card color.
     */
    public static let sectionBackgroundColor = "sectionBackgroundColor"

    /**
     * A `CYLTagBackgroundStyle` raw value, or "flat" / "liquidGlass" (case-insensitive); anything else is "flat".
     */
    public static let sectionBackgroundStyle = "sectionBackgroundStyle"

    /**
     * A number.
     */
    public static let sectionCornerRadius = "sectionCornerRadius"

    /**
     * Insets: an `NSValue`, "{top, left, bottom, right}", [t, l, b, r] or {top:, left:, bottom:, right:}.
     */
    public static let sectionContentInsets = "sectionContentInsets"

    /**
     * A number: how far the board extends beyond the tags, left and right. Absent: `sectionContentInsets` leading / trailing.
     */
    public static let sectionBoardInset = "sectionBoardInset"

    /**
     * A color; absent: no band.
     */
    public static let headerBackgroundColor = "headerBackgroundColor"

    /**
     * A number.
     */
    public static let headerCornerRadius = "headerCornerRadius"

    /**
     * Insets (left and right are used; absent: 0).
     */
    public static let headerContentInsets = "headerContentInsets"

    /**
     * A `CYLHeaderSeparatorStyle` raw value, or "none" / "line" (case-insensitive).
     */
    public static let headerSeparatorStyle = "headerSeparatorStyle"

    /**
     * A color; absent keeps the system separator color.
     */
    public static let headerSeparatorColor = "headerSeparatorColor"

    /**
     * A number.
     */
    public static let headerSeparatorThickness = "headerSeparatorThickness"

    /**
     * Insets (left and right are used; absent: 0).
     */
    public static let headerSeparatorInsets = "headerSeparatorInsets"

    /**
     * An offset: an `NSValue`, "{horizontal, vertical}", [h, v] or {horizontal:, vertical:}.
     */
    public static let titlePositionAdjustment = "titlePositionAdjustment"

    /**
     * An offset: an `NSValue`, "{horizontal, vertical}", [h, v] or {horizontal:, vertical:}.
     */
    public static let imagePositionAdjustment = "imagePositionAdjustment"

    /**
     * A Boolean, or "true" / "false".
     */
    public static let layoutCentered = "layoutCentered"

    /**
     * A `CYLTagImagePlacement` raw value, or "leading" (icon, then title) / "trailing" (title, then icon) / "top" (icon
     * above the title) / "bottom" (icon below the title).
     */
    public static let imagePlacement = "imagePlacement"

    /**
     * A `CYLTagContentAlignment` raw value, or "center" / "leading".
     */
    public static let contentAlignment = "contentAlignment"

    /**
     * A `CYLTagBackgroundStyle` raw value, or "flat" / "liquidGlass"; anything else is "flat".
     */
    public static let backgroundStyle = "backgroundStyle"

    /**
     * A size "{width, height}" in points, or `CYLMenuStyle.minimumTagSize`'s `{"width": 69, "height": 29}`.
     */
    public static let minimumTagSize = "minimumTagSize"

    /**
     * A Boolean, or "true" / "false".
     */
    public static let adjustsFontForContentSizeCategory = "adjustsFontForContentSizeCategory"

    /**
     * A `UIColor`, or "#RGB", "#RRGGBB", "#RRGGBBAA" or a UIColor name ("systemBlue").
     */
    public static let backgroundColor = "backgroundColor"

    /**
     * A color.
     */
    public static let headerTextColor = "headerTextColor"

    /**
     * A color: the one tint of the header title, the section icon and the fold and More controls; absent resolves against the background.
     */
    public static let tintColor = "tintColor"

    /**
     * A color.
     */
    public static let foldControlColor = "foldControlColor"

    /**
     * A `UIFont`, a point size, or {size:, weight: "semibold", name: "Menlo", italic: true}.
     */
    public static let headerFont = "headerFont"

    /**
     * A color: the background while pressed.
     */
    public static let highlightedBackgroundColor = "highlightedBackgroundColor"

    /**
     * Insets for every state (android-tagview's textPaddingTop / Left / Bottom / Right).
     */
    public static let tagContentInsets = "tagContentInsets"

    /**
     * The delete indicator's text ("×").
     */
    public static let deleteIndicatorTitle = "deleteIndicatorTitle"

    /**
     * The delete indicator's color.
     */
    public static let deleteIndicatorColor = "deleteIndicatorColor"

    /**
     * The delete indicator's font.
     */
    public static let deleteIndicatorFont = "deleteIndicatorFont"

    /**
     * [EN] A bool (`CYLMenuStyle.showsSubtitle`).
     * [CN] 布尔值（`CYLMenuStyle.showsSubtitle`）。
     */
    public static let showsSubtitle = "showsSubtitle"

    /**
     * [EN] A `UIFont`, a point size, or {size:, weight:, name:, italic:}, as `headerFont`.
     * [CN] `UIFont`、字号，或 {size:, weight:, name:, italic:}，同 `headerFont`。
     */
    public static let subtitleFont = "subtitleFont"

    /**
     * [EN] A color; a null value returns to `secondaryLabel`.
     * [CN] 颜色；null 值恢复为 `secondaryLabel`。
     */
    public static let subtitleTextColor = "subtitleTextColor"

    /**
     * [EN] An image, as `CYLTagItemKey.image`; a null value (`NSNull`) means none.
     * [CN] 图片，写法同 `CYLTagItemKey.image`；null 值（`NSNull`）表示无。
     */
    public static let trailingAccessoryImage = "trailingAccessoryImage"

    /**
     * [EN] A color; a null value returns to `tertiaryLabel`.
     * [CN] 颜色；null 值恢复为 `tertiaryLabel`。
     */
    public static let trailingAccessoryColor = "trailingAccessoryColor"
}

/**
 * The keys of an appearance dictionary (`CYLTagAppearance.applyConfiguration(_:)`), as CYLBadgeAppearance.
 */
public enum CYLTagAppearanceKey {

    /**
     * A color.
     */
    public static let backgroundColor = "backgroundColor"

    /**
     * A color.
     */
    public static let textColor = "textColor"

    /**
     * A font.
     */
    public static let font = "font"

    /**
     * A color.
     */
    public static let iconColor = "iconColor"

    /**
     * A number.
     */
    public static let cornerRadius = "cornerRadius"

    /**
     * A color.
     */
    public static let borderColor = "borderColor"

    /**
     * A number.
     */
    public static let borderWidth = "borderWidth"

    /**
     * A number.
     */
    public static let margin = "margin"

    /**
     * Insets: space between the border and the content on each side.
     */
    public static let contentInsets = "contentInsets"

    /**
     * A `UIImage`, or an image name, "system:<SF Symbol>" or a file path, drawn behind the content.
     */
    public static let backgroundImage = "backgroundImage"
}

// MARK: - Errors

/**
 * Why a configuration file could not be read (domain `CYLMenuConfigurationErrorDomain`).
 */
public struct CYLMenuConfigurationError: Error, CustomNSError, LocalizedError {

    /**
     * The error codes.
     */
    public enum Code: Int, Sendable {
        /**
         * No file at the path.
         */
        case fileNotFound = 1
        /**
         * The file does not hold a dictionary.
         */
        case invalidContents
        /**
         * The format needs CYLTabBarController's configuration parser, which is not linked.
         */
        case unsupportedFormat
    }

    /**
     * The error domain, as in Objective-C.
     */
    public static let errorDomain = "CYLMenuConfigurationErrorDomain"

    /**
     * What went wrong.
     */
    public let code: Code

    /**
     * A description for developers.
     */
    public let message: String

    public var errorCode: Int {
        code.rawValue
    }

    public var errorUserInfo: [String: Any] {
        [NSLocalizedDescriptionKey: message]
    }

    public var errorDescription: String? {
        message
    }
}

// MARK: - Values

/**
 * Reads configuration values: the types of code, or the strings of a file.
 */
enum CYLConfigurationValue {

    /**
     * The directory of the configuration file, added by `configuration(contentsOfFile:)` so that relative file names
     * resolve next to it.
     */
    static let baseURLKey = "__CYLConfigurationBaseURL"

    static func number(_ value: Any?) -> NSNumber? {
        if let number = value as? NSNumber {
            return number
        }
        guard let string = (value as? String)?.trimmingCharacters(in: .whitespaces).lowercased() else {
            return nil
        }
        if ["true", "yes", "on"].contains(string) {
            return true
        }
        if ["false", "no", "off"].contains(string) {
            return false
        }
        return Double(string).map { NSNumber(value: $0) }
    }

    static func double(_ value: Any?) -> CGFloat? {
        number(value).map { CGFloat($0.doubleValue) }
    }

    static func bool(_ value: Any?) -> Bool? {
        number(value)?.boolValue
    }

    static func numbers(_ value: Any?, count: Int) -> [CGFloat]? {
        var parts: [Any]
        if let array = value as? [Any] {
            parts = array
        } else if let string = value as? String {
            let trimmed = string.filter { !"{}[]".contains($0) }
            parts = trimmed.components(separatedBy: ",")
        } else {
            return nil
        }
        guard parts.count == count else {
            return nil
        }
        var numbers: [CGFloat] = []
        for part in parts {
            guard let number = double(part) else {
                return nil
            }
            numbers.append(number)
        }
        return numbers
    }

    static func insets(_ value: Any?) -> UIEdgeInsets? {
        if let value = value as? NSValue, !(value is NSNumber) {
            return value.uiEdgeInsetsValue
        }
        if let dictionary = value as? [String: Any] {
            return UIEdgeInsets(top: double(dictionary["top"]) ?? 0, left: double(dictionary["left"]) ?? 0,
                                bottom: double(dictionary["bottom"]) ?? 0, right: double(dictionary["right"]) ?? 0)
        }
        return numbers(value, count: 4).map { UIEdgeInsets(top: $0[0], left: $0[1], bottom: $0[2], right: $0[3]) }
    }

    static func size(_ value: Any?) -> CGSize? {
        if let value = value as? NSValue, !(value is NSNumber) {
            return value.cgSizeValue
        }
        if let dictionary = value as? [String: Any] {
            return CGSize(width: double(dictionary["width"]) ?? 0, height: double(dictionary["height"]) ?? 0)
        }
        if let side = double(value) {
            return CGSize(width: side, height: side)
        }
        return numbers(value, count: 2).map { CGSize(width: $0[0], height: $0[1]) }
    }

    static func offset(_ value: Any?) -> UIOffset? {
        if let value = value as? NSValue, !(value is NSNumber) {
            return value.uiOffsetValue
        }
        if let dictionary = value as? [String: Any] {
            return UIOffset(horizontal: double(dictionary["horizontal"]) ?? 0,
                            vertical: double(dictionary["vertical"]) ?? 0)
        }
        return numbers(value, count: 2).map { UIOffset(horizontal: $0[0], vertical: $0[1]) }
    }

    static func color(_ value: Any?) -> UIColor? {
        if let color = value as? UIColor {
            return color
        }
        return (value as? String).flatMap { UIColor.cylMenuColor(from: $0) }
    }

    // CYLBadge takes UIColor values; a file, Flutter or React Native gives colour strings. An unreadable string is
    // dropped, so the badge keeps its default colour.
    static func badgeAttributes(_ value: Any?) -> [String: Any]? {
        guard var attributes = value as? [String: Any] else {
            return nil
        }
        for key in ["color", "textColor", "borderColor"] where attributes[key] != nil {
            attributes[key] = color(attributes[key])
        }
        return attributes
    }

    static func font(_ value: Any?) -> UIFont? {
        if let font = value as? UIFont {
            return font
        }
        if let size = double(value) {
            return UIFont.systemFont(ofSize: size)
        }
        guard let dictionary = value as? [String: Any] else {
            return nil
        }
        let pointSize = double(dictionary["size"]).flatMap { $0 != 0 ? $0 : nil } ?? 14
        let weights: [String: UIFont.Weight] = ["ultralight": .ultraLight, "thin": .thin, "light": .light,
                                                "regular": .regular, "medium": .medium, "semibold": .semibold,
                                                "bold": .bold, "heavy": .heavy, "black": .black]
        var font = (dictionary["name"] as? String).flatMap { UIFont(name: $0, size: pointSize) }
        if font == nil {
            let weight = (dictionary["weight"] as? String).flatMap { weights[$0.lowercased()] } ?? .regular
            font = UIFont.systemFont(ofSize: pointSize, weight: weight)
        }
        if bool(dictionary["italic"]) == true, let current = font,
           let italic = current.fontDescriptor.withSymbolicTraits(current.fontDescriptor.symbolicTraits.union(.traitItalic)) {
            font = UIFont(descriptor: italic, size: pointSize)
        }
        return font
    }

    static func fileURL(_ value: Any?, baseURL: URL?) -> URL? {
        if let url = value as? URL {
            return url
        }
        guard let string = value as? String, !string.isEmpty else {
            return nil
        }
        // "file.riv#artboard=HOME" or "file.riv?artboard=HOME": the engine's shared source rules (CYLAnimationSource,
        // the same as HarmonyOS, Android and the mini program) split the file from its options; resolve the file, then
        // keep the options in its fragment, as CYLTabBarController writes them.
        if string.contains(where: { $0 == "#" || $0 == "?" }),
           (URL(string: string)?.scheme?.count ?? 0) <= 1 {
            let source = CYLAnimationSource(parsing: string)
            if !source.file.isEmpty {
                return fileURL(source.file, baseURL: baseURL)?.cylAddingAnimationOptions(source.options)
            }
        }
        if let url = URL(string: string), (url.scheme?.count ?? 0) > 1 {
            return url
        }
        if (string as NSString).isAbsolutePath {
            return URL(fileURLWithPath: string)
        }
        let candidates = [baseURL, Bundle.main.resourceURL].compactMap { $0?.appendingPathComponent(string) }
        if let existing = candidates.first(where: { FileManager.default.fileExists(atPath: $0.path) }) {
            return existing
        }
        let name = (string as NSString).deletingPathExtension
        let pathExtension = (string as NSString).pathExtension
        return Bundle.main.url(forResource: name, withExtension: pathExtension.isEmpty ? nil : pathExtension)
    }

    static func image(_ value: Any?, baseURL: URL?) -> UIImage? {
        if let image = value as? UIImage {
            return image
        }
        guard let string = value as? String, !string.isEmpty else {
            return nil
        }
        let systemPrefix = "system:"
        if string.hasPrefix(systemPrefix) {
            return UIImage(systemName: String(string.dropFirst(systemPrefix.count)))
        }
        if let image = UIImage(named: string) {
            return image
        }
        guard let url = fileURL(string, baseURL: baseURL), url.isFileURL else {
            return nil
        }
        return UIImage(contentsOfFile: url.path)
    }

    /**
     * An enum's raw value from a number or one of `names` (lowercased); nil when it is neither.
     */
    static func rawValue(_ value: Any?, names: [String: Int]) -> Int? {
        if let number = value as? NSNumber {
            return number.intValue
        }
        guard let string = value as? String else {
            return nil
        }
        return names[string.lowercased()] ?? number(string)?.intValue
    }

    static func baseURL(of configuration: [String: Any]) -> URL? {
        configuration[baseURLKey] as? URL
    }

    /**
     * `value` as a dictionary, with the configuration file's directory when there is one.
     */
    static func dictionary(_ value: Any?, baseURL: URL?) -> [String: Any]? {
        guard var dictionary = value as? [String: Any] else {
            return nil
        }
        if let baseURL {
            dictionary[baseURLKey] = baseURL
        }
        return dictionary
    }
}

// MARK: - Colors and animation URLs

extension UIColor {

    /**
     * A color from "#RGB", "#RRGGBB", "#RRGGBBAA" or a UIColor name ("systemBlue", "systemBlueColor"); `nil`
     * otherwise.
     */
    public static func cylMenuColor(from string: String) -> UIColor? {
        let trimmed = string.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("#") {
            var hex = String(trimmed.dropFirst())
            if hex.count == 3 {
                hex = hex.map { "\($0)\($0)" }.joined()
            }
            guard hex.count == 6 || hex.count == 8, var rgba = UInt64(hex, radix: 16) else {
                return nil
            }
            if hex.count == 6 {
                rgba = (rgba << 8) | 0xFF
            }
            return UIColor(red: CGFloat((rgba >> 24) & 0xFF) / 255, green: CGFloat((rgba >> 16) & 0xFF) / 255,
                           blue: CGFloat((rgba >> 8) & 0xFF) / 255, alpha: CGFloat(rgba & 0xFF) / 255)
        }
        // A UIColor class property name: "systemBlue" or "systemBlueColor".
        let name = trimmed.hasSuffix("Color") ? trimmed : trimmed + "Color"
        let selector = NSSelectorFromString(name)
        guard !trimmed.isEmpty, class_getClassMethod(UIColor.self, selector) != nil else {
            return nil
        }
        return (UIColor.self as AnyObject).perform(selector)?.takeUnretainedValue() as? UIColor
    }
}

extension URL {

    /**
     * This animation URL with options, encoded exactly as CYLTabBarController's CYLTabBarAnimationURLWithOptions()
     * does ("name=value&…" in the fragment, percent-encoded and sorted by name), so that its animation libraries read
     * them, e.g. which artboard and state machine of a Rive file a tag plays. Values are strings or numbers; the URL
     * itself when there are no options.
     *
     *     item.animationURL = iconsURL.cylAddingAnimationOptions(["artboard": "CHAT",
     *                                                             "stateMachine": "CHAT_Interactivity",
     *                                                             "input": "active"])
     */
    public func cylAddingAnimationOptions(_ options: [String: Any]) -> URL {
        guard !options.isEmpty, var components = URLComponents(url: self, resolvingAgainstBaseURL: true) else {
            return self
        }
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&=+#?")
        let items: [String] = options.keys.filter { !$0.isEmpty }.sorted().compactMap { name in
            let value = options[name]
            let string = value as? String ?? (value as? NSNumber)?.stringValue
            guard let encodedName = name.addingPercentEncoding(withAllowedCharacters: allowed),
                  let encodedValue = string?.addingPercentEncoding(withAllowedCharacters: allowed),
                  !encodedName.isEmpty, !encodedValue.isEmpty else {
                return nil
            }
            return "\(encodedName)=\(encodedValue)"
        }
        components.percentEncodedFragment = items.isEmpty ? nil : items.joined(separator: "&")
        return components.url ?? self
    }
}

// MARK: - Data source built from a configuration

/**
 * The data source of `CYLTagListKey.sections`.
 */
final class CYLTagListConfigurationSource: NSObject, CYLMenuDataSource {

    fileprivate(set) var sections: [[String: Any]]
    private let baseURL: URL?
    /**
     * The view whose style a section style dictionary starts from.
     */
    private weak var owner: CYLTagListView?
    /**
     * Each section's style and the list style it was made from, so the same object is returned until the list's style
     * changes.
     */
    private var sectionStyles: [Int: (base: CYLMenuStyle, style: CYLMenuStyle)] = [:]
    /**
     * Each item's style (`CYLTagItemKey.style`) and the base style it was made from.
     */
    private var itemStyles: [IndexPath: (base: CYLMenuStyle, style: CYLMenuStyle)] = [:]

    init(sections: [[String: Any]], baseURL: URL?, owner: CYLTagListView) {
        self.sections = sections
        self.baseURL = baseURL
        self.owner = owner
        super.init()
    }

    private func items(inSection section: Int) -> [Any] {
        guard sections.indices.contains(section) else {
            return []
        }
        return sections[section][CYLTagSectionKey.items] as? [Any] ?? []
    }

    private func item(at indexPath: IndexPath) -> [String: Any] {
        let items = items(inSection: indexPath.section)
        guard items.indices.contains(indexPath.item) else {
            return [:]
        }
        let item = items[indexPath.item]
        return item as? [String: Any] ?? [CYLTagItemKey.title: "\(item)"]
    }

    private var listStyle: CYLMenuStyle {
        owner?.style ?? CYLMenuStyle()
    }

    func numberOfSectionsInMenu() -> Int {
        sections.count
    }

    func menuNumberOfItems(inSection section: Int) -> Int {
        items(inSection: section).count
    }

    func menuTitle(forSection section: Int) -> String {
        guard sections.indices.contains(section), let title = sections[section][CYLTagSectionKey.title] else {
            return ""
        }
        return "\(title)"
    }

    func menuTitleForItem(at indexPath: IndexPath) -> String {
        item(at: indexPath)[CYLTagItemKey.title].map { "\($0)" } ?? ""
    }

    func menuSubtitleForItem(at indexPath: IndexPath) -> String? {
        item(at: indexPath)[CYLTagItemKey.subtitle].map { "\($0)" }
    }

    func menuImageForItem(at indexPath: IndexPath) -> UIImage? {
        CYLConfigurationValue.image(item(at: indexPath)[CYLTagItemKey.image], baseURL: baseURL)
    }

    func menuSelectedImageForItem(at indexPath: IndexPath) -> UIImage? {
        CYLConfigurationValue.image(item(at: indexPath)[CYLTagItemKey.selectedImage], baseURL: baseURL)
    }

    func menuAnimationURLForItem(at indexPath: IndexPath) -> URL? {
        let item = item(at: indexPath)
        let url = CYLConfigurationValue.fileURL(item[CYLTagItemKey.animation], baseURL: baseURL)
        let options = item[CYLTagItemKey.animationOptions] as? [String: Any] ?? [:]
        return url?.cylAddingAnimationOptions(options)
    }

    func menuImage(forSection section: Int) -> UIImage? {
        guard sections.indices.contains(section) else {
            return nil
        }
        return CYLConfigurationValue.image(sections[section][CYLTagSectionKey.image], baseURL: baseURL)
    }

    func menuBadgeValueForItem(at indexPath: IndexPath) -> String? {
        item(at: indexPath)[CYLTagItemKey.badgeValue].map { "\($0)" }
    }

    func menuBadgeAttributesForItem(at indexPath: IndexPath) -> [String: Any]? {
        CYLConfigurationValue.badgeAttributes(item(at: indexPath)[CYLTagItemKey.badgeAttributes])
    }

    func menuKeepsImageSizeForItem(at indexPath: IndexPath) -> Bool {
        CYLConfigurationValue.bool(item(at: indexPath)[CYLTagItemKey.keepsImageSize]) ?? false
    }

    func menuAnimationRestingProgressForItem(at indexPath: IndexPath) -> NSNumber? {
        CYLConfigurationValue.number(item(at: indexPath)[CYLTagItemKey.animationRestingProgress])
    }

    func menuStyle(forSection section: Int) -> CYLMenuStyle? {
        let value = sections.indices.contains(section) ? sections[section][CYLTagSectionKey.style] : nil
        if let style = value as? CYLMenuStyle {
            return style
        }
        guard let configuration = value as? [String: Any] else {
            return nil
        }
        let base = listStyle
        if let cached = sectionStyles[section], cached.base === base {
            return cached.style
        }
        let style = base.cylCopy()
        style.applyConfiguration(configuration)
        sectionStyles[section] = (base, style)
        return style
    }

    func menuItemIsEnabled(at indexPath: IndexPath) -> Bool {
        CYLConfigurationValue.bool(item(at: indexPath)[CYLTagItemKey.enabled]) ?? true
    }

    func menuItemIsExclusive(at indexPath: IndexPath) -> Bool {
        CYLConfigurationValue.bool(item(at: indexPath)[CYLTagItemKey.exclusive]) ?? false
    }

    func menuItemIsDeletable(at indexPath: IndexPath) -> Bool {
        CYLConfigurationValue.bool(item(at: indexPath)[CYLTagItemKey.deletable]) ?? false
    }

    func menuRemoveItem(at indexPath: IndexPath) {
        guard sections.indices.contains(indexPath.section) else {
            return
        }
        var items = items(inSection: indexPath.section)
        guard items.indices.contains(indexPath.item) else {
            return
        }
        items.remove(at: indexPath.item)
        sections[indexPath.section][CYLTagSectionKey.items] = items
        itemStyles.removeAll()
    }

    func menuStyleForItem(at indexPath: IndexPath) -> CYLMenuStyle? {
        let value = item(at: indexPath)[CYLTagItemKey.style]
        if let style = value as? CYLMenuStyle {
            return style
        }
        guard let configuration = value as? [String: Any] else {
            return nil
        }
        let base = menuStyle(forSection: indexPath.section) ?? listStyle
        if let cached = itemStyles[indexPath], cached.base === base {
            return cached.style
        }
        let style = base.cylCopy()
        style.applyConfiguration(configuration)
        itemStyles[indexPath] = (base, style)
        return style
    }

    func menuItemType(at indexPath: IndexPath) -> CYLMenuItemType {
        let names = ["tag": CYLMenuItemType.tag.rawValue, "create": CYLMenuItemType.create.rawValue,
                     "new": CYLMenuItemType.create.rawValue]
        return CYLConfigurationValue.rawValue(item(at: indexPath)[CYLTagItemKey.type], names: names)
            .flatMap(CYLMenuItemType.init(rawValue:)) ?? .tag
    }
}

// MARK: - Fold control

extension CYLMenuFoldControl {

    /**
     * A fold control from a dictionary of `CYLMenuFoldControlKey` keys, or from a position name or raw value alone
     * (with the content that suits it: an icon in the footer, an icon and a title elsewhere); `nil` for anything else.
     */
    public convenience init?(configuration: Any) {
        guard configuration is [String: Any] || configuration is String || configuration is NSNumber else {
            return nil
        }
        self.init()
        if let dictionary = configuration as? [String: Any] {
            applyConfiguration(dictionary)
        } else {
            applyConfiguration([CYLMenuFoldControlKey.position: configuration])
            content = position == .footer ? .icon : .iconAndTitle
        }
    }

    /**
     * Applies a dictionary of `CYLMenuFoldControlKey` keys; missing keys keep their values.
     */
    public func applyConfiguration(_ configuration: [String: Any]) {
        typealias Value = CYLConfigurationValue
        let baseURL = Value.baseURL(of: configuration)
        let positions = ["none": CYLMenuFoldControlPosition.none.rawValue,
                         "footer": CYLMenuFoldControlPosition.footer.rawValue,
                         "headertrailing": CYLMenuFoldControlPosition.headerTrailing.rawValue,
                         "headerright": CYLMenuFoldControlPosition.headerTrailing.rawValue,
                         "headerleading": CYLMenuFoldControlPosition.headerLeading.rawValue,
                         "headerleft": CYLMenuFoldControlPosition.headerLeading.rawValue,
                         "tail": CYLMenuFoldControlPosition.tail.rawValue]
        if let raw = Value.rawValue(configuration[CYLMenuFoldControlKey.position], names: positions),
           let position = CYLMenuFoldControlPosition(rawValue: raw) {
            self.position = position
        }
        let contents = ["iconandtitle": CYLMenuFoldControlContent.iconAndTitle.rawValue,
                        "titleandicon": CYLMenuFoldControlContent.iconAndTitle.rawValue,
                        "titleandiconalways": CYLMenuFoldControlContent.titleAndIcon.rawValue,
                        "title": CYLMenuFoldControlContent.title.rawValue,
                        "icon": CYLMenuFoldControlContent.icon.rawValue]
        if let raw = Value.rawValue(configuration[CYLMenuFoldControlKey.content], names: contents),
           let content = CYLMenuFoldControlContent(rawValue: raw) {
            self.content = content
        }
        if let title = configuration[CYLMenuFoldControlKey.title] as? String {
            self.title = title
        }
        if let collapseTitle = configuration[CYLMenuFoldControlKey.collapseTitle] as? String {
            self.collapseTitle = collapseTitle
        }
        if let image = Value.image(configuration[CYLMenuFoldControlKey.image], baseURL: baseURL) {
            self.image = image
        }
        if let color = Value.color(configuration[CYLMenuFoldControlKey.color]) {
            self.color = color
        }
        if let font = Value.font(configuration[CYLMenuFoldControlKey.font]) {
            self.font = font
        }
        if let rotates = Value.bool(configuration[CYLMenuFoldControlKey.rotatesImage]) {
            rotatesImageWhenExpanded = rotates
        }
        if let width = Value.number(configuration[CYLMenuFoldControlKey.minimumWidth]) {
            minimumWidth = CGFloat(truncating: width)
        }
    }
}

// MARK: - Style

extension CYLTagAppearance {

    /**
     * Applies a dictionary of `CYLTagAppearanceKey` keys; missing keys keep their values; a key whose value is not a
     * color, font or image restores the default (or clears an optional one).
     */
    public func applyConfiguration(_ configuration: [String: Any]) {
        typealias Value = CYLConfigurationValue
        typealias Key = CYLTagAppearanceKey
        let baseURL = Value.baseURL(of: configuration)
        if let value = configuration[Key.backgroundColor] {
            backgroundColor = Value.color(value)
        }
        if let value = configuration[Key.textColor] {
            textColor = Value.color(value)
        }
        if let value = configuration[Key.font] {
            font = Value.font(value) ?? CYLTagAppearance.defaultFont
        }
        if let value = configuration[Key.iconColor] {
            iconColor = Value.color(value)
        }
        if let value = configuration[Key.borderColor] {
            borderColor = Value.color(value)
        }
        if let value = Value.double(configuration[Key.cornerRadius]) {
            cornerRadius = value
        }
        if let value = Value.double(configuration[Key.borderWidth]) {
            borderWidth = value
        }
        if let value = Value.double(configuration[Key.margin]) {
            margin = value
        }
        if let value = Value.insets(configuration[Key.contentInsets]) {
            contentInsets = value
        }
        if let value = configuration[Key.backgroundImage] {
            backgroundImage = Value.image(value, baseURL: baseURL)
        }
    }
}

extension CYLMenuStyle {

    /**
     * A default style with the configuration's values (`CYLMenuStyleKey` keys).
     */
    public convenience init(configuration: [String: Any]) {
        self.init()
        applyConfiguration(configuration)
    }

    /**
     * Applies a dictionary of `CYLMenuStyleKey` keys; missing keys keep their values.
     */
    public func applyConfiguration(_ configuration: [String: Any]) {
        typealias Value = CYLConfigurationValue
        typealias Key = CYLMenuStyleKey
        let baseURL = Value.baseURL(of: configuration)
        let appearances = [(Key.normal, normalAppearance), (Key.selected, selectedAppearance),
                           (Key.disabled, disabledAppearance)]
        for (key, appearance) in appearances {
            if let dictionary = Value.dictionary(configuration[key], baseURL: baseURL) {
                appearance.applyConfiguration(dictionary)
            }
        }
        if let value = Value.double(configuration[Key.imageTitleSpacing]) {
            imageTitleSpacing = value
        }
        if let value = Value.double(configuration[Key.itemHeight]) {
            itemHeight = value
        }
        if let value = configuration[Key.titleMaxLines] {
            if let text = value as? String, text == "unlimited" {
                titleMaxLines = CYLTagTitleMaxLines.unlimited
            } else if let number = Value.number(value) {
                titleMaxLines = number.intValue
            }
        }
        if let value = Value.number(configuration[Key.numberOfItemsPerRow]) {
            numberOfItemsPerRow = max(0, value.intValue)
        }
        if let value = Value.double(configuration[Key.interitemSpacing]) {
            interitemSpacing = value
        }
        if let value = Value.double(configuration[Key.lineSpacing]) {
            lineSpacing = value
        }
        if let value = configuration[Key.headerMaxLines] {
            if let text = value as? String, text == "unlimited" {
                headerMaxLines = CYLHeaderTitleMaxLines.unlimited
            } else if let number = Value.number(value) {
                headerMaxLines = number.intValue
            }
        }
        if let value = Value.double(configuration[Key.headerHeight]) {
            headerHeight = value
        }
        if let value = Value.double(configuration[Key.animationSpeed]) {
            animationSpeed = value
        }
        if let value = Value.bool(configuration[Key.layoutCentered]) {
            layoutCentered = value
        }
        let placements = ["leading": CYLTagImagePlacement.leading.rawValue, "left": CYLTagImagePlacement.leading.rawValue,
                          "trailing": CYLTagImagePlacement.trailing.rawValue,
                          "right": CYLTagImagePlacement.trailing.rawValue,
                          "top": CYLTagImagePlacement.top.rawValue, "bottom": CYLTagImagePlacement.bottom.rawValue]
        if let raw = Value.rawValue(configuration[Key.imagePlacement], names: placements),
           let placement = CYLTagImagePlacement(rawValue: raw) {
            imagePlacement = placement
        }
        let alignments = ["center": CYLTagContentAlignment.center.rawValue,
                          "leading": CYLTagContentAlignment.leading.rawValue,
                          "left": CYLTagContentAlignment.leading.rawValue]
        if let raw = Value.rawValue(configuration[Key.contentAlignment], names: alignments),
           let alignment = CYLTagContentAlignment(rawValue: raw) {
            contentAlignment = alignment
        }
        let backgroundStyles = ["flat": CYLTagBackgroundStyle.flat.rawValue,
                                "liquidglass": CYLTagBackgroundStyle.liquidGlass.rawValue]
        if let raw = Value.rawValue(configuration[Key.backgroundStyle], names: backgroundStyles),
           let style = CYLTagBackgroundStyle(rawValue: raw) {
            backgroundStyle = style
        }
        if let value = Value.size(configuration[Key.minimumTagSize]) {
            minimumTagSize = value
        }
        if let value = Value.bool(configuration[Key.adjustsFontForContentSizeCategory]) {
            adjustsFontForContentSizeCategory = value
        }
        if let value = Value.size(configuration[Key.imageSize]) {
            imageSize = value
        }
        if let value = Value.size(configuration[Key.animationSize]) {
            animationSize = value
        }
        // Names only: a raw number means different modes on iOS and Android.
        if let name = configuration[Key.animationContentMode] as? String,
           let raw = CYLTagAnimationContentModeResolver.names[name.lowercased()],
           let mode = UIView.ContentMode(rawValue: raw) {
            animationContentMode = mode
        }
        if let value = Value.insets(configuration[Key.imageInsets]) {
            imageInsets = value
        }
        if let value = Value.insets(configuration[Key.sectionInsets]) {
            sectionInsets = value
        }
        applySectionStyle(configuration)
        if let value = Value.offset(configuration[Key.titlePositionAdjustment]) {
            titlePositionAdjustment = value
        }
        if let value = Value.offset(configuration[Key.imagePositionAdjustment]) {
            imagePositionAdjustment = value
        }
        if let value = Value.color(configuration[Key.backgroundColor]) {
            backgroundColor = value
        }
        if let value = Value.color(configuration[Key.headerTextColor]) {
            headerTextColor = value
        }
        if let value = configuration[Key.tintColor] {
            tintColor = Value.color(value)
        }
        if let value = Value.color(configuration[Key.foldControlColor]) {
            foldControlColor = value
        }
        if let value = Value.font(configuration[Key.headerFont]) {
            headerFont = value
        }
        if let value = configuration[Key.highlightedBackgroundColor] {
            highlightedBackgroundColor = Value.color(value)
        }
        if let value = Value.insets(configuration[Key.tagContentInsets]) {
            tagContentInsets = value
        }
        if let value = configuration[Key.deleteIndicatorTitle] as? String {
            deleteIndicatorTitle = value
        }
        if let value = configuration[Key.deleteIndicatorColor] {
            deleteIndicatorColor = Value.color(value)
        }
        if let value = configuration[Key.deleteIndicatorFont] {
            deleteIndicatorFont = Value.font(value)
        }
        if let value = Value.bool(configuration[Key.showsSubtitle]) {
            showsSubtitle = value
        }
        if let value = Value.font(configuration[Key.subtitleFont]) {
            subtitleFont = value
        }
        // [EN] A null value returns each of these to its default (nil). [CN] null 值使以下各项恢复默认（nil）。
        if let value = configuration[Key.subtitleTextColor] {
            subtitleTextColor = Value.color(value)
        }
        if let value = configuration[Key.trailingAccessoryImage] {
            trailingAccessoryImage = Value.image(value, baseURL: baseURL)
        }
        if let value = configuration[Key.trailingAccessoryColor] {
            trailingAccessoryColor = Value.color(value)
        }
    }
}

private extension CYLMenuStyle {

    /**
     * The section card, header band and header divider keys of `applyConfiguration(_:)`.
     */
    func applySectionStyle(_ configuration: [String: Any]) {
        typealias Value = CYLConfigurationValue
        typealias Key = CYLMenuStyleKey
        let sectionStyles = ["plain": CYLSectionStyle.plain.rawValue, "insetgrouped": CYLSectionStyle.insetGrouped.rawValue]
        if let raw = Value.rawValue(configuration[Key.sectionStyle], names: sectionStyles),
           let value = CYLSectionStyle(rawValue: raw) {
            sectionStyle = value
        }
        if let value = configuration[Key.sectionBackgroundColor] {
            sectionBackgroundColor = Value.color(value)
        }
        let backgroundStyles = ["flat": CYLTagBackgroundStyle.flat.rawValue,
                                "liquidglass": CYLTagBackgroundStyle.liquidGlass.rawValue]
        if let raw = Value.rawValue(configuration[Key.sectionBackgroundStyle], names: backgroundStyles),
           let value = CYLTagBackgroundStyle(rawValue: raw) {
            sectionBackgroundStyle = value
        }
        if let value = Value.double(configuration[Key.sectionCornerRadius]) {
            sectionCornerRadius = max(0, value)
        }
        if let value = Value.insets(configuration[Key.sectionContentInsets]) {
            sectionContentInsets = value
        }
        if let value = Value.double(configuration[Key.sectionBoardInset]) {
            sectionBoardInset = max(0, value)
        }
        if let value = configuration[Key.headerBackgroundColor] {
            headerBackgroundColor = Value.color(value)
        }
        if let value = Value.double(configuration[Key.headerCornerRadius]) {
            headerCornerRadius = max(0, value)
        }
        if let value = Value.insets(configuration[Key.headerContentInsets]) {
            headerContentInsets = value
        }
        let separatorStyles = ["none": CYLHeaderSeparatorStyle.none.rawValue, "line": CYLHeaderSeparatorStyle.line.rawValue]
        if let raw = Value.rawValue(configuration[Key.headerSeparatorStyle], names: separatorStyles),
           let value = CYLHeaderSeparatorStyle(rawValue: raw) {
            headerSeparatorStyle = value
        }
        if let value = configuration[Key.headerSeparatorColor] {
            headerSeparatorColor = Value.color(value)
        }
        if let value = Value.double(configuration[Key.headerSeparatorThickness]) {
            headerSeparatorThickness = max(0, value)
        }
        if let value = Value.insets(configuration[Key.headerSeparatorInsets]) {
            headerSeparatorInsets = value
        }
    }
}

// MARK: - Tag

extension CYLTag {

    /**
     * A tag from a dictionary of `CYLTagItemKey` keys (title, image, selectedImage, animation, id, enabled, deletable,
     * style).
     */
    public convenience init(configuration: [String: Any]) {
        typealias Value = CYLConfigurationValue
        let baseURL = Value.baseURL(of: configuration)
        self.init(identifier: Value.number(configuration[CYLTagItemKey.identifier])?.intValue ?? 0,
                  title: configuration[CYLTagItemKey.title].map { "\($0)" } ?? "")
        image = Value.image(configuration[CYLTagItemKey.image], baseURL: baseURL)
        selectedImage = Value.image(configuration[CYLTagItemKey.selectedImage], baseURL: baseURL)
        let options = configuration[CYLTagItemKey.animationOptions] as? [String: Any] ?? [:]
        animationURL = Value.fileURL(configuration[CYLTagItemKey.animation], baseURL: baseURL)?
            .cylAddingAnimationOptions(options)
        badgeValue = configuration[CYLTagItemKey.badgeValue].map { "\($0)" }
        badgeAttributes = Value.badgeAttributes(configuration[CYLTagItemKey.badgeAttributes])
        keepsImageSize = Value.bool(configuration[CYLTagItemKey.keepsImageSize]) ?? false
        isEnabled = Value.bool(configuration[CYLTagItemKey.enabled]) ?? true
        isDeletable = Value.bool(configuration[CYLTagItemKey.deletable]) ?? false
        if let style = configuration[CYLTagItemKey.style] as? CYLMenuStyle {
            self.style = style
        } else if let dictionary = configuration[CYLTagItemKey.style] as? [String: Any] {
            self.style = CYLMenuStyle(configuration: dictionary)
        }
    }
}

// MARK: - Tag list

/**
 * Finds CYLTabBarController's configuration parser at runtime: this library does not depend on CYLTabBarController.
 */
private enum CYLTabBarConfigurationReader {

    typealias Read = @convention(c) (AnyObject, Selector, NSString, AutoreleasingUnsafeMutablePointer<NSError?>?)
        -> AnyObject?

    /**
     * The file's contents read by `+[CYLTabBarConfigurationParser dictionaryWithContentsOfFile:error:]`, else by
     * `+[CYLTabBarController configurationWithContentsOfFile:error:]`.
     *
     * - Throws: `CYLMenuConfigurationError.Code.unsupportedFormat` when neither is linked, or the parser's error.
     */
    static func contents(ofFile url: URL) throws -> Any? {
        let candidates = [("CYLTabBarConfigurationParser", "dictionaryWithContentsOfFile:error:"),
                          ("CYLTabBarController", "configurationWithContentsOfFile:error:")]
        for (className, selectorName) in candidates {
            let selector = NSSelectorFromString(selectorName)
            guard let parser = NSClassFromString(className), let method = class_getClassMethod(parser, selector) else {
                continue
            }
            let read = unsafeBitCast(method_getImplementation(method), to: Read.self)
            var error: NSError?
            let contents = read(parser as AnyObject, selector, url.path as NSString, &error)
            if let error {
                throw error
            }
            return contents
        }
        throw CYLMenuConfigurationError(
            code: .unsupportedFormat,
            message: "Reading .\(url.pathExtension) files needs CYLTabBarController; use JSON or a property list.")
    }
}

extension CYLTagListView {

    private static var configurationDataSourceKey: UInt8 = 0

    /**
     * Creates a tag list from one dictionary holding everything (`CYLTagListKey`). The view keeps the data source it
     * builds from `CYLTagListKey.sections`.
     */
    @objc(initWithConfiguration:)
    public convenience init(configuration: [String: Any]) {
        self.init(frame: .zero)
        applyConfiguration(configuration)
    }

    /**
     * Reads a configuration file (`configuration(contentsOfFile:)`) and creates a tag list from it.
     */
    @objc(initWithConfigurationFile:error:)
    public convenience init(configurationFile filePath: String) throws {
        let configuration = try Self.configuration(contentsOfFile: filePath)
        self.init(configuration: configuration)
    }

    /**
     * Objective-C's `+tagListViewWithConfiguration:` of the Objective-C core; Swift uses `init(configuration:)`.
     */
    @available(swift, obsoleted: 1, renamed: "init(configuration:)")
    @objc(tagListViewWithConfiguration:)
    public class func objcTagListView(configuration: [String: Any]) -> CYLTagListView {
        CYLTagListView(configuration: configuration)
    }

    /**
     * Objective-C's `+tagListViewWithConfigurationFile:error:` of the Objective-C core; Swift uses
     * `init(configurationFile:)`.
     */
    @available(swift, obsoleted: 1, renamed: "init(configurationFile:)")
    @objc(tagListViewWithConfigurationFile:error:)
    public class func objcTagListView(configurationFile filePath: String) throws -> CYLTagListView {
        try CYLTagListView(configurationFile: filePath)
    }

    /**
     * The data source built from `CYLTagListKey.sections`, or `nil`.
     */
    @objc public var configurationDataSource: CYLMenuDataSource? {
        objc_getAssociatedObject(self, &Self.configurationDataSourceKey) as? CYLMenuDataSource
    }

    /**
     * Applies a configuration to an existing view; keys that are missing keep their values.
     */
    @objc(applyConfiguration:)
    public func applyConfiguration(_ configuration: [String: Any]) {
        typealias Value = CYLConfigurationValue
        typealias Key = CYLTagListKey
        let baseURL = Value.baseURL(of: configuration)
        if let value = configuration[Key.style] {
            if let style = value as? CYLMenuStyle {
                self.style = style
            } else if let dictionary = Value.dictionary(value, baseURL: baseURL) {
                updateStyle(with: dictionary)
            }
        }
        let modes = ["none": CYLMenuSelectionMode.none.rawValue, "single": CYLMenuSelectionMode.single.rawValue,
                     "multiple": CYLMenuSelectionMode.multiple.rawValue]
        if let raw = Value.rawValue(configuration[Key.selectionMode], names: modes),
           let mode = CYLMenuSelectionMode(rawValue: raw) {
            selectionMode = mode
        }
        let foldStyles = ["none": CYLMenuFoldStyle.none.rawValue, "headerbutton": CYLMenuFoldStyle.headerButton.rawValue,
                          "footerchevron": CYLMenuFoldStyle.footerChevron.rawValue,
                          "truncate": CYLMenuFoldStyle.truncate.rawValue]
        if let raw = Value.rawValue(configuration[Key.foldStyle], names: foldStyles),
           let foldStyle = CYLMenuFoldStyle(rawValue: raw) {
            self.foldStyle = foldStyle
        }
        if let value = configuration[Key.foldControl] {
            if let control = value as? CYLMenuFoldControl {
                foldControl = control
            } else if let control = CYLMenuFoldControl(configuration: Value.dictionary(value, baseURL: baseURL) ?? value) {
                // A relative image file of the control resolves next to the configuration file.
                foldControl = control
            }
        }
        let positions = ["topleading": CYLMenuTitlePosition.topLeading.rawValue,
                         "leading": CYLMenuTitlePosition.topLeading.rawValue,
                         "left": CYLMenuTitlePosition.topLeading.rawValue,
                         "topcenter": CYLMenuTitlePosition.topCenter.rawValue,
                         "center": CYLMenuTitlePosition.topCenter.rawValue]
        if let raw = Value.rawValue(configuration[Key.titlePosition], names: positions),
           let position = CYLMenuTitlePosition(rawValue: raw) {
            titlePosition = position
        }
        if let value = configuration[Key.titleStyle] {
            if let style = value as? CYLMenuStyle {
                titleStyle = style
            } else if let dictionary = Value.dictionary(value, baseURL: baseURL) {
                let style = Self.defaultTitleStyle
                style.applyConfiguration(dictionary)
                titleStyle = style
            }
        }
        if let image = Value.image(configuration[Key.titleImage], baseURL: baseURL) {
            titleImage = image
        }
        if let title = configuration[Key.title] as? String {
            self.title = title
        }
        if let value = Value.bool(configuration[Key.allowsEmptySelection]) {
            allowsEmptySelection = value
        }
        if let action = Self.longPressAction(fromConfiguration: configuration[Key.longPressAction]) {
            longPressAction = action
        }
        if let value = Value.bool(configuration[Key.showsSectionHeaders]) {
            showsSectionHeaders = value
        }
        if let value = Value.bool(configuration[Key.scrollEnabled]) {
            isScrollEnabled = value
        }
        if let value = Value.double(configuration[Key.maxItemHeight]) {
            maxItemHeight = value
        }
        if let value = Value.number(configuration[Key.defaultVisibleRows]) {
            defaultVisibleRows = max(0, value.intValue)
        }
        // Before the sections, so the first load measures only the first page.
        if let value = Value.number(configuration[Key.sectionPageSize]) {
            sectionPageSize = value.intValue
        }
        if let sections = configuration[Key.sections] as? [[String: Any]] {
            let source = CYLTagListConfigurationSource(sections: sections, baseURL: baseURL, owner: self)
            // The view holds its data source weakly: keep this one alive with the view.
            objc_setAssociatedObject(self, &Self.configurationDataSourceKey, source, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            menuDataSource = source
            reloadMenuData()
        }
        if let items = configuration[Key.tags] as? [Any] {
            let tags = items.map { item in
                CYLTag(configuration: Value.dictionary(item, baseURL: baseURL) ?? [CYLTagItemKey.title: "\(item)"])
            }
            removeAllTags()
            addTags(tags)
        }
        if let items = configuration[Key.selectedItems] as? [Any] {
            selectedIndexPaths = items.compactMap { item -> IndexPath? in
                if let indexPath = item as? IndexPath {
                    return indexPath
                }
                let pair = (item as? String).map { Value.numbers($0.replacingOccurrences(of: "-", with: ","), count: 2) }
                    ?? Value.numbers(item, count: 2)
                return pair.map { IndexPath(item: Int($0[1]), section: Int($0[0])) }
            }
        }
    }

    /**
     * Reads a configuration file: a path, a file URL string, or a file name in the main bundle (e.g. "tags.json" or
     * "Configurations.bundle/tags.plist"). JSON and property lists (XML or binary) are read directly; the other formats
     * of CYLTabBarController's CYLTabBarConfigurationParser (JSON5, YAML, TOML, INI, .properties, XML, Protocol Buffers
     * text…) are read by it when CYLTabBarController is linked. The values are then read by this project's rules
     * (strings for every key). Relative file names inside resolve next to the file.
     *
     * - Throws: `CYLMenuConfigurationError`, or the reader's error.
     */
    @objc(configurationWithContentsOfFile:error:)
    public static func configuration(contentsOfFile filePath: String) throws -> [String: Any] {
        guard let url = CYLConfigurationValue.fileURL(filePath, baseURL: nil), url.isFileURL,
              FileManager.default.fileExists(atPath: url.path) else {
            throw CYLMenuConfigurationError(code: .fileNotFound, message: "No configuration file at \(filePath)")
        }
        let pathExtension = url.pathExtension.lowercased()
        var contents: Any?
        if ["json", "plist", ""].contains(pathExtension) {
            let data = try Data(contentsOf: url)
            if pathExtension == "plist" {
                contents = try PropertyListSerialization.propertyList(from: data, format: nil)
            } else if pathExtension == "json" {
                contents = try JSONSerialization.jsonObject(with: data)
            } else {
                contents = (try? JSONSerialization.jsonObject(with: data))
                    ?? (try? PropertyListSerialization.propertyList(from: data, format: nil))
            }
        } else {
            // JSON5, YAML, TOML, INI, .properties, XML…: CYLTabBarController's configuration parser, when it is linked.
            contents = try CYLTabBarConfigurationReader.contents(ofFile: url)
        }
        guard var configuration = contents as? [String: Any] else {
            throw CYLMenuConfigurationError(code: .invalidContents, message: "\(filePath) does not hold a dictionary")
        }
        configuration[CYLConfigurationValue.baseURLKey] = url.deletingLastPathComponent()
        return configuration
    }

    /**
     * Adds sections (the dictionaries of `CYLTagListKey.sections`) to the end of a list that was configured with
     * `sections`, for loading more while the user scrolls. Only the new sections are measured; the shown ones, their
     * selection and fold state stay. Returns `false`, and does nothing, for a list without such a configuration.
     * <br/>[CN] 在以 `sections` 配置的列表末尾追加分组，用于滚动加载更多。只测量新分组；已显示分组及其选中、折叠状态不变。
     * 未用此类配置的列表返回 `false` 且不做任何事。
     */
    @objc(appendSections:)
    @discardableResult
    open func appendSections(_ sections: [[String: Any]]) -> Bool {
        guard let source = objc_getAssociatedObject(self, &Self.configurationDataSourceKey) as? CYLTagListConfigurationSource,
              menuDataSource === source else {
            return false
        }
        source.sections += sections
        insertAppendedSections()
        return true
    }

    private func updateStyle(with configuration: [String: Any]) {
        let copy = style.cylCopy()
        copy.applyConfiguration(configuration)
        style = copy
    }
}

extension CYLTagListView {

    /// A configuration's `longPressAction` (a name or an array of names) as an action; `nil` when absent or unknown.
    static func longPressAction(fromConfiguration value: Any?) -> CYLTagLongPressAction? {
        guard let value else {
            return nil
        }
        let names: [Any] = (value as? [Any]) ?? [value]
        var actions = [CYLTagLongPressAction]()
        for name in names {
            switch name as? String {
            case "reorder": actions.append(CYLTagLongPressActions.reorder)
            case "callout": actions.append(CYLTagLongPressActions.callout)
            case "report": actions.append(CYLTagLongPressActions.report)
            case "none": actions.append(CYLTagLongPressActions.none)
            default: return nil
            }
        }
        guard !actions.isEmpty else {
            return nil
        }
        // The long press is still reported where no listed action takes it (a tag without a subtitle), unless "none".
        let hasNone = actions.contains { $0 === CYLTagLongPressActions.none }
        let hasReport = actions.contains { $0 === CYLTagLongPressActions.report }
        if !hasNone && !hasReport {
            actions.append(CYLTagLongPressActions.report)
        }
        return actions.count == 1 ? actions[0] : CYLTagLongPressActions.first(actions)
    }
}
