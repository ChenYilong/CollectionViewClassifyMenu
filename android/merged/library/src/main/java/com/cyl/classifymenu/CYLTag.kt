package com.cyl.classifymenu

import com.cyl.tabbar.CYLBadgeAttributeKey
import android.content.res.Resources
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import java.util.IdentityHashMap
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min

/** `CYLTagUseListValue`: a tag length that uses the list's style (-1). */
const val CYLTagUseListValue: Float = -1f

private fun cylTagIsSet(value: Float): Boolean = value.isFinite() && value >= 0

/**
 * `CYLTag`: one tag of a `CYLTagDataSource`: its title, identifier, icons, badge, state, and the look it changes over
 * the list's style (android-tagview's `Tag`). Lengths of `CYLTagUseListValue` (-1) use the list's value.
 */
class CYLTag(
    var identifier: Int,
    title: String,
    var backgroundColor: Int?,
) {
    /** The title; null becomes "". */
    var title: String = title
        set(value) { field = value }

    /** A longer description, shown in a callout on a long press (`CYLTagLongPressActions.callout`). */
    var subtitle: String? = null

    var image: Drawable? = null
    var selectedImage: Drawable? = null
    var animationURL: Uri? = null
    var isEnabled: Boolean = true
    var isDeletable: Boolean = false
    /** The badge on the tag's icon: null (the default) none, "" a dot, otherwise the text; as `menuBadgeValueForItemAtIndexPath`. */
    var badgeValue: String? = null
    /** The badge's style, the keys of `CYLBadgeAttributeKey`; as `menuBadgeAttributesForItemAtIndexPath`. */
    var badgeAttributes: Map<String, Any?>? = null
    /** Whether the icon is shown at the image's own size; as `menuKeepsImageSizeForItemAtIndexPath`. */
    var keepsImageSize: Boolean = false
    var badgeText: String? = null
    var badgeColor: Int? = null
    var badgeAccessibilityLabel: String? = null
    var userInfo: Any? = null

    // Look over the list's style
    var style: CYLMenuStyle? = null
        set(value) { field = value?.copy() }
    var textColor: Int? = null
    var font: CYLFont? = null
    var textSize: Float = CYLTagUseListValue
    var highlightedBackgroundColor: Int? = null
    var selectedBackgroundColor: Int? = null
    var backgroundImage: Drawable? = null
    var cornerRadius: Float = CYLTagUseListValue
    var borderWidth: Float = CYLTagUseListValue
    var borderColor: Int? = null
    var deleteIndicatorTitle: String? = null
    var deleteIndicatorColor: Int? = null
    var deleteIndicatorSize: Float = CYLTagUseListValue

    /** `-initWithTitle:`. */
    constructor(title: String) : this(0, title, null as Int?)

    /** `-initWithTitle:backgroundColor:`. */
    constructor(title: String, backgroundColor: Int?) : this(0, title, backgroundColor)

    /** `-initWithTitle:backgroundColorHex:`. */
    constructor(title: String, backgroundColorHex: String?) : this(0, title, backgroundColorHex?.let { CYLMenuColorFromString(it) })

    /** `-initWithIdentifier:title:`. */
    constructor(identifier: Int, title: String) : this(identifier, title, null as Int?)

    /** `-initWithIdentifier:title:backgroundColorHex:`. */
    constructor(identifier: Int, title: String, backgroundColorHex: String?) :
        this(identifier, title, backgroundColorHex?.let { CYLMenuColorFromString(it) })

    /** The four colors of the tag; setting it sets them. */
    var colors: CYLTagColors
        get() = CYLTagColors(backgroundColor, borderColor, textColor, selectedBackgroundColor)
        set(value) {
            backgroundColor = value.backgroundColor
            borderColor = value.borderColor
            textColor = value.textColor
            selectedBackgroundColor = value.selectedBackgroundColor
        }

    /** Resets `colors` (null_resettable): all four colors to the list's. */
    fun resetColors() {
        colors = CYLTagColors()
    }

    /** Whether the tag changes anything of the list's style. */
    val hasCustomStyle: Boolean
        get() = style != null || textColor != null || font != null || cylTagIsSet(textSize) || backgroundColor != null ||
            highlightedBackgroundColor != null || selectedBackgroundColor != null || backgroundImage != null ||
            cylTagIsSet(cornerRadius) || cylTagIsSet(borderWidth) || borderColor != null || deleteIndicatorTitle != null ||
            deleteIndicatorColor != null || cylTagIsSet(deleteIndicatorSize)

    /** `-styleWithBaseStyle:`: the tag's style over `baseStyle` (its own `style` when set). */
    fun styleWithBaseStyle(baseStyle: CYLMenuStyle?): CYLMenuStyle {
        val result = (style ?: baseStyle ?: CYLMenuStyle.defaultStyle()).copy()
        val normal = result.normalAppearance
        val all = listOf(normal, result.selectedAppearance, result.disabledAppearance)
        textColor?.let { normal.textColor = it }
        backgroundColor?.let { normal.backgroundColor = it }
        backgroundImage?.let { normal.backgroundImage = it }
        borderColor?.let {
            normal.borderColor = it
            if (!cylTagIsSet(borderWidth) && normal.borderWidth <= 0) normal.borderWidth = 1f
        }
        val tagFont = font ?: if (cylTagIsSet(textSize) && textSize > 0) CYLFont.systemFont(textSize) else null
        for (appearance in all) {
            tagFont?.let { appearance.font = it }
            if (cylTagIsSet(cornerRadius)) appearance.cornerRadius = cornerRadius
            if (cylTagIsSet(borderWidth)) appearance.borderWidth = borderWidth
        }
        highlightedBackgroundColor?.let { result.highlightedBackgroundColor = it }
        selectedBackgroundColor?.let { result.selectedAppearance.backgroundColor = it }
        deleteIndicatorTitle?.let { result.deleteIndicatorTitle = it }
        deleteIndicatorColor?.let { result.deleteIndicatorColor = it }
        if (cylTagIsSet(deleteIndicatorSize) && deleteIndicatorSize > 0) result.deleteIndicatorFont = CYLFont.systemFont(deleteIndicatorSize)
        return result
    }

    /** NSCopying. */
    fun copy(): CYLTag = CYLTag(identifier, title, backgroundColor).also {
        it.subtitle = subtitle
        it.image = image
        it.selectedImage = selectedImage
        it.animationURL = animationURL
        it.isEnabled = isEnabled
        it.isDeletable = isDeletable
        it.userInfo = userInfo
        it.style = style
        it.textColor = textColor
        it.font = font
        it.textSize = textSize
        it.highlightedBackgroundColor = highlightedBackgroundColor
        it.selectedBackgroundColor = selectedBackgroundColor
        it.badgeValue = badgeValue
        it.badgeAttributes = badgeAttributes
        it.keepsImageSize = keepsImageSize
        it.badgeText = badgeText
        it.badgeColor = badgeColor
        it.badgeAccessibilityLabel = badgeAccessibilityLabel
        it.backgroundImage = backgroundImage
        it.cornerRadius = cornerRadius
        it.borderWidth = borderWidth
        it.borderColor = borderColor
        it.deleteIndicatorTitle = deleteIndicatorTitle
        it.deleteIndicatorColor = deleteIndicatorColor
        it.deleteIndicatorSize = deleteIndicatorSize
    }

    override fun toString(): String = "<CYLTag: identifier = $identifier; title = $title>"

    /**
     * `badgeAttributes`, over the colours of the `badgeText` shorthand: `badgeColor`, else the title colour for a text and
     * red for a dot.
     */
    internal fun resolvedBadgeAttributes(): Map<String, Any?>? {
        val text = badgeText ?: return badgeAttributes
        val color = badgeColor ?: if (text.isEmpty()) BADGE_DOT_COLOR else textColor ?: BADGE_TEXT_BACKGROUND
        return mapOf<String, Any?>(CYLBadgeAttributeKey.COLOR to color) + badgeAttributes.orEmpty()
    }

    companion object {
        /** `+tagWithTitle:`. */
        @JvmStatic
        fun tagWithTitle(title: String) = CYLTag(title)

        /** The colour of a `badgeText` dot: system red (iOS `.systemRed`). */
        private val BADGE_DOT_COLOR = Color.rgb(255, 59, 48)

        /** The colour of a `badgeText` text with no badge or title colour: system blue. */
        private val BADGE_TEXT_BACKGROUND = Color.rgb(0, 122, 255)
    }
}

/**
 * `-[UIImage imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal]` for tags: `drawable` drawn in its own colors.
 * A tag tints its icon with `iconColor` (as iOS tints template images such as SF Symbols); an image wrapped in this
 * class keeps its colors, as a non-template image does on iOS (a colored badge, a localized "hot" picture).
 */
class CYLOriginalImageDrawable(val image: Drawable) : android.graphics.drawable.InsetDrawable(image, 0)

/**
 * `imageWithRenderingMode(.alwaysOriginal)`: this drawable, drawn in its own colors by tags (see
 * `CYLOriginalImageDrawable`).
 */
fun Drawable.cyl_imageWithRenderingModeAlwaysOriginal(): Drawable = this as? CYLOriginalImageDrawable ?: CYLOriginalImageDrawable(this)

/**
 * `CYLTagDataSource`: a one-section `CYLMenuDataSource` of `CYLTag`s, with a section title and the list's base style;
 * each tag's style is computed once and cached until it or the base style changes (`invalidateStyles()`).
 */
class CYLTagDataSource @JvmOverloads constructor(tags: List<CYLTag>? = null) : CYLMenuDataSource {

    private var mutableTags: MutableList<CYLTag> = ArrayList(tags.orEmpty())
    private val styles = IdentityHashMap<CYLTag, CYLMenuStyle>()
    private var _baseStyle: CYLMenuStyle? = null

    /** The tags, a copy; setting it replaces them and clears the cached styles. */
    var tags: List<CYLTag>
        get() = ArrayList(mutableTags)
        set(value) {
            mutableTags = ArrayList(value)
            invalidateStyles()
        }

    var sectionTitle: String? = null

    /** The list's style the tags change; the default style when null (null_resettable). */
    var baseStyle: CYLMenuStyle?
        get() = _baseStyle ?: CYLMenuStyle.defaultStyle()
        set(value) {
            _baseStyle = value?.copy()
            invalidateStyles()
        }

    fun addTag(tag: CYLTag) {
        mutableTags.add(tag)
    }

    fun addTags(tags: List<CYLTag>) {
        mutableTags.addAll(tags)
    }

    fun insertTag(tag: CYLTag, atIndex: Int) {
        mutableTags.add(atIndex.coerceIn(0, mutableTags.size), tag)
    }

    fun removeTagAtIndex(index: Int) {
        if (index in mutableTags.indices) {
            styles.remove(mutableTags[index])
            mutableTags.removeAt(index)
        }
    }

    fun removeAllTags() {
        mutableTags.clear()
        invalidateStyles()
    }

    fun moveTagAtIndex(fromIndex: Int, toIndex: Int) {
        if (fromIndex !in mutableTags.indices || toIndex !in mutableTags.indices || fromIndex == toIndex) return
        val tag = mutableTags.removeAt(fromIndex)
        mutableTags.add(toIndex, tag)
    }

    fun invalidateStyles() {
        styles.clear()
    }

    private fun tagAt(indexPath: CYLIndexPath): CYLTag? =
        if (indexPath.section == 0 && indexPath.item in mutableTags.indices) mutableTags[indexPath.item] else null

    override fun numberOfSectionsInMenu(): Int = 1

    override fun menuNumberOfItemsInSection(section: Int): Int = if (section == 0) mutableTags.size else 0

    override fun menuTitleForSection(section: Int): String = sectionTitle.orEmpty()

    override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath): String = tagAt(indexPath)?.title.orEmpty()

    override fun menuSubtitleForItemAtIndexPath(indexPath: CYLIndexPath): String? = tagAt(indexPath)?.subtitle

    override fun menuBadgeValueForItemAtIndexPath(indexPath: CYLIndexPath): String? =
        tagAt(indexPath)?.let { it.badgeValue ?: it.badgeText }

    override fun menuBadgeAttributesForItemAtIndexPath(indexPath: CYLIndexPath): Map<String, Any?>? =
        tagAt(indexPath)?.resolvedBadgeAttributes()

    override fun menuBadgeAccessibilityLabelForItemAtIndexPath(indexPath: CYLIndexPath): String? {
        val tag = tagAt(indexPath) ?: return null
        tag.badgeAccessibilityLabel?.takeIf { it.isNotEmpty() }?.let { return it }
        // A badge given as `badgeText` alone is read as its text; a dot keeps CYLBadge's description.
        return if (tag.badgeValue == null) tag.badgeText?.takeIf { it.isNotEmpty() } else null
    }

    override fun menuKeepsImageSizeForItemAtIndexPath(indexPath: CYLIndexPath): Boolean = tagAt(indexPath)?.keepsImageSize ?: false

    override fun menuImageForItemAtIndexPath(indexPath: CYLIndexPath): Drawable? = tagAt(indexPath)?.image

    override fun menuSelectedImageForItemAtIndexPath(indexPath: CYLIndexPath): Drawable? = tagAt(indexPath)?.selectedImage

    override fun menuAnimationURLForItemAtIndexPath(indexPath: CYLIndexPath): Uri? = tagAt(indexPath)?.animationURL

    override fun menuItemIsEnabledAtIndexPath(indexPath: CYLIndexPath): Boolean = tagAt(indexPath)?.isEnabled ?: true

    override fun menuItemIsDeletableAtIndexPath(indexPath: CYLIndexPath): Boolean = tagAt(indexPath)?.isDeletable ?: false
    override fun decidesDeletableItems(): Boolean = true

    override fun menuRemoveItemAtIndexPath(indexPath: CYLIndexPath) {
        if (tagAt(indexPath) != null) removeTagAtIndex(indexPath.item)
    }

    override fun menuMoveItemAtIndexPath(sourceIndexPath: CYLIndexPath, toIndexPath: CYLIndexPath) {
        if (sourceIndexPath.section == 0 && toIndexPath.section == 0) moveTagAtIndex(sourceIndexPath.item, toIndexPath.item)
    }

    override fun supportsMovingItems(): Boolean = true

    override fun menuStyleForItemAtIndexPath(indexPath: CYLIndexPath): CYLMenuStyle? {
        val tag = tagAt(indexPath) ?: return null
        if (!tag.hasCustomStyle) return null
        return styles.getOrPut(tag) { tag.styleWithBaseStyle(baseStyle) }
    }
}
