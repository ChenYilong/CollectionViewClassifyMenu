package com.cyl.classifymenu

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.util.AttributeSet
import android.view.GestureDetector
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import com.cyl.animateditem.CYLAnimatedItemBackgroundStyle
import com.cyl.animateditem.CYLAnimatedItemView
import android.view.accessibility.AccessibilityEvent
import android.widget.ImageButton
import android.widget.ImageView
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.view.ViewCompat
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** `CYLMenuSelectionMode`. */
enum class CYLMenuSelectionMode { CYLMenuSelectionModeNone, CYLMenuSelectionModeSingle, CYLMenuSelectionModeMultiple }

/** `CYLMenuTitlePosition`: where the list's title sits. */
enum class CYLMenuTitlePosition { CYLMenuTitlePositionTopLeading, CYLMenuTitlePositionTopCenter }

/** `CYLMenuFoldStyle`: the older form of `CYLMenuFoldControl`, and truncation (AndroidTagView's max lines). */
enum class CYLMenuFoldStyle { CYLMenuFoldStyleNone, CYLMenuFoldStyleHeaderButton, CYLMenuFoldStyleFooterChevron, CYLMenuFoldStyleTruncate }

private const val MORE_BUTTON_SIZE = 44f
private const val FOOTER_HEIGHT = 28f
private const val HEADER_ICON_SIZE = 16f

/**
 * The one spacing between every two adjacent views of a header (indicator bar, icon, title, accessory, fold control, clear
 * button), dp. `HeaderView.onLayout` and the title room ([headerRoom]) both use it. The More button (HEADER_MORE_GAP) and a
 * leading fold control (HEADER_LEADING_FOLD_GAP) keep their own smaller gap, so the default geometry stays as it was.
 */
private const val HEADER_ITEM_SPACING = 8f

/** The overhang of a header's fold control beyond the header's edge in the plain style (its glyph padding), dp. */
private const val HEADER_FOLD_OVERHANG = 6f

/** The most of the header's inner width the fold control takes when it is the only extra view (the title shrinks in the rest). */
private const val HEADER_FOLD_ALONE_MAX_FRACTION = CYLTagFoldButton.MAXIMUM_HEADER_WIDTH_FRACTION

/** The most of the header's inner width the fold control takes when a More button, a clear button or an accessory is shown too. */
private const val HEADER_FOLD_SHARED_MAX_FRACTION = 0.3f

/** The most of the header's inner width an accessory view takes. */
private const val HEADER_ACCESSORY_MAX_FRACTION = 0.3f

/** The floor of a header title's room, dp: the room is at least one em of the header font, and never below this. */
private const val HEADER_TITLE_MIN_WIDTH = 1f

/** The gap after a header's More button (its 44 dp box has transparent padding, so this is smaller than the spacing), dp. */
private const val HEADER_MORE_GAP = 4f

/** The gap between a leading fold control and the title (the control's glyph padding is on its outer side), dp. */
private const val HEADER_LEADING_FOLD_GAP = 4f

/** The measured width of an item that is not displayed (`isEmptyItemAt`): no real width has this value. */
private const val CYLHiddenItemWidth = Float.NEGATIVE_INFINITY

/**
 * The widths of a header's views at one list width, all in dp. `titleWidth` is the one number the height (wrapping) and the
 * render (the title's frame) share.
 */
private class HeaderRoom(val inner: Float, val titleWidth: Float, val foldWidth: Float, val accessoryWidth: Float, val clearLine: Float)

/** The title's top and bottom padding in a header: a header is at least a title line plus this, dp. */
private const val HEADER_TITLE_VERTICAL_PADDING = 12f

private const val TITLE_VERTICAL_INSET = 10f

/**
 * `CYLTagListView`: a list of tags in sections (a `CYLMenuDataSource`) or of `CYLTag`s (`addTag…`, android-tagview's
 * TagView and AndroidTagView's TagContainerLayout): flowing rows, section headers with an icon, an accessory view and a
 * More button, folding (a fold control in the header, the footer or inline, or truncation), single / multiple /
 * exclusive selection, deletion, long press and reordering, a title, and the content height for its container.
 * Lengths are dp.
 */
@SuppressLint("ClickableViewAccessibility")
open class CYLTagListView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : ViewGroup(context, attrs), CYLTagLongPressHost, CYLTagAnimationContentModeProviding {

    /**
     * The scale type of this list's animated icons: by default the injected `style.animationContentMode`, else the activity's
     * `CYLTabBarController.tabBarItemAnimationViewContentMode()`, else `FIT_CENTER`. Override it to choose the mode
     * (iOS `-tagItemAnimationViewContentMode`).
     */
    override fun tagItemAnimationViewContentMode(): android.widget.ImageView.ScaleType =
        CYLTagAnimationContentMode.defaultMode(style?.animationContentMode, this)

    /** This list as the content mode's host of the tags it binds (one reference for all of them). */
    private val contentModeHost = java.lang.ref.WeakReference<CYLTagAnimationContentModeProviding>(this)

    private val density: Float get() = resources.displayMetrics.density
    private fun px(dp: Float): Int = (dp * density).roundToInt()
    private val container = GradientDrawable()

    private val scrollView = object : ScrollView(context) {
        override fun onInterceptTouchEvent(ev: MotionEvent): Boolean = scrollEnabledFlag && !reordering && super.onInterceptTouchEvent(ev)
        override fun onTouchEvent(ev: MotionEvent): Boolean = if (scrollEnabledFlag && !reordering) super.onTouchEvent(ev) else false
        // Issue #9 (view reuse): the cells follow the scroll at once (the window's scroll listener runs only before a draw).
        override fun onScrollChanged(l: Int, t: Int, oldl: Int, oldt: Int) {
            super.onScrollChanged(l, t, oldl, oldt)
            content.updateWindow()
        }
    }.apply {
        isVerticalScrollBarEnabled = true
        overScrollMode = OVER_SCROLL_NEVER
        isFillViewport = true
    }
    private val content = ContentView(context)
    private var scrollEnabledFlag = true
    private lateinit var scrollPause: CYLTagScrollPause

    init {
        // [EN] Issue #9: the tags' animated icons pause while the user scrolls this list (CYLTagScrollPause). [CN] Issue #9：用户滚动本列表时暂停标签的动效图标。
        scrollPause = CYLTagScrollPause.install(scrollView)
    }

    /** The title of the list (`titleView`), hidden when there is neither title nor title image. */
    val titleView: CYLTagButton = CYLTagButton(context).apply {
        isClickable = false
        isFocusable = false
        visibility = GONE
        cyl_accessibilityIdentifier = CYLTagListTitleAccessibilityIdentifier
        ViewCompat.setAccessibilityHeading(this, true)
    }

    /** The label of `titleView`. */
    val titleLabel: TextView get() = titleView.titleLabel

    /**
     * `backdropSource` (Android only): the view the Liquid Glass of this list's tags, fold controls and section boards blurs and
     * refracts. null (the default) keeps the library's choice, the root of the window's views, which CONTAINS the list: the
     * glass then cannot sample it and draws only its tint and rim.
     *
     * The one rule: the source must be a view BEHIND the list and NOT an ancestor of it, a sibling plate (for example the
     * gradient view under the list in the same parent). The core does not check or guess: an ancestor is passed through
     * unchanged and the glass then draws tint + rim, as with null. Below Android 12 (API 31) nothing is sampled and the
     * frosted tint + rim fallback shows; refraction needs API 33+ (blur only on API 31 and 32).
     *
     * One parameter for the whole list: it is forwarded to every glass host the list makes, now and when it rebuilds (every
     * `CYLTagButton`, the inline and header/footer fold controls, the list title and the section boards), and the setter
     * applies it to the views already shown, so no `reloadMenuData` is needed. Tag buttons made outside the list are not
     * affected. iOS, HarmonyOS and the mini program sample what is behind them by themselves and have no such property.
     * See docs/tag-section-style.md "Android backdropSource".
     */
    var backdropSource: View? = null
        set(value) {
            if (field === value) return
            field = value
            titleView.itemGlassBackdropSource = value
            content.applyBackdropSource()
            updateGlassResampling()
        }

    /**
     * The glass samples its source only when it draws, and a moved view keeps its cached display list: while the list is moved
     * by an ancestor (a ListView header, a ScrollView, an animation) or scrolls its own content, the glass would keep the colors
     * of where it was. While `backdropSource` is set and the list is attached, a pre-draw listener compares the list's place in
     * the window and its scroll offsets with the last frame and invalidates every glass host when they changed.
     */
    private val windowPosition = IntArray(WINDOW_POSITION_SIZE)
    private val glassPlace = IntArray(GLASS_PLACE_SIZE)
    private val lastGlassPlace = IntArray(GLASS_PLACE_SIZE) { Int.MIN_VALUE }
    private var glassResamplingOn = false
    private val glassResampleListener = android.view.ViewTreeObserver.OnPreDrawListener {
        resampleGlassWhenMoved()
        true
    }

    private fun updateGlassResampling() {
        val wanted = backdropSource != null && isAttachedToWindow
        if (wanted == glassResamplingOn) return
        glassResamplingOn = wanted
        if (wanted) {
            lastGlassPlace.fill(Int.MIN_VALUE)
            viewTreeObserver.addOnPreDrawListener(glassResampleListener)
        } else {
            viewTreeObserver.removeOnPreDrawListener(glassResampleListener)
        }
    }

    private fun resampleGlassWhenMoved() {
        getLocationInWindow(windowPosition)
        glassPlace[PLACE_X] = windowPosition[0]
        glassPlace[PLACE_Y] = windowPosition[1]
        glassPlace[PLACE_SCROLL_X] = scrollView.scrollX
        glassPlace[PLACE_SCROLL_Y] = scrollView.scrollY
        if (glassPlace.contentEquals(lastGlassPlace)) return
        glassPlace.copyInto(lastGlassPlace)
        titleView.itemLiquidGlassView?.invalidate()
        content.invalidateGlassHosts()
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        viewTreeObserver.addOnScrollChangedListener(calloutScrollListener)
        updateGlassResampling()
    }

    private var titles: List<List<String>> = emptyList()
    private var itemWidths: List<List<Float>> = emptyList()
    private var itemHeights: List<List<Float>> = emptyList()
    /** Each item's own height (before `maxItemHeight` and the row alignment), for `displayedLayout`. */
    private var ownHeights: List<List<Float>> = emptyList()
    private var rows: List<List<Int>> = emptyList()
    private var selection = LinkedHashSet<CYLIndexPath>()
    private val expandedSections = HashSet<Int>()
    private var measuredContentWidth = -1f
    private val themeStyles = HashMap<CYLIndexPath, Pair<CYLMenuStyle, CYLMenuStyle>>()
    private val ownImageSizeStyles = java.util.WeakHashMap<CYLMenuStyle, CYLMenuStyle>()
    private var createItemStyle: CYLMenuStyle? = null
    private var createItemBaseStyle: CYLMenuStyle? = null
    private var _tagDataSource: CYLTagDataSource? = null

    init {
        background = container
        clipToOutline = false
        scrollView.addView(content)
        addView(scrollView)
        addView(titleView)
        applyStyleColors()
    }

    /**
     * A scroll hides the callout. Added while the list is attached and removed when it leaves (issue #9): added once in the
     * constructor, it went into the window's tree observer for good and kept every list made on that screen alive, with its
     * cells and animations (the many-animations example: +674 views per reload).
     */
    private val calloutScrollListener = android.view.ViewTreeObserver.OnScrollChangedListener { dismissCallout() }

    override fun onDetachedFromWindow() {
        dismissCallout()
        viewTreeObserver.removeOnScrollChangedListener(calloutScrollListener)
        // isAttachedToWindow is already false here, so this removes the listener.
        updateGlassResampling()
        super.onDetachedFromWindow()
    }

    // MARK: Initializers (iOS)

    /** `-initWithFoldControl:title:titleImage:titlePosition:`. */
    constructor(context: Context, foldControl: CYLMenuFoldControl?, title: String?, titleImage: Drawable?, titlePosition: CYLMenuTitlePosition) : this(context) {
        this.foldControl = foldControl
        this.titlePosition = titlePosition
        this.titleImage = titleImage
        this.title = title
    }

    /** `-initWithFoldControl:title:titlePosition:`. */
    constructor(context: Context, foldControl: CYLMenuFoldControl?, title: String?, titlePosition: CYLMenuTitlePosition) :
        this(context, foldControl, title, null, titlePosition)

    /** `-initWithFoldControl:`. */
    constructor(context: Context, foldControl: CYLMenuFoldControl?) :
        this(context, foldControl, null, null, CYLMenuTitlePosition.CYLMenuTitlePositionTopLeading)

    companion object {
        /** The slots of the place the glass last drew at: x and y in the window, then the scroll offsets of the content. */
        private const val PLACE_X = 0
        private const val PLACE_Y = 1
        private const val PLACE_SCROLL_X = 2
        private const val PLACE_SCROLL_Y = 3
        private const val GLASS_PLACE_SIZE = 4
        private const val WINDOW_POSITION_SIZE = 2

        /** `+tagListViewWithFoldPosition:content:`. */
        @JvmStatic
        fun tagListViewWithFoldPosition(context: Context, position: CYLMenuFoldControlPosition, content: CYLMenuFoldControlContent) =
            CYLTagListView(context, CYLMenuFoldControl.foldControlWithPosition(position, content))

        /**
         * `+defaultTitleStyle`: a 17 sp headline in the label color, no box. A style has no context, so this is the label color
         * of light mode (black); the default title of a list follows light and dark mode (see [titleStyle]).
         */
        @JvmStatic
        fun defaultTitleStyle(): CYLMenuStyle = titleStyleWithLabel(android.graphics.Color.BLACK)

        /** The default title style with `label` as its text and icon color. */
        private fun titleStyleWithLabel(label: Int): CYLMenuStyle {
            val style = CYLMenuStyle.defaultStyle().also { it.sectionStyle = CYLSectionStyle.CYLSectionStylePlain }
            val font = CYLFont.boldSystemFont(17f)
            for (state in listOf(CYLControlState.NORMAL, CYLControlState.SELECTED, CYLControlState.DISABLED)) {
                val appearance = style.appearanceForState(state)
                appearance.backgroundColor = CYLColor.CLEAR
                appearance.borderWidth = 0f
                appearance.borderColor = null
                appearance.margin = 0f
                appearance.font = font
                appearance.textColor = label
                style.setIconColor(label, state)
            }
            style.imageSize = CYLSize(18f, 18f)
            style.imageTitleSpacing = 6f
            style.layoutCentered = true
            style.adjustsFontForContentSizeCategory = true
            style.itemHeight = 24f
            return style
        }
    }

    // MARK: Properties

    var menuDataSource: CYLMenuDataSource? = null
        set(value) {
            field = value
        }

    var menuDelegate: CYLMenuDelegate? = null

    /** The list's style (a copy); null resets it (null_resettable). */
    var style: CYLMenuStyle? = CYLMenuStyle.defaultStyle()
        get() = field ?: CYLMenuStyle.defaultStyle()
        set(value) {
            field = (value ?: CYLMenuStyle.defaultStyle()).copy()
            _tagDataSource?.baseStyle = field
            applyStyleColors()
            invalidateMeasurements()
        }
    private val listStyle: CYLMenuStyle get() = style!!

    var selectionMode: CYLMenuSelectionMode = CYLMenuSelectionMode.CYLMenuSelectionModeSingle
        set(value) {
            field = value
            if (value == CYLMenuSelectionMode.CYLMenuSelectionModeNone) {
                selection.clear()
            } else if (value == CYLMenuSelectionMode.CYLMenuSelectionModeSingle) {
                val seen = HashSet<Int>()
                for (indexPath in selectedIndexPaths) {
                    if (!seen.add(indexPath.section)) selection.remove(indexPath)
                }
            }
            refreshVisibleCells()
        }

    var allowsEmptySelection: Boolean = true

    var showsSectionHeaders: Boolean = true
        set(value) {
            field = value
            reloadLayout()
        }

    private var _foldControl: CYLMenuFoldControl = CYLMenuFoldControl.noFoldControl()
    private var _foldStyle: CYLMenuFoldStyle = CYLMenuFoldStyle.CYLMenuFoldStyleNone

    /** The fold control (a copy); null resets it to no control (null_resettable). */
    var foldControl: CYLMenuFoldControl?
        get() = _foldControl
        set(value) {
            _foldControl = (value ?: CYLMenuFoldControl.noFoldControl()).copy()
            _foldStyle = when (_foldControl.position) {
                CYLMenuFoldControlPosition.FOOTER -> CYLMenuFoldStyle.CYLMenuFoldStyleFooterChevron
                CYLMenuFoldControlPosition.HEADER_TRAILING,
                CYLMenuFoldControlPosition.HEADER_LEADING -> CYLMenuFoldStyle.CYLMenuFoldStyleHeaderButton
                CYLMenuFoldControlPosition.NONE ->
                    if (_foldStyle == CYLMenuFoldStyle.CYLMenuFoldStyleTruncate) _foldStyle else CYLMenuFoldStyle.CYLMenuFoldStyleNone
                CYLMenuFoldControlPosition.TAIL -> CYLMenuFoldStyle.CYLMenuFoldStyleNone
            }
            reloadLayout()
        }

    var foldStyle: CYLMenuFoldStyle
        get() = _foldStyle
        set(value) {
            _foldStyle = value
            _foldControl = when (value) {
                CYLMenuFoldStyle.CYLMenuFoldStyleHeaderButton -> CYLMenuFoldControl.foldControlWithPosition(
                    CYLMenuFoldControlPosition.HEADER_TRAILING, CYLMenuFoldControlContent.CYLMenuFoldControlContentTitle)
                CYLMenuFoldStyle.CYLMenuFoldStyleFooterChevron -> CYLMenuFoldControl.foldControlWithPosition(
                    CYLMenuFoldControlPosition.FOOTER, CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon)
                else -> CYLMenuFoldControl.noFoldControl()
            }
            reloadLayout()
        }

    var title: String? = null
        set(value) {
            field = value
            titleView.title = value
            titleDidChange()
        }

    var titleImage: Drawable? = null
        set(value) {
            field = value
            titleView.image = value
            titleDidChange()
        }

    var titlePosition: CYLMenuTitlePosition = CYLMenuTitlePosition.CYLMenuTitlePositionTopLeading
        set(value) {
            field = value
            requestLayout()
        }

    /** Whether the title style is the default one (never set, or reset with null): only then it follows light and dark mode. */
    private var titleStyleIsDefault = true

    /**
     * The default title style of this list: `defaultTitleStyle()` in the label color of the mode (iOS `UIColor.label`): black, and
     * the list's primary tint in night mode. It was black in both modes, which cannot be seen on a dark list (the title has no box,
     * so the contrast rule has nothing to lift it against). A `titleStyle` dictionary of a configuration is applied over it.
     */
    internal fun modeTitleStyle(): CYLMenuStyle =
        titleStyleWithLabel(if (CYLSystemColors.isNight(context)) CYLSystemColors.primary(context) else android.graphics.Color.BLACK)

    /**
     * The title's style (a copy); null resets it to the default (null_resettable): `defaultTitleStyle()`, in the label color of
     * the mode (white in night mode). A style the app sets is kept as it is in both modes.
     */
    var titleStyle: CYLMenuStyle? = modeTitleStyle()
        get() = field ?: defaultTitleStyle()
        set(value) {
            titleStyleIsDefault = value == null
            field = (value ?: modeTitleStyle()).copy()
            titleView.style = field
            titleDidChange()
        }

    init {
        titleView.style = titleStyle
    }

    /** Rows a folded section shows (1 by default). */
    var defaultVisibleRows: Int = 1
        set(value) {
            field = value
            reloadLayout()
        }

    /** Whether the list scrolls (off inside another scrolling container: it then reports its height). */
    var isScrollEnabled: Boolean
        get() = scrollEnabledFlag
        set(value) {
            scrollEnabledFlag = value
            if (!value) scrollView.scrollTo(0, 0)
            applyBottomOverlayInset()
        }

    /**
     * How much of the list's bottom edge its host covers with something the list does not know about, for example a tab
     * bar drawn by Flutter over it, in dp from the view's bottom edge, the navigation bar included. The list still draws
     * and scrolls under it, and its last row can be scrolled above it. Nothing is added while [isScrollEnabled] is false,
     * and [contentHeight] does not include it. 0 by default. iOS: `bottomOverlayInset`.
     */
    var bottomOverlayInset: Float = 0f
        set(value) {
            field = value
            applyBottomOverlayInset()
        }

    private fun applyBottomOverlayInset() {
        val bottom = if (scrollEnabledFlag) max(0, px(bottomOverlayInset)) else 0
        scrollView.clipToPadding = false
        if (scrollView.paddingBottom != bottom) scrollView.setPadding(0, 0, 0, bottom)
    }

    /** The height of all sections and the title for the current width, dp. */
    var contentHeight: Float = 0f
        private set

    /** The list background as drawn: the style's, or the grouped background under `insetGrouped`, in the current mode. */
    internal var backgroundColorInUse: Int = 0
        private set

    private fun applyStyleColors() {
        backgroundColorInUse = listStyle.resolvedBackgroundColor(context)
        container.setColor(backgroundColorInUse)
        content.layout.rowAlignment = listStyle.rowAlignment.ordinal
        themeStyles.clear()
        ownImageSizeStyles.clear()
        content.invalidate()
    }

    private fun hasTitle(): Boolean = !title.isNullOrEmpty() || titleImage != null

    /** Whether the section frames in use were computed with the title as the first board's header ([titleIsBoardHeader]). */
    private var laidOutTitleIsBoardHeader = false

    private fun titleDidChange() {
        titleView.visibility = if (hasTitle()) VISIBLE else GONE
        val label = if (!title.isNullOrEmpty()) title else null
        titleView.contentDescription = label
        titleView.importantForAccessibility = if (label.isNullOrEmpty()) IMPORTANT_FOR_ACCESSIBILITY_NO else IMPORTANT_FOR_ACCESSIBILITY_YES
        if (titleIsBoardHeader() != laidOutTitleIsBoardHeader) {
            // The first board's place depends on it: the section frames are computed again.
            reloadLayout()
            return
        }
        requestLayout()
        updateContentHeight()
    }

    /** The height of the title's box: a tag of the title style. */
    private fun titleBoxHeight(): Float = ceil(CYLTagButton.heightForStyle(titleStyle!!))

    /**
     * Whether the list's title is the header of the board right below it: the title has text, the first section shows no header
     * of its own (`firstHeader`, its header height, is 0) and the header is sized to its text ([headerFitsItsText]: insetGrouped
     * with no header divider); a title style that stacks the icon and the text is left out (the text is not centred in the box
     * then). The board then follows the title's text as closely as it follows a section header's
     * ([titleBottomInset], [headerBoardOffset]). The one place that decides it.
     * See docs/tag-section-style.md "The list title is the header of the board below it".
     */
    private fun titleIsBoardHeader(firstHeader: Float = if (titles.isEmpty()) -1f else headerHeight(0)): Boolean =
        !title.isNullOrEmpty() && firstHeader == 0f && headerFitsItsText() && !titleStyle!!.imagePlacement.isVertical

    /**
     * The space between the title's box and the list: [TITLE_VERTICAL_INSET], or, when the title is the header of the first
     * board ([titleIsBoardHeader]), what leaves half of [CYLSectionStyleMetrics.HEADER_BOARD_TITLE_PADDING] below the title's
     * text, as below a header's text. The text is centred in the box, which is taller than its line, so the value can be
     * negative: the list then starts inside the box's empty lower part.
     */
    private fun titleBottomInset(): Float {
        if (!titleIsBoardHeader()) return TITLE_VERTICAL_INSET
        val line = ceil(CYLTagButton.fontLineHeight(titleStyle!!.titleFontForState(CYLControlState.NORMAL)))
        return CYLSectionStyleMetrics.HEADER_BOARD_TITLE_PADDING / 2 - (titleBoxHeight() - line) / 2
    }

    /** [titleIsBoardHeader] for the first section at the list width `width` dp; false when there is no section. */
    private fun firstSectionTitleIsBoardHeader(width: Float): Boolean = titles.isNotEmpty() && titleIsBoardHeader(headerHeight(0, width))

    private fun titleHeight(): Float = if (!hasTitle()) 0f else TITLE_VERTICAL_INSET + titleBoxHeight() + titleBottomInset()

    private fun titleFrame(width: Float): CYLRect {
        val inset = listStyle.sectionInsets.left
        val available = max(0f, width - 2 * inset)
        val contentWidth = min(available, ceil(CYLTagButton.widthForTitle(title, titleImage, titleStyle!!)))
        val rightToLeft = layoutDirection == LAYOUT_DIRECTION_RTL
        val x = if (titlePosition == CYLMenuTitlePosition.CYLMenuTitlePositionTopCenter) floor((width - contentWidth) / 2)
        else if (rightToLeft) width - inset - contentWidth else inset
        return CYLRect(x, TITLE_VERTICAL_INSET, contentWidth, titleBoxHeight())
    }

    // MARK: Editing

    /**
     * `isEditing`: whether the list is in editing mode (`setEditing`). While editing, the items of the editable sections
     * (`menuSectionAllowsEditing`, every section by default) show the delete indicator and can be dragged to reorder; a
     * tap no longer selects an item but still calls `menuDidSelectItemAtIndexPath`, so the host can open the item;
     * folded sections show every item; and `addItemView` appears below the last section. False by default.
     */
    var isEditing: Boolean = false
        private set

    /** `showsAddItemViewWhileEditing`: shows `addItemView` below the last section while editing. True by default. */
    var showsAddItemViewWhileEditing: Boolean = true
        set(value) {
            field = value
            if (isEditing) invalidateMeasurements()
        }

    /**
     * `addItemView`: the "add tag" control shown while editing, a text field and an Add button. A submitted name is
     * reported through `menuDidRequestNewItemWithName` with the index path after the last item of the first editable
     * section.
     */
    val addItemView: CYLTagListAddItemView by lazy {
        CYLTagListAddItemView(context).apply { submitHandler = { name -> requestNewItem(name) } }
    }

    /**
     * `cachePolicy`: where the list saves its editable sections after an edit (a drag, a delete or an added tag in
     * editing mode), so the order survives a relaunch: none (the default), a SQLite database, `SharedPreferences` or a
     * file. The host restores it when it builds its data (`cachedTitlesInSection`). Setting it makes `cache` the
     * built-in store of the policy and `cacheName`.
     */
    var cachePolicy: CYLTagListCachePolicy = CYLTagListCachePolicy.CYLTagListCachePolicyNone
        set(value) {
            field = value
            cache = CYLTagListStore.cacheWithPolicy(context, value, cacheName)
        }

    /** `cacheName`: separates the caches of different lists ("CYLTagListView" by default); set it before `cachePolicy`. */
    var cacheName: String = "CYLTagListView"
        set(value) {
            field = value
            cache = CYLTagListStore.cacheWithPolicy(context, cachePolicy, value)
        }

    /** `cache`: the store the list saves to, the built-in store of `cachePolicy` or one of yours; null: no cache. */
    var cache: CYLTagListCache? = null

    /** `remoteSource`: the server the sections are also kept on, for `loadSectionsWithKeys`; null: the cache only. */
    var remoteSource: CYLTagListRemoteSource? = null

    /**
     * `loadPolicy`: how `loadSectionsWithKeys` combines the cache and `remoteSource`; `CacheThenNetwork` (the cache at
     * once, then a refresh from the server) by default.
     */
    var loadPolicy: CYLTagListLoadPolicy = CYLTagListLoadPolicy.CYLTagListLoadPolicyCacheThenNetwork

    /**
     * `editingFinishHandler`: called when editing ends (`setEditing(false, …)`) with the edited sections by cache key,
     * after `menuDidFinishEditingWithTitles`: the place to upload them.
     */
    var editingFinishHandler: ((Map<String, List<String>>) -> Unit)? = null

    /**
     * `-editableSectionTitles`: the titles of every editable section by cache key (`cacheKeyForSection`), without
     * "+ New tag" items: what the list saves and what `menuDidFinishEditingWithTitles` reports.
     */
    fun editableSectionTitles(): Map<String, List<String>> {
        val source = menuDataSource ?: return emptyMap()
        val result = LinkedHashMap<String, List<String>>()
        for (section in 0 until source.numberOfSectionsInMenu()) {
            if (!sectionAllowsEditing(section)) continue
            result[cacheKeyForSection(section)] = (0 until source.menuNumberOfItemsInSection(section)).mapNotNull { item ->
                val indexPath = CYLIndexPath(item, section)
                if (source.menuItemTypeAtIndexPath(indexPath) == CYLMenuItemType.CYLMenuItemTypeCreate) null
                else source.menuTitleForItemAtIndexPath(indexPath)
            }
        }
        return result
    }

    /**
     * `-loadSectionsWithKeys:completion:`: reads the sections saved under `keys` from the cache and `remoteSource`, in
     * the order of `loadPolicy`, and calls `completion` on the main thread with the titles by key and where they come
     * from: once or twice (`CacheThenNetwork`: the cache at once, then the server). Downloaded sections are saved to
     * the cache first. Without a remote source it reads the cache only; nothing saved anywhere calls nothing.
     */
    fun loadSectionsWithKeys(keys: List<String>, completion: (Map<String, List<String>>, CYLTagListDataOrigin) -> Unit) {
        val cached = LinkedHashMap<String, List<String>>()
        for (key in keys) cache?.cachedTitlesForSection(key)?.let { cached[key] = it }
        val main = android.os.Handler(android.os.Looper.getMainLooper())
        fun fetch(done: (Boolean) -> Unit) {
            val remote = remoteSource ?: return done(false)
            remote.fetchSectionsWithKeys(keys) { sections, error ->
                main.post {
                    if (sections == null || error != null) {
                        done(false)
                        return@post
                    }
                    val downloaded = sections.filterKeys { it in keys }
                    for ((key, titles) in downloaded) cache?.saveTitles(titles, key)
                    completion(downloaded, CYLTagListDataOrigin.CYLTagListDataOriginNetwork)
                    done(true)
                }
            }
        }
        when (loadPolicy) {
            CYLTagListLoadPolicy.CYLTagListLoadPolicyCacheThenNetwork -> {
                if (cached.isNotEmpty()) completion(cached, CYLTagListDataOrigin.CYLTagListDataOriginCache)
                fetch { }
            }
            CYLTagListLoadPolicy.CYLTagListLoadPolicyCacheFirst ->
                if (cached.size == keys.size) completion(cached, CYLTagListDataOrigin.CYLTagListDataOriginCache)
                else fetch { ok -> if (!ok && cached.isNotEmpty()) completion(cached, CYLTagListDataOrigin.CYLTagListDataOriginCache) }
            CYLTagListLoadPolicy.CYLTagListLoadPolicyNetworkFirst ->
                fetch { ok -> if (!ok && cached.isNotEmpty()) completion(cached, CYLTagListDataOrigin.CYLTagListDataOriginCache) }
        }
    }

    /** `-cachedTitlesInSection:`: the titles saved for `section`, in order; null when nothing was saved or no cache. */
    fun cachedTitlesInSection(section: Int): List<String>? = cache?.cachedTitlesForSection(cacheKeyForSection(section))

    /** `-cacheKeyForSection:`: the data source's `menuCacheKeyForSection`, else the section's index. */
    fun cacheKeyForSection(section: Int): String = menuDataSource?.menuCacheKeyForSection(section) ?: section.toString()

    /** `-saveEditableSectionsToCache`: saves the current titles of every editable section to `cache` (after each edit). */
    fun saveEditableSectionsToCache() {
        val cache = cache ?: return
        if (cache.supportsItems()) {
            // With identifiers, so a renamed item stays the same item.
            for ((key, items) in editableSectionItems()) cache.saveItems(items, key)
            return
        }
        for ((key, titles) in editableSectionTitles()) cache.saveTitles(titles, key)
    }

    /**
     * `-setEditing:animated:`: enters or leaves editing mode; the delete indicators, reordering, the selection rules,
     * folding and `addItemView` change together; then `menuDidChangeEditing` is called. The list itself does not move
     * or open anything.
     */
    fun setEditing(editing: Boolean, animated: Boolean) {
        if (editing == isEditing) return
        isEditing = editing
        if (!editing) {
            addItemView.textField.clearFocus()
            (context.getSystemService(Context.INPUT_METHOD_SERVICE) as? android.view.inputmethod.InputMethodManager)
                ?.hideSoftInputFromWindow(addItemView.textField.windowToken, 0)
            renamingIndexPath = null
            addItemView.endRenaming()
            // The edited sections, for the host to upload (the cache already has them).
            val titles = editableSectionTitles()
            menuDelegate?.menuDidFinishEditingWithTitles(this, titles)
            menuDelegate?.menuDidFinishEditingWithItems(this, editableSectionItems())
            editingFinishHandler?.invoke(titles)
        }
        invalidateMeasurements()
        if (animated && isAttachedToWindow) {
            content.alpha = 0f
            content.animate().alpha(1f).setDuration(250).start()
        }
        menuDelegate?.menuDidChangeEditing(this, editing)
    }

    /** `-sectionAllowsEditing:`: the data source's `menuSectionAllowsEditing`, else true. */
    fun sectionAllowsEditing(section: Int): Boolean = menuDataSource?.menuSectionAllowsEditing(section) ?: true

    // MARK: Renaming (iOS 990cf115)

    /** `renamingIndexPath`: the item being renamed in editing mode (its rename indicator was tapped); null otherwise. */
    var renamingIndexPath: CYLIndexPath? = null
        private set

    /**
     * `renamesOnTitleTapWhileEditing`: in editing mode, a tap on a renamable item's title (outside its pencil and cross)
     * renames it too; a tap elsewhere still calls `menuDidSelectItemAtIndexPath`. True by default; it needs the data
     * source's `menuRenameItemAtIndexPath`.
     */
    var renamesOnTitleTapWhileEditing: Boolean = true
        set(value) {
            field = value
            refreshVisibleCells()
        }

    /**
     * `renameRequestHandler`: your own editor for renaming: when set, a pencil or title tap calls it with the item and its
     * title instead of filling `addItemView`; finish with `finishRenamingToTitle` or `cancelRenaming`. null (the
     * default): `addItemView` is the rename field.
     */
    var renameRequestHandler: ((CYLIndexPath, String) -> Unit)? = null

    /**
     * `clearButtonHandler`: called with the section when its header's clear button (`menuShowsClearButtonForSection`)
     * is tapped, after `menuDidTapClearButtonInSection`.
     */
    var clearButtonHandler: ((Int) -> Unit)? = null

    /**
     * `-editableSectionItems`: the items (identifier from `menuIdentifierForItemAtIndexPath`, else the title; and title)
     * of every editable section, by cache key, without "+ New tag" items.
     */
    fun editableSectionItems(): Map<String, List<CYLTagListCacheItem>> {
        val source = menuDataSource ?: return emptyMap()
        val result = LinkedHashMap<String, List<CYLTagListCacheItem>>()
        for (section in 0 until source.numberOfSectionsInMenu()) {
            if (!sectionAllowsEditing(section)) continue
            result[cacheKeyForSection(section)] = (0 until source.menuNumberOfItemsInSection(section)).mapNotNull { item ->
                val indexPath = CYLIndexPath(item, section)
                if (source.menuItemTypeAtIndexPath(indexPath) == CYLMenuItemType.CYLMenuItemTypeCreate) return@mapNotNull null
                val title = source.menuTitleForItemAtIndexPath(indexPath)
                CYLTagListCacheItem(source.menuIdentifierForItemAtIndexPath(indexPath) ?: title, title)
            }
        }
        return result
    }

    /** Whether the item can be renamed now: editing, an editable section, deletable, and a data source that renames. */
    private fun isRenamableAt(indexPath: CYLIndexPath): Boolean =
        isEditing && sectionAllowsEditing(indexPath.section) && itemTypeAt(indexPath) != CYLMenuItemType.CYLMenuItemTypeCreate &&
            isDeletableAt(indexPath) && menuDataSource?.supportsRenamingItems() == true

    /**
     * `-beginRenamingItemAtIndexPath:`: starts renaming (the rename indicator does this): `addItemView` shows the title
     * with the keyboard up; its submit renames the item through the data source's `menuRenameItemAtIndexPath`.
     */
    fun beginRenamingItemAtIndexPath(indexPath: CYLIndexPath) {
        if (!isValid(indexPath) || !isRenamableAt(indexPath)) return
        renamingIndexPath = indexPath
        val title = menuDataSource?.menuTitleForItemAtIndexPath(indexPath).orEmpty()
        renameRequestHandler?.let {
            // The host's editor takes it.
            it(indexPath, title)
            return
        }
        invalidateMeasurements()
        addItemView.beginRenamingWithTitle(title)
        // The field is below the last section: bring it into view.
        post { scrollView.smoothScrollTo(0, max(0, addItemView.bottom - scrollView.height + scrollView.paddingBottom)) }
    }

    /** `-cancelRenaming`: ends renaming without a change. */
    fun cancelRenaming() {
        if (renamingIndexPath == null) return
        renamingIndexPath = null
        addItemView.endRenaming()
        invalidateMeasurements()
    }

    /**
     * `-submitNewItemNamed:`: adds an item named `name` from your own editor, as `addItemView`'s submit does: reported
     * through `menuDidRequestNewItemWithName` at the end of the first editable section, then the cache is saved.
     */
    fun submitNewItemNamed(name: String) {
        val trimmed = name.trim()
        if (trimmed.isEmpty()) return
        cancelRenaming()
        requestNewItem(trimmed)
    }

    /**
     * `-finishRenamingToTitle:`: renames the item being renamed to `title` (trimmed; an empty or unchanged one only ends
     * renaming): the data source renames it, the list reloads, saves its cache and calls `menuDidRenameItemAtIndexPath`.
     */
    fun finishRenamingToTitle(title: String) {
        val indexPath = renamingIndexPath ?: return
        renamingIndexPath = null
        addItemView.endRenaming()
        val name = title.trim()
        if (!isValid(indexPath) || name.isEmpty() || name == menuDataSource?.menuTitleForItemAtIndexPath(indexPath)) {
            invalidateMeasurements()
            return
        }
        menuDataSource?.menuRenameItemAtIndexPath(indexPath, name)
        reloadMenuData()
        saveEditableSectionsToCache()
        menuDelegate?.menuDidRenameItemAtIndexPath(this, indexPath, name)
    }

    /**
     * `-loadItemsWithKeys:completion:`: `loadSectionsWithKeys` with identifiers: the cache's items
     * (`cachedItemsForSection`) and the remote source's (`fetchItemsWithKeys`, by default its titles, each its own
     * identifier), in the order of `loadPolicy`; downloaded items are saved to the cache first.
     */
    fun loadItemsWithKeys(keys: List<String>, completion: (Map<String, List<CYLTagListCacheItem>>, CYLTagListDataOrigin) -> Unit) {
        val cached = LinkedHashMap<String, List<CYLTagListCacheItem>>()
        for (key in keys) {
            val items = cache?.cachedItemsForSection(key) ?: cache?.cachedTitlesForSection(key)?.map { CYLTagListCacheItem(it, it) }
            if (items != null) cached[key] = items
        }
        val main = android.os.Handler(android.os.Looper.getMainLooper())
        fun fetch(done: (Boolean) -> Unit) {
            val remote = remoteSource ?: return done(false)
            remote.fetchItemsWithKeys(keys) { items, error ->
                main.post {
                    if (items == null || error != null) {
                        done(false)
                        return@post
                    }
                    val downloaded = items.filterKeys { it in keys }
                    for ((key, sectionItems) in downloaded) {
                        val store = cache
                        if (store != null && store.supportsItems()) store.saveItems(sectionItems, key)
                        else store?.saveTitles(sectionItems.map { it.title }, key)
                    }
                    completion(downloaded, CYLTagListDataOrigin.CYLTagListDataOriginNetwork)
                    done(true)
                }
            }
        }
        val fallBack: (Boolean) -> Unit = { ok -> if (!ok && cached.isNotEmpty()) completion(cached, CYLTagListDataOrigin.CYLTagListDataOriginCache) }
        when (loadPolicy) {
            CYLTagListLoadPolicy.CYLTagListLoadPolicyCacheThenNetwork -> {
                if (cached.isNotEmpty()) completion(cached, CYLTagListDataOrigin.CYLTagListDataOriginCache)
                fetch { }
            }
            CYLTagListLoadPolicy.CYLTagListLoadPolicyCacheFirst ->
                if (cached.size == keys.size) completion(cached, CYLTagListDataOrigin.CYLTagListDataOriginCache) else fetch(fallBack)
            CYLTagListLoadPolicy.CYLTagListLoadPolicyNetworkFirst -> fetch(fallBack)
        }
    }

    /** Whether `addItemView` is shown (editing, and `showsAddItemViewWhileEditing`). */
    private fun showsAddItemView(): Boolean =
        isEditing && (showsAddItemViewWhileEditing || (renamingIndexPath != null && renameRequestHandler == null))

    /** The height `addItemView` takes below the sections, dp (with the bottom section inset), or 0. */
    private fun addItemViewHeight(): Float =
        if (showsAddItemView()) addItemView.preferredHeight / density + listStyle.sectionInsets.bottom else 0f

    /** A name submitted in `addItemView`: reported at the end of the first editable section. */
    private fun requestNewItem(name: String) {
        if (renamingIndexPath != null) {
            finishRenamingToTitle(name)
            return
        }
        val section = titles.indices.firstOrNull { sectionAllowsEditing(it) } ?: 0
        val item = titles.getOrNull(section)?.size ?: 0
        menuDelegate?.menuDidRequestNewItemWithName(this, name, CYLIndexPath(item, section))
        saveEditableSectionsToCache()
    }

    // MARK: Data

    /** `-reloadMenuData`: reads the data source again and lays the list out. */
    fun reloadMenuData() {
        dismissCallout()
        val source = menuDataSource
        if (source != null && source === _tagDataSource) _tagDataSource?.invalidateStyles()
        val sections = source?.numberOfSectionsInMenu() ?: 0
        titles = (0 until sections).map { section ->
            (0 until source!!.menuNumberOfItemsInSection(section)).map { item ->
                val indexPath = CYLIndexPath(item, section)
                val title = source.menuTitleForItemAtIndexPath(indexPath)
                if (itemTypeAt(indexPath) == CYLMenuItemType.CYLMenuItemTypeCreate) CYLTagCreateCell.titleForName(title) else title
            }
        }
        selection.removeAll { !isValid(it) }
        expandedSections.removeAll { it >= sections }
        invalidateMeasurements()
    }

    private fun isValid(indexPath: CYLIndexPath): Boolean =
        indexPath.section in titles.indices && indexPath.item in titles[indexPath.section].indices

    private fun isEnabledAt(indexPath: CYLIndexPath): Boolean = menuDataSource?.menuItemIsEnabledAtIndexPath(indexPath) ?: true

    private fun isDeletableAt(indexPath: CYLIndexPath): Boolean {
        if (itemTypeAt(indexPath) == CYLMenuItemType.CYLMenuItemTypeCreate) return false
        val source = menuDataSource
        if (isEditing && sectionAllowsEditing(indexPath.section)) {
            // Editing: every item of an editable section, unless the data source decides.
            return source == null || !source.decidesDeletableItems() || source.menuItemIsDeletableAtIndexPath(indexPath)
        }
        return source?.menuItemIsDeletableAtIndexPath(indexPath) == true
    }

    /**
     * True for a tag with no title and nothing else to show: no icon, animation, badge or background image. Being deletable
     * shows nothing by itself, so a deletable blank tag is empty too; editing shows one the data source says is deletable
     * (`menuItemIsDeletableAtIndexPath`), so the user can see and delete it. A source that does not say shows none.
     * It keeps its index path but is not displayed, and takes no room in its row. A title of spaces is a title.
     */
    private fun isEmptyItemAt(indexPath: CYLIndexPath): Boolean =
        titles[indexPath.section][indexPath.item].isEmpty() && itemTypeAt(indexPath) != CYLMenuItemType.CYLMenuItemTypeCreate &&
            imageAt(indexPath) == null && selectedImageAt(indexPath) == null && animationURLAt(indexPath) == null &&
            badgeValueAt(indexPath) == null &&
            menuDataSource?.menuStyleForItemAtIndexPath(indexPath)?.normalAppearance?.backgroundImage == null &&
            !(isEditing && menuDataSource?.menuItemIsDeletableAtIndexPath(indexPath) == true)

    private fun isExclusiveAt(indexPath: CYLIndexPath): Boolean = menuDataSource?.menuItemIsExclusiveAtIndexPath(indexPath) == true

    private fun imageAt(indexPath: CYLIndexPath): Drawable? {
        if (itemTypeAt(indexPath) == CYLMenuItemType.CYLMenuItemTypeCreate) return CYLTagCreateCell.plusImage()
        return menuDataSource?.menuImageForItemAtIndexPath(indexPath) ?: defaultTagImage
    }

    private fun itemTypeAt(indexPath: CYLIndexPath): CYLMenuItemType =
        menuDataSource?.menuItemTypeAtIndexPath(indexPath) ?: CYLMenuItemType.CYLMenuItemTypeTag

    private fun animationURLAt(indexPath: CYLIndexPath): Uri? = menuDataSource?.menuAnimationURLForItemAtIndexPath(indexPath)

    private fun restingProgressAt(indexPath: CYLIndexPath): Float = menuDataSource?.menuAnimationRestingProgressForItemAtIndexPath(indexPath) ?: 0f

    /** The item's own look, or its section's; with `menuKeepsImageSizeForItemAtIndexPath` the same look at the image's own size. */
    private fun styleForItem(indexPath: CYLIndexPath): CYLMenuStyle {
        val resolved = resolvedStyleForItem(indexPath)
        if (menuDataSource?.menuKeepsImageSizeForItemAtIndexPath(indexPath) != true) return resolved
        // The same look with `imageSize` zero (the image's own size), made once per base style.
        ownImageSizeStyles[resolved]?.let { return it }
        val style = resolved.copy()
        // An animated icon has no size of its own here: it keeps the size it had.
        if (style.animationSize == CYLSize.ZERO) style.animationSize = style.resolvedAnimationSize
        style.imageSize = CYLSize.ZERO
        ownImageSizeStyles[resolved] = style
        return style
    }

    private fun resolvedStyleForItem(indexPath: CYLIndexPath): CYLMenuStyle {
        menuDataSource?.menuStyleForItemAtIndexPath(indexPath)?.let { return it }
        val sectionStyle = styleForSection(indexPath.section)
        if (itemTypeAt(indexPath) != CYLMenuItemType.CYLMenuItemTypeCreate) return themeStyle(indexPath, sectionStyle)
        if (createItemBaseStyle !== sectionStyle || createItemStyle == null) {
            createItemStyle = CYLTagCreateCell.styleWithStyle(sectionStyle)
            createItemBaseStyle = sectionStyle
        }
        return createItemStyle!!
    }

    private fun isSelectableAt(indexPath: CYLIndexPath): Boolean {
        // Editing: a tap reports the item (`menuDidSelectItemAtIndexPath`) without changing the selection.
        if (isEditing || itemTypeAt(indexPath) == CYLMenuItemType.CYLMenuItemTypeCreate) return false
        return menuDataSource?.menuItemIsSelectableAtIndexPath(indexPath) ?: true
    }

    private fun styleForSection(section: Int): CYLMenuStyle = menuDataSource?.menuStyleForSection(section) ?: listStyle

    private fun showsMoreButtonIn(section: Int): Boolean = menuDataSource?.menuShowsMoreButtonInSection(section) == true

    private fun selectedImageAt(indexPath: CYLIndexPath): Drawable? = menuDataSource?.menuSelectedImageForItemAtIndexPath(indexPath)

    // MARK: Measurement

    private fun itemHeight(): Float = CYLTagButton.heightForStyle(listStyle)

    /**
     * The tallest a tag may be, for every tag of the list; `Float.MAX_VALUE` (the default) sets no limit. Rows are always
     * as tall as their tallest tag and every other tag of the row is stretched to that height; a tag that needs more
     * than this is cut to it. Values below 1 are treated as 1 (iOS `CYLTagListView.maxItemHeight`).
     */
    var maxItemHeight: Float = Float.MAX_VALUE
        set(value) {
            if (field == value) return
            field = value
            invalidateMeasurements()
        }

    private fun itemHeightLimit(): Float = max(1f, maxItemHeight)

    private fun cappedItemHeight(): Float = min(itemHeight(), itemHeightLimit())

    private fun foldIsInHeader(): Boolean = _foldControl.position == CYLMenuFoldControlPosition.HEADER_TRAILING ||
        _foldControl.position == CYLMenuFoldControlPosition.HEADER_LEADING

    private fun foldIsInFooter(): Boolean = _foldControl.position == CYLMenuFoldControlPosition.FOOTER

    private fun foldIsInline(): Boolean = _foldControl.position == CYLMenuFoldControlPosition.TAIL

    private fun showsInlineFoldCell(section: Int): Boolean = foldIsInline() && canFoldSection(section)

    private fun displayedFoldControl(): CYLMenuFoldControl {
        var control = _foldControl
        val chevron = listStyle.foldChevronImage
        if (chevron != null && control.usesDefaultImage) {
            control = control.copy()
            control.image = chevron
        }
        return control
    }

    private fun inlineFoldSize(section: Int, expanded: Boolean): CYLSize {
        val control = displayedFoldControl()
        val size = CYLTagFoldButton.inlineSizeForFoldControl(control, styleForSection(section), expanded)
        val limit = itemHeightLimit()
        // `maxItemHeight` cuts the row's height, so an icon-only control is cut in width too and stays round.
        if (size.height <= limit || control.titleWhenExpanded(expanded) != null) return size
        val custom = if (control.minimumWidth.isFinite()) control.minimumWidth else 0f
        return CYLSize(max(limit, custom), size.height)
    }

    private fun foldSize(expanded: Boolean): CYLSize = CYLTagFoldButton.sizeForFoldControl(_foldControl, expanded)

    private fun footerHeight(): Float = max(FOOTER_HEIGHT, foldSize(false).height)

    /**
     * The header's height: `headerHeight`, at least a line of the title and the fold control. With `headerMaxLines` above 1 the
     * title of `section` is wrapped at the room it has at the list width `width` ([headerTitleWidth]) and the header grows to
     * the wrapped lines; `section` -1 (and the default one line) keeps the fixed height. A header sized to its text
     * ([headerFitsItsText]) is the title lines plus [CYLSectionStyleMetrics.HEADER_BOARD_TITLE_PADDING], not below the fold control; `headerHeight`
     * is a minimum there only when the app set it.
     */
    private fun headerHeight(section: Int = -1, width: Float = measuredContentWidth): Float {
        // Only a foldable section shows the header control, so only it reserves height (an unknown section -1 keeps the control's).
        val foldable = section !in rows.indices || canFoldRowCount(rows[section].size)
        val foldHeight = if (foldIsInHeader() && foldable) foldSize(false).height else 0f
        if (!showsSectionHeaders) return foldHeight
        val font = listStyle.headerFontForTraitCollection()
        var text = ceil(CYLTagButton.fontLineHeight(font))
        if (listStyle.headerMaxLines > CYLHeaderTitleMaxLines.SINGLE && section in titles.indices) {
            val title = menuDataSource?.menuTitleForSection(section).orEmpty()
            text = CYLTagButton.wrappedTextHeight(title, font, headerTitleWidth(section, width), listStyle.headerMaxLines)
        }
        if (headerFitsItsText()) {
            val minimum = if (listStyle.isHeaderHeightSet) listStyle.headerHeight else 0f
            return max(max(minimum, text + CYLSectionStyleMetrics.HEADER_BOARD_TITLE_PADDING), foldHeight)
        }
        return max(max(listStyle.headerHeight, text + HEADER_TITLE_VERTICAL_PADDING), foldHeight)
    }

    /** Whether the header is sized to its text and the board follows it closely: insetGrouped with no header divider. */
    private fun headerFitsItsText(): Boolean =
        listStyle.isInsetGrouped && listStyle.headerSeparatorStyle == CYLHeaderSeparatorStyle.CYLHeaderSeparatorStyleNone

    /**
     * The distance from the bottom edge of the header of `section` (`header` tall) to the board's top:
     * [CYLSectionStyleMetrics.HEADER_BOARD_SPACING] when the header is sized to its text and shown, or when the first section
     * shows none and the list's title is its header ([titleIsBoardHeader]); else the section's top inset. The one place it
     * comes from: the card, the tags, the section height and the content height all use it.
     */
    private fun headerBoardOffset(header: Float, section: Int): Float =
        if (headerFitsItsText() && (header > 0f || (section == 0 && titleIsBoardHeader(header)))) CYLSectionStyleMetrics.HEADER_BOARD_SPACING
        else listStyle.sectionInsets.top

    /**
     * The room a header's title has at the list width `width` dp. The ONE function the header height (wrapping) and
     * `HeaderView.onLayout` (the title's frame) both call. INNER WIDTH is the width between the header's edges; the title gets
     * the inner width minus the indicator bar, the icon, the clear button, the More button, the accessory and the fold control,
     * each followed by one [HEADER_ITEM_SPACING] (More and a leading fold control have their own gap), but at least one em of
     * the header font ([HEADER_TITLE_MIN_WIDTH] at the least). The fold control keeps its natural width up to a fraction of the
     * inner width ([HEADER_FOLD_ALONE_MAX_FRACTION] alone, [HEADER_FOLD_SHARED_MAX_FRACTION] beside More, clear or an accessory):
     * the title is the one that shrinks. `accessoryNatural` is the accessory's natural width, null with none. The fold width is
     * the wider of the folded and expanded controls, so toggling never changes the title's room.
     */
    private fun headerRoom(section: Int, width: Float, accessoryNatural: Float?): HeaderRoom {
        val style = listStyle
        val source = menuDataSource
        val font = style.headerFontForTraitCollection()
        val (leading, trailing) = headerEdgeInsetsAt(width)
        val inner = max(0f, width - leading - trailing)
        val showsClear = source?.menuShowsClearButtonForSection(section) == true
        val showsMore = showsMoreButtonIn(section)
        val showsFold = foldIsInHeader() && section in rows.indices && canFoldRowCount(rows[section].size)
        val clearLine = ceil(CYLTagButton.fontLineHeight(font))
        val accessoryWidth = if (accessoryNatural != null) min(accessoryNatural, inner * HEADER_ACCESSORY_MAX_FRACTION) else 0f
        val foldCap = if (showsMore || showsClear || accessoryNatural != null) HEADER_FOLD_SHARED_MAX_FRACTION else HEADER_FOLD_ALONE_MAX_FRACTION
        val foldWidth = if (showsFold) min(max(foldSize(false).width, foldSize(true).width), inner * foldCap) else 0f
        var fixed = 0f
        if (style.headerIndicatorColor != null) fixed += style.headerIndicatorSize.width + HEADER_ITEM_SPACING
        if (source?.menuImageForSection(section) != null) fixed += HEADER_ICON_SIZE + HEADER_ITEM_SPACING
        if (showsClear) fixed += clearLine + HEADER_ITEM_SPACING
        if (showsMore) fixed += MORE_BUTTON_SIZE - floor((MORE_BUTTON_SIZE - 22f) / 2) + HEADER_MORE_GAP
        if (showsFold) {
            val gap = if (_foldControl.position == CYLMenuFoldControlPosition.HEADER_LEADING) HEADER_LEADING_FOLD_GAP else HEADER_ITEM_SPACING
            fixed += foldWidth - HEADER_FOLD_OVERHANG + gap
        }
        if (accessoryNatural != null) fixed += accessoryWidth + HEADER_ITEM_SPACING
        val title = max(max(HEADER_TITLE_MIN_WIDTH, font.size), inner - fixed)
        return HeaderRoom(inner, title, foldWidth, accessoryWidth, clearLine)
    }

    /** The title room of `section` at the list width `width` ([headerRoom]); measures the accessory like the header view does. */
    private fun headerTitleWidth(section: Int, width: Float): Float = headerRoom(section, width, accessoryNaturalWidth(section)).titleWidth

    /** The natural width of the section's accessory view in dp (measured unspecified, as `HeaderView.onMeasure` does), null with none. */
    private fun accessoryNaturalWidth(section: Int): Float? {
        val view = menuDataSource?.menuAccessoryViewForSection(section) ?: return null
        view.measure(MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED), MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
        return view.measuredWidth / density
    }

    /**
     * The section's column at the list width `width` dp: the list width minus `sectionInsets` (x and width; y and height are
     * 0). The card, the header band and the divider span it. The one place the column comes from.
     */
    private fun columnAt(width: Float): CYLRect {
        val insets = listStyle.sectionInsets
        return CYLRect(insets.left, 0f, max(0f, width - insets.left - insets.right), 0f)
    }

    /**
     * The card's padding around the tags: `sectionContentInsets` under `insetGrouped`, none in the plain style. It narrows the
     * section column to the tag column and never depends on `sectionBoardInset`.
     */
    private fun cardInsets(): CYLEdgeInsets = if (listStyle.isInsetGrouped) listStyle.sectionContentInsets else CYLEdgeInsets.ZERO

    /**
     * The board's column (the card, the header band and the divider) at the list width `width` dp: the tag column extended
     * outward by `sectionBoardInset` on both sides (a negative value is 0); by `sectionContentInsets` leading / trailing when it
     * is unset, which is the section column; the section column in the plain style. A set value above the default can push the
     * board past the list's margin.
     */
    private fun boardColumnAt(width: Float): CYLRect {
        val column = columnAt(width)
        val style = listStyle
        if (!style.isInsetGrouped) return column
        val tags = tagColumnAt(width)
        val content = style.sectionContentInsets
        val inset = style.sectionBoardInset
        val leading = inset ?: content.left
        val trailing = inset ?: content.right
        return CYLRect(tags.x - leading, 0f, tags.width + leading + trailing, 0f)
    }

    /** The board's column at the current layout width (see [boardColumnAt]). */
    fun boardColumn(@Suppress("UNUSED_PARAMETER") section: Int): CYLRect = boardColumnAt(max(0f, measuredContentWidth))

    /** The section's column at the current layout width (`sectionInsets` taken off the list width). */
    fun contentColumn(@Suppress("UNUSED_PARAMETER") section: Int): CYLRect = columnAt(max(0f, measuredContentWidth))

    /**
     * The column the tags are laid in: [contentColumn], narrowed by the card's padding under `insetGrouped`. Every tag width,
     * row count, fold decision, height and frame takes its width and x from here.
     */
    fun tagColumn(@Suppress("UNUSED_PARAMETER") section: Int): CYLRect = tagColumnAt(max(0f, measuredContentWidth))

    private fun tagColumnAt(width: Float): CYLRect {
        val column = columnAt(width)
        val card = cardInsets()
        return CYLRect(column.x + card.left, 0f, max(0f, column.width - card.left - card.right), 0f)
    }

    private fun contentWidthFor(width: Float): Float = tagColumnAt(width).width

    /**
     * The distances from the list's leading and trailing edges to a header's title and fold control: the tags' edges inside
     * the card (`insetGrouped`), the band's edges plus `headerContentInsets` (a plain header with a band), else
     * `headerHorizontalInset`.
     */
    private fun headerEdgeInsets(): Pair<Float, Float> = headerEdgeInsetsAt(max(0f, measuredContentWidth))

    private fun headerEdgeInsetsAt(width: Float): Pair<Float, Float> {
        val style = listStyle
        val column = columnAt(width)
        val rest = max(0f, width - column.x - column.width)
        if (style.isInsetGrouped) {
            val card = cardInsets()
            return (column.x + card.left) to (rest + card.right)
        }
        if (style.headerBackgroundColor != null) return (column.x + style.headerContentInsets.left) to (rest + style.headerContentInsets.right)
        return style.headerHorizontalInset to style.headerHorizontalInset
    }

    /**
     * The card, header band and header divider of a section, and the distances of its header title (dp, in the content's
     * coordinates, below the title): null where the style draws none. A section without items (no tag and no inline fold cell) has
     * no card, as iOS; it keeps its height. The divider sits at the header's bottom edge inside `headerHeight`: it adds no height.
     */
    internal data class CYLTagListSectionFrame(
        val section: Int,
        val top: Float,
        val height: Float,
        val headerHeight: Float,
        val card: CYLRect?,
        val headerBand: CYLRect?,
        val headerSeparator: CYLRect?,
        val headerInsetLeft: Float,
        val headerInsetRight: Float,
    )

    /** The frames of section `section` as the last layout pass computed them; null before the first one. */
    internal fun sectionFrame(section: Int): CYLTagListSectionFrame? = content.sectionFrames.getOrNull(section)

    private fun badgeValueAt(indexPath: CYLIndexPath): String? = menuDataSource?.menuBadgeValueForItemAtIndexPath(indexPath)

    private fun badgeAttributesAt(indexPath: CYLIndexPath): Map<String, Any?>? =
        menuDataSource?.menuBadgeAttributesForItemAtIndexPath(indexPath)

    private val badgeMetrics = HashMap<Pair<String, Map<String, Any?>?>, CYLTagBadgeMetrics>()

    /** The room the item's badge needs, as its tag button measures it; zero without a badge. */
    private fun badgeMetricsAt(indexPath: CYLIndexPath): CYLTagBadgeMetrics {
        val value = badgeValueAt(indexPath) ?: return CYLTagBadgeMetrics.ZERO
        val attributes = badgeAttributesAt(indexPath)
        return badgeMetrics.getOrPut(value to attributes) { CYLTagButton.badgeMetrics(context, value, attributes) }
    }

    /** The height a badged item without an icon needs for the badge to fit above a title `textHeight` high. */
    private fun heightWithTitleBadge(base: Float, textHeight: Float, metrics: CYLTagBadgeMetrics): Float =
        if (metrics.titleSpace.width <= 0f) base else max(base, ceil(textHeight) + metrics.titleSpace.height)

    /** The icon with the room its badge needs: after it, and above it on both sides so that it stays centred. */
    private fun withBadgeRoom(icon: CYLSize, room: CYLSize): CYLSize =
        if (icon.width > 0) CYLSize(icon.width + room.width, icon.height + 2 * room.height) else icon

    private fun widthsFor(contentWidth: Float): List<List<Float>> = titles.mapIndexed { section, items ->
        // With the tail control no tag is narrower than it (unverified).
        val least = if (foldIsInline()) inlineFoldSize(section, false).width else 0f
        items.mapIndexed { item, title ->
            val indexPath = CYLIndexPath(item, section)
            if (isEmptyItemAt(indexPath)) return@mapIndexed CYLHiddenItemWidth
            val itemStyle = styleForItem(indexPath)
            val icon = CYLTagButton.iconSizeForImage(imageAt(indexPath), animationURLAt(indexPath) != null, itemStyle)
            val badge = badgeMetricsAt(indexPath)
            val inline = CYLTagButton.inlineBadgeSpace(itemStyle, title, badge.size)
            val iconSize = if (inline > 0) icon else withBadgeRoom(icon, badge.room)
            val deletable = isDeletableAt(indexPath)
            var width = CYLTagButton.widthForTitle(title, iconSize, deletable, deletable && isRenamableAt(indexPath), itemStyle) +
                if (inline > 0) inline else if (icon.width > 0) 0f else badge.titleSpace.width
            val perRow = styleForSection(section).numberOfItemsPerRow
            width = if (perRow > 0) gridItemWidth(contentWidth, perRow) else max(width, least)
            min(width, contentWidth)
        }
    }

    /**
     * Each item's height (iOS `measureItemHeights(widths:contentWidth:)`): limited to `maxItemHeight`, then every tag of a
     * row (the rows `rowsFor` makes at `contentWidth`) gets the height of the row's tallest tag.
     */
    private fun heightsForItems(own: List<List<Float>>, widths: List<List<Float>>, contentWidth: Float): List<List<Float>> {
        val limit = itemHeightLimit()
        val sectionRows = rowsFor(widths, contentWidth)
        return own.mapIndexed { section, sectionOwn ->
            alignRows(sectionOwn.map { min(limit, it) }, sectionRows.getOrElse(section) { emptyList() })
        }
    }

    /** Each item's own height, before `maxItemHeight` and the alignment of its row. */
    private fun ownItemHeights(widths: List<List<Float>>): List<List<Float>> = titles.mapIndexed { section, items ->
        items.indices.map { item -> ownItemHeight(section, item, widths.getOrNull(section)?.getOrNull(item) ?: 0f) }
    }

    /** One item's own height at `width` (`CYLHiddenItemWidth`, an item that is not shown, is 0 high): [ownItemHeights]. */
    private fun ownItemHeight(section: Int, item: Int, width: Float): Float {
        if (width == CYLHiddenItemWidth) return 0f
        val listHeight = itemHeight()
        val indexPath = CYLIndexPath(item, section)
        val itemStyle = styleForItem(indexPath)
        if (itemStyle.titleMaxLines > CYLTagTitleMaxLines.SINGLE && width > 0f) {
            // A title that may wrap grows the tag: measured at the width it gets.
            val icon = CYLTagButton.iconSizeForImage(imageAt(indexPath), animationURLAt(indexPath) != null, itemStyle)
            val badge = badgeMetricsAt(indexPath)
            val inline = CYLTagButton.inlineBadgeSpace(itemStyle, titles[section][item], badge.size)
            val iconSize = if (inline > 0) icon else withBadgeRoom(icon, badge.room)
            val deletable = isDeletableAt(indexPath)
            val titleWidth = width - if (inline > 0) inline else if (icon.width > 0) 0f else badge.titleSpace.width
            val height = max(listHeight, CYLTagButton.heightForTitleWidth(titles[section][item], iconSize,
                titleWidth, deletable, deletable && isRenamableAt(indexPath), itemStyle))
            return if (inline > 0) max(height, ceil(badge.size.height))
            else if (icon.width > 0) height else heightWithTitleBadge(height, CYLTagButton.wrappedTextHeight(
                itemStyle.displayedTitleForTitle(titles[section][item]),
                itemStyle.titleFontForState(CYLControlState.NORMAL), titleWidth, itemStyle.titleMaxLines), badge)
        }
        val height = if (itemStyle === listStyle) listHeight else max(listHeight, CYLTagButton.heightForStyle(itemStyle))
        // Only a badged item can need more height: an item without a badge does not load its image here.
        if (badgeValueAt(indexPath) == null) return height
        val icon = CYLTagButton.iconSizeForImage(imageAt(indexPath), animationURLAt(indexPath) != null, itemStyle)
        val badge = badgeMetricsAt(indexPath)
        return if (CYLTagButton.inlineBadgeSpace(itemStyle, titles[section][item], badge.size) > 0) {
            max(height, ceil(badge.size.height))
        } else if (icon.width > 0) {
            // The badge makes the icon's slot taller, beside the title as above it (iOS heightForTitle with the
            // room added to the icon).
            max(height, CYLTagButton.heightForTitle(titles[section][item], withBadgeRoom(icon, badge.room), itemStyle))
        } else {
            heightWithTitleBadge(height,
                CYLTagButton.fontLineHeight(itemStyle.titleFontForState(CYLControlState.NORMAL)), badge)
        }
    }

    /** Stretches every height of a row (`rows` holds the items per row) to the row's tallest. */
    private fun alignRows(heights: List<Float>, rows: List<Int>): List<Float> {
        val aligned = heights.toMutableList()
        var start = 0
        for (count in rows) {
            val end = min(start + count, aligned.size)
            if (end > start) {
                val tallest = aligned.subList(start, end).max()
                for (index in start until end) aligned[index] = tallest
            }
            start = end
        }
        return aligned
    }

    /**
     * The displayed items of a collapsed section (`displayedLayout`): their widths and heights (the fold cell last), the items
     * per row, and whether the fold cell is on a row of its own after the tags' rows (`foldOwnRow`).
     */
    private class CYLDisplayedLayout(val widths: List<Float>, val heights: List<Float>, val rows: List<Int>, val foldOwnRow: Boolean)

    /**
     * The displayed layout of a section at `contentWidth`: its first `visible` items and the inline fold cell (`fold`), last.
     * The cell joins the last row of the tags at its round width when that fits (`foldJoinsLastRow`); otherwise it is on a
     * row of its own at its base width (`fold.width`). Each row's tags, the cell included, get the height of the row's tallest
     * (limited to `maxItemHeight`). The last shown tag is narrowed for the cell (`foldNarrowedTag`), so the widths and heights
     * are the ones the items are drawn at (iOS `displayedHeights(inSection:)`).
     */
    private fun displayedLayout(section: Int, widths: List<Float>, own: List<Float>, visible: Int, fold: CYLSize,
                                contentWidth: Float): CYLDisplayedLayout {
        val limit = itemHeightLimit()
        val (shownWidths, shownOwn) = shownForFold(section, widths, own, visible, fold, contentWidth)
        val tagRows = rowsFor(listOf(shownWidths), contentWidth).first()
        val joins = foldJoinsLastRow(shownWidths, shownOwn, fold, contentWidth)
        val foldWidth = if (joins) foldRowWidth(shownWidths, shownOwn, fold, contentWidth) else fold.width
        val shown = shownWidths + min(foldWidth, contentWidth)
        val heights = shownOwn.map { min(limit, it) } + min(fold.height, limit)
        // The cell's own row holds the cell and the items no row counts (hidden items, when no tag is shown).
        val sectionRows = if (joins) tagRows.dropLast(1) + (tagRows.last() + 1)
            else tagRows + (shownWidths.size + 1 - tagRows.sum())
        return CYLDisplayedLayout(shown, alignRows(heights, sectionRows), sectionRows, foldOwnRow = !joins)
    }

    /**
     * The inline fold cell's width on a row of tags of `rowHeights`: the row stretches its height to the tallest, so it
     * is at least that wide and an icon-only control stays round (iOS `inlineFoldWidth(_:rowHeights:)`).
     */
    private fun inlineFoldWidth(fold: CYLSize, rowHeights: List<Float>): Float =
        max(fold.width, min(rowHeights.maxOrNull() ?: 0f, itemHeightLimit()))

    /** The inline fold cell's round width beside the last row of the shown items: [inlineFoldWidth] of that row's own heights. */
    private fun foldRowWidth(shown: List<Float>, shownOwn: List<Float>, fold: CYLSize, contentWidth: Float): Float {
        val lastRow = rowsFor(listOf(shown), contentWidth).first().lastOrNull() ?: 0
        return inlineFoldWidth(fold, shownOwn.takeLast(lastRow))
    }

    /**
     * Whether the fold cell joins the last row of the shown items (`shown`, their own heights `shownOwn`) at its round width
     * ([foldRowWidth]): that row's tags with their spacing, and the round cell, fit in `contentWidth`. Without a tag there is
     * no last row to join. The layout (`CYLCollectionViewLeftAlignedLayout.frames`) breaks rows by the same test.
     */
    private fun foldJoinsLastRow(shown: List<Float>, shownOwn: List<Float>, fold: CYLSize, contentWidth: Float): Boolean {
        val lastRow = rowsFor(listOf(shown), contentWidth).first().lastOrNull() ?: 0
        if (lastRow == 0) return false
        var used = 0f
        for (width in shown.takeLast(lastRow)) if (width != CYLHiddenItemWidth) used += width + listStyle.interitemSpacing
        return used + foldRowWidth(shown, shownOwn, fold, contentWidth) <= contentWidth
    }

    /** A tag narrowed for the inline fold cell (`foldNarrowedTag`): its index, its width and its own height at that width. */
    private class CYLNarrowedTag(val item: Int, val width: Float, val height: Float)

    /** The first `visible` items' widths and own heights of a section, the last shown tag narrowed for the cell (`foldNarrowedTag`). */
    private fun shownForFold(section: Int, widths: List<Float>, own: List<Float>, visible: Int, fold: CYLSize,
                             contentWidth: Float): Pair<List<Float>, List<Float>> {
        val shownWidths = widths.take(visible).toMutableList()
        val shownOwn = own.take(visible).toMutableList()
        foldNarrowedTag(section, widths, own, visible, fold, contentWidth)?.let { narrowed ->
            shownWidths[narrowed.item] = narrowed.width
            shownOwn[narrowed.item] = narrowed.height
        }
        return shownWidths to shownOwn
    }

    /**
     * The last shown tag of a collapsed section when it is too wide to share its row with the inline fold cell (iOS
     * `foldNarrowedTag`): it is narrowed so that the cell has its room, its title truncates (or wraps, where wrapping is on),
     * and its height is measured at that width. The tag is the last shown item that is not blank (a blank tag takes no room).
     * The cell's round width is reserved as well: while it grows at the narrowed height, the tag is narrowed again, at most three
     * passes. Null: nothing is narrowed (an expanded section, a tag without a title, no room for a tag as wide as the cell's
     * current width, no width that leaves the cell its round width, or a narrowed tag that would not share the last row with the
     * cell), so the cell sits on a row of its own at its base width and the tag keeps its width.
     */
    private fun foldNarrowedTag(section: Int, widths: List<Float>, own: List<Float>, visible: Int, fold: CYLSize,
                                contentWidth: Float): CYLNarrowedTag? {
        if (visible >= widths.size || section !in titles.indices) return null
        val item = (0 until visible).lastOrNull { widths[it] != CYLHiddenItemWidth } ?: return null
        if (titles[section].getOrNull(item).isNullOrEmpty()) return null
        val spacing = listStyle.interitemSpacing
        val shownWidths = widths.take(visible)
        val shownOwn = own.take(visible)
        // The cell's width so far: its round width beside the row, then the round width at each narrowed height.
        var control = foldRowWidth(shownWidths, shownOwn, fold, contentWidth)
        repeat(3) {
            val width = floor(contentWidth - spacing - control)
            // A tag that already leaves the cell its round width keeps its width (the room is not floored for this test).
            if (shownWidths[item] <= contentWidth - spacing - control || width < control) return null
            val height = min(itemHeightLimit(), ownItemHeight(section, item, width))
            val narrowedWidths = shownWidths.toMutableList().also { it[item] = width }
            val narrowedOwn = shownOwn.toMutableList().also { it[item] = height }
            val round = foldRowWidth(narrowedWidths, narrowedOwn, fold, contentWidth)
            if (round <= control) {
                // The narrowed tag must still share the last row with the cell; if it would move up onto the row before, the cell
                // keeps its own row and the tag keeps its full width (as HarmonyOS `fitsLastRow`).
                return if (foldJoinsLastRow(narrowedWidths, narrowedOwn, fold, contentWidth)) CYLNarrowedTag(item, width, height) else null
            }
            control = round
        }
        return null
    }

    /** The height of displayed rows (`displayedLayout`) with the spacing between them. */
    private fun rowsHeight(layout: CYLDisplayedLayout): Float {
        var total = 0f
        var start = 0
        for (count in layout.rows) {
            total += layout.heights.getOrElse(start) { cappedItemHeight() }
            start += count
        }
        return total + max(0, layout.rows.size - 1) * listStyle.lineSpacing
    }

    private fun heightOfRows(rowCount: Int, sectionRows: List<Int>, heights: List<Float>): Float {
        var total = 0f
        var item = 0
        for (row in 0 until rowCount) {
            var rowHeight = cappedItemHeight()
            if (row < sectionRows.size) {
                val count = sectionRows[row]
                for (index in item until min(item + count, heights.size)) rowHeight = max(rowHeight, heights[index])
                item += count
            }
            total += rowHeight
        }
        return total + if (rowCount > 0) (rowCount - 1) * listStyle.lineSpacing else 0f
    }

    private fun gridItemWidth(contentWidth: Float, itemsPerRow: Int): Float {
        val spacing = listStyle.interitemSpacing
        return max(1f, floor((contentWidth - spacing * (itemsPerRow - 1)) / itemsPerRow))
    }

    private fun rowsFor(widths: List<List<Float>>, contentWidth: Float): List<List<Int>> {
        val spacing = listStyle.interitemSpacing
        return widths.map { sectionWidths ->
            val sectionRows = ArrayList<Int>()
            var used = 0f
            var count = 0
            var shown = 0
            for (width in sectionWidths) {
                // A hidden item is in a row's count but takes no room and no spacing; a section of them has no row.
                if (width != CYLHiddenItemWidth) {
                    if (shown > 0 && used + spacing + width > contentWidth) {
                        sectionRows.add(count)
                        used = 0f
                        count = 0
                        shown = 0
                    }
                    used += (if (shown > 0) spacing else 0f) + width
                    shown++
                }
                count++
            }
            if (shown > 0) sectionRows.add(count)
            sectionRows
        }
    }

    private fun currentWidth(): Float = width / density

    private fun measureIfNeeded() {
        val width = currentWidth()
        if (width == measuredContentWidth) return
        measuredContentWidth = width
        val contentWidth = contentWidthFor(width)
        itemWidths = widthsFor(contentWidth)
        ownHeights = ownItemHeights(itemWidths)
        itemHeights = heightsForItems(ownHeights, itemWidths, contentWidth)
        rows = rowsFor(itemWidths, contentWidth)
    }

    private fun invalidateMeasurements() {
        measuredContentWidth = -1f
        reloadLayout()
    }

    private fun reloadLayout() {
        measureIfNeeded()
        content.rebuild()
        requestLayout()
        updateContentHeight()
    }

    /** `-heightThatFitsWidth:`: the height of the title and every section at `width` dp. */
    fun heightThatFitsWidth(width: Float): Float {
        val contentWidth = contentWidthFor(width)
        val same = width == measuredContentWidth
        val widths = if (same) itemWidths else widthsFor(contentWidth)
        val sectionRows = if (same) rows else rowsFor(widths, contentWidth)
        val own = if (same) ownHeights else ownItemHeights(widths)
        val heights = if (same) itemHeights else heightsForItems(own, widths, contentWidth)
        val insets = listStyle.sectionInsets
        val card = cardInsets()
        var height = 0f
        for (section in sectionRows.indices) {
            var rowCount = sectionRows[section].size
            val foldable = canFoldRowCount(rowCount)
            if (foldable && section !in expandedSections) rowCount = defaultVisibleRows
            val header = headerHeight(section, width)
            height += header + headerBoardOffset(header, section) + insets.bottom + card.top + card.bottom
            if (foldable && foldIsInline()) {
                // The fold cell is a tag of its row: the displayed rows (visible items and the cell) set the height.
                val expanded = section in expandedSections
                val fold = inlineFoldSize(section, expanded)
                val total = widths[section].size
                val visible = if (expanded) total else collapsedItemCount(widths[section], own.getOrElse(section) { emptyList() },
                    sectionRows[section], total, contentWidth, fold)
                height += rowsHeight(displayedLayout(section, widths[section], own.getOrElse(section) { emptyList() }, visible, fold, contentWidth))
            } else {
                height += heightOfRows(rowCount, sectionRows[section], heights.getOrElse(section) { emptyList() })
            }
            if (foldable && foldIsInFooter()) height += footerHeight()
        }
        height += addItemViewHeight()
        return ceil(height) + titleHeight()
    }

    private fun updateContentHeight() {
        val height = if (width > 0) content.layoutHeight() + titleHeight() else heightThatFitsWidth(0f)
        if (kotlin.math.abs(height - contentHeight) < 0.5f) return
        contentHeight = height
        requestLayout()
        menuDelegate?.menuDidChangeContentHeight(this, height)
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val width = MeasureSpec.getSize(widthMeasureSpec)
        val wanted = px(heightThatFitsWidth(width / density))
        setMeasuredDimension(width, resolveSize(wanted, heightMeasureSpec))
        val titleHeight = px(titleHeight())
        scrollView.measure(MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(max(0, measuredHeight - titleHeight), MeasureSpec.EXACTLY))
        titleView.measure(MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED), MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
    }

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        val width = (r - l) / density
        val titleHeight = titleHeight()
        if (titleHeight > 0) {
            val frame = titleFrame(width)
            titleView.layout(px(frame.x), px(frame.y), px(frame.maxX), px(frame.maxY))
        }
        scrollView.layout(0, px(titleHeight), r - l, b - t)
        if (width != measuredContentWidth) reloadLayout()
        updateContentHeight()
        if (!scrollEnabledFlag) scrollView.scrollTo(0, 0)
    }

    override fun onConfigurationChanged(newConfig: android.content.res.Configuration?) {
        super.onConfigurationChanged(newConfig)
        // The light / dark mode may have changed: the background, card, band and divider resolve it again, no app code needed.
        applyStyleColors()
        // The default title too: its label color is the mode's.
        if (titleStyleIsDefault) titleStyle = null
        invalidateMeasurements()
    }

    // MARK: Spacing (android-tagview's lineMargin, tagMargin and textPadding)

    private fun updateStyle(change: (CYLMenuStyle) -> Unit) {
        val copy = listStyle.copy()
        change(copy)
        style = copy
    }

    var lineSpacing: Float
        get() = listStyle.lineSpacing
        set(value) = updateStyle { it.lineSpacing = value }

    var interitemSpacing: Float
        get() = listStyle.interitemSpacing
        set(value) = updateStyle { it.interitemSpacing = value }

    var tagContentInsets: CYLEdgeInsets
        get() = listStyle.tagContentInsets
        set(value) = updateStyle { it.tagContentInsets = value }

    var tagContentInsetTop: Float
        get() = tagContentInsets.top
        set(value) { tagContentInsets = tagContentInsets.copy(top = value) }

    var tagContentInsetLeft: Float
        get() = tagContentInsets.left
        set(value) { tagContentInsets = tagContentInsets.copy(left = value) }

    var tagContentInsetBottom: Float
        get() = tagContentInsets.bottom
        set(value) { tagContentInsets = tagContentInsets.copy(bottom = value) }

    var tagContentInsetRight: Float
        get() = tagContentInsets.right
        set(value) { tagContentInsets = tagContentInsets.copy(right = value) }

    // MARK: Tags (android-tagview's TagView)

    /** The `CYLTagDataSource` the `addTag…` methods fill (made on first use). */
    val tagDataSource: CYLTagDataSource
        get() = _tagDataSource ?: CYLTagDataSource().also {
            it.baseStyle = listStyle
            _tagDataSource = it
        }

    /** The tags of `tagDataSource`. */
    val tags: List<CYLTag> get() = _tagDataSource?.tags ?: emptyList()

    private fun showTags(): CYLTagDataSource {
        val source = tagDataSource
        if (menuDataSource !== source) {
            menuDataSource = source
            showsSectionHeaders = false
            selectionMode = CYLMenuSelectionMode.CYLMenuSelectionModeNone
        }
        return source
    }

    private fun tagAt(indexPath: CYLIndexPath): CYLTag? {
        val source = _tagDataSource ?: return null
        if (menuDataSource !== source || indexPath.section != 0) return null
        return source.tags.getOrNull(indexPath.item)
    }

    fun addTag(tag: CYLTag) {
        showTags().addTag(tag)
        reloadMenuData()
    }

    fun addTags(tags: List<CYLTag>) {
        showTags().addTags(tags)
        reloadMenuData()
    }

    fun addTagsWithTitles(titles: List<String>) = addTags(titles.map { CYLTag(it) })

    fun insertTag(tag: CYLTag, atIndex: Int) {
        val source = showTags()
        val position = min(atIndex, source.tags.size)
        source.insertTag(tag, position)
        shiftSelection(0, position, 1)
        reloadMenuData()
    }

    fun removeTagAtIndex(index: Int) {
        val source = showTags()
        if (index !in source.tags.indices) return
        source.removeTagAtIndex(index)
        removeSelection(CYLIndexPath(index, 0))
        reloadMenuData()
    }

    fun removeAllTags() {
        showTags().removeAllTags()
        selection.clear()
        reloadMenuData()
    }

    var tagClickHandler: ((index: Int, tag: CYLTag) -> Unit)? = null
    var tagDeleteHandler: ((index: Int, tag: CYLTag) -> Unit)? = null

    private fun shiftSelection(section: Int, fromItem: Int, by: Int) {
        selection = selection.mapTo(LinkedHashSet()) { if (it.section == section && it.item >= fromItem) CYLIndexPath(it.item + by, section) else it }
    }

    private fun removeSelection(indexPath: CYLIndexPath) {
        selection.remove(indexPath)
        shiftSelection(indexPath.section, indexPath.item + 1, -1)
    }

    /** `-deleteItemAtIndexPath:`: removes it (when `removesItemsOnDelete`) and tells the delegate. */
    fun deleteItemAtIndexPath(indexPath: CYLIndexPath) {
        if (!isValid(indexPath) || !isDeletableAt(indexPath) || !isEnabledAt(indexPath)) return
        val source = menuDataSource
        val tag = tagAt(indexPath)
        if (removesItemsOnDelete && source != null) {
            source.menuRemoveItemAtIndexPath(indexPath)
            removeSelection(indexPath)
            reloadMenuData()
        }
        menuDelegate?.menuDidDeleteItemAtIndexPath(this, indexPath)
        if (isEditing) saveEditableSectionsToCache()
        if (tag != null) tagDeleteHandler?.invoke(indexPath.item, tag)
    }

    // MARK: Container (AndroidTagView's TagContainerLayout)

    var containerBorderWidth: Float = 0f
        set(value) {
            field = max(0f, value)
            updateContainer()
        }

    var containerBorderColor: Int? = null
        set(value) {
            field = value
            updateContainer()
        }

    var containerCornerRadius: Float = 0f
        set(value) {
            field = max(0f, value)
            updateContainer()
        }

    private fun updateContainer() {
        container.setStroke(if (containerBorderWidth > 0) max(1, px(containerBorderWidth)) else 0, containerBorderColor ?: 0)
        container.cornerRadius = containerCornerRadius * density
        clipToOutline = containerCornerRadius > 0
    }

    /** At most this many rows, the others cut (truncation); 0 for no limit. */
    var maximumNumberOfRows: Int
        get() = if (_foldStyle == CYLMenuFoldStyle.CYLMenuFoldStyleTruncate) defaultVisibleRows else 0
        set(value) {
            if (value > 0) {
                foldStyle = CYLMenuFoldStyle.CYLMenuFoldStyleTruncate
                defaultVisibleRows = value
            } else if (_foldStyle == CYLMenuFoldStyle.CYLMenuFoldStyleTruncate) {
                foldStyle = CYLMenuFoldStyle.CYLMenuFoldStyleNone
            }
        }

    var colorTheme: CYLTagColorTheme = CYLTagColorTheme.CYLTagColorThemeNone
        set(value) {
            field = value
            themeStyles.clear()
            ownImageSizeStyles.clear()
            invalidateMeasurements()
        }

    private fun themeStyle(indexPath: CYLIndexPath, baseStyle: CYLMenuStyle): CYLMenuStyle {
        if (colorTheme == CYLTagColorTheme.CYLTagColorThemeNone) return baseStyle
        themeStyles[indexPath]?.let { if (it.first === baseStyle) return it.second }
        val seed = indexPath.item + indexPath.section * 7
        val themed = CYLTagColors.colorsForTheme(colorTheme, seed)?.styleByApplyingToStyle(baseStyle) ?: baseStyle
        themeStyles[indexPath] = baseStyle to themed
        return themed
    }

    var allowsTapping: Boolean = true
    var defaultTagImage: Drawable? = null
    var removesItemsOnDelete: Boolean = true

    /** The header view of a section near the screen, or null (issue #9: section views exist only near the screen), for tests. */
    internal fun headerViewOf(section: Int): View? = content.headerViewAt(section)

    /**
     * [EN] `hostVisibleRect` (Android only, issue #9): the part of the list that is on screen (dp, the list's coordinates), for a
     *      host that scrolls the list outside the native view tree, such as a Flutter platform view laid out at its full content
     *      height inside a Flutter scroll view. The list keeps tag views only near the visible part; without this it cannot see
     *      that scroll and keeps the first screen's tags, so the rest stays empty. null (the default) finds the visible part from
     *      the native ancestors (the list's own scroll view, or any native scroll view around it). iOS needs no counterpart: a
     *      Flutter platform view there is a real UIView in the scroll view.
     * [CN] `hostVisibleRect`（仅 Android，issue #9）：列表在屏幕上的部分（dp，列表坐标），供在原生视图树之外滚动列表的宿主使用，例如以完整内容
     *      高度放在 Flutter 滚动视图中的 Flutter 平台视图。列表只在可见部分附近保留标签视图；不设置时它看不到这种滚动，只保留第一屏的标签，其余为空。
     *      null（默认）从原生祖先视图（列表自己的滚动视图或外层任何原生滚动视图）求可见部分。iOS 不需要对应接口：Flutter 平台视图在 iOS 上是滚动
     *      视图中的真实 UIView。
     */
    var hostVisibleRect: CYLRect? = null
        set(value) {
            if (field == value) return
            field = value
            content.updateWindow()
        }

    /** `-tagButtonAtIndexPath:`: the button of a visible tag, or null. */
    fun tagButtonAtIndexPath(indexPath: CYLIndexPath): CYLTagButton? = content.cellAt(indexPath)?.button

    // MARK: Animated icons

    /**
     * `animationSpeed`: the playback speed of every animated icon, applied at once, also to animations that are
     * playing, without reloading the list. null (the default) uses each tag's `style.animationSpeed`.
     */
    var animationSpeed: Float? = null
        set(value) {
            field = value
            content.forEachTagButton { it.cylApplyListAnimationSpeed(value) }
        }

    /**
     * `animationLoops`: true repeats the animated icons after they start playing (a tap, `playAllAnimations()`) until
     * it is false; false (the default) plays them once.
     */
    var animationLoops: Boolean = false
        set(value) {
            field = value
            content.forEachTagButton { it.animationLoops = value }
        }

    /**
     * [EN] `playsAnimationsOnDisplay` (issue #9): true plays every animated icon as soon as its tag is shown (with `animationLoops`,
     *      it repeats); false (the default) plays them on a tap or `playAllAnimations()`. iOS: `playsAnimationsOnDisplay`.
     * [CN] `playsAnimationsOnDisplay`（issue #9）：true 在标签显示后立即播放其动效图标（配合 `animationLoops` 循环）；false（默认）在点击或
     *      `playAllAnimations()` 时播放。iOS：`playsAnimationsOnDisplay`。
     */
    var playsAnimationsOnDisplay: Boolean = false
        set(value) {
            if (!value) playAllRequested = false
            if (field == value) return
            field = value
            if (value) playAllAnimations()
        }

    /**
     * [EN] `playAllAnimations()` was called: remembered, so a tag whose icon is not loaded yet (outside the window, deferred
     *      while the user scrolls, a recycled cell) plays, with the `animationLoops` of that moment, when its icon loads or
     *      its cell binds, as with `playsAnimationsOnDisplay`. Cleared when `playsAnimationsOnDisplay` is set to false.
     * [CN] 已调用 `playAllAnimations()`：记住该请求，使图标尚未加载的标签（窗口之外、滚动期间延迟加载、被复用的单元格）在图标加载或
     *      单元格绑定时按当时的 `animationLoops` 播放，与 `playsAnimationsOnDisplay` 相同。将 `playsAnimationsOnDisplay` 设为 false 时清除。
     */
    private var playAllRequested: Boolean = false
    private val playsOnDisplayNow: Boolean get() = playsAnimationsOnDisplay || playAllRequested

    /**
     * [EN] `pausesAnimationsWhileScrolling` (issue #9): true (the default) pauses the animated icons while the user scrolls this
     *      list and resumes them when the scroll ends; forwarded to every tag (`CYLTagButton.pausesAnimationWhileScrolling`).
     * [CN] `pausesAnimationsWhileScrolling`（issue #9）：true（默认）在用户滚动本列表时暂停动效图标，滚动结束后恢复；转给每个标签
     *      （`CYLTagButton.pausesAnimationWhileScrolling`）。
     */
    var pausesAnimationsWhileScrolling: Boolean = true
        set(value) {
            field = value
            content.forEachTagButton { it.pausesAnimationWhileScrolling = value }
        }

    /** `-playAllAnimations`: plays the animated icon of every tag from its start (progress 0), whatever its selection. */
    fun playAllAnimations() {
        playAllRequested = true
        content.forgetHeldFrames()
        content.forEachTagButton {
            it.heldFrame = null
            it.playAnimation()
        }
    }

    // MARK: Long press and reordering

    var tagLongPressHandler: ((index: Int, tag: CYLTag) -> Unit)? = null
        set(value) {
            field = value
            refreshVisibleCells()
        }

    var longPressAccessibilityActionName: String? = null
        set(value) {
            field = value
            refreshVisibleCells()
        }

    var allowsReordering: Boolean = false
        set(value) {
            field = value
            refreshVisibleCells()
        }

    /** Higher is quicker: the long press before a drag lasts 0.5 s / sensitivity. */
    var reorderingSensitivity: Float = 1f
        set(value) { field = if (value > 0) value else 1f }

    var reordering: Boolean = false
        private set

    /** `isReordering`. */
    val isReordering: Boolean get() = reordering

    var tagMoveHandler: ((fromIndex: Int, toIndex: Int) -> Unit)? = null
    var selectedTagDragHandler: ((index: Int, tag: CYLTag) -> Unit)? = null

    private fun canReorder(): Boolean = (allowsReordering || isEditing) && menuDataSource?.supportsMovingItems() == true

    /**
     * `collectionView(_:canMoveItemAt:)`: whether an item can be dragged, while reordering (`allowsReordering`) or
     * editing (an editable section), and never the "+ New tag" item.
     */
    fun canMoveItemAtIndexPath(indexPath: CYLIndexPath): Boolean = canMoveItemAt(indexPath)

    /**
     * `collectionView(_:moveItemAt:to:)`: moves an item as a drag does (the data source moves it, the delegate is told,
     * the list saves its editable sections when it has a cache).
     */
    fun moveItemAtIndexPath(sourceIndexPath: CYLIndexPath, toIndexPath: CYLIndexPath) = moveItem(sourceIndexPath, toIndexPath)

    private fun canMoveItemAt(indexPath: CYLIndexPath): Boolean =
        canReorder() && isValid(indexPath) && (allowsReordering || sectionAllowsEditing(indexPath.section)) &&
            itemTypeAt(indexPath) != CYLMenuItemType.CYLMenuItemTypeCreate

    override fun reportLongPress(indexPath: CYLIndexPath) {
        menuDelegate?.menuDidLongPressItemAtIndexPath(this, indexPath)
        val tag = tagAt(indexPath)
        if (tag != null) tagLongPressHandler?.invoke(indexPath.item, tag)
    }

    private var longPressActionValue: CYLTagLongPressAction = CYLTagLongPressActions.makeDefault()

    /**
     * What a long press on an item does: `CYLTagLongPressActions.first(reorder, report)` by default (reordering where the
     * list can reorder, else the long press is reported). Set another built-in action, a combination or your own.
     */
    var longPressAction: CYLTagLongPressAction
        get() = longPressActionValue
        set(value) {
            content.cancelDrag()
            dismissCallout()
            longPressActionValue = value
        }

    /** The item the current long press began on. */
    private var pressedIndexPath: CYLIndexPath? = null

    /** A long press began on an item: the action takes it when it can; true when it follows the finger. */
    private fun beginLongPress(indexPath: CYLIndexPath): Boolean {
        if (!isValid(indexPath)) return false
        pressedIndexPath = indexPath
        val action = longPressActionValue
        if (!action.canBegin(this, indexPath)) {
            pressedIndexPath = null
            return false
        }
        val follows = action.begin(this, indexPath)
        if (!follows) pressedIndexPath = null
        return follows
    }

    private var calloutPopup: android.widget.PopupWindow? = null

    // MARK: CYLTagLongPressHost

    override fun subtitleForItem(indexPath: CYLIndexPath): String? = menuDataSource?.menuSubtitleForItemAtIndexPath(indexPath)

    override fun showCallout(text: String, indexPath: CYLIndexPath) {
        dismissCallout()
        val cell = content.cellAt(indexPath) ?: return
        val bubble = CYLTagCalloutBubble(context, text)
        val display = android.graphics.Rect().also { getWindowVisibleDisplayFrame(it) }
        bubble.measure(MeasureSpec.makeMeasureSpec(display.width(), MeasureSpec.AT_MOST), MeasureSpec.makeMeasureSpec(display.height(), MeasureSpec.AT_MOST))
        val location = IntArray(2)
        cell.getLocationOnScreen(location)
        val cellCenterX = location[0] + cell.width / 2
        val margin = px(8f)
        val x = max(display.left + margin, min(display.right - margin - bubble.measuredWidth, cellCenterX - bubble.measuredWidth / 2))
        // The section header above a first-row tag stays visible: the bubble goes below the tag then, where there is room.
        val headerView = content.headerViewAt(indexPath.section)?.takeIf { it.isShown && it.height > 0 }
        val headerLocation = IntArray(2)
        headerView?.getLocationOnScreen(headerLocation)
        // Above the tag; below it when there is no room or when it would cover the header.
        val above = !CYLTagCalloutBubble.placesBelow(
            targetTop = location[1], targetBottom = location[1] + cell.height, height = bubble.measuredHeight,
            safeTop = display.top, bottomLimit = display.bottom, shadowMargin = px(6f),
            headerTop = headerView?.let { headerLocation[1] }, headerBottom = headerView?.let { headerLocation[1] + it.height })
        bubble.arrowUp = !above
        bubble.arrowCenter = (cellCenterX - x).toFloat()
        val y = if (above) location[1] - bubble.measuredHeight + px(6f) else location[1] + cell.height - px(6f)
        val popup = android.widget.PopupWindow(bubble, android.view.ViewGroup.LayoutParams.WRAP_CONTENT, android.view.ViewGroup.LayoutParams.WRAP_CONTENT, false)
        // The popup watches touches outside itself (a tap on blank space or on another view dismisses it), but the popup's own
        // outside-dismiss never runs: it made the callout vanish when the finger that began the long press lifted. An outside event
        // dismisses only while no gesture of the list is in progress; the list itself dismisses on its next touch down, a scroll,
        // a reload, another long press, and when it is hidden or detached.
        popup.isOutsideTouchable = true
        popup.setTouchInterceptor { _, event ->
            if (event.actionMasked != MotionEvent.ACTION_OUTSIDE) return@setTouchInterceptor false
            if (!touchInProgress) dismissCallout()
            true
        }
        popup.setBackgroundDrawable(null)
        popup.setOnDismissListener { if (calloutPopup === popup) calloutPopup = null }
        calloutPopup = popup
        popup.showAtLocation(this, android.view.Gravity.NO_GRAVITY, x, y)
        bubble.contentDescription = text
        bubble.announceForAccessibility(text)
    }

    /** The text of the callout that shows now, or null (for tests). */
    internal val calloutText: String? get() = (calloutPopup?.contentView as? CYLTagCalloutBubble)?.text?.toString()

    /** Whether a gesture of the list is in progress (down seen, up or cancel not yet): the callout ignores outside touches then. */
    private var touchInProgress = false

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> { dismissCallout(); touchInProgress = true }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> touchInProgress = false
        }
        return super.dispatchTouchEvent(event)
    }

    /** Hidden (this view or an ancestor, as a hidden fragment's view): the callout of a list nobody sees goes away. */
    override fun onVisibilityChanged(changedView: View, visibility: Int) {
        super.onVisibilityChanged(changedView, visibility)
        if (visibility != VISIBLE) dismissCallout()
    }

    /** The window is hidden (another activity, the app in the background): the callout goes away. */
    override fun onWindowVisibilityChanged(visibility: Int) {
        super.onWindowVisibilityChanged(visibility)
        if (visibility != VISIBLE) dismissCallout()
    }

    override fun dismissCallout() {
        val popup = calloutPopup ?: return
        calloutPopup = null
        popup.dismiss()
    }

    override fun canReorderItem(indexPath: CYLIndexPath): Boolean = canMoveItemAt(indexPath)

    override fun beginReordering(indexPath: CYLIndexPath) = content.beginDrag(indexPath)

    override fun endReordering(destination: CYLIndexPath?, moved: Boolean) {
        val source = pressedIndexPath
        pressedIndexPath = null
        if (source == null) return
        if (!moved || destination == null) reportLongPress(source) else moveItem(source, destination)
    }

    override fun cancelReordering() {
        pressedIndexPath = null
    }

    private fun reportSelectedDrag(indexPath: CYLIndexPath) {
        menuDelegate?.menuDidBeginDraggingSelectedItemAtIndexPath(this, indexPath)
        val tag = tagAt(indexPath)
        if (tag != null) selectedTagDragHandler?.invoke(indexPath.item, tag)
    }

    private fun moveItem(source: CYLIndexPath, destination: CYLIndexPath) {
        if (source == destination || !canReorder()) return
        menuDataSource?.menuMoveItemAtIndexPath(source, destination)
        val from = source.item
        val to = destination.item
        selection = selection.mapTo(LinkedHashSet()) { indexPath ->
            var item = indexPath.item
            if (indexPath.section == source.section) {
                item = when {
                    item == from -> to
                    from < to && item > from && item <= to -> item - 1
                    from > to && item >= to && item < from -> item + 1
                    else -> item
                }
            }
            CYLIndexPath(item, indexPath.section)
        }
        menuDelegate?.menuDidMoveItemAtIndexPath(this, source, destination)
        // The new order survives a relaunch when the list has a cache.
        saveEditableSectionsToCache()
        if (menuDataSource === _tagDataSource) tagMoveHandler?.invoke(from, to)
        post { reloadMenuData() }
    }

    /** Whether a tag may move to position `item`: a shown item, and not a create item, which keeps its place. */
    private fun isMoveTarget(section: Int, item: Int): Boolean = item >= 0 && item < numberOfVisibleItemsInSection(section) &&
        itemTypeAt(CYLIndexPath(item, section)) != CYLMenuItemType.CYLMenuItemTypeCreate

    private fun accessibilityMove(indexPath: CYLIndexPath, offset: Int): Boolean {
        val target = indexPath.item + offset
        if (!canMoveItemAt(indexPath) || !isMoveTarget(indexPath.section, target)) return false
        val destination = CYLIndexPath(target, indexPath.section)
        if (indexPath in selection) reportSelectedDrag(indexPath)
        moveItem(indexPath, destination)
        val announcement = String.format(CYLMenuLocalizedString("CYLMenuTagMoved", "Announced after a move").replace("%ld", "%d"), target + 1)
        post {
            content.cellAt(destination)?.sendAccessibilityEvent(AccessibilityEvent.TYPE_VIEW_FOCUSED)
            announceForAccessibility(announcement)
        }
        return true
    }

    private fun accessibilityActions(indexPath: CYLIndexPath): List<CYLAccessibilityAction> {
        val actions = ArrayList<CYLAccessibilityAction>()
        if (canMoveItemAt(indexPath)) {
            if (isMoveTarget(indexPath.section, indexPath.item - 1)) actions.add(CYLAccessibilityAction(CYLMenuLocalizedString("CYLMenuMoveTagEarlier", "Moves a tag one place earlier")) { accessibilityMove(indexPath, -1) })
            if (isMoveTarget(indexPath.section, indexPath.item + 1)) actions.add(CYLAccessibilityAction(CYLMenuLocalizedString("CYLMenuMoveTagLater", "Moves a tag one place later")) { accessibilityMove(indexPath, 1) })
        }
        val reportsLongPress = menuDelegate?.handlesLongPress() == true || (tagLongPressHandler != null && tagAt(indexPath) != null)
        if (reportsLongPress) {
            val name = longPressAccessibilityActionName?.takeIf { it.isNotEmpty() } ?: CYLMenuLocalizedString("CYLMenuLongPress", "Does what a long press does")
            actions.add(CYLAccessibilityAction(name) { reportLongPress(indexPath); true })
        }
        return actions
    }

    // MARK: More tag methods (AndroidTagView)

    fun replaceTags(tags: List<CYLTag>) {
        showTags().tags = tags
        selection.clear()
        reloadMenuData()
    }

    fun setTagsWithTitles(titles: List<String>) = setTagsWithTitles(titles, emptyList())

    fun setTagsWithTitles(titles: List<String>, colors: List<CYLTagColors>) {
        replaceTags(titles.mapIndexed { index, title -> CYLTag(title).also { tag -> colors.getOrNull(index)?.let { tag.colors = it } } })
    }

    /**
     * `-setTagsWithCharactersOfText:`: one tag per character of `text`, in order: each grapheme (a letter, a Chinese
     * character, an emoji, a space) is one tag, as the word picker's cells (`CYLMenuStyle.wordPicker()`). Unlike the
     * first `setTagsWithTitles`, it keeps `selectionMode` (a word picker selects several cells).
     */
    fun setTagsWithCharactersOfText(text: String) {
        val mode = selectionMode
        setTagsWithTitles(Regex("\\X").findAll(text).map { it.value }.toList())
        selectionMode = mode
    }

    /** `selectedText`: the titles of the selected items joined in item order (a word picker's picked characters). */
    val selectedText: String
        get() = selectedTitles.joinToString("")

    /**
     * `-selectItemsFromIndexPath:throughIndexPath:`: selects every selectable item from `start` through `end` (either
     * order), in item order across sections, as a smear over them does, without calling the delegate. Needs multiple
     * selection.
     */
    fun selectItemsFromIndexPath(start: CYLIndexPath, throughIndexPath: CYLIndexPath) {
        if (selectionMode != CYLMenuSelectionMode.CYLMenuSelectionModeMultiple || !isValid(start) || !isValid(throughIndexPath)) return
        val result = smearedSelection(selection, start, throughIndexPath, true)
        selection.clear()
        selection.addAll(result)
        refreshVisibleCells()
    }

    /**
     * `allowsSmearSelection`: a finger dragged across the items selects them ("smearing", as WeChat's 涂抹选择填入词): the
     * drag starts on the item it touched down on and selects every item from it to the item under the finger, in item
     * order, or deselects them when that item was already selected. A tap still toggles one item, so TalkBack and Switch
     * Access select the same items. Needs multiple selection; a drag that starts between items scrolls. The delegate
     * gets `menuDidChangeSelectedItems`. False by default; `CYLMenuStyle.wordPicker()` is the matching look.
     */
    var allowsSmearSelection: Boolean = false

    /** The current smear: the selection it began with, its first item and whether it selects. */
    private class Smear(val base: Set<CYLIndexPath>, val anchor: CYLIndexPath, val selects: Boolean)

    private var smear: Smear? = null

    /** Every item in order across sections (the order a smear follows). */
    private fun itemIndexPathsInOrder(): List<CYLIndexPath> {
        val source = menuDataSource ?: return emptyList()
        return (0 until source.numberOfSectionsInMenu()).flatMap { section ->
            (0 until source.menuNumberOfItemsInSection(section)).map { CYLIndexPath(it, section) }
        }
    }

    /** `base` with the items from `anchor` to `end` (item order) selected, or deselected when `selects` is false. */
    private fun smearedSelection(base: Set<CYLIndexPath>, anchor: CYLIndexPath, end: CYLIndexPath, selects: Boolean): LinkedHashSet<CYLIndexPath> {
        val order = itemIndexPathsInOrder()
        val result = LinkedHashSet(base)
        val a = order.indexOf(anchor)
        val b = order.indexOf(end)
        if (a < 0 || b < 0) return result
        for (indexPath in order.subList(min(a, b), max(a, b) + 1)) {
            if (!isSelectableAt(indexPath) || itemTypeAt(indexPath) == CYLMenuItemType.CYLMenuItemTypeCreate) continue
            if (isEmptyItemAt(indexPath)) continue
            if (selects) result.add(indexPath) else result.remove(indexPath)
        }
        return result
    }

    /** Whether a smear may start on `indexPath`: smear selection on, multiple selection, not editing, a selectable tag. */
    private fun canSmearFrom(indexPath: CYLIndexPath): Boolean =
        allowsSmearSelection && selectionMode == CYLMenuSelectionMode.CYLMenuSelectionModeMultiple && !isEditing &&
            isValid(indexPath) && isSelectableAt(indexPath) && itemTypeAt(indexPath) != CYLMenuItemType.CYLMenuItemTypeCreate

    /** Starts a smear on `indexPath` (the touched-down item). */
    private fun beginSmear(indexPath: CYLIndexPath) {
        smear = Smear(LinkedHashSet(selection), indexPath, indexPath !in selection)
        menuDelegate?.menuDidChangeSmearing(this, true)
        applySmear(indexPath)
    }

    /** The selection the smear began with, with the items from its first item to `indexPath` changed. */
    private fun applySmear(indexPath: CYLIndexPath) {
        val current = smear ?: return
        val smeared = smearedSelection(current.base, current.anchor, indexPath, current.selects)
        if (smeared == selection) return
        selection.clear()
        selection.addAll(smeared)
        refreshVisibleCells()
        menuDelegate?.menuDidChangeSelectedItems(this, selectedIndexPaths)
    }

    fun addTagWithTitle(title: String) = addTag(CYLTag(title))

    fun insertTagWithTitle(title: String, atIndex: Int) = insertTag(CYLTag(title), atIndex)

    /** `-removeTagsAtIndexes:`. */
    fun removeTagsAtIndexes(indexes: Collection<Int>) {
        val source = showTags()
        for (index in indexes.distinct().sortedDescending()) {
            if (index in source.tags.indices) {
                source.removeTagAtIndex(index)
                removeSelection(CYLIndexPath(index, 0))
            }
        }
        reloadMenuData()
    }

    fun toggleSelectionOfItemAtIndexPath(indexPath: CYLIndexPath) {
        if (indexPath in selection) {
            deselectItemAtIndexPath(indexPath)
        } else if (selectionMode == CYLMenuSelectionMode.CYLMenuSelectionModeNone) {
            if (isValid(indexPath) && isSelectableAt(indexPath)) {
                applySelection(indexPath, null)
                refreshVisibleCells()
            }
        } else {
            selectItemAtIndexPath(indexPath)
        }
    }

    val selectedTitles: List<String>
        get() = selectedIndexPaths.map { menuDataSource?.menuTitleForItemAtIndexPath(it).orEmpty() }

    // MARK: Selection

    /** The selected items, sorted; setting an invalid one throws, as on iOS. */
    var selectedIndexPaths: List<CYLIndexPath>
        get() = selection.sorted()
        set(value) {
            selection.clear()
            if (selectionMode != CYLMenuSelectionMode.CYLMenuSelectionModeNone) {
                for (indexPath in value) {
                    require(isValid(indexPath)) { "Invalid menu selection: $indexPath" }
                    if (isSelectableAt(indexPath)) applySelection(indexPath, null)
                }
            }
            refreshVisibleCells()
        }

    fun selectItemAtIndexPath(indexPath: CYLIndexPath) {
        if (selectionMode == CYLMenuSelectionMode.CYLMenuSelectionModeNone || !isValid(indexPath) || !isSelectableAt(indexPath)) return
        applySelection(indexPath, null)
        refreshVisibleCells()
    }

    fun deselectItemAtIndexPath(indexPath: CYLIndexPath) {
        selection.remove(indexPath)
        refreshVisibleCells()
    }

    fun deselectAllItems() {
        selection.clear()
        refreshVisibleCells()
    }

    private fun applySelection(indexPath: CYLIndexPath, removed: MutableList<CYLIndexPath>?) {
        val exclusive = isExclusiveAt(indexPath)
        for (other in selection.toList()) {
            if (other.section != indexPath.section || other == indexPath) continue
            if (selectionMode == CYLMenuSelectionMode.CYLMenuSelectionModeSingle || exclusive || isExclusiveAt(other)) {
                selection.remove(other)
                removed?.add(other)
            }
        }
        selection.add(indexPath)
    }

    private fun selectedCount(section: Int): Int = selection.count { it.section == section }

    private fun handleTap(indexPath: CYLIndexPath) {
        dismissCallout()
        if (!isEnabledAt(indexPath)) return
        val delegate = menuDelegate
        if (delegate != null && !delegate.menuShouldSelectItemAtIndexPath(this, indexPath)) return
        if (itemTypeAt(indexPath) == CYLMenuItemType.CYLMenuItemTypeCreate && delegate != null) {
            delegate.menuDidRequestNewItemWithName(this, menuDataSource?.menuTitleForItemAtIndexPath(indexPath).orEmpty(), indexPath)
            return
        }
        val removed = ArrayList<CYLIndexPath>()
        var selected = false
        val selectable = isSelectableAt(indexPath)
        when (if (selectable) selectionMode else CYLMenuSelectionMode.CYLMenuSelectionModeNone) {
            CYLMenuSelectionMode.CYLMenuSelectionModeNone -> selected = true
            else -> if (indexPath in selection) {
                if (allowsEmptySelection || selectedCount(indexPath.section) > 1) {
                    selection.remove(indexPath)
                    removed.add(indexPath)
                }
            } else {
                applySelection(indexPath, removed)
                selected = true
            }
        }
        refreshVisibleCells()
        if (selected) content.cellAt(indexPath)?.button?.playAnimation()
        removed.forEach { delegate?.menuDidDeselectItemAtIndexPath(this, it) }
        if (selected) delegate?.menuDidSelectItemAtIndexPath(this, indexPath)
        val changed = removed.isNotEmpty() || (selected && selectable && selectionMode != CYLMenuSelectionMode.CYLMenuSelectionModeNone)
        if (changed) delegate?.menuDidChangeSelectedItems(this, selectedIndexPaths)
        val tag = tagAt(indexPath)
        if (tag != null) tagClickHandler?.invoke(indexPath.item, tag)
    }

    // MARK: Folding

    private fun canFoldRowCount(rowCount: Int): Boolean {
        // Editing shows every item, so each one can be deleted or dragged.
        if (isEditing) return false
        val folds = _foldStyle == CYLMenuFoldStyle.CYLMenuFoldStyleTruncate || _foldControl.position != CYLMenuFoldControlPosition.NONE
        return folds && defaultVisibleRows > 0 && rowCount > defaultVisibleRows
    }

    fun canFoldSection(section: Int): Boolean {
        measureIfNeeded()
        // Without a known width every tag is laid out in a row of its own: that is no layout, so nothing can need a fold yet.
        if (currentWidth() <= 0f) return false
        return section in rows.indices && canFoldRowCount(rows[section].size)
    }

    fun numberOfRowsInSection(section: Int): Int {
        measureIfNeeded()
        return rows.getOrNull(section)?.size ?: 0
    }

    fun isSectionExpanded(section: Int): Boolean = section in expandedSections

    fun numberOfVisibleItemsInSection(section: Int): Int {
        measureIfNeeded()
        if (section !in titles.indices) return 0
        val total = titles[section].size
        if (section !in rows.indices || !canFoldSection(section) || isSectionExpanded(section)) return total
        val fold = if (foldIsInline() && section in itemWidths.indices) inlineFoldSize(section, false) else null
        return collapsedItemCount(itemWidths.getOrNull(section) ?: emptyList(), ownHeights.getOrNull(section) ?: emptyList(),
            rows[section], total, contentWidthFor(measuredContentWidth), fold)
    }

    /**
     * The items a collapsed section shows: its first `defaultVisibleRows` rows; with the inline fold cell (`fold`), the
     * last of those rows keeps only the items that leave the cell the room (it joins that row first), so the hidden items
     * are no members of any displayed row.
     */
    private fun collapsedItemCount(widths: List<Float>, heights: List<Float>, sectionRows: List<Int>, total: Int,
                                   contentWidth: Float, fold: CYLSize?): Int {
        var visible = 0
        var lastRowCount = 0
        for (row in 0 until min(defaultVisibleRows, sectionRows.size)) {
            lastRowCount = sectionRows[row]
            visible += lastRowCount
        }
        visible = min(visible, total)
        if (fold != null && lastRowCount > 0) {
            val spacing = listStyle.interitemSpacing
            var used = 0f
            var shown = 0
            for (item in visible - lastRowCount until visible) {
                if (widths[item] != CYLHiddenItemWidth) {
                    used += (if (used > 0f) spacing else 0f) + widths[item]
                    shown++
                }
            }
            // At least one shown tag stays beside the cell: a hidden item in the row does not count as one.
            // The row's tallest tag sets the cell's width, so it changes as tags leave the row.
            while (shown > 1 &&
                used + spacing + inlineFoldWidth(fold, heights.take(visible).takeLast(lastRowCount)) > contentWidth) {
                if (widths[visible - 1] != CYLHiddenItemWidth) {
                    used -= widths[visible - 1] + spacing
                    shown--
                }
                lastRowCount--
                visible--
            }
        }
        return visible
    }

    fun setExpanded(expanded: Boolean, forSection: Int, animated: Boolean) {
        if (forSection !in titles.indices || expanded == isSectionExpanded(forSection)) return
        if (expanded) expandedSections.add(forSection) else expandedSections.remove(forSection)
        content.rebuild(animated && isAttachedToWindow && !CYLAccessibility.isReduceMotionEnabled(context))
        requestLayout()
        updateContentHeight()
        post { content.foldControlIn(forSection)?.sendAccessibilityEvent(AccessibilityEvent.TYPE_VIEW_FOCUSED) }
        menuDelegate?.menuDidChangeExpanded(this, expanded, forSection)
    }

    private fun foldAccessibilityLabel(section: Int): String {
        val titled = _foldControl.position != CYLMenuFoldControlPosition.NONE
        val action = if (isSectionExpanded(section)) (if (titled) _foldControl.collapseTitle else listStyle.collapseTitle)
        else (if (titled) _foldControl.title else listStyle.expandTitle)
        val title = menuDataSource?.menuTitleForSection(section).orEmpty()
        return if (title.isNotEmpty()) "$title ${action.orEmpty()}" else action.orEmpty()
    }

    private fun toggleSection(section: Int) = setExpanded(!isSectionExpanded(section), section, true)

    /** `-scrollToSection:animated:`. */
    fun scrollToSection(section: Int, animated: Boolean) {
        val top = content.sectionTop(section) ?: return
        scrollTo(top, animated)
    }

    /** `-scrollToItemAtIndexPath:animated:`: centers a visible item. */
    fun scrollToItemAtIndexPath(indexPath: CYLIndexPath, animated: Boolean) {
        if (!isValid(indexPath) || indexPath.item >= numberOfVisibleItemsInSection(indexPath.section)) return
        val frame = content.frameOf(indexPath) ?: return
        val visible = (scrollView.height - scrollView.paddingBottom) / density
        scrollTo(frame.y + frame.height / 2 - visible / 2, animated)
    }

    private fun scrollTo(dp: Float, animated: Boolean) {
        val maxOffset = max(0, content.measuredHeight + scrollView.paddingBottom - scrollView.height)
        val y = px(dp).coerceIn(0, maxOffset)
        if (animated && !CYLAccessibility.isReduceMotionEnabled(context)) scrollView.smoothScrollTo(0, y) else scrollView.scrollTo(0, y)
    }

    // MARK: Cells

    private fun refreshVisibleCells() {
        content.refresh()
        // Every selection change ends here. A selected tag rests on the last frame, so its saved frame is dropped now, not
        // when it gets a cell again: it may be deselected before that.
        content.forgetHeldFrames(selection)
    }

    /**
     * Issue #9 (view reuse): `playsAnimationsOnDisplay` plays a cell's icon once the cell is in the list; during a user scroll it
     * waits for the scroll to end (a reused cell does not start, then pause at once).
     */
    private fun playOnDisplay(cell: CYLTagListCell) {
        val button = cell.button
        if (!playsOnDisplayNow || button.animationURL == null || button.cylAnimationRunning) return
        if (CYLTagScrollPause.of(button)?.playWhenScrollEnds(button) != true) button.playAnimation()
    }

    /** `playNow`: false while a reused cell is bound before it joins the list ([playOnDisplay] plays it then). */
    private fun configureCell(cell: CYLTagListCell, indexPath: CYLIndexPath, playNow: Boolean = true) {
        if (!isValid(indexPath)) return
        cell.button.itemGlassBackdropSource = backdropSource
        // Before the bind makes the animation view: the cell may not be inside this list yet.
        if (cell.button.animationContentModeHost?.get() !== this) cell.button.animationContentModeHost = contentModeHost
        if (cell is CYLTagCreateCell) {
            cell.configureWithName(menuDataSource?.menuTitleForItemAtIndexPath(indexPath), styleForItem(indexPath), isEnabledAt(indexPath))
            return
        }
        // Issue #9 (owner's decision): a tag bound during a user scroll loads its animation when the scroll ends.
        val url = animationURLAt(indexPath)
        val held = heldFrameFor(cell, indexPath, url, playNow)
        cell.button.pausesAnimationWhileScrolling = pausesAnimationsWhileScrolling
        // Not a cell that already shows this animation (a refresh of the shown cells during a scroll, as after a selection
        // change): deferring it would replace a loaded icon by its still and load it again when the scroll ends.
        // A saved frame past the start without a picture can only be shown by the loaded icon: it loads now. At the start
        // (also every engine that reports no frame: Rive, SVGA, GIF) a still of the file can stand in until the scroll ends.
        val deferredURL = url?.takeIf {
            scrollPause.isUserScrolling && pausesAnimationsWhileScrolling && cell.button.animationURL != it.toString() &&
                (held == null || held.still != null || held.progress <= 0f)
        }
        cell.configureWithTitle(titles[indexPath.section][indexPath.item], imageAt(indexPath), selectedImageAt(indexPath),
            if (deferredURL != null) null else url, styleForItem(indexPath), indexPath in selection, isEnabledAt(indexPath))
        if (!playNow) cell.button.heldFrame = held
        // Before the deferral: the resting frame is part of what the stand-in's still is looked up with.
        // Only a change: the assignment moves the player to it, away from a frame the scroll paused.
        val resting = restingProgressAt(indexPath)
        if (cell.button.animationRestingProgress != resting) cell.button.animationRestingProgress = resting
        if (deferredURL != null) {
            scrollPause.loadWhenScrollEnds(cell.button, deferredURL.toString(), playsOnDisplayNow, requiresStill = held != null)
        }
        cell.configureBadge(badgeValueAt(indexPath), badgeAttributesAt(indexPath),
            menuDataSource?.menuBadgeAccessibilityLabelForItemAtIndexPath(indexPath))
        cell.button.cylApplyListAnimationSpeed(animationSpeed)
        cell.button.animationLoops = animationLoops
        cell.button.pausesAnimationWhileScrolling = pausesAnimationsWhileScrolling
        if (playNow) playOnDisplay(cell)
        val deletable = isDeletableAt(indexPath) && isEnabledAt(indexPath)
        cell.deletable = deletable
        cell.deleteHandler = if (deletable) ({ deleteItemAtIndexPath(indexPath) }) else null
        val renamable = deletable && isRenamableAt(indexPath)
        cell.isRenamable = renamable
        cell.renamesOnTitleTap = renamable && renamesOnTitleTapWhileEditing
        cell.renameHandler = if (renamable) ({ beginRenamingItemAtIndexPath(indexPath) }) else null
        cell.additionalAccessibilityActions = accessibilityActions(indexPath)
        // A screen-reader user rarely long-presses: the subtitle is the hint when the data source gives none.
        (menuDataSource?.menuAccessibilityHintForItemAtIndexPath(indexPath) ?: subtitleForItem(indexPath))?.let { cell.accessibilityHint = it }
    }

    /**
     * The saved frame a cell shows as it is bound: its button's own when the cell is already shown (`playNow`), else the one
     * its item was saved with. None for a selected tag, which rests on the last frame.
     */
    private fun heldFrameFor(cell: CYLTagListCell, indexPath: CYLIndexPath, url: Uri?, playNow: Boolean): CYLTagHeldFrame? {
        val frameKey = url?.let { CYLTagHeldFrames.Key(indexPath, titles[indexPath.section][indexPath.item], it.toString()) }
        content.rememberItem(cell, frameKey)
        val saved = if (playNow) cell.button.heldFrame else frameKey?.let { content.takeHeldFrame(it) }
        return saved.takeIf { indexPath !in selection }
    }

    /** Puts a cell back in its resting state before it goes to the pool: no press, no drag offset, no animation. */
    private fun prepareCellForPool(cell: CYLTagListCell) {
        // Only when pressed: the setter redraws the tag's whole appearance and asks for a layout of the whole list.
        if (cell.isPressed) cell.isPressed = false
        cell.animate().cancel()
        cell.scaleX = 1f
        cell.scaleY = 1f
        cell.translationX = 0f
        cell.translationY = 0f
        // The frame is read before the stop, which goes back to the resting one.
        content.saveHeldFrame(cell)
        // Before the cell leaves the list: the scroll pause forgets the button, so nothing resumes it in the pool.
        cell.button.stopAnimation()
        cell.button.heldFrame = null
        cell.prepareForReuse()
    }

    private fun configureFoldCell(cell: CYLTagFoldCell, section: Int, animated: Boolean) {
        cell.foldButton.itemGlassBackdropSource = backdropSource
        val expanded = isSectionExpanded(section)
        cell.configureWithFoldControl(displayedFoldControl(), styleForSection(section), expanded, animated)
        cell.contentDescription = foldAccessibilityLabel(section)
        CYLAccessibilityNode.apply(cell, true, null, if (expanded) null else CYLMenuLocalizedString("CYLMenuExpandHint", "Shows every tag"), emptyList())
    }

    /** `onBand`: the button sits in a header with a band, so the tint is chosen against the band color. */
    private fun configureFoldButton(button: CYLTagFoldButton, section: Int, expanded: Boolean, animated: Boolean, onBand: Boolean = false) {
        button.itemGlassBackdropSource = backdropSource
        button.applyFoldControl(displayedFoldControl(), listStyle.resolvedFoldControlColor(context, onBand), expanded, animated)
        button.contentDescription = foldAccessibilityLabel(section)
        CYLAccessibilityNode.apply(button, true, null, if (expanded) null else CYLMenuLocalizedString("CYLMenuExpandHint", "Shows every tag"), emptyList())
    }

    /**
     * The scrolled content: section headers, tag cells, inline fold cells and footers, laid out like the iOS collection
     * view with the left-aligned flow layout.
     */
    private inner class ContentView(context: Context) : ViewGroup(context) {
        val layout = CYLCollectionViewLeftAlignedLayout()
        /**
         * Issue #9 (view reuse): the tag cells, only near the screen; every item's frame comes from the model (computeFrames).
         * Type 1 is the create item's cell. A cell is bound with playNow false and plays once it is in the list.
         */
        private val heldFrames = CYLTagHeldFrames()
        /** The item each shown cell is bound to (the recycler has forgotten it when the cell is recycled). */
        private val frameKeys = java.util.WeakHashMap<CYLTagListCell, CYLTagHeldFrames.Key>()

        fun rememberItem(cell: CYLTagListCell, key: CYLTagHeldFrames.Key?) {
            if (key == null) frameKeys.remove(cell) else frameKeys[cell] = key
        }

        fun takeHeldFrame(key: CYLTagHeldFrames.Key): CYLTagHeldFrame? = heldFrames.take(key)

        fun saveHeldFrame(cell: CYLTagListCell) {
            val key = frameKeys.remove(cell) ?: return
            heldFrames.put(key, cell.button.captureHeldFrame())
        }

        fun forgetHeldFrames() = heldFrames.clear()

        fun forgetHeldFrames(indexPaths: Set<CYLIndexPath>) = heldFrames.remove(indexPaths)

        private val cells = CYLCellRecycler<CYLTagListCell>(this,
            attach = { addViewInLayout(it, -1, generateDefaultLayoutParams(), true) },
            typeOf = { if (itemTypeAt(it) == CYLMenuItemType.CYLMenuItemTypeCreate) 1 else 0 },
            create = { type -> (if (type == 1) CYLTagCreateCell(context) else CYLTagListCell(context)).also { attachGestures(it) } },
            bind = { cell, indexPath -> configureCell(cell, indexPath, playNow = false) },
            didAttach = { cell, _ -> playOnDisplay(cell) },
            willRecycle = { prepareCellForPool(it) },
            didUpdate = { updateSectionViews() },
            holdLayout = { layoutHeld = it },
            hostVisibleRange = { hostVisibleRangeInContent() })
        /** [hostVisibleRect] in this content's px (below the title, plus the list's own scroll), or null. */
        private fun hostVisibleRangeInContent(): Pair<Int, Int>? {
            val rect = hostVisibleRect ?: return null
            val offset = scrollView.scrollY - px(titleHeight())
            return (px(rect.y) + offset) to (px(rect.maxY) + offset)
        }

        /** True while the recycler binds cells: their layout requests do not lay out every frame again (issue #9). */
        private var layoutHeld = false

        /** Above 0 while the list itself changes the content (rebuild, refresh, a drop): its layout requests go up as usual. */
        private var ownLayoutChanges = 0
        private var childLayoutPosted = false

        private inline fun <T> ownLayoutChange(body: () -> T): T {
            ownLayoutChanges++
            try { return body() } finally { ownLayoutChanges-- }
        }

        override fun requestLayout() {
            if (layoutHeld) return
            // Issue #9: a child's own request (an animated icon that finished loading, a title that changed) needs only that child
            // measured and placed again: its frame comes from the model. Going up, it measured the whole list again (every section
            // title and every frame; ×50 animations, 2,200 tags), once per icon loaded while scrolling.
            if (ownLayoutChanges == 0 && isLaidOut && !isInLayout && childRequestedLayout()) {
                if (!childLayoutPosted) {
                    childLayoutPosted = true
                    post(layOutRequestedChildren)
                }
                return
            }
            super.requestLayout()
        }

        /**
         * True when only fixed-size children asked: tag cells, inline fold cells and glass boards. A header (an app's accessory
         * view), a footer or the add-item view can change a height, so their requests lay out the whole list as before.
         */
        private fun childRequestedLayout(): Boolean {
            var any = false
            for (index in 0 until childCount) {
                val child = getChildAt(index)
                if (!child.isLayoutRequested) continue
                if (child !is CYLTagListCell && child !is CYLTagFoldCell && child !is CYLAnimatedItemView) return false
                any = true
            }
            return any
        }

        /**
         * Measures and places again, at their model frames, the children that asked for a layout. A child it cannot place
         * (the cell being dragged, or one without a frame) keeps its request, and so did every later request take this
         * path and never reach the list: then the whole list is laid out, as before issue #9 (PR #74 review).
         */
        private val layOutRequestedChildren = Runnable {
            childLayoutPosted = false
            var skipped = false
            for (index in 0 until childCount) {
                val child = getChildAt(index)
                if (!child.isLayoutRequested) continue
                val frame = if (child === dragCell) null
                    else frames[child] ?: (child as? CYLTagListCell)?.let { cell -> cells.keyOf(cell)?.let { cells.frameOf(it) } }
                if (frame == null) {
                    skipped = true
                    continue
                }
                cells.layOut(child, frame)
            }
            if (skipped) ownLayoutChange { requestLayout() }
        }
        private val foldCells = HashMap<Int, CYLTagFoldCell>()
        private val headers = HashMap<Int, HeaderView>()
        private val footers = HashMap<Int, FooterView>()
        /** The Liquid Glass behind each section's tags while the card is glass (the library's glass drawing), by section. */
        private val glassCards = HashMap<Int, CYLAnimatedItemView>()
        private val frames = HashMap<View, CYLRect>()
        private val sectionTops = HashMap<Int, Float>()
        /**
         * Issue #9: the frames of each section's header, inline fold cell, footer and glass board, from the model. Their views
         * exist only for the sections near the screen ([updateSectionViews]); ×100 animations has 1,000 sections.
         */
        private val sectionViewFrames = HashMap<Int, CYLSectionViewFrames>()
        /** Whether the section cards are Liquid Glass boards (set by `rebuild`). */
        private var glassCardMode = false
        /** Whether fold cells made now animate their fold control (a rebuild after a tap). */
        private var foldAnimated = false
        private var totalHeight = 0f
        private var dragCell: CYLTagListCell? = null
        private var dragIndexPath: CYLIndexPath? = null
        private var dragStart = CYLPoint()
        private var dragMoved = false
        /** The cell and the point the current long press began on, for the reordering action. */
        private var pressCell: CYLTagListCell? = null
        private var pressStart = CYLPoint()

        /** Reordering picks the item up: the cell grows and follows the finger (the long-press action `reorder`). */
        fun beginDrag(indexPath: CYLIndexPath) {
            val cell = pressCell ?: return
            reordering = true
            menuDelegate?.menuDidChangeReordering(this@CYLTagListView, true)
            dragCell = cell
            dragIndexPath = indexPath
            dragStart = pressStart
            dragMoved = false
            cells.pinned = cell
            cell.bringToFront()
            cell.animate().scaleX(1.1f).scaleY(1.1f).setDuration(120).start()
            parent?.requestDisallowInterceptTouchEvent(true)
            if (indexPath in selection) reportSelectedDrag(indexPath)
        }

        /** Puts a cell that was picked up back without moving anything. */
        fun cancelDrag() {
            if (dragCell != null) finishDrag(false)
        }

        /** The cell of a tag near the screen, or null (issue #9: the cells far from the screen do not exist). */
        fun cellAt(indexPath: CYLIndexPath): CYLTagListCell? = cells.cellAt(indexPath)

        /** The section's header view, or null (no title row, or the section is not built). */
        fun headerViewAt(section: Int): View? = headers[section]

        /** The buttons of the cells shown now; a cell bound later gets the list's values from configureCell. */
        fun forEachTagButton(body: (CYLTagButton) -> Unit) {
            for (cell in cells.liveCells) body(cell.button)
        }

        /** Moves the cell window to the current scroll position. */
        fun updateWindow() = cells.update()

        /** The item's frame from the model (dp), whether its cell exists or not. */
        fun frameOf(indexPath: CYLIndexPath): CYLRect? = cells.frameOf(indexPath)

        fun sectionTop(section: Int): Float? = sectionTops[section]

        fun foldControlIn(section: Int): View? = foldCells[section] ?: footers[section]?.foldButton ?: headers[section]?.foldButton?.takeIf { it.visibility == VISIBLE }

        fun layoutHeight(): Float = totalHeight

        /** The card, header band and divider of each section, from the last `computeFrames`. */
        val sectionFrames = ArrayList<CYLTagListSectionFrame>()

        /**
         * The frames of one section. `column` is the board's column ([boardColumnAt]); it and the header edges are leading-based (the column's x is the leading inset, the
         * divider's `left` inset the leading one); right to left (`rtl`) mirrors the card, the band and the divider inside
         * `width`, so with symmetric insets they are unchanged and with asymmetric ones they swap sides like the tags.
         * `headerInsetLeft` / `headerInsetRight` stay the leading / trailing distances of the title.
         */
        private fun sectionFrameOf(
            section: Int, top: Float, height: Float, header: Float, column: CYLRect, cardY: Float, cardBottom: Float,
            headerEdges: Pair<Float, Float>, width: Float, rtl: Boolean, hasItems: Boolean,
        ): CYLTagListSectionFrame {
            val style = listStyle
            fun mirrored(rect: CYLRect?): CYLRect? = if (!rtl || rect == null) rect else CYLRect(width - rect.maxX, rect.y, rect.width, rect.height)
            // A section without items (no tag and no inline fold cell) has no card, as iOS (CYLTagListLayout.cardAttributes); it keeps its space.
            val card = mirrored(if (style.isInsetGrouped && hasItems) CYLRect(column.x, cardY, column.width, cardBottom - cardY) else null)
            val band = mirrored(if (header > 0f && style.headerBackgroundColor != null) CYLRect(column.x, top, column.width, header) else null)
            var separator: CYLRect? = null
            if (header > 0f && style.headerSeparatorStyle == CYLHeaderSeparatorStyle.CYLHeaderSeparatorStyleLine && style.headerSeparatorThickness > 0f) {
                val separatorInsets = style.headerSeparatorInsets
                val left = column.x + (separatorInsets?.left ?: 0f)
                val right = column.x + column.width - (separatorInsets?.right ?: 0f)
                val thickness = min(style.headerSeparatorThickness, header)
                separator = mirrored(CYLRect(left, top + header - thickness, max(0f, right - left), thickness))
            }
            return CYLTagListSectionFrame(section, top, height, header, card, band, separator, headerEdges.first, headerEdges.second)
        }

        /** The glass of a card: not touchable, hidden from accessibility, tinted with `sectionBackgroundColor` when it is set. */
        private fun makeGlassCard(): CYLAnimatedItemView = CYLAnimatedItemView(context).apply {
            isClickable = false
            isFocusable = false
            importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
            itemBackgroundStyle = CYLAnimatedItemBackgroundStyle.LiquidGlass
            itemBackgroundColor = listStyle.sectionBackgroundColor
            itemCornerRadius = listStyle.sectionCornerRadius
            itemGlassBackdropSource = backdropSource
        }

        /** Forwards `backdropSource` to the glass hosts already shown: the tags, the fold controls and the section boards. */
        fun applyBackdropSource() {
            val source = backdropSource
            for (cell in cells.liveCells) cell.button.itemGlassBackdropSource = source
            for (cell in foldCells.values) cell.foldButton.itemGlassBackdropSource = source
            for (header in headers.values) header.foldButton.itemGlassBackdropSource = source
            for (footer in footers.values) footer.foldButton.itemGlassBackdropSource = source
            for (board in glassCards.values) board.itemGlassBackdropSource = source
        }

        /** Invalidates the glass layer of every host shown (see `resampleGlassWhenMoved`): the tags, fold controls and boards. */
        fun invalidateGlassHosts() {
            for (cell in cells.liveCells) cell.button.itemLiquidGlassView?.invalidate()
            for (cell in foldCells.values) cell.foldButton.itemLiquidGlassView?.invalidate()
            for (header in headers.values) header.foldButton.itemLiquidGlassView?.invalidate()
            for (footer in footers.values) footer.foldButton.itemLiquidGlassView?.invalidate()
            for (board in glassCards.values) board.itemLiquidGlassView?.invalidate()
        }

        init {
            // The cards, bands and dividers are drawn behind the headers and tags (onDraw runs before the children).
            setWillNotDraw(false)
        }

        override fun onDraw(canvas: android.graphics.Canvas) {
            val style = listStyle
            val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG)
            fun fill(rect: CYLRect?, color: Int, radius: Float) {
                if (rect == null) return
                paint.color = color
                val box = android.graphics.RectF(rect.x * density, rect.y * density, rect.maxX * density, rect.maxY * density)
                canvas.drawRoundRect(box, radius * density, radius * density, paint)
            }
            for (frame in sectionFrames) {
                fill(frame.headerBand, style.headerBackgroundColor ?: CYLColor.CLEAR, style.headerCornerRadius)
                if (!glassCardMode) fill(frame.card, style.resolvedSectionBackgroundColor(context), style.sectionCornerRadius)
                fill(frame.headerSeparator, style.resolvedHeaderSeparatorColor(context), 0f)
            }
        }

        fun rebuild(animated: Boolean = false) = ownLayoutChange { rebuildContent(animated) }

        private fun rebuildContent(animated: Boolean) {
            // The cells go to the pool (stopped) while they are still in the list; the window binds them again below.
            cells.recycleAll()
            removeAllViews()
            foldCells.clear()
            headers.clear()
            footers.clear()
            glassCards.clear()
            glassCardMode = listStyle.isInsetGrouped && listStyle.resolvedSectionBackgroundStyle == CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
            if (showsAddItemView()) {
                (addItemView.parent as? ViewGroup)?.removeView(addItemView)
                addView(addItemView)
            }
            computeFrames()
            // The cells near the screen exist at once (tagButtonAtIndexPath right after a reload, before the next layout); the
            // section views follow in didUpdate.
            foldAnimated = animated
            cells.update(force = true)
            foldAnimated = false
            if (animated) {
                alpha = 0.6f
                animate().alpha(1f).setDuration(200).start()
            }
        }

        fun refresh() = ownLayoutChange {
            for ((indexPath, cell) in cells.liveEntries) configureCell(cell, indexPath)
            for ((section, cell) in foldCells) configureFoldCell(cell, section, false)
            computeFrames()
            requestLayout()
        }

        private fun computeFrames() {
            frames.clear()
            sectionTops.clear()
            sectionViewFrames.clear()
            sectionFrames.clear()
            val width = measuredContentWidth.coerceAtLeast(0f)
            val insets = listStyle.sectionInsets
            val card = cardInsets()
            val column = boardColumnAt(width)
            val headerEdges = headerEdgeInsets()
            // The tags' insets: the board's offset below the header plus the card's padding (the same insets when the style is plain).
            val tagInsetsLeft = insets.left + card.left
            val tagInsetsRight = insets.right + card.right
            val rtl = layoutDirection == LAYOUT_DIRECTION_RTL
            val itemKeys = ArrayList<CYLIndexPath>()
            val itemFrames = ArrayList<CYLRect>()
            var y = 0f
            laidOutTitleIsBoardHeader = firstSectionTitleIsBoardHeader(width)
            for (section in titles.indices) {
                sectionTops[section] = y
                val sectionTop = y
                val header = headerHeight(section, width)
                val headerFrame = if (headerHeight() > 0) CYLRect(0f, y, width, header) else null
                y += header
                val visible = numberOfVisibleItemsInSection(section)
                // Issue #9: every shown item has a frame from the model, whether its cell exists or not.
                val shown = (0 until visible).filter { itemWidths[section][it] != CYLHiddenItemWidth }
                val sectionKeys = shown.map { CYLIndexPath(it, section) }
                val hasFoldCell = showsInlineFoldCell(section)
                val (sizes, foldOwnRow) = sectionItemSizes(section, visible, shown, hasFoldCell)
                val boardOffset = headerBoardOffset(header, section)
                val tagInsets = CYLEdgeInsets(boardOffset + card.top, tagInsetsLeft, insets.bottom, tagInsetsRight)
                val cardY = y + boardOffset
                val (placed, bottom) = framesOfSection(sizes, foldOwnRow, y, width, tagInsets, rtl)
                sectionKeys.forEachIndexed { index, key ->
                    itemKeys.add(key)
                    itemFrames.add(placed[index])
                }
                val foldFrame = if (hasFoldCell) placed[sectionKeys.size] else null
                val cardBottom = (if (sizes.isEmpty()) y + tagInsets.top else bottom) + card.bottom
                y = cardBottom + insets.bottom
                val footerFrame = footerFrameAt(section, y, width)
                if (footerFrame != null) y += footerFrame.height
                val sectionFrame = sectionFrameOf(section, sectionTop, y - sectionTop, header, column, cardY, cardBottom, headerEdges, width, rtl, sizes.isNotEmpty())
                sectionFrames.add(sectionFrame)
                sectionViewFrames[section] = CYLSectionViewFrames(sectionTop, y, headerFrame, foldFrame, footerFrame,
                    if (glassCardMode) sectionFrame.card else null)
            }
            placeShownSectionViews()
            if (showsAddItemView() && addItemView.parent === this) {
                // Right below the sections, inside the content (it scrolls with the items), as iOS.
                val height = addItemView.preferredHeight / density
                frames[addItemView] = CYLRect(if (rtl) insets.right else insets.left, y, max(0f, width - insets.left - insets.right), height)
                y += height + insets.bottom
            }
            totalHeight = ceil(y)
            cells.setItems(itemKeys, itemFrames)
        }

        /**
         * The frames of a section's items (`sizes`, the inline fold cell last). The layout breaks rows by the widths alone, so a
         * fold cell on a row of its own (`foldOwnRow`, `displayedLayout`) is laid out after the tags' rows, at its own width.
         */
        private fun framesOfSection(sizes: List<CYLSize>, foldOwnRow: Boolean, top: Float, width: Float, insets: CYLEdgeInsets,
                                    rtl: Boolean): Pair<List<CYLRect>, Float> {
            val spacing = listStyle.interitemSpacing
            val lineSpacing = listStyle.lineSpacing
            if (!foldOwnRow || sizes.size < 2) return layout.frames(sizes, top, width, insets, spacing, lineSpacing, rtl)
            val (tagFrames, tagBottom) = layout.frames(sizes.dropLast(1), top, width, insets, spacing, lineSpacing, rtl)
            // `frames` adds `insets.top` itself: the cell's row starts one line below the tags' last row.
            val (cellFrames, bottom) = layout.frames(sizes.takeLast(1), tagBottom + lineSpacing - insets.top, width, insets,
                spacing, lineSpacing, rtl)
            return (tagFrames + cellFrames) to bottom
        }

        /**
         * The sizes of a section's shown items, then its inline fold cell's, and whether that cell is on a row of its own. With
         * the inline fold cell the rows and the widths are the displayed ones (`displayedLayout`): the cell is a tag of its row
         * unless it has a row of its own, and the last shown tag is drawn narrowed.
         */
        private fun sectionItemSizes(section: Int, visible: Int, shown: List<Int>, hasFoldCell: Boolean): Pair<ArrayList<CYLSize>, Boolean> {
            val sizes = ArrayList<CYLSize>(visible + 1)
            if (hasFoldCell) {
                val displayed = displayedLayout(section, itemWidths.getOrNull(section) ?: emptyList(),
                    ownHeights.getOrNull(section) ?: emptyList(), visible, inlineFoldSize(section, isSectionExpanded(section)),
                    contentWidthFor(measuredContentWidth))
                for (item in shown) sizes.add(CYLSize(max(1f, displayed.widths[item]), displayed.heights[item]))
                sizes.add(CYLSize(displayed.widths[visible], displayed.heights[visible]))
                return sizes to displayed.foldOwnRow
            }
            val widths = itemWidths.getOrNull(section)
            val heights = itemHeights.getOrNull(section)
            for (item in shown) {
                val itemHeight = heights?.getOrNull(item) ?: cappedItemHeight()
                sizes.add(CYLSize(max(1f, widths?.getOrNull(item) ?: 0f), itemHeight))
            }
            return sizes to false
        }

        /** The section's footer with the fold control at `y`, or null when the fold control is not in a footer. */
        private fun footerFrameAt(section: Int, y: Float, width: Float): CYLRect? =
            if (foldIsInFooter() && canFoldSection(section)) CYLRect(0f, y, width, footerHeight()) else null

        /** The section views shown now keep their places in the new frames. */
        private fun placeShownSectionViews() {
            for ((section, view) in headers) sectionViewFrames[section]?.header?.let { frames[view] = it }
            for ((section, view) in foldCells) sectionViewFrames[section]?.fold?.let { frames[view] = it }
            for ((section, view) in footers) sectionViewFrames[section]?.footer?.let { frames[view] = it }
            for ((section, view) in glassCards) sectionViewFrames[section]?.glass?.let { frames[view] = it }
        }

        /**
         * Issue #9: makes the header, inline fold cell, footer and glass board of each section near the cells' window, and removes
         * those of the other sections (made again when they come back: a header reads its section when made).
         */
        fun updateSectionViews() {
            val (top, bottom) = cells.windowDp()
            var changed = false
            for (section in titles.indices) {
                val span = sectionViewFrames[section]
                val shown = if (span != null && span.bottom >= top && span.top <= bottom) showSectionViews(section, span) else hideSectionViews(section)
                changed = shown or changed
            }
            if (changed) invalidate()
        }

        /** Removes the section views of a section far from the window (boards and fold cells go to their pools). */
        private fun hideSectionViews(section: Int): Boolean {
            var changed = false
            headers.remove(section)?.let { removeSectionView(it); changed = true }
            foldCells.remove(section)?.let { removeSectionView(it); foldPool.add(it); changed = true }
            footers.remove(section)?.let { removeSectionView(it); changed = true }
            glassCards.remove(section)?.let { removeSectionView(it); glassPool.add(it); changed = true }
            return changed
        }

        /** Makes the section views of a section near the window that it does not have yet; true when any was made. */
        private fun showSectionViews(section: Int, f: CYLSectionViewFrames): Boolean {
            var changed = false
            // A section that lost its last item has no board any more.
            if (f.glass == null) glassCards.remove(section)?.let { removeSectionView(it); glassPool.add(it); changed = true }
            if (f.glass != null && section !in glassCards) {
                glassCards[section] = reusedGlassCard().also { addSectionView(it, f.glass, behind = true) }
                changed = true
            }
            if (f.header != null && section !in headers) {
                headers[section] = HeaderView(context, section).also { addSectionView(it, f.header) }
                changed = true
            }
            if (f.fold != null && section !in foldCells) {
                val cell = foldPool.removeLastOrNull() ?: CYLTagFoldCell(context)
                configureFoldCell(cell, section, foldAnimated)
                cell.setOnClickListener { toggleSection(section) }
                foldCells[section] = cell
                addSectionView(cell, f.fold)
                changed = true
            }
            if (f.footer != null && section !in footers) {
                footers[section] = FooterView(context, section).also { addSectionView(it, f.footer) }
                changed = true
            }
            return changed
        }

        /** A board from the pool, restyled, or a new one. */
        private fun reusedGlassCard(): CYLAnimatedItemView = glassPool.removeLastOrNull()?.apply {
            itemBackgroundColor = listStyle.sectionBackgroundColor
            itemCornerRadius = listStyle.sectionCornerRadius
            itemGlassBackdropSource = backdropSource
        } ?: makeGlassCard()

        /** Glass boards and fold cells that left the screen, reused for the next sections (a glass board is costly to make). */
        private val glassPool = ArrayList<CYLAnimatedItemView>()
        private val foldPool = ArrayList<CYLTagFoldCell>()

        /** Glass boards go behind every other child, in the order they are made. */
        private fun addSectionView(view: View, frame: CYLRect, behind: Boolean = false) {
            addViewInLayout(view, if (behind) glassCards.size else -1, generateDefaultLayoutParams(), true)
            frames[view] = frame
            cells.layOut(view, frame)
        }

        private fun removeSectionView(view: View) {
            frames.remove(view)
            removeViewInLayout(view)
        }

        override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
            val width = MeasureSpec.getSize(widthMeasureSpec)
            computeFrames()
            for ((view, frame) in frames) {
                view.measure(MeasureSpec.makeMeasureSpec(px(frame.width), MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(px(frame.height), MeasureSpec.EXACTLY))
            }
            for ((indexPath, cell) in cells.liveEntries) {
                val frame = cells.frameOf(indexPath) ?: continue
                cell.measure(MeasureSpec.makeMeasureSpec(px(frame.width), MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(px(frame.height), MeasureSpec.EXACTLY))
            }
            setMeasuredDimension(width, px(totalHeight))
        }

        override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
            for ((view, frame) in frames) {
                view.layout(px(frame.x), px(frame.y), px(frame.maxX), px(frame.maxY))
            }
            for ((indexPath, cell) in cells.liveEntries) {
                if (cell === dragCell) continue
                val frame = cells.frameOf(indexPath) ?: continue
                cell.layout(px(frame.x), px(frame.y), px(frame.maxX), px(frame.maxY))
            }
            // Issue #9: the cells follow the new frames and the scroll position (new cells are laid out by the recycler).
            cells.update(force = true)
        }

        private fun attachGestures(cell: CYLTagListCell) {
            /** The item the cell shows now (issue #9: a cell is reused for other items). */
            fun current(): CYLIndexPath? = cells.keyOf(cell)
            val detector = tapAndLongPressDetector(cell)
            cell.touchesGoToList = true
            cell.isLongClickable = true
            val smearTouch = SmearTouch()
            cell.setOnTouchListener { view, event ->
                val indexPath = current() ?: return@setOnTouchListener false
                // `allowsSmearSelection`: a drag from this tag selects the tags it crosses; the list does not scroll.
                if (canSmearFrom(indexPath) && handleSmearTouch(view, event, indexPath, detector, smearTouch)) return@setOnTouchListener true
                val down = event.actionMasked == MotionEvent.ACTION_DOWN
                if (view.isPressed != (down || (event.actionMasked == MotionEvent.ACTION_MOVE && view.isPressed))) {
                    view.isPressed = down && allowsTapping
                }
                if (dragCell === cell) {
                    handleDragTouch(cell, event)
                    return@setOnTouchListener true
                }
                if (event.actionMasked == MotionEvent.ACTION_UP || event.actionMasked == MotionEvent.ACTION_CANCEL) view.isPressed = false
                detector.onTouchEvent(event)
                view.onTouchEvent(event)
                true
            }
        }

        /** A tap on the cell selects its current item; a long press runs the long-press action (reordering picks it up). */
        private fun tapAndLongPressDetector(cell: CYLTagListCell): GestureDetector =
            GestureDetector(context, object : GestureDetector.SimpleOnGestureListener() {
                override fun onDown(e: MotionEvent): Boolean = true

                override fun onSingleTapUp(e: MotionEvent): Boolean {
                    if (cell.performTapAreaClickAt(e.x, e.y)) return true
                    val indexPath = cells.keyOf(cell) ?: return true
                    if (allowsTapping) handleTap(indexPath)
                    return true
                }

                override fun onLongPress(e: MotionEvent) {
                    // The long-press action decides what this does (reordering picks the item up through beginDrag).
                    val indexPath = cells.keyOf(cell) ?: return
                    pressCell = cell
                    pressStart = CYLPoint(e.rawX, e.rawY)
                    beginLongPress(indexPath)
                }
            }).apply { setIsLongpressEnabled(true) }

        /** Where a touch that may become a smear went down (one per cell). */
        private inner class SmearTouch {
            var down: CYLPoint? = null
        }

        /**
         * A touch on a tag that can start a smear: a move of more than 8 dp begins it, later moves extend it, lifting ends it.
         * True when the smear took the event.
         */
        private fun handleSmearTouch(view: View, event: MotionEvent, indexPath: CYLIndexPath, detector: GestureDetector, touch: SmearTouch): Boolean {
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    touch.down = CYLPoint(event.rawX, event.rawY)
                    parent?.requestDisallowInterceptTouchEvent(true)
                }
                MotionEvent.ACTION_MOVE -> {
                    val down = touch.down
                    if (smear == null && down != null && hypot(event.rawX - down.x, event.rawY - down.y) > 8 * density) {
                        beginSmear(indexPath)
                        view.isPressed = false
                        detector.onTouchEvent(MotionEvent.obtain(event).apply { action = MotionEvent.ACTION_CANCEL })
                    }
                    if (smear != null) {
                        indexPathAtRaw(event.rawX, event.rawY)?.let { applySmear(it) }
                        return true
                    }
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    touch.down = null
                    if (smear != null) {
                        smear = null
                        menuDelegate?.menuDidChangeSmearing(this@CYLTagListView, false)
                        view.isPressed = false
                        return true
                    }
                }
            }
            return false
        }

        /** The cell being reordered follows the finger; lifting the finger drops it (or puts it back on a cancel). */
        private fun handleDragTouch(cell: CYLTagListCell, event: MotionEvent) {
            when (event.actionMasked) {
                MotionEvent.ACTION_MOVE -> {
                    val dx = event.rawX - dragStart.x
                    val dy = event.rawY - dragStart.y
                    if (hypot(dx, dy) > 8 * density) dragMoved = true
                    cell.translationX = dx
                    cell.translationY = dy
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> finishDrag(event.actionMasked == MotionEvent.ACTION_UP)
            }
        }

        /** The selectable tag under the screen point (`rawX`, `rawY`), for a smear; null between tags. */
        fun indexPathAtRaw(rawX: Float, rawY: Float): CYLIndexPath? {
            val origin = IntArray(2)
            getLocationOnScreen(origin)
            val x = (rawX - origin[0]) / density
            val y = (rawY - origin[1]) / density
            // Issue #9: the model's frames, so a smear also reaches tags whose cells do not exist yet.
            var found: CYLIndexPath? = null
            cells.forEachItem { indexPath, frame ->
                if (found == null && x >= frame.x && x < frame.maxX && y >= frame.y && y < frame.maxY) found = indexPath
            }
            return found?.takeIf { canSmearFrom(it) }
        }

        /** A drag or smear in progress ends, reporting it, when the list leaves the window (as iOS `didMoveToWindow`). */
        /**
         * Issue #9: the tags stop their animated icons when the list leaves the window and play them again when it comes back
         * (with `playsAnimationsOnDisplay`). A Rive icon kept posting its loop after it left the window, and the queued message
         * kept the whole removed list alive (the many-animations example: +674 views per reload). The engine fix belongs to
         * CYLTabBarController's `CYLRiveTabBarItemAnimationView`; this also saves the work of icons nobody sees.
         */
        /**
         * The icons that were playing when the list left its window. They are stopped there (nothing draws them) and
         * played again when the list is back, also the ones the app started itself (`playAllAnimations()` with
         * `playsAnimationsOnDisplay` false): those stayed stopped for good (PR #74 review, third round).
         */
        private val playingAtDetach: MutableSet<CYLTagButton> = java.util.Collections.newSetFromMap(java.util.WeakHashMap())

        override fun onAttachedToWindow() {
            super.onAttachedToWindow()
            for (cell in cells.liveCells) {
                val button = cell.button
                if (button in playingAtDetach && button.animationURL != null && !button.cylAnimationRunning) {
                    if (CYLTagScrollPause.of(button)?.playWhenScrollEnds(button) != true) button.playAnimation()
                } else {
                    playOnDisplay(cell)
                }
            }
            playingAtDetach.clear()
        }

        override fun onDetachedFromWindow() {
            playingAtDetach.clear()
            for (cell in cells.liveCells) {
                if (cell.button.cylAnimationRunning) playingAtDetach.add(cell.button)
                // The stop goes back to the resting frame: the icon stands on the frame it showed, and plays on from it.
                val frame = cell.button.captureHeldFrame()
                cell.button.stopAnimation()
                cell.button.heldFrame = frame
            }
            super.onDetachedFromWindow()
            if (dragCell != null) finishDrag(false)
            if (smear != null) {
                smear = null
                menuDelegate?.menuDidChangeSmearing(this@CYLTagListView, false)
            }
        }

        private fun finishDrag(released: Boolean) {
            val cell = dragCell ?: return
            val source = dragIndexPath ?: return
            dragCell = null
            dragIndexPath = null
            cells.pinned = null
            reordering = false
            menuDelegate?.menuDidChangeReordering(this@CYLTagListView, false)
            cell.animate().scaleX(1f).scaleY(1f).setDuration(120).start()
            val frame = cells.frameOf(source)
            val center = frame?.let { CYLPoint(it.x + it.width / 2 + cell.translationX / density, it.y + it.height / 2 + cell.translationY / density) }
            cell.translationX = 0f
            cell.translationY = 0f
            ownLayoutChange { requestLayout() }
            if (!released) {
                longPressActionValue.cancel(this@CYLTagListView)
                return
            }
            // The long-press action ends the press: a press that did not move is reported, a moved one moves the item.
            if (!dragMoved || center == null) {
                longPressActionValue.end(this@CYLTagListView, null, false)
                return
            }
            val last = max(0, numberOfVisibleItemsInSection(source.section) - 1)
            var target = source.item
            var best = Float.MAX_VALUE
            // Issue #9: every item of the section is a place to drop on (the model's frames), shown or not.
            cells.forEachItem { indexPath, f ->
                // A create item keeps its place: it is not a place to drop on.
                if (indexPath.section != source.section || itemTypeAt(indexPath) == CYLMenuItemType.CYLMenuItemTypeCreate) return@forEachItem
                val distance = hypot(f.x + f.width / 2 - center.x, f.y + f.height / 2 - center.y)
                if (distance < best) {
                    best = distance
                    target = indexPath.item
                }
            }
            longPressActionValue.end(this@CYLTagListView, CYLIndexPath(min(target, last), source.section), true)
        }
    }

    /** A section header: indicator bar, icon, title, accessory view, fold button and More button. */
    private inner class HeaderView(context: Context, private val section: Int) : ViewGroup(context) {
        val iconView = ImageView(context).apply { scaleType = ImageView.ScaleType.FIT_CENTER }
        val titleLabel = TextView(context).apply {
            maxLines = listStyle.headerMaxLines
            ellipsize = android.text.TextUtils.TruncateAt.END
            // START: right to left aligns the title text with the right edge, its leading one.
            gravity = android.view.Gravity.START or android.view.Gravity.CENTER_VERTICAL
            ViewCompat.setAccessibilityHeading(this, true)
        }
        val foldButton = CYLTagFoldButton(context)
        /**
         * The section's clear button (`menuShowsClearButtonForSection`, the core's trash icon): a square as tall as a
         * line of the title at the trailing inset, its top and bottom the title text's, tapped in a 44 dp area.
         */
        val clearButton = ImageButton(context).apply {
            visibility = GONE
            background = null
            scaleType = ImageView.ScaleType.FIT_CENTER
            setPadding(0, 0, 0, 0)
            cyl_accessibilityIdentifier = CYLTagListClearButtonAccessibilityIdentifier
        }
        val moreButton = ImageButton(context).apply {
            background = null
            cyl_accessibilityIdentifier = CYLTagListMoreButtonAccessibilityIdentifier
        }
        val indicatorView = View(context)
        private val accessoryView: View?
        private var foldSize = CYLSize.ZERO

        init {
            val source = menuDataSource
            val style = listStyle
            val onBand = style.headerBackgroundColor != null
            addView(indicatorView)
            addView(iconView)
            addView(titleLabel)
            addView(foldButton)
            addView(clearButton)
            addView(moreButton)
            indicatorView.visibility = if (style.headerIndicatorColor == null) GONE else VISIBLE
            style.headerIndicatorColor?.let { indicatorView.setBackgroundColor(it) }
            titleLabel.text = source?.menuTitleForSection(section)
            val font = style.headerFontForTraitCollection()
            titleLabel.setTextSize(android.util.TypedValue.COMPLEX_UNIT_DIP, font.size)
            titleLabel.typeface = font.typeface
            titleLabel.setTextColor(style.resolvedHeaderTextColor(context, onBand))
            iconView.setImageDrawable(source?.menuImageForSection(section))
            iconView.imageTintList = android.content.res.ColorStateList.valueOf(style.resolvedTintColor(context, onBand))
            accessoryView = source?.menuAccessoryViewForSection(section)
            accessoryView?.let { (it.parent as? ViewGroup)?.removeView(it); addView(it) }
            val showsFold = foldIsInHeader() && canFoldSection(section)
            foldButton.visibility = if (showsFold) VISIBLE else GONE
            if (showsFold) {
                val expanded = isSectionExpanded(section)
                configureFoldButton(foldButton, section, expanded, false, onBand)
                foldSize = foldSize(expanded)
            }
            foldButton.setOnClickListener { toggleSection(section) }
            titleLabel.visibility = if (showsSectionHeaders) VISIBLE else GONE
            iconView.visibility = if (showsSectionHeaders && iconView.drawable != null) VISIBLE else GONE
            // The clear button: the core's trash icon (or the style's image), the host's action.
            val showsClear = source?.menuShowsClearButtonForSection(section) == true
            clearButton.visibility = if (showsClear) VISIBLE else GONE
            if (showsClear) {
                val image = (style.clearButtonImage ?: CYLMenuImage("cyl_trash"))?.mutate()
                image?.setTint(style.resolvedClearButtonColor(context, onBand))
                clearButton.setImageDrawable(image)
                val title = source?.menuTitleForSection(section).orEmpty()
                val clear = CYLMenuLocalizedString("CYLMenuClearSection", "The clear button of a section")
                clearButton.contentDescription = if (title.isEmpty()) clear else "$clear $title"
                androidx.appcompat.widget.TooltipCompat.setTooltipText(clearButton, clearButton.contentDescription)
                clearButton.setOnClickListener {
                    menuDelegate?.menuDidTapClearButtonInSection(this@CYLTagListView, section)
                    clearButtonHandler?.invoke(section)
                }
            }
            val showsMore = showsMoreButtonIn(section)
            moreButton.visibility = if (showsMore) VISIBLE else GONE
            if (showsMore) {
                val image = (style.moreButtonImage ?: CYLMenuImage("cyl_more") ?: CYLMenuIconDrawable(CYLMenuIconDrawable.Kind.ELLIPSIS)).mutate()
                image.setTint(style.resolvedMoreButtonColor(context, onBand))
                moreButton.setImageDrawable(image)
                var label = source?.menuAccessibilityLabelForMoreButtonInSection(section)
                if (label.isNullOrEmpty()) {
                    val title = source?.menuTitleForSection(section).orEmpty()
                    val more = CYLMenuLocalizedString("CYLMenuMoreActions", "The More button of a section")
                    label = if (title.isNotEmpty()) "$title $more" else more
                }
                moreButton.contentDescription = label
                androidx.appcompat.widget.TooltipCompat.setTooltipText(moreButton, label)
                moreButton.setOnClickListener { menuDelegate?.menuDidTapMoreButtonInSection(this@CYLTagListView, section) }
            }
        }

        override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
            setMeasuredDimension(MeasureSpec.getSize(widthMeasureSpec), MeasureSpec.getSize(heightMeasureSpec))
            for (index in 0 until childCount) getChildAt(index).measure(MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED), MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
        }

        override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
            val width = (r - l) / density
            val height = (b - t) / density
            // Everything below is laid out leading-first (as left to right); `place` mirrors it in right to left.
            laidOutWidth = width
            mirrors = layoutDirection == LAYOUT_DIRECTION_RTL
            val (leadingInset, trailingInset) = headerEdgeInsets()
            var trailing = width - trailingInset
            var leading = leadingInset
            // The same room the header height wrapped the title at; every width below comes from it.
            val room = headerRoom(section, width, accessoryView?.let { it.measuredWidth / density })
            if (clearButton.visibility == VISIBLE) {
                // A square as tall as a line of the title at the trailing inset, aligned with the title text.
                val line = min(height, ceil(titleLabel.lineHeight / density))
                trailing -= line
                place(clearButton, CYLRect(trailing, floor((height - line) / 2), line, line))
                // A 44 dp touch area around it.
                val extra = max(0, ((44 - line) / 2 * density).roundToInt())
                val bounds = android.graphics.Rect(clearButton.left - extra, clearButton.top - extra, clearButton.right + extra, clearButton.bottom + extra)
                touchDelegate = android.view.TouchDelegate(bounds, clearButton)
                trailing -= HEADER_ITEM_SPACING
            }
            if (moreButton.visibility == VISIBLE) {
                val size = min(MORE_BUTTON_SIZE, if (height > 0) max(height, 30f) else MORE_BUTTON_SIZE)
                trailing += floor((size - 22f) / 2)
                trailing -= size
                place(moreButton, CYLRect(trailing, floor((height - size) / 2), size, size))
                trailing -= 4
            }
            if (foldButton.visibility == VISIBLE) {
                val size = CYLSize(room.foldWidth, min(foldSize.height, height))
                val y = floor((height - size.height) / 2)
                if (_foldControl.position == CYLMenuFoldControlPosition.HEADER_LEADING) {
                    place(foldButton, CYLRect(leading - HEADER_FOLD_OVERHANG, y, size.width, size.height))
                    leading += size.width - HEADER_FOLD_OVERHANG + HEADER_LEADING_FOLD_GAP
                } else {
                    trailing -= size.width - HEADER_FOLD_OVERHANG
                    place(foldButton, CYLRect(trailing, y, size.width, size.height))
                    trailing -= HEADER_ITEM_SPACING
                }
            }
            accessoryView?.let { view ->
                val w = room.accessoryWidth
                val h = min(max(view.measuredHeight / density, 1f), height)
                trailing -= w
                place(view, CYLRect(trailing, floor((height - h) / 2), w, h))
                trailing -= HEADER_ITEM_SPACING
            }
            var x = leading
            if (indicatorView.visibility == VISIBLE) {
                val bar = listStyle.headerIndicatorSize
                place(indicatorView, CYLRect(x, floor((height - bar.height) / 2), bar.width, bar.height))
                x += bar.width + HEADER_ITEM_SPACING
            }
            if (iconView.drawable != null && iconView.visibility == VISIBLE) {
                place(iconView, CYLRect(x, floor((height - HEADER_ICON_SIZE) / 2), HEADER_ICON_SIZE, HEADER_ICON_SIZE))
                x += HEADER_ICON_SIZE + HEADER_ITEM_SPACING
            } else {
                place(iconView, CYLRect())
            }
            // The title is given exactly the room the height was computed for; the controls above keep their widths.
            place(titleLabel, CYLRect(x, 0f, room.titleWidth, height))
        }

        /**
         * Measures `view` at the size of `frame`, then lays it out there, so a label's vertical centering uses the
         * header's height (as the iOS frames do), not its own natural height.
         */
        private fun place(view: View, leadingFrame: CYLRect) {
            val frame = if (mirrors) CYLRect(laidOutWidth - leadingFrame.maxX, leadingFrame.y, leadingFrame.width, leadingFrame.height) else leadingFrame
            val width = px(frame.maxX) - px(frame.x)
            val height = px(frame.maxY) - px(frame.y)
            view.measure(MeasureSpec.makeMeasureSpec(maxOf(0, width), MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(maxOf(0, height), MeasureSpec.EXACTLY))
            view.layout(px(frame.x), px(frame.y), px(frame.x) + maxOf(0, width), px(frame.y) + maxOf(0, height))
        }

        /** The header's width in dp at the last layout, and whether it was laid out right to left (`place` mirrors then). */
        private var laidOutWidth = 0f
        private var mirrors = false
    }

    /** A section footer with the fold control at the bottom. */
    private inner class FooterView(context: Context, private val section: Int) : ViewGroup(context) {
        val foldButton = CYLTagFoldButton(context)
        private val foldSize: CYLSize

        init {
            addView(foldButton)
            val expanded = isSectionExpanded(section)
            configureFoldButton(foldButton, section, expanded, false)
            foldSize = foldSize(expanded)
            foldButton.setOnClickListener { toggleSection(section) }
        }

        override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
            setMeasuredDimension(MeasureSpec.getSize(widthMeasureSpec), MeasureSpec.getSize(heightMeasureSpec))
            foldButton.measure(MeasureSpec.makeMeasureSpec(px(foldSize.width), MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(px(foldSize.height), MeasureSpec.EXACTLY))
        }

        override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
            val width = (r - l) / density
            val height = (b - t) / density
            val size = CYLSize(min(foldSize.width, width), min(foldSize.height, height))
            val x = floor((width - size.width) / 2)
            val y = floor((height - size.height) / 2)
            foldButton.layout(px(x), px(y), px(x + size.width), px(y + size.height))
        }
    }
}

/** Issue #9: a section's span and the frames of its header, inline fold cell, footer and glass board (dp, content coordinates). */
private class CYLSectionViewFrames(val top: Float, val bottom: Float, val header: CYLRect?, val fold: CYLRect?, val footer: CYLRect?, val glass: CYLRect?)

/** The list's `animationSpeed`: a speed sets the tag's own, null lets it follow its style again. */
internal fun CYLTagButton.cylApplyListAnimationSpeed(speed: Float?) {
    if (speed != null) animationSpeed = speed else resetAnimationSpeed()
}
