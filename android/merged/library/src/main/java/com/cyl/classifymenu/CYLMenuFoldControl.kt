package com.cyl.classifymenu

import android.graphics.drawable.Drawable

/** `CYLMenuFoldControlPosition`: where a section's fold control sits. */
enum class CYLMenuFoldControlPosition {
    NONE,
    FOOTER,
    HEADER_TRAILING,
    HEADER_LEADING,
    TAIL,
}

/**
 * `CYLMenuFoldControlContent`: what a fold control shows. The raw order matches iOS: IconAndTitle 0, Title 1, Icon 2,
 * TitleAndIcon 3 (title and icon ALWAYS: "More" + chevron folded, "Less" + the chevron turned 180 degrees expanded).
 */
enum class CYLMenuFoldControlContent {
    CYLMenuFoldControlContentIconAndTitle,
    CYLMenuFoldControlContentTitle,
    CYLMenuFoldControlContentIcon,
    CYLMenuFoldControlContentTitleAndIcon,
}

/**
 * `CYLMenuFoldControl`: the control that expands or collapses a folded section: its position, content, titles, image
 * (a chevron by default, turned when expanded), color and font. `copy()` is NSCopying; equal controls compare equal.
 */
class CYLMenuFoldControl {

    var position: CYLMenuFoldControlPosition = CYLMenuFoldControlPosition.NONE
    /** The chevron icon only, on every platform: the title ("More") is opt-in (`iconAndTitle`), as the header presets do. */
    var content: CYLMenuFoldControlContent = CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon
    private var _title: String? = null
    private var _collapseTitle: String? = null
    private var _image: Drawable? = null
    private val defaultImage: Drawable by lazy { CYLMenuImage("cyl_fold_chevron") ?: CYLMenuIconDrawable(CYLMenuIconDrawable.Kind.CHEVRON_DOWN) }

    /** null_resettable: "Expand" (localized) by default. */
    var title: String?
        get() = _title ?: CYLMenuLocalizedString("CYLMenuExpand", "Expand a section")
        set(value) { _title = value }

    /** null_resettable: "Collapse" (localized) by default. */
    var collapseTitle: String?
        get() = _collapseTitle ?: CYLMenuLocalizedString("CYLMenuCollapse", "Collapse a section")
        set(value) { _collapseTitle = value }

    /** null_resettable: a chevron by default. */
    var image: Drawable?
        get() = _image ?: defaultImage
        set(value) { _image = value }

    /** Whether `image` is the default chevron. */
    val usesDefaultImage: Boolean get() = _image == null

    var color: Int? = null
    var font: CYLFont? = null
    var rotatesImageWhenExpanded: Boolean = true
    /**
     * The least width of the inline (tail) control, dp. The control is as wide as its row is high (round) or this value
     * when larger, so 0 means round; a titled control is also at least its content; no tag is narrower. Unverified.
     */
    var minimumWidth: Float = 0f

    /**
     * Whether the control is size-capped (its font stops at [CYL_FOLD_CONTROL_MAX_FONT_SCALE], its width at
     * [CYLTagFoldButton.MAXIMUM_HEADER_WIDTH_FRACTION] of the header): the header controls and `TitleAndIcon`.
     */
    val isSizeCapped: Boolean
        get() = position == CYLMenuFoldControlPosition.HEADER_TRAILING || position == CYLMenuFoldControlPosition.HEADER_LEADING ||
            content == CYLMenuFoldControlContent.CYLMenuFoldControlContentTitleAndIcon

    fun showsImageWhenExpanded(expanded: Boolean): Boolean = when (content) {
        CYLMenuFoldControlContent.CYLMenuFoldControlContentTitle -> false
        CYLMenuFoldControlContent.CYLMenuFoldControlContentIconAndTitle,
        CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon,
        // Always shown; turned when expanded (`rotatesImageWhenExpanded`).
        CYLMenuFoldControlContent.CYLMenuFoldControlContentTitleAndIcon -> true
    }

    fun showsTitleWhenExpanded(expanded: Boolean): Boolean = when (content) {
        CYLMenuFoldControlContent.CYLMenuFoldControlContentIconAndTitle -> !expanded
        CYLMenuFoldControlContent.CYLMenuFoldControlContentTitle,
        CYLMenuFoldControlContent.CYLMenuFoldControlContentTitleAndIcon -> true
        CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon -> false
    }

    fun titleWhenExpanded(expanded: Boolean): String? {
        if (!showsTitleWhenExpanded(expanded)) return null
        return if (expanded) collapseTitle else title
    }

    /** NSCopying. */
    fun copy(): CYLMenuFoldControl = CYLMenuFoldControl().also {
        it.position = position
        it.content = content
        it._title = _title
        it._collapseTitle = _collapseTitle
        it._image = _image
        it.color = color
        it.font = font
        it.rotatesImageWhenExpanded = rotatesImageWhenExpanded
        it.minimumWidth = minimumWidth
    }

    override fun equals(other: Any?): Boolean = other is CYLMenuFoldControl && other.position == position &&
        other.content == content && other.title == title && other.collapseTitle == collapseTitle && other._image === _image &&
        other.color == color && other.font == font && other.rotatesImageWhenExpanded == rotatesImageWhenExpanded &&
        other.minimumWidth == minimumWidth

    override fun hashCode(): Int = position.ordinal * 31 + content.ordinal

    companion object {
        /** `+foldControlWithPosition:content:`. */
        @JvmStatic
        fun foldControlWithPosition(position: CYLMenuFoldControlPosition, content: CYLMenuFoldControlContent) =
            CYLMenuFoldControl().also {
                it.position = position
                it.content = content
            }

        /** `+noFoldControl`: no control, the section shows every item. */
        @JvmStatic
        fun noFoldControl() = foldControlWithPosition(CYLMenuFoldControlPosition.NONE, CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon)
    }
}
