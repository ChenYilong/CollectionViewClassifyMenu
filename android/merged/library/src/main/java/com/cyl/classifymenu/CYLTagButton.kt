package com.cyl.classifymenu

import com.cyl.tabbar.CYLBadgeAttributeKey
import com.cyl.tabbar.CYLBadgeAppearance
import com.cyl.tabbar.CYL_BADGE_CORNER_GAP_DP
import com.cyl.tabbar.CYLBadgeAccessibilityDescription
import com.cyl.tabbar.cylBadge
import com.cyl.tabbar.cylBadgeState
import com.cyl.tabbar.cylRefreshBadge
import android.content.Context
import android.content.res.Resources
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.provider.Settings
import android.util.AttributeSet
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.ImageView
import android.widget.TextView
import com.cyl.animateditem.CYLAnimatedItemAccessoryPlacement
import com.cyl.animateditem.CYLAnimatedItemAxis
import com.cyl.animateditem.CYLAnimatedItemBackgroundStyle
import com.cyl.animateditem.CYLAnimatedItemColorKind
import com.cyl.animateditem.CYLAnimatedItemLiquidGlassContentInset
import com.cyl.animateditem.CYLAnimatedItemStackView
import com.cyl.animateditem.CYLAnimatedItemTitleState
import com.cyl.animateditem.CYLAnimatedItemView
import com.cyl.animateditem.CYLTabBarItemAnimationViewMaking
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** A badge's room: `room` beside an icon; `titleSpace` on a title without one; `size`, the whole badge. */
internal data class CYLTagBadgeMetrics(val room: CYLSize, val titleSpace: CYLSize, val size: CYLSize) {
    companion object {
        val ZERO = CYLTagBadgeMetrics(CYLSize.ZERO, CYLSize.ZERO, CYLSize.ZERO)
    }
}

/**
 * `CYLTagButton`: one tag, built on CYLTabBarController's shared animated icon + title component `CYLAnimatedItemView`
 * (module `:cylanimateditem`, Maven `io.github.chenyilong:cyl-animated-item`; guide:
 * https://github.com/ChenYilong/CYLTabBarController/blob/feat/cross-platform-components/docs/Animated-Item.md): an icon
 * (or an animated icon) before, after, above or below a title, an optional delete indicator (the base class's
 * `accessoryView`, a title or a drawn cross) and an optional badge, drawn in the style's appearance for its state
 * (normal, selected, disabled, pressed). The icon, the title, `animationURL`, the speed, the loops, the playback and the
 * display priority are the base class's: the animation when it can play (its library is in the app: Lottie, libpag,
 * rive-android, SVGAPlayer; GIF needs none); otherwise the static `image` / `selectedImage`; the component's placeholder
 * only when there is no static image. A tag with a title and no icon never shows a placeholder. The core adds no
 * animation library. Lengths are dp; `widthForTitle…` / `heightForStyle` / `heightForTitle` measure a tag before it
 * exists. Use it on its own with `CYLTagButton(context, title, image)` or `CYLTagButton(context, title, image, animationURL)`.
 */
open class CYLTagButton @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : CYLAnimatedItemView(context, attrs) {

    /** The icon: the base class's `iconView`. */
    val imageView: ImageView get() = iconView

    /** The title: the base class's `titleView`. */
    val titleLabel: TextView get() = titleView

    /**
     * The delete indicator (a title, or empty under a drawn cross), shown while `showsDeleteIndicator`: the base
     * class's `accessoryView`, so a tap on it calls `gestureListener.onAccessoryTapped`.
     */
    val deleteIndicatorLabel: TextView = TextView(context).apply {
        gravity = Gravity.CENTER
        includeFontPadding = false
        visibility = GONE
    }
    private val backgroundImageView = ImageView(context).apply {
        scaleType = ImageView.ScaleType.FIT_XY
        visibility = GONE
    }
    /**
     * The Liquid Glass layer behind the content (CYLAnimatedItemView's `itemLiquidGlassView`) while `style.resolvedBackgroundStyle`
     * is Liquid Glass and the device draws it; null while the tag is flat.
     */
    val liquidGlassView: View? get() = itemLiquidGlassView
    private val crossPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
    }
    /** The colour the delete cross is drawn with (after the glass adaptation); read by the tests. */
    internal val drawnCrossColor: Int get() = crossPaint.color
    private val crossPath = Path()
    private var drawsCross = false
    /** False until this class's views exist: the base class calls the hooks while it is being built. */
    private var ready = false
    private var rawTitle: CharSequence? = null
    private var followsStyleAnimationSpeed = true

    /**
     * [EN] The second line under the title, which the list sets on a tag that shows one (`CYLMenuStyle.showsSubtitle`);
     * null for none.
     * [CN] 标题下方的第二行，列表为需要显示的标签设置（`CYLMenuStyle.showsSubtitle`）；null 表示没有。
     */
    internal var subtitle: String? = null
        set(value) {
            if (field == value) return
            field = value
            updateAppearance()
        }

    /** The subtitle's view, made for the first subtitle. */
    internal var subtitleLabel: TextView? = null
        private set

    /** `CYLMenuStyle.trailingAccessoryImage`'s view, made for the first image: decoration only. */
    internal var trailingAccessory: CYLTagAccessoryView? = null
        private set

    /** The delete indicator's touch area in this view, dp (`CGRectZero` when hidden). */
    var deleteIndicatorHitFrame: CYLRect = CYLRect()
        private set

    /** Installed once (setting a source reloads the animation; a recycled cell keeps it). */
    private val contentModeSource = CYLTagAnimationSource(this)

    /** Draws the still of a deferred animation in the icon's place. */
    private val deferredIconView = ImageView(context).apply {
        scaleType = ImageView.ScaleType.FIT_XY
        visibility = GONE
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    init {
        addView(backgroundImageView, 0)
        addView(deferredIconView)
        titleView.includeFontPadding = false
        titleView.gravity = Gravity.CENTER_VERTICAL
        // The disabled look comes from the style's appearance, not from the base class's alpha.
        disabledAlpha = 1f
        // A selected tag rests on the LAST frame of its animation (iOS: showsLastFrameWhenSelected = true), not on frame 0.
        showsLastFrameWhenSelected = true
        accessoryView = deleteIndicatorLabel
        clipToOutline = true
        setWillNotDraw(false)
        isClickable = true
        isFocusable = true
        ready = true
        // The tag plays through the engine's player itself (Play all, resting progress, speed, loops), never on selection:
        // the engine's "host drives" mode, as HarmonyOS's tag passes `drivesAnimationPlayback: false`. iOS defaults to
        // the opposite value, so it is set here and not left to the view's default.
        drivesAnimationPlayback = false
        // The animated icon's display mode follows CYLTabBarController's tabBarItemAnimationViewContentMode() (CYLTagAnimationContentMode.kt).
        super.animationSource = contentModeSource
        iconSizeDp = animationSize().toAnimatedItemSize()
        applyStyleAnimationSpeed()
        afterAnimationReload()
    }

    /**
     * The scale type this tag's animated icon is made with: the value injected in its style (a section's style can differ
     * from its list's), else its host's `tagItemAnimationViewContentMode()`, else the activity's
     * `CYLTabBarController.tabBarItemAnimationViewContentMode()`, else `FIT_CENTER`. Override it to choose the mode of one kind
     * of tag. It may run while the tag is being made (the animation view is made in init).
     */
    open fun tagItemAnimationViewContentMode(): ImageView.ScaleType =
        currentStyle.animationContentMode
            ?: (animationContentModeHost?.get() ?: CYLTagAnimationContentMode.hostOf(this))?.tagItemAnimationViewContentMode()
            ?: CYLTagAnimationContentMode.defaultMode(null, this)

    /**
     * The host that chooses this tag's content mode, set by the list that binds the tag. A cell is bound before it joins
     * its list, where no parent can be asked yet: without this the animation was made with the default mode and made again,
     * its file parsed twice, when the cell was attached (PR #74 second review; iOS gives the button its list the same way).
     */
    internal var animationContentModeHost: java.lang.ref.WeakReference<CYLTagAnimationContentModeProviding>? = null

    /** How many animation views this tag has asked its source for, and the mode of the last one (for the tests). */
    internal val animationViewMakes: Int get() = contentModeSource.makes
    internal val animationViewMadeWith: ImageView.ScaleType? get() = contentModeSource.madeWith

    /** A new window, host or style may choose another mode; the view keeps the mode it was made with. */
    private fun updateAnimationContentModeIfNeeded() {
        if (animationView != null && animationSource === contentModeSource && contentModeSource.madeWith != tagItemAnimationViewContentMode()) {
            reloadAnimation()
            afterAnimationReload()
        }
    }

    /**
     * `init(title:image:)`: a tag for use on its own (a search bar item, a toolbar button), drawn with the default style;
     * it measures itself to fit its content (wrap_content).
     */
    constructor(context: Context, title: String?, image: Drawable?) : this(context, title, image, null)

    /**
     * `init(title:image:animationURL:)`: the same with an animated icon in the icon slot; `image` is shown while the
     * file's library is not in the app, while it downloads, or when it cannot be played.
     */
    constructor(context: Context, title: String?, image: Drawable?, animationURL: Uri?) : this(context, null as AttributeSet?) {
        this.title = title
        this.image = image
        this.animationURL = animationURL?.toString()
    }

    private val density: Float get() = resources.displayMetrics.density
    private fun px(dp: Float): Int = (dp * density).roundToInt()

    /** The style (a copy); null resets it to the default style (null_resettable). */
    var style: CYLMenuStyle? = CYLMenuStyle.defaultStyle()
        get() = field ?: CYLMenuStyle.defaultStyle()
        set(value) {
            field = (value ?: CYLMenuStyle.defaultStyle()).copy()
            applyStyleAnimationSpeed()
            axis = if (currentStyle.imagePlacement.isVertical) CYLAnimatedItemAxis.Vertical else CYLAnimatedItemAxis.Horizontal
            val size = animationSize().toAnimatedItemSize()
            if (iconSizeDp != size) {
                // The base class makes the animation view at `iconSizeDp`: a new size reloads it.
                iconSizeDp = size
                afterAnimationReload()
            }
            // A new `animationContentMode` remakes the animation view (only when the resolved mode differs).
            updateAnimationContentModeIfNeeded()
            updateAppearance()
        }

    private val currentStyle: CYLMenuStyle get() = style!!

    /** The title (the base class's), shown through the style (`displayedTitleForTitle`). */
    override var title: CharSequence?
        get() = rawTitle
        set(value) {
            rawTitle = value
            super.title = value
            updateAppearance()
        }

    /** The static icon (the base class's): shown until an animation shows, whenever none can play, while it downloads. */
    override var image: Drawable?
        get() = super.image
        set(value) {
            super.image = value
            updateAppearance()
        }

    /** Shown while selected (the base class's); null keeps `image`. */
    override var selectedImage: Drawable?
        get() = super.selectedImage
        set(value) {
            super.selectedImage = value
            updateAppearance()
        }

    /** The animation file (the base class's): a path, `file://`, `file:///android_asset/…` or a remote URL. */
    override var animationURL: String?
        get() = super.animationURL
        set(value) {
            // Another file (not the deferred one loading now): the held frame is not its frame.
            if (value != super.animationURL && value != deferredAnimationURL) heldFrame = null
            deferredAnimationURL = null
            val changed = value != super.animationURL
            // A reused cell: its outgoing icon is the still the next tag with that file shows during a fling (issue #9).
            if (changed) keepStillOfCurrentAnimation()
            super.animationURL = value
            if (changed) afterAnimationReload()
        }

    /**
     * Issue #9 (owner, 2026-12-09: "pause animation of icons during fast flings and animate again when scrolling stops"): the
     * animation file of a tag bound during a user scroll, not loaded yet. Loading it (parsing Lottie, decoding SVGA, setting
     * up PAG or Rive) on the main thread cost the frames of a fling; the tag keeps its icon's room meanwhile and loads it when
     * the scroll ends ([CYLTagScrollPause]).
     */
    internal var deferredAnimationURL: String? = null
        private set(value) {
            field = value
            if (value != null) return
            standInKey = null
            standInStill = null
            showStandIn(null)
        }

    /** The key the stand-in's still was looked up with: it is looked up again only when the key changes. */
    private var standInKey: String? = null

    /** The still found for [standInKey], if any. */
    private var standInStill: android.graphics.Bitmap? = null

    /** What the stand-in view shows now: a still (a `Bitmap`), [STAND_IN_PLACEHOLDER] or nothing. */
    private var standInShown: Any? = null

    /** A deferred animation whose stand-in is a picture of the animation, not the placeholder or the static image. */
    internal val showsStillStandIn: Boolean get() = standInShown is android.graphics.Bitmap

    /** True while this class hides the static image under a still; the base class decides its visibility otherwise. */
    private var hidesIconUnderStill = false

    /**
     * Puts `picture` (a still, [STAND_IN_PLACEHOLDER] or null) into the stand-in view. A still is the animated icon's own
     * picture, so the tag's static image, which the base class shows while there is no animation, is hidden under it; the
     * image shows again as soon as the still goes.
     */
    private fun showStandIn(picture: Any?) {
        if (picture !== standInShown) {
            standInShown = picture
            when (picture) {
                is android.graphics.Bitmap -> deferredIconView.setImageBitmap(picture)
                null -> deferredIconView.setImageDrawable(null)
                else -> deferredIconView.setImageDrawable(CYLAnimatedItemView.defaultPlaceholderImage(context))
            }
            val visibility = if (deferredIconView.drawable != null) VISIBLE else GONE
            if (deferredIconView.visibility != visibility) {
                deferredIconView.visibility = visibility
                requestLayout()
            }
        }
        val hides = picture is android.graphics.Bitmap
        // Every time, not only on a change: the base class shows the image again whenever it updates its icon.
        if (hides) iconView.visibility = INVISIBLE else if (hidesIconUnderStill) iconView.visibility = VISIBLE
        hidesIconUnderStill = hides
    }

    /**
     * Shows, for a deferred animation, the still of the tag's look now (its key), else the placeholder. The key can change
     * after the deferral: a cell is bound before it joins its list, where a host may choose another content mode, and the
     * list sets the resting frame, the selection and the enabled state around the deferral. Without this the stand-in kept
     * the picture of the first key (PR #74 review, item 7).
     *
     * A tag with a static image of its own keeps showing that image, with nothing over it and no still in its place: the
     * image is the look the app chose for the tag at rest, and what shows while an animation loads outside a scroll too
     * (HarmonyOS does the same). First the placeholder was drawn over it (PR #74 second review); then a still replaced it,
     * and a still taken from a playing icon can be any frame: a selected tag showed one small dot instead of its image
     * (PR #74, the Mac session's look on an emulator). The still, else the placeholder, is for a tag without an image.
     */
    private fun refreshStandIn() {
        val url = deferredAnimationURL ?: return
        // The tag's own saved frame wins over its static image and over another tag's still.
        val heldStill = heldFrame?.still
        if (heldStill != null) {
            showStandIn(heldStill)
            return
        }
        if (iconView.drawable != null) {
            standInKey = null
            standInStill = null
            showStandIn(null)
            return
        }
        val key = stillKey(url)
        if (key != standInKey) {
            standInKey = key
            standInStill = CYLTagIconStills.get(key)
        }
        showStandIn(standInStill ?: STAND_IN_PLACEHOLDER)
    }

    /**
     * Keeps `url` as the animation to load later: no animation view now, the icon's room kept. The icon is not left empty:
     * the still of the same file, size, state and colour, taken from a tag that showed it before, stands in until it loads.
     */
    internal fun deferAnimation(url: String) {
        if (super.animationURL != null) {
            keepStillOfCurrentAnimation()
            super.animationURL = null
            afterAnimationReload()
        }
        deferredAnimationURL = url
        standInKey = null
        refreshStandIn()
        // A still is captured without the view's own alpha: the stand-in gets the disabled look itself.
        deferredIconView.alpha = animatedIconAlpha()
        requestLayout()
    }

    /** Loads the deferred animation, if any. True when it did. */
    internal fun loadDeferredAnimation(): Boolean {
        val url = deferredAnimationURL ?: return false
        animationURL = url
        return true
    }

    /**
     * The frame this tag's item showed when its view went away, kept until the icon plays again: a loaded icon stands at
     * its progress, a deferred one shows its picture, and `playAnimation()` continues from it.
     */
    internal var heldFrame: CYLTagHeldFrame? = null
        set(value) {
            if (field === value) return
            field = value
            standInKey = null
            if (value == null) return
            applyHeldFrame()
            refreshStandIn()
        }

    /**
     * The frame to save when this tag's view goes away: what the icon shows now, or the one still held when the icon is
     * not loaded or reports no frame yet. Null for a selected tag (it rests on the last frame anyway) and for one that
     * never loaded. A loaded icon always gives one, also on frame 0, so it is not replaced by a placeholder when it
     * comes back.
     */
    internal fun captureHeldFrame(): CYLTagHeldFrame? {
        if (isSelected) return null
        val pending = heldFrame
        val view = animationView ?: return pending
        val progress = animationPlayer?.progress ?: 0f
        if (pending != null && progress <= 0f) return pending
        val still = if (view.isAttachedToWindow) CYLTagIconStills.snapshot(view) else null
        return CYLTagHeldFrame(progress, still ?: pending?.still)
    }

    private fun applyHeldFrame() {
        val progress = heldFrame?.progress ?: return
        if (!isSelected && progress > 0f) animationPlayer?.progress = progress
    }

    /** The colours handed to the icon last (explicit and built-in): a still is shown only in the colours it was taken in. */
    private var iconTintKey: String = ""

    /**
     * Keeps what the loaded animation shows now as its still (once per file, size, state and colour). Called when a user
     * scroll begins, while the tag is on screen and drawn (PAG and Rive views give nothing once their cell left the window),
     * and when the animation is replaced.
     */
    internal fun keepStillOfCurrentAnimation() {
        fillStill()
    }

    /**
     * Issue #9: keeps the still of the loaded animation if the cache has none yet. Null: nothing to keep (no animation, or
     * not on screen); otherwise what [CYLTagIconStills.take] did.
     */
    internal fun fillStill(): CYLTagIconStills.Result? {
        val url = super.animationURL ?: return null
        val view = animationView ?: return null
        if (!view.isAttachedToWindow) return null
        return CYLTagIconStills.take(view, stillKey(url))
    }

    /**
     * What a still is kept under: everything that changes the picture. The content mode and the resting frame are part of
     * it (PR #74 review, item 7): two styles of one file and size no longer share a still, so the icon does not jump when
     * the animation loads.
     */
    internal fun stillKey(url: String): String {
        val size = animationSize()
        return "$url|${size.width}x${size.height}|$isSelected|$isEnabled|$iconTintKey" +
            "|${tagItemAnimationViewContentMode()}|$animationRestingProgress"
    }

    /** The look of a disabled tag's animated icon, for the animation view and for the still that stands in for it. */
    private fun animatedIconAlpha(): Float = if (isEnabled) 1f else DISABLED_ICON_ALPHA

    /** An animated icon, loaded or deferred: the layout keeps its room either way. */
    private val hasAnimatedIcon: Boolean get() = animationView != null || deferredAnimationURL != null

    /** Where animation views come from (the base class's). */
    override var animationSource: CYLTabBarItemAnimationViewMaking
        get() = super.animationSource
        set(value) {
            super.animationSource = value
            afterAnimationReload()
        }

    /** Where an unselected animation rests, 0…1 (0: the first frame); the base class's. */
    override var animationRestingProgress: Float
        get() = super.animationRestingProgress
        set(value) {
            val changed = value != super.animationRestingProgress
            super.animationRestingProgress = value
            // The base class writes the resting frame to the player on every assignment.
            applyHeldFrame()
            if (changed) updateAnimationState()
            if (changed) refreshStandIn()
        }

    /**
     * `animationSpeed` (the base class's), applied at once, also to an animation that is playing. Until it is set, the
     * tag follows `style.animationSpeed`; `resetAnimationSpeed()` goes back to it.
     */
    override var animationSpeed: Float
        get() = super.animationSpeed
        set(value) {
            followsStyleAnimationSpeed = false
            super.animationSpeed = value
        }

    /** `-resetAnimationSpeed`: follows `style.animationSpeed` again after `animationSpeed` was set. */
    fun resetAnimationSpeed() {
        followsStyleAnimationSpeed = true
        applyStyleAnimationSpeed()
    }

    var showsDeleteIndicator: Boolean = false
        set(value) {
            if (field == value) return
            field = value
            updateAppearance()
        }

    /**
     * `showsRenameIndicator`: shows a rename indicator (a square and pencil) before the delete indicator, for a tag that
     * can be renamed; the two icons are then drawn by `editingIndicatorsView`. Needs `showsDeleteIndicator`. False by
     * default; `CYLTagListView` turns it on in editing mode for the items its data source can rename.
     */
    var showsRenameIndicator: Boolean = false
        set(value) {
            if (field == value) return
            field = value
            updateAppearance()
        }

    /** `renameIndicatorHitFrame`: the area a tap on the rename indicator should cover, dp; empty while it is hidden. */
    var renameIndicatorHitFrame: CYLRect = CYLRect()
        private set

    private var editingIndicatorsViewIsLoaded = false

    /**
     * `editingIndicatorsView`: the two editing icons while `showsRenameIndicator` (a pencil, then a cross), a
     * `CYLAnimatedItemStackView` in a row (`axis` Horizontal) of two icon-only `CYLAnimatedItemView`s,
     * `CYLMenuStyle.editingIndicatorSpacing` apart (`spacingDp`), tinted with the indicator color (`iconColor`). It only
     * draws; the list cell takes the taps.
     */
    val editingIndicatorsView: CYLAnimatedItemStackView by lazy {
        CYLAnimatedItemStackView(context).apply {
            contentMarginDp = 0f
            axis = com.cyl.animateditem.CYLAnimatedItemAxis.Horizontal
            stackView.gravity = Gravity.CENTER_VERTICAL
            for (kind in listOf(CYLEditingIconDrawable.Kind.Rename, CYLEditingIconDrawable.Kind.Delete)) {
                val icon = CYLAnimatedItemView(context)
                icon.image = CYLEditingIconDrawable(kind)
                icon.title = null
                icon.importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
                append(icon, null)
            }
            isClickable = false
            isFocusable = false
            importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
            visibility = GONE
            this@CYLTagButton.addView(this)
            editingIndicatorsViewIsLoaded = true
        }
    }

    override fun setSelected(selected: Boolean) {
        val changed = selected != isSelected
        super.setSelected(selected)
        if (changed) {
            heldFrame = null
            updateAnimationState()
        }
        updateAppearance()
    }

    override fun setPressed(pressed: Boolean) {
        super.setPressed(pressed)
        updateAppearance()
    }

    /** The look of the state (selected, enabled), from the style's appearance (the base class's hook). */
    override fun onItemStateChanged() {
        updateAppearance()
    }

    /**
     * The colour the tag draws on its own surfaces: through the item's dark-glass adaptation (`adaptedOnGlass`: icon 3:1, title 4.5:1),
     * except in the disabled state, whose look is never adapted (iOS: the disabled look is deliberately left as it is).
     */
    private fun adaptedUnlessDisabled(state: Int, color: Int, kind: CYLAnimatedItemColorKind): Int =
        if (state == CYLControlState.DISABLED) color else adaptedOnGlass(color, kind)

    /**
     * The light / dark mode may have changed: the colors the style leaves unset (the text and icon default, the glass tint) resolve
     * again, no app code needed. The base class re-applies its own colors first; the tag's own come after.
     */
    override fun onConfigurationChanged(newConfig: android.content.res.Configuration) {
        super.onConfigurationChanged(newConfig)
        updateAppearance()
    }

    /** `isHighlighted`: pressed. */
    val isHighlighted: Boolean get() = isPressed

    /**
     * A tag that is not clickable (a list cell's, whose cell handles the touches) leaves the touches to its parent, as
     * a plain non-clickable view does.
     */
    @android.annotation.SuppressLint("ClickableViewAccessibility")
    override fun onTouchEvent(event: MotionEvent): Boolean {
        if (!isClickable && !isLongClickable) return false
        return super.onTouchEvent(event)
    }

    private fun applyStyleAnimationSpeed() {
        if (!followsStyleAnimationSpeed) return
        val speed = currentStyle.animationSpeed
        super.animationSpeed = if (speed > 0) speed else 1f
    }

    /**
     * Plays the animated icon (the base class's `playAnimation`), not with Remove animations / Reduce Motion, where it
     * shows the state's frame; with `animationLoops`, it repeats. Without the file's library it does nothing.
     */
    override fun playAnimation() {
        if (CYLAccessibility.isReduceMotionEnabled(context)) {
            updateAnimationState()
            return
        }
        super.playAnimation()
        cylAnimationRunning = animationView != null
        if (cylAnimationRunning) {
            // From the held frame, not from the start.
            applyHeldFrame()
            heldFrame = null
        }
        CYLTagScrollPause.of(this)?.buttonStartedPlaying(this)
    }

    override fun stopAnimation() {
        cylAnimationRunning = false
        // A stopped icon is not resumed when the scroll ends (a reused cell stops its icon before it leaves the list).
        CYLTagScrollPause.of(this)?.stopped(this)
        super.stopAnimation()
    }

    /**
     * [EN] `pausesAnimationWhileScrolling` (issue #9): true (the default) pauses the animated icon while the user scrolls the list,
     *      the classify menu or the filter that shows this tag, and resumes it from the same frame when the scroll ends
     *      ([CYLTagScrollPause], through CYLDeallocBlockExecutor's scroll events). false keeps it playing.
     * [CN] `pausesAnimationWhileScrolling`（issue #9）：true（默认）在用户滚动显示本标签的列表、分类菜单或筛选面板时暂停动效图标，滚动结束后
     *      从同一帧继续（[CYLTagScrollPause]，借助 CYLDeallocBlockExecutor 的滚动事件）。false 保持播放。
     */
    var pausesAnimationWhileScrolling: Boolean = true
        set(value) {
            if (field == value) return
            field = value
            if (!value) CYLTagScrollPause.of(this)?.release(this)
        }

    /** Whether `playAnimation` started a run that `stopAnimation` has not ended. */
    internal var cylAnimationRunning = false
        private set

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        // A host or a tab bar controller that chooses another mode may be around the tag now.
        updateAnimationContentModeIfNeeded()
        refreshStandIn()
        CYLTagScrollPause.of(this)?.add(this)
    }

    override fun onDetachedFromWindow() {
        CYLTagScrollPause.of(this)?.remove(this)
        super.onDetachedFromWindow()
    }

    /** The animated item's size type (CYLTabBarController's `CYLSize`). */
    private fun CYLSize.toAnimatedItemSize(): com.cyl.animateditem.CYLSize = com.cyl.animateditem.CYLSize(width, height)

    private fun animationSize(): CYLSize {
        return currentStyle.resolvedAnimationSize
    }

    /** After the base class built the animation view again: Lottie images, the state's frame, the look. */
    private fun afterAnimationReload() {
        if (!ready) return
        updateAnimationState()
        updateAppearance()
    }

    private fun updateAnimationState() {
        if (!ready || animationView == null) return
        if (isSelected) {
            showAnimationLastFrame()
        } else {
            stopAnimation()
            applyHeldFrame()
        }
    }

    private fun currentState(): Int = when {
        !isEnabled -> CYLControlState.DISABLED
        isSelected -> CYLControlState.SELECTED
        else -> CYLControlState.NORMAL
    }

    /** What TalkBack reads (the base class's hook): the title as shown, or the icon's label for an icon-only tag. */
    override fun accessibilityText(): CharSequence {
        val displayed = currentStyle.displayedTitleForTitle(rawTitle?.toString())
        return displayed
    }

    /**
     * The tag hands every color through the item's channels (explicit: setSubclass*Color; unset: apply*TintColor), so the component's own
     * built-in level must not fill in. Kept (not removed): while disabled, the item's icon resolution puts the COMPONENT's disabled color
     * above the subclass colors when this is true, and an icon that keeps its own colors (badge, original image) hands none at all.
     */
    override val usesBuiltInColors: Boolean get() = false

    private var appearanceBatchDepth = 0
    private var appearanceIsStale = false

    /**
     * Issue #9: runs `block` (several setters: title, images, selected, enabled) and applies the look once at its end,
     * instead of once per setter. Binding a reused list cell applied it five or six times; the main-thread profile of a
     * fling showed `updateAppearance` at about 19 % of the time.
     */
    internal fun updatingAppearanceOnce(block: () -> Unit) {
        appearanceBatchDepth++
        try {
            block()
        } finally {
            appearanceBatchDepth--
            if (appearanceBatchDepth == 0 && appearanceIsStale) updateAppearance()
        }
    }

    private fun updateAppearance() {
        if (!ready) return
        if (appearanceBatchDepth > 0) {
            appearanceIsStale = true
            return
        }
        appearanceIsStale = false
        val style = currentStyle
        val state = currentState()
        val appearance = style.appearanceForState(state)
        // The base class chooses the icon (the image, the selected image or its placeholder) and hides it while the
        // animation shows; only a disabled selected tag shows `image` (disabled wins over selected).
        val shown = iconView.drawable
        if (shown != null && (shown === image || shown === selectedImage)) {
            val icon = if (state == CYLControlState.SELECTED && selectedImage != null) selectedImage else image
            if (icon !== shown) iconView.setImageDrawable(icon)
        }
        animationView?.alpha = if (state == CYLControlState.DISABLED) DISABLED_ICON_ALPHA else 1f
        deferredIconView.alpha = if (state == CYLControlState.DISABLED) DISABLED_ICON_ALPHA else 1f
        refreshStandIn()
        imageView.imageTintList = null
        // The tag only HANDS colors over, the item resolves and adapts them (CYLAnimatedItemView: own > subclass-explicit > built-in; dark
        // Liquid Glass lifts explicit and built-in alike) and the integrator-owned iconColor is never written. An EXPLICIT icon color goes
        // through the subclass-explicit channel (it recolors the static image and tints the animation); an unset one through the
        // built-in level (the animation) and, for the static image, the tag's own tint with the built-in default (spec v2: the item's
        // built-in does not recolor the image).
        val icon = iconView.drawable
        val keepsOwnColors = icon is CYLOriginalImageDrawable
        val explicitIconColor = if (keepsOwnColors) null else style.explicitIconColorForState(state)
        val builtInIconColor = if (keepsOwnColors || explicitIconColor != null) null else appearance.resolvedTextColor(context)
        // Only the current state's color is handed, in the normal slot: the item falls back to it for the selected and the disabled look,
        // so another state's explicit color never leaks into this one (the tag re-hands on every state change).
        iconTintKey = "$explicitIconColor|$builtInIconColor"
        setSubclassIconColor(explicitIconColor, CYLAnimatedItemTitleState.Normal)
        setSubclassIconColor(null, CYLAnimatedItemTitleState.Selected)
        setSubclassIconColor(null, CYLAnimatedItemTitleState.Disabled)
        applyIconTintColor(builtInIconColor)
        if (explicitIconColor == null) {
            // The tag tints the static image itself here, so the colour goes through the item's own adaptation (dark drawn glass,
            // not disabled): an icon that follows an explicit dark text colour (#3C3C43) must be as readable as the title.
            if (builtInIconColor != null) imageView.setColorFilter(adaptedUnlessDisabled(state, builtInIconColor, CYLAnimatedItemColorKind.Icon)) else imageView.clearColorFilter()
        }
        titleLabel.text = style.displayedTitleForTitle(rawTitle?.toString())
        val font = style.titleFontForState(state)
        titleLabel.setTextSize(TypedValue.COMPLEX_UNIT_DIP, font.size)
        titleLabel.typeface = font.typeface
        val textColor = appearance.resolvedTextColor(context)
        // Issue #9: TextView.setMaxLines asks for a layout even for the same value; a press would re-lay out the list.
        if (titleLabel.maxLines != style.titleMaxLines) titleLabel.maxLines = style.titleMaxLines
        var backgroundColor = appearance.resolvedBackgroundColor(context)
        val highlighted = isHighlighted && state != CYLControlState.DISABLED && style.highlightedBackgroundColor != null
        if (highlighted) backgroundColor = style.highlightedBackgroundColor!!
        // The background is CYLAnimatedItemView's: the flat color, or Liquid Glass tinted with it where the device draws it.
        itemBackgroundStyle = if (style.backgroundStyle == CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass) {
            CYLAnimatedItemBackgroundStyle.LiquidGlass
        } else {
            CYLAnimatedItemBackgroundStyle.Flat
        }
        // Where glass is really drawn only an EXPLICIT color tints it: an unset one (the built-in default, which would hide the
        // backdrop) is null and the view uses its frosted default. The pressed color is always explicit. Flat keeps the effective color.
        val drawsGlass = style.resolvedBackgroundStyle == CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
        itemBackgroundColor = if (drawsGlass && !highlighted) appearance.explicitBackgroundColor else backgroundColor
        // A selected Liquid Glass tag keeps its full color (tint alpha 1, still glass); the other states tint at the view's default share.
        itemGlassTintAlpha = if (state == CYLControlState.SELECTED) 1f else null
        // The appearance's radius (CYLAnimatedItemCornerRadiusCapsule by default, 0 is square), set with the style and not
        // only when the tag is laid out: the view's own default (null) is square for flat.
        itemCornerRadius = appearance.cornerRadius
        // Same hand-off for the title: an EXPLICIT text color through the subclass-explicit channel (never titleColor), an unset one
        // through the built-in level; the item sets it on the title and adapts it on dark drawn Liquid Glass. Set after the background and
        // tint above, which the adaptation reads.
        val explicitTextColor = style.explicitTextColorForState(state)
        setSubclassTitleColor(explicitTextColor, CYLAnimatedItemTitleState.Normal)
        setSubclassTitleColor(null, CYLAnimatedItemTitleState.Selected)
        setSubclassTitleColor(null, CYLAnimatedItemTitleState.Disabled)
        applyTitleTintColor(if (explicitTextColor == null) textColor else null)
        backgroundImageView.setImageDrawable(appearance.backgroundImage)
        backgroundImageView.visibility = if (appearance.backgroundImage == null || highlighted) GONE else VISIBLE
        // The delete / rename indicator colour before the item's glass adaptation (adaptedOnGlass lifts it on dark drawn glass only).
        val deleteColor = style.deleteIndicatorColor ?: textColor
        // With the rename indicator, editingIndicatorsView draws both icons instead.
        val editingIcons = showsDeleteIndicator && showsRenameIndicator
        drawsCross = showsDeleteIndicator && style.deleteIndicatorLineWidth > 0 && !editingIcons
        // Kept visible (and empty) under a drawn cross, so that a tap on it still reaches the accessory.
        deleteIndicatorLabel.visibility = if (showsDeleteIndicator) VISIBLE else GONE
        deleteIndicatorLabel.text = if (showsDeleteIndicator && !drawsCross && !editingIcons) style.deleteIndicatorTitle else null
        if (editingIcons || editingIndicatorsViewIsLoaded) {
            editingIndicatorsView.visibility = if (editingIcons) VISIBLE else GONE
            // The inner icon items are flat and never adapt on their own: the tag lifts the colour on dark drawn glass (icon, 3:1).
            editingIndicatorsView.iconColor = adaptedUnlessDisabled(state, deleteColor, CYLAnimatedItemColorKind.Icon)
        }
        deleteIndicatorLabel.contentDescription = if (showsDeleteIndicator) CYLMenuLocalizedString("CYLMenuDeleteTag", "Deletes a tag") else null
        val placement = if (style.deleteIndicatorPlacement == CYLTagDeleteIndicatorPlacement.CYLTagDeleteIndicatorPlacementLeading)
            CYLAnimatedItemAccessoryPlacement.Leading else CYLAnimatedItemAccessoryPlacement.Trailing
        if (accessoryPlacement != placement) accessoryPlacement = placement
        crossPaint.strokeWidth = style.deleteIndicatorLineWidth * density
        crossPaint.color = adaptedUnlessDisabled(state, deleteColor, CYLAnimatedItemColorKind.Icon)
        val deleteFont = style.deleteIndicatorFontForState(state)
        deleteIndicatorLabel.setTextSize(TypedValue.COMPLEX_UNIT_DIP, deleteFont.size)
        deleteIndicatorLabel.typeface = deleteFont.typeface
        // The "x" label is text (title rule, 4.5:1); the drawn cross and the editing icons are icons (3:1).
        deleteIndicatorLabel.setTextColor(adaptedUnlessDisabled(state, deleteColor, CYLAnimatedItemColorKind.Title))
        // Where glass is really drawn only an EXPLICIT border (setter, configuration, preset) is handed over: the built-in default
        // border of the state is dropped (no border, width 0), so the glass's own rim shows. Flat keeps the default border.
        val styleBorderColor = if (drawsGlass) appearance.glassBorderColor else appearance.borderColor
        val styleBorderWidth = if (drawsGlass) appearance.glassBorderWidth else appearance.borderWidth
        var borderColor = styleBorderColor
        var borderWidth = if (borderColor != null) styleBorderWidth else 0f
        if (CYLAccessibility.isIncreaseContrastEnabled(context)) {
            borderColor = if (state == CYLControlState.SELECTED) styleBorderColor ?: textColor else textColor
            borderWidth = max(1f, styleBorderWidth)
        }
        // At least one pixel, as before; CYLAnimatedItemView draws the border.
        itemBorderWidth = if (borderWidth > 0) max(1f / density, borderWidth) else 0f
        itemBorderColor = borderColor
        updateSubtitleAndAccessory(style, state)
        updateAccessibility()
        requestLayout()
        invalidate()
    }

    /** The subtitle's text, font and color, and the accessory's image and tint, for the state. */
    private fun updateSubtitleAndAccessory(style: CYLMenuStyle, state: Int) {
        val text = subtitle
        if (text != null) {
            val label = subtitleLabel ?: TextView(context).also {
                it.includeFontPadding = false
                it.ellipsize = android.text.TextUtils.TruncateAt.END
                it.importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
                addView(it)
                subtitleLabel = it
            }
            val font = style.subtitleFontForTraitCollection()
            label.text = text
            label.setTextSize(TypedValue.COMPLEX_UNIT_DIP, font.size)
            label.typeface = font.typeface
            label.setTextColor(decorationColor(style.subtitleTextColor, CYLSystemColors.secondaryLabel(context), state))
        }
        subtitleLabel?.visibility = if (text != null) VISIBLE else GONE
        val image = if (showsDeleteIndicator) null else style.trailingAccessoryImage
        if (image != null) {
            val view = trailingAccessory ?: CYLTagAccessoryView(context).also {
                addView(it)
                trailingAccessory = it
            }
            view.image = image
            view.tint = if (image is CYLOriginalImageDrawable) null
                else decorationColor(style.trailingAccessoryColor, CYLSystemColors.tertiaryLabel(context), state)
        }
        trailingAccessory?.visibility = if (image != null) VISIBLE else GONE
    }

    /**
     * The color of the subtitle or the accessory. A disabled tag dims both with its title. A selected tag with a filled
     * background gives an unset one the title's color (the grays are unreadable there).
     */
    private fun decorationColor(color: Int?, defaultColor: Int, state: Int): Int {
        if (state == CYLControlState.DISABLED) return titleLabel.currentTextColor
        if (color != null) return color
        val filled = state == CYLControlState.SELECTED &&
            Color.alpha(currentStyle.selectedAppearance.resolvedBackgroundColor(context)) > 0
        return if (filled) titleLabel.currentTextColor else defaultColor
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        var iconSize = if (hasAnimatedIcon) animationSize() else iconSizeForImage(imageView.drawable, false, currentStyle)
        val inlineSpace = inlineBadgeSpace(currentStyle, rawTitle, badgeSize())
        val room = if (inlineSpace > 0) CYLSize.ZERO else badgeRoom()
        val hasIcon = iconSize.width > 0
        if (hasIcon) iconSize = CYLSize(iconSize.width + room.width, iconSize.height + 2 * room.height)
        // The measured width counts the space the shape asks for between the border and the title, as the layout will use it.
        val width = px(widthForTitleWithInset(rawTitle?.toString(), iconSize, showsDeleteIndicator, showsRenameIndicator, currentStyle,
            resolvedItemContentHorizontalInset) +
            if (inlineSpace > 0) inlineSpace else if (hasIcon) 0f else titleBadgeSpace().width)
        // Side by side: the style's height, as in a tag list; stacked: the icon, the spacing and the title.
        var heightDp = if (currentStyle.imagePlacement.isVertical) heightForTitle(rawTitle?.toString(), iconSize, currentStyle)
            else heightForStyle(currentStyle)
        // Beside the title too, a badged icon needs the room above it (and below, so that it stays centred).
        if (hasIcon && room.height > 0) heightDp = max(heightDp, heightForTitle(rawTitle?.toString(), iconSize, currentStyle))
        val space = if (inlineSpace > 0) CYLSize.ZERO else titleBadgeSpace()
        if (!hasIcon && space.width > 0) heightDp = max(heightDp, ceil(lineHeight(titleLabel.paint)) + space.height)
        // An inline badge sits beside the title: only one taller than the tag makes it taller.
        if (inlineSpace > 0) heightDp = max(heightDp, ceil(badgeSize().height))
        val height = px(heightDp)
        setMeasuredDimension(resolveSize(width, widthMeasureSpec), resolveSize(height, heightMeasureSpec))
        for (index in 0 until childCount) {
            getChildAt(index).measure(MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED), MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
        }
    }

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        val style = currentStyle
        var width = (r - l) / density
        val height = (b - t) / density
        val state = currentState()
        val appearance = style.appearanceForState(state)
        // Left and right at least the shape's inset (14 on a drawn Liquid Glass tag, 0 on flat), as the measured width counted it.
        val sideInset = resolvedItemContentHorizontalInset
        val insets = appearance.contentInsets.let { it.copy(left = max(it.left, sideInset), right = max(it.right, sideInset)) }
        backgroundImageView.layout(0, 0, r - l, b - t)
        var deleteWidth = 0f
        if (showsDeleteIndicator && showsRenameIndicator) {
            deleteWidth = layOutEditingIndicators(editingIconSide(state, style), insets, width, height)
            crossPath.reset()
        } else if (showsDeleteIndicator) {
            renameIndicatorHitFrame = CYLRect()
            val indicatorWidth = deleteIndicatorWidthForState(state, style)
            deleteWidth = indicatorWidth + style.imageTitleSpacing
            val leadingIndicator = style.deleteIndicatorPlacement == CYLTagDeleteIndicatorPlacement.CYLTagDeleteIndicatorPlacementLeading
            val indicatorX = if (leadingIndicator) insets.left else max(insets.left, width - insets.right - indicatorWidth)
            val indicator = CYLRect(indicatorX, insets.top, indicatorWidth, max(0f, height - insets.top - insets.bottom))
            place(deleteIndicatorLabel, indicator)
            deleteIndicatorHitFrame = if (leadingIndicator) {
                CYLRect(0f, 0f, min(width, indicator.maxX + style.imageTitleSpacing), height)
            } else {
                val hitX = max(0f, indicatorX - style.imageTitleSpacing)
                CYLRect(hitX, 0f, width - hitX, height)
            }
            var side = max(0f, min(indicator.width, indicator.height) - 2 * style.deleteIndicatorPadding)
            if (style.deleteIndicatorLineWidth > 0 && style.deleteIndicatorWidth <= 0) side = max(0f, indicator.width - 2 * style.deleteIndicatorPadding)
            val cx = indicator.x + indicator.width / 2
            val cy = indicator.y + indicator.height / 2
            crossPath.reset()
            crossPath.moveTo((cx - side / 2) * density, (cy - side / 2) * density)
            crossPath.lineTo((cx + side / 2) * density, (cy + side / 2) * density)
            crossPath.moveTo((cx + side / 2) * density, (cy - side / 2) * density)
            crossPath.lineTo((cx - side / 2) * density, (cy + side / 2) * density)
        } else {
            place(deleteIndicatorLabel, CYLRect())
            deleteIndicatorHitFrame = CYLRect()
            renameIndicatorHitFrame = CYLRect()
            crossPath.reset()
        }
        if (!(showsDeleteIndicator && showsRenameIndicator) && editingIndicatorsViewIsLoaded) place(editingIndicatorsView, CYLRect())
        val indicatorFirst = showsDeleteIndicator && style.deleteIndicatorPlacement == CYLTagDeleteIndicatorPlacement.CYLTagDeleteIndicatorPlacementLeading
        var margin = insets.left + if (indicatorFirst) deleteWidth else 0f
        val inlineSpace = inlineBadgeSpace(style, titleLabel.text, badgeSize())
        val rightToLeft = layoutDirection == LAYOUT_DIRECTION_RTL
        val room = if (inlineSpace > 0) CYLSize.ZERO else badgeRoom()
        val hasIconAndTitle = (hasAnimatedIcon || imageView.drawable != null) && !titleLabel.text.isNullOrEmpty()
        // The badge sits on the icon's trailing top corner (without an icon, the title's): between an icon and the title after
        // it, the spacing holds it; otherwise the trailing edge keeps its room.
        val badgeInSpacing = hasIconAndTitle && !style.imagePlacement.isVertical &&
            style.imagePlacement != CYLTagImagePlacement.CYLTagImagePlacementTrailing
        val hasIcon = hasAnimatedIcon || imageView.drawable != null
        val badgeRoomAfter = if (inlineSpace > 0) inlineSpace else if (badgeInSpacing) 0f else if (hasIcon) room.width
            else titleBadgeSpace().width
        val accessoryRoom = if (showsDeleteIndicator) 0f else trailingAccessoryRoom(style)
        // Right to left the whole content is mirrored; a tag with editing icons or a badge keeps its placement, and only
        // the accessory moves to the left.
        val mirrors = rightToLeft && !showsDeleteIndicator && badgeValue == null && (accessoryRoom > 0 || subtitle != null)
        val accessoryFirst = rightToLeft && !mirrors
        val totalWidth = width
        fun mirrored(frame: CYLRect): CYLRect =
            if (mirrors) CYLRect(totalWidth - frame.maxX, frame.y, frame.width, frame.height) else frame
        val margin0 = margin + if (accessoryFirst) accessoryRoom else 0f
        val trailing = insets.right + (if (indicatorFirst) 0f else deleteWidth) + badgeRoomAfter +
            (if (accessoryFirst) 0f else accessoryRoom)
        val contentTop = insets.top
        val contentHeight = max(0f, height - insets.top - insets.bottom)
        margin = margin0
        width -= trailing - margin
        val animated = hasAnimatedIcon
        val showsImage = animated || imageView.drawable != null
        val showsTitle = !titleLabel.text.isNullOrEmpty()
        val iconSize = if (animated) animationSize() else iconSizeForImage(imageView.drawable, false, style)
        val spacing = (if (showsImage && showsTitle) style.imageTitleSpacing else 0f) + (if (badgeInSpacing) room.width else 0f)
        val available = max(0f, width - 2 * margin - if (showsImage) iconSize.width + spacing else 0f)
        val titleSize = if (showsTitle) CYLSize(titleLabel.paint.measureText(titleLabel.text.toString()) / density, lineHeight(titleLabel.paint)) else CYLSize.ZERO
        var titleWidth = fitTitle(available, ceil(titleSize.width))
        var titleHeight = min(height, ceil(titleSize.height))
        // A title that may wrap (CYLMenuStyle.titleMaxLines above 1) takes as many lines as fit its width, up to the limit.
        if (showsTitle && style.titleMaxLines > CYLTagTitleMaxLines.SINGLE && !style.imagePlacement.isVertical) {
            titleHeight = min(height, ceil(wrappedTextHeight(titleLabel.text.toString(), style.titleFontForState(currentState()), titleWidth, style.titleMaxLines)))
        }
        // The title and the subtitle under it are one block, placed where a title alone is placed.
        var secondLine = if (showsTitle) subtitle else null
        // The room the measurement gave the subtitle (`heightForSubtitle`): under a stacked icon the whole content width;
        // a title kept after an empty icon slot has that much less.
        val emptySlot = if (!showsImage && !style.layoutCentered && style.contentAlignment == CYLTagContentAlignment.CYLTagContentAlignmentCenter)
            style.imageSize.width + style.imageTitleSpacing else 0f
        val textRoom = max(1f, if (style.imagePlacement.isVertical) width - 2 * margin else available - emptySlot)
        val subtitleFont = style.subtitleFontForTraitCollection()
        var subtitleWidth = 0f
        var subtitleHeight = 0f
        var subtitleLines = Int.MAX_VALUE
        secondLine?.let { text ->
            subtitleWidth = fitTitle(textRoom, ceil(textWidth(text, subtitleFont)))
            subtitleHeight = wrappedTextHeight(text, subtitleFont, max(textRoom, subtitleWidth), CYLTagTitleMaxLines.UNLIMITED)
            val stackedIcon = if (style.imagePlacement.isVertical && showsImage) iconSize.height + spacing else 0f
            val roomUnder = contentHeight - stackedIcon - titleHeight - SUBTITLE_SPACING
            // A tag too short for it (`maxItemHeight`) keeps the whole lines that fit; a dp short is rounding, not a cap.
            if (subtitleHeight > roomUnder + 1) {
                val line = ceil(fontLineHeight(subtitleFont))
                subtitleLines = max(0f, floor(roomUnder / line)).toInt()
                subtitleHeight = subtitleLines * line
                if (subtitleLines == 0) {
                    secondLine = null
                    subtitleWidth = 0f
                }
            }
        }
        var blockWidth = max(titleWidth, subtitleWidth)
        val blockHeight = titleHeight + if (secondLine != null) SUBTITLE_SPACING + subtitleHeight else 0f
        var imageX = 0f
        var titleX = 0f
        var imageY = centeredY(iconSize.height, contentTop, contentHeight, height)
        var titleY = centeredY(blockHeight, contentTop, contentHeight, height)
        val leading = style.contentAlignment == CYLTagContentAlignment.CYLTagContentAlignmentLeading
        if (style.imagePlacement.isVertical) {
            // Stacked: each centered (or at the leading margin), the group centered between the insets.
            titleWidth = fitTitle(max(0f, width - 2 * margin), ceil(titleSize.width))
            blockWidth = max(titleWidth, min(subtitleWidth, max(0f, width - 2 * margin)))
            imageX = if (leading) margin else floor((width - iconSize.width) / 2)
            titleX = if (leading) margin else floor((width - blockWidth) / 2)
            val group = (if (showsImage) iconSize.height else 0f) + spacing + (if (showsTitle) blockHeight else 0f)
            val top = centeredY(group, contentTop, contentHeight, height)
            if (style.imagePlacement == CYLTagImagePlacement.CYLTagImagePlacementBottom) {
                titleY = top
                imageY = top + if (showsTitle) blockHeight + spacing else 0f
            } else {
                imageY = top
                titleY = top + if (showsImage) iconSize.height + spacing else 0f
            }
        } else if (showsImage && showsTitle) {
            val group = iconSize.width + spacing + blockWidth
            val start = if (leading) margin else floor((width - group) / 2)
            if (style.imagePlacement == CYLTagImagePlacement.CYLTagImagePlacementTrailing) {
                titleX = start
                imageX = titleX + blockWidth + spacing
            } else {
                imageX = start
                titleX = imageX + iconSize.width + spacing
            }
        } else if (showsImage && leading) {
            imageX = margin
        } else if (showsTitle && leading) {
            titleX = margin
            blockWidth = fitTitle(max(0f, width - 2 * margin), blockWidth)
        } else if (showsImage) {
            imageX = if (style.layoutCentered) floor((width - iconSize.width) / 2) else margin
        } else if (showsTitle) {
            titleX = if (style.layoutCentered) floor((width - blockWidth) / 2) else margin + style.imageSize.width + style.imageTitleSpacing
            blockWidth = fitTitle(max(0f, width - margin - titleX), blockWidth)
        }
        // Within the block both lines are centred, or start at its leading edge.
        val blockX = titleX
        titleWidth = min(titleWidth, blockWidth)
        if (!leading) titleX += floor((blockWidth - titleWidth) / 2)
        // The room was kept after the content; right to left the badge is before it, so the content moves over.
        if (inlineSpace > 0 && rightToLeft) {
            titleX += inlineSpace
            imageX += inlineSpace
        }
        if (showsTitle) {
            place(titleLabel, mirrored(CYLRect(titleX + style.titlePositionAdjustment.horizontal,
                titleY + style.titlePositionAdjustment.vertical, titleWidth, titleHeight)))
        } else {
            place(titleLabel, CYLRect())
        }
        subtitleLabel?.let { label ->
            val text = secondLine
            if (text == null) {
                place(label, CYLRect())
            } else {
                // A leading one-line subtitle is as wide as its text, at the block's leading edge, as the title is.
                val oneLine = subtitleHeight <= ceil(fontLineHeight(subtitleFont))
                val shownWidth = if (leading && oneLine) min(blockWidth, subtitleWidth) else blockWidth
                if (label.maxLines != subtitleLines) label.maxLines = subtitleLines
                label.gravity = if (leading) Gravity.START else Gravity.CENTER_HORIZONTAL
                place(label, mirrored(CYLRect(blockX + style.titlePositionAdjustment.horizontal,
                    titleY + style.titlePositionAdjustment.vertical + titleHeight + SUBTITLE_SPACING, shownWidth, subtitleHeight)))
            }
        }
        trailingAccessory?.let { view ->
            if (accessoryRoom <= 0) {
                place(view, CYLRect())
            } else {
                val size = trailingAccessorySize(view.image!!)
                val accessoryHeight = min(size.height, contentHeight)
                val x = if (rightToLeft) insets.left else totalWidth - insets.right - size.width
                place(view, CYLRect(x, (height - accessoryHeight) / 2, size.width, accessoryHeight))
            }
        }
        if (showsImage) {
            val insetsOfImage = style.imageInsets
            val frame = mirrored(CYLRect(imageX + style.imagePositionAdjustment.horizontal,
                imageY + style.imagePositionAdjustment.vertical,
                max(0f, iconSize.width - insetsOfImage.left - insetsOfImage.right), max(0f, iconSize.height - insetsOfImage.top - insetsOfImage.bottom)))
            // The animation view and, under it, the static image (the base class shows it until the animation shows).
            animationView?.let { place(it, frame) }
            if (deferredIconView.visibility != GONE) place(deferredIconView, frame)
            place(imageView, frame)
            if (inlineSpace <= 0) layOutBadge(frame)
        } else {
            place(imageView, CYLRect())
            val titleFrame = CYLRect(titleX + style.titlePositionAdjustment.horizontal, titleY + style.titlePositionAdjustment.vertical, titleWidth, titleHeight)
            // The anchor is wider by the part of the badge CYLBadge draws inside it, so the whole badge sits after the title.
            val inside = max(0f, badgeSize().width - badgeRoom().width)
            if (inlineSpace <= 0) layOutBadge(if (showsTitle) CYLRect(titleFrame.x, titleFrame.y, titleFrame.width + inside, titleFrame.height)
                else CYLRect(insets.left, insets.top, width - 2 * margin, contentHeight))
        }
        if (inlineSpace > 0) {
            // After the title, and after an icon that follows it on the same line (before them right to left).
            val titleLeft = titleX + style.titlePositionAdjustment.horizontal
            var contentLeft = titleLeft - if (leading) 0f else floor((blockWidth - titleWidth) / 2)
            var contentRight = contentLeft + blockWidth
            if (showsImage && !style.imagePlacement.isVertical) {
                val imageLeft = imageX + style.imagePositionAdjustment.horizontal
                contentLeft = min(contentLeft, imageLeft)
                contentRight = max(contentRight, imageLeft + iconSize.width)
            }
            val badge = badgeSize()
            val left = if (rightToLeft) contentLeft - style.imageTitleSpacing - badge.width else contentRight + style.imageTitleSpacing
            layOutInlineBadge(left, titleY + style.titlePositionAdjustment.vertical + titleHeight / 2, badge.width)
        }
        val imageRadius = style.imageCornerRadius
        imageView.clipToOutline = imageRadius > 0
        if (imageRadius > 0) {
            imageView.scaleType = ImageView.ScaleType.CENTER_CROP
            val radius = min(imageRadius, min(style.imageSize.width, style.imageSize.height) / 2) * density
            imageView.outlineProvider = object : android.view.ViewOutlineProvider() {
                override fun getOutline(view: View, outline: android.graphics.Outline) {
                    outline.setRoundRect(0, 0, view.width, view.height, radius)
                }
            }
        }
        // CYLAnimatedItemView applies it, limited to half the height, with the background and the border: the appearance's number
        // (CYLAnimatedItemCornerRadiusCapsule by default, 0 is square).
        itemCornerRadius = appearance.cornerRadius
    }

    /**
     * What the badge needs beside its anchor, dp: `width` after it and `height` above it (CYLBadge centers the badge on the
     * anchor's trailing top corner, and the tag clips to its outline). Zero without a badge; iOS `CYLTagButton.badgeRoom`.
     */
    private fun badgeRoom(): CYLSize {
        if (badgeValue == null || !isShowingBadge) return CYLSize.ZERO
        val anchor = badgeAnchorView
        val badge = anchor.cylBadge ?: return CYLSize.ZERO
        badge.measure(MeasureSpec.UNSPECIFIED, MeasureSpec.UNSPECIFIED)
        val offset = anchor.cylBadgeState.centerOffset
        return CYLSize(ceil(max(0f, badge.measuredWidth / density / 2 + CYL_BADGE_CORNER_GAP_DP + offset.horizontal)),
            ceil(max(0f, badge.measuredHeight / density / 2 - offset.vertical)))
    }

    /**
     * A tag list's badge for the item a reused cell now shows. CYLBadge keeps a style it was given when the new attributes
     * no longer name it, so the style goes back to the global appearance before the new one is applied.
     */
    internal fun cylSetListBadge(value: String?, attributes: Map<String, Any?>?) {
        if (value == badgeValue && attributes == badgeAttributes) return
        val dropsStyle = badgeAttributes.orEmpty().keys.any { it !in attributes.orEmpty().keys }
        badgeValue = null
        if (dropsStyle) {
            val appearance = CYLBadgeAppearance.globalAppearance
            val state = badgeAnchorView.cylBadgeState
            state.backgroundColor = appearance.backgroundColor
            state.textColor = appearance.textColor
            state.font = appearance.font
            state.radius = appearance.radius
            state.centerOffset = appearance.centerOffset
            state.maximumBadgeNumber = appearance.maximumBadgeNumber
            state.borderColor = appearance.borderColor
            state.borderWidth = appearance.borderWidth
        }
        badgeAttributes = attributes
        badgeValue = value
        requestLayout()
    }

    /** The whole badge, dp, as [badgeRoom] last measured it; zero without a badge. */
    private fun badgeSize(): CYLSize {
        if (badgeValue == null || !isShowingBadge) return CYLSize.ZERO
        val badge = badgeAnchorView.cylBadge ?: return CYLSize.ZERO
        badge.measure(MeasureSpec.UNSPECIFIED, MeasureSpec.UNSPECIFIED)
        return CYLSize(badge.measuredWidth / density, badge.measuredHeight / density)
    }

    /**
     * What a badge needs on a title without an icon: `width` after the title (the whole badge, so it covers no character)
     * and `height` as extra tag height (what sticks out above the title, on both sides, so the title stays centred).
     */
    private fun titleBadgeSpace(): CYLSize {
        val size = badgeSize()
        return if (size.width <= 0f) CYLSize.ZERO else CYLSize(ceil(size.width), 2 * badgeRoom().height)
    }

    /**
     * The base class's badge (CYLBadge, on `badgeAnchorView`) sits at the trailing top corner of [anchor]: the icon, or the
     * title when there is no icon. This class lays out its own content, so it places the anchor itself.
     */
    private fun layOutBadge(anchor: CYLRect) {
        if (badgeValue == null) return
        place(badgeAnchorView, anchor)
        // This view does not mirror its content right to left, so the badge keeps the corner the room is kept at.
        badgeAnchorView.cylBadgeState.mirrorsInRightToLeft = false
        badgeAnchorView.bringToFront()
        badgeAnchorView.cylRefreshBadge()
    }

    /**
     * An inline badge's anchor: CYLBadge centers its badge `CYL_BADGE_CORNER_GAP_DP` right of the anchor's top right
     * corner (plus the app's `centerOffset`), so the 1 dp anchor ends that much before the badge's center, with its top
     * on the title's center line.
     */
    private fun layOutInlineBadge(left: Float, centerY: Float, badgeWidth: Float) {
        val right = left + badgeWidth / 2 - CYL_BADGE_CORNER_GAP_DP
        layOutBadge(CYLRect(right - 1f, centerY, 1f, 1f))
    }

    private fun badgeAccessibilityValue(): String? = badgeValue?.let { CYLBadgeAccessibilityDescription(context, it) }

    override fun onInitializeAccessibilityNodeInfo(info: AccessibilityNodeInfo) {
        super.onInitializeAccessibilityNodeInfo(info)
        val value = badgeAccessibilityValue() ?: return
        val label = currentStyle.displayedTitleForTitle(rawTitle?.toString()).takeIf { it.isNotEmpty() }
        info.contentDescription = listOfNotNull(label, value).joinToString(", ")
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        if (drawsCross) canvas.drawPath(crossPath, crossPaint)
    }

    /**
     * Measures `view` at the size of `frame`, then lays it out there: a container (the engine's Rive view wraps a
     * RiveAnimationView at MATCH_PARENT) lays its children out by their measured sizes, which stay 0 × 0 without it.
     */
    /**
     * The pencil and the cross of `editingIndicatorsView`, each `side` wide, at the delete indicator's place; the
     * pencil's tap area is on its side, the cross's on the other. Returns the width they take with their spacing, dp.
     */
    private fun layOutEditingIndicators(side: Float, insets: CYLEdgeInsets, width: Float, height: Float): Float {
        val style = currentStyle
        val spacing = max(0f, style.editingIndicatorSpacing)
        val m = style.editingIndicatorInsets
        val left = max(0f, m.left)
        val right = max(0f, m.right)
        val top = max(0f, m.top)
        val bottom = max(0f, m.bottom)
        val total = left + 2 * side + spacing + right
        val leading = style.deleteIndicatorPlacement == CYLTagDeleteIndicatorPlacement.CYLTagDeleteIndicatorPlacementLeading
        val x = if (leading) insets.left else max(insets.left, width - insets.right - total)
        val outer = CYLRect(x, insets.top, total, max(0f, height - insets.top - insets.bottom))
        val area = CYLRect(outer.x + left, outer.y + top, max(0f, outer.width - left - right), max(0f, outer.height - top - bottom))
        // Each icon's slot is `side` wide; the glyph fills it (iOS 3af1b7cd: the slot is the cap height x 1.25).
        val glyph = max(0f, min(side, area.height))
        val stack = editingIndicatorsView
        // The slots are `side` wide, so the stack's spacing is the editing spacing itself.
        if (stack.spacingDp != spacing) stack.spacingDp = spacing
        stack.itemViews.forEach { icon ->
            icon.iconSizeDp = com.cyl.animateditem.CYLSize(glyph, glyph)
            val params = (icon.layoutParams as? android.widget.LinearLayout.LayoutParams)
                ?: android.widget.LinearLayout.LayoutParams(0, 0)
            params.width = px(side)
            params.height = px(area.height)
            icon.layoutParams = params
        }
        place(stack, area)
        place(deleteIndicatorLabel, CYLRect())
        val middle = area.x + side + spacing / 2
        if (leading) {
            renameIndicatorHitFrame = CYLRect(0f, 0f, middle, height)
            deleteIndicatorHitFrame = CYLRect(middle, 0f, max(0f, outer.maxX + style.imageTitleSpacing - middle), height)
        } else {
            val start = max(0f, outer.x - style.imageTitleSpacing)
            renameIndicatorHitFrame = CYLRect(start, 0f, max(0f, middle - start), height)
            deleteIndicatorHitFrame = CYLRect(middle, 0f, max(0f, width - middle), height)
        }
        return total + style.imageTitleSpacing
    }

    /**
     * The title's width: `needed`, unless `limit` is short of it by more than a device pixel. The list rounds a cell's
     * edges to pixels, so a tag measured at 262.5 px can be laid out at 262 px; clamping the title to that lost its last
     * pixel and TextView ended "Book Club" with "…" (API 37, 420 dpi). Under a pixel it now spills into the inset.
     */
    private fun fitTitle(limit: Float, needed: Float): Float = if (needed - limit <= 1.01f / density) needed else min(limit, needed)

    private fun place(view: View, frame: CYLRect) {
        // Never narrower than the frame: rounding both edges could take a pixel off a title that just fits.
        val width = maxOf(0, px(frame.maxX) - px(frame.x), ceil(frame.width * density - 0.01f).toInt())
        val height = maxOf(0, px(frame.maxY) - px(frame.y))
        // Children are measured UNSPECIFIED in onMeasure; a view laid out narrower than that keeps its old text layout
        // and is clipped (PR #17). Measuring it at its frame lets the title's maxLines = 1 + ellipsize = END end it with
        // "…", and gives an animation view (Rive) its real size.
        view.measure(MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(height, MeasureSpec.EXACTLY))
        view.layout(px(frame.x), px(frame.y), px(frame.x) + width, px(frame.y) + height)
    }

    companion object {
        /** The space between the title and the subtitle, dp. */
        private const val SUBTITLE_SPACING = 2f

        /** The accessory's own size, dp. */
        private fun trailingAccessorySize(image: Drawable): CYLSize =
            CYLSize(ceil(max(0, image.intrinsicWidth) / systemDensity), ceil(max(0, image.intrinsicHeight) / systemDensity))

        /**
         * [EN] The width `trailingAccessoryImage` takes, with `imageTitleSpacing`; 0 without one.
         * [CN] `trailingAccessoryImage` 占用的宽度（含 `imageTitleSpacing`）；没有时为 0。
         */
        internal fun trailingAccessoryRoom(style: CYLMenuStyle): Float {
            val image = style.trailingAccessoryImage ?: return 0f
            val width = trailingAccessorySize(image).width
            return if (width > 0) width + style.imageTitleSpacing else 0f
        }

        /** What follows the text: the delete indicator or the editing icons while shown, else the accessory. */
        private fun trailingRoom(state: Int, showsDeleteIndicator: Boolean, showsRenameIndicator: Boolean, style: CYLMenuStyle): Float =
            if (!showsDeleteIndicator) trailingAccessoryRoom(style)
            else style.imageTitleSpacing +
                if (showsRenameIndicator) editingIndicatorsWidth(state, style) else deleteIndicatorWidthForState(state, style)

        /** The icon beside a line of text, or the slot kept for one. */
        private fun iconRoomBeside(iconSize: CYLSize, style: CYLMenuStyle): Float = when {
            !style.imagePlacement.isVertical && iconSize.width > 0 -> iconSize.width + style.imageTitleSpacing
            iconSize.width == 0f && !style.layoutCentered &&
                style.contentAlignment == CYLTagContentAlignment.CYLTagContentAlignmentCenter ->
                style.imageSize.width + style.imageTitleSpacing
            else -> 0f
        }

        /**
         * [EN] The width a tag needs to show `subtitle` on one line, beside the icon and the delete indicator or accessory.
         * [CN] 标签让副标题单行显示所需的宽度（含图标、删除指示器或后沿装饰图）。
         */
        internal fun widthForSubtitle(subtitle: String, iconSize: CYLSize, showsDeleteIndicator: Boolean,
                                      showsRenameIndicator: Boolean, style: CYLMenuStyle): Float {
            val text = ceil(textWidth(subtitle, style.subtitleFontForTraitCollection()))
            var content = text + iconRoomBeside(iconSize, style)
            if (style.imagePlacement.isVertical) content = max(content, iconSize.width)
            val sideInset = styleContentInset(style)
            return states.maxOf { state ->
                val insets = style.appearanceForState(state).contentInsets
                ceil(content + trailingRoom(state, showsDeleteIndicator, showsRenameIndicator, style) +
                    max(insets.left, sideInset) + max(insets.right, sideInset))
            }
        }

        /**
         * [EN] The height a tag `width` dp wide needs for its title, the subtitle under it and the icon, in every state.
         * [CN] 宽度为 `width` dp 的标签在各状态下容纳标题、其下的副标题和图标所需的高度。
         */
        internal fun heightForSubtitle(title: String?, subtitle: String, iconSize: CYLSize, width: Float,
                                       showsDeleteIndicator: Boolean, showsRenameIndicator: Boolean, style: CYLMenuStyle): Float {
            val text = style.displayedTitleForTitle(title)
            val sideInset = styleContentInset(style)
            val vertical = style.imagePlacement.isVertical
            var height = max(style.itemHeight, style.minimumTagSize.height)
            for (state in states) {
                val insets = style.appearanceForState(state).contentInsets
                val room = max(1f, width - max(insets.left, sideInset) - max(insets.right, sideInset) -
                    trailingRoom(state, showsDeleteIndicator, showsRenameIndicator, style) - iconRoomBeside(iconSize, style))
                val font = style.titleFontForState(state)
                val titleHeight = if (style.titleMaxLines > CYLTagTitleMaxLines.SINGLE && !vertical)
                    wrappedTextHeight(text, font, room, style.titleMaxLines) else ceil(fontLineHeight(font))
                val block = titleHeight + SUBTITLE_SPACING +
                    wrappedTextHeight(subtitle, style.subtitleFontForTraitCollection(), room, CYLTagTitleMaxLines.UNLIMITED)
                val content = if (vertical && iconSize.height > 0) block + iconSize.height + style.imageTitleSpacing
                    else max(block, iconSize.height)
                height = max(height, ceil(content + insets.top + insets.bottom))
            }
            return height
        }

        /** How much of a disabled tag's animated icon shows. */
        private const val DISABLED_ICON_ALPHA = 0.4f

        /** Stands for the item's placeholder image in the stand-in view (the drawable itself is made per view). */
        private val STAND_IN_PLACEHOLDER = Any()

        /** The room a badge of `value` and `attributes` needs, measured by a tag button of its own (iOS `badgeMetrics`). */
        internal fun badgeMetrics(context: Context, value: String, attributes: Map<String, Any?>?): CYLTagBadgeMetrics {
            val probe = CYLTagButton(context)
            probe.badgeAttributes = attributes?.minus(CYLBadgeAttributeKey.ANIMATION)
            probe.badgeValue = value
            return CYLTagBadgeMetrics(probe.badgeRoom(), probe.titleBadgeSpace(), probe.badgeSize())
        }

        /**
         * The width an inline badge (`CYLMenuStyle.badgePlacement`) adds to a tag of `style` titled `title`:
         * `imageTitleSpacing` and the badge. Zero for the default placement, without a title or without a badge.
         */
        internal fun inlineBadgeSpace(style: CYLMenuStyle, title: CharSequence?, badge: CYLSize): Float =
            if (style.badgePlacement != CYLTagBadgePlacement.CYLTagBadgePlacementInline || title.isNullOrEmpty() || badge.width <= 0f) 0f
            else style.imageTitleSpacing + ceil(badge.width)

        private val systemDensity: Float get() = Resources.getSystem().displayMetrics.density

        private fun centeredY(size: Float, contentTop: Float, contentHeight: Float, height: Float): Float =
            if (size <= contentHeight) contentTop + floor((contentHeight - size) / 2) else floor((height - size) / 2)

        private val states = listOf(CYLControlState.NORMAL, CYLControlState.SELECTED, CYLControlState.DISABLED)

        private fun paintFor(font: CYLFont): Paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = font.size * systemDensity
            typeface = font.typeface
        }

        private fun lineHeight(paint: Paint): Float {
            val metrics = paint.fontMetrics
            return (metrics.descent - metrics.ascent) / systemDensity
        }

        /**
         * The height of [text] in [font] wrapped to [width] dp and cut at [maxLines] lines, dp: what a title that may wrap needs.
         */
        internal fun wrappedTextHeight(text: String, font: CYLFont, width: Float, maxLines: Int): Float {
            val line = ceil(fontLineHeight(font))
            if (text.isEmpty() || width <= 0f) return line
            // A title that fits on one line needs no wrapping layout: most tags (iOS `+heightForTitle:iconSize:width:…`).
            if (!text.contains('\n') && ceil(textWidth(text, font)) <= width) return line
            val paint = android.text.TextPaint(paintFor(font))
            val layout = android.text.StaticLayout.Builder.obtain(text, 0, text.length, paint, max(1, ceil(width * systemDensity).toInt()))
                .setMaxLines(maxLines).setIncludePad(false).build()
            return max(line, min(layout.lineCount, maxLines) * line)
        }

        /**
         * The height of a tag [width] dp wide whose title may wrap ([CYLMenuStyle.titleMaxLines] above 1): the title wrapped to
         * the room it has beside the icon and the delete indicator, cut at the limit, plus the insets; at least
         * [heightForTitle]. A one-line style, or an icon above or below the title, keeps [heightForTitle].
         */
        @JvmStatic
        fun heightForTitleWidth(title: String?, iconSize: CYLSize, width: Float, showsDeleteIndicator: Boolean, style: CYLMenuStyle): Float =
            heightForTitleWidth(title, iconSize, width, showsDeleteIndicator, false, style)

        /** [heightForTitleWidth] with the rename indicator: the two editing icons replace the delete indicator, as in [widthForTitle]. */
        @JvmStatic
        fun heightForTitleWidth(title: String?, iconSize: CYLSize, width: Float, showsDeleteIndicator: Boolean,
                                showsRenameIndicator: Boolean, style: CYLMenuStyle): Float {
            val single = heightForTitle(title, iconSize, style)
            val text = style.displayedTitleForTitle(title)
            if (style.titleMaxLines <= CYLTagTitleMaxLines.SINGLE || text.isEmpty() || style.imagePlacement.isVertical) return single
            var height = single
            // Left and right at least the shape's inset, as the width counts it and the layout leaves it.
            val sideInset = styleContentInset(style)
            for (state in states) {
                val insets = style.appearanceForState(state).contentInsets
                var room = width - max(insets.left, sideInset) - max(insets.right, sideInset)
                if (iconSize.width > 0) room -= iconSize.width + style.imageTitleSpacing
                room -= trailingRoom(state, showsDeleteIndicator, showsRenameIndicator, style)
                val lines = wrappedTextHeight(text, style.titleFontForState(state), room, style.titleMaxLines)
                height = max(height, ceil(lines + insets.top + insets.bottom))
            }
            return height
        }

        /** The width of `text` in `font`, dp (`-sizeWithAttributes:`). */
        internal fun textWidth(text: String, font: CYLFont): Float = paintFor(font).measureText(text) / systemDensity

        /** The line height of `font`, dp (`UIFont.lineHeight`). */
        internal fun fontLineHeight(font: CYLFont): Float = lineHeight(paintFor(font))


        /**
         * `+isAnimationEngineAvailable`: CYLTabBarController's animation engine is linked. It comes with the
         * `cyl-animated-item` dependency, so it always is; each file type plays once its library is in the
         * app (Lottie, libpag, rive-android, SVGAPlayer; GIF needs none).
         */
        @JvmStatic
        fun isAnimationEngineAvailable(): Boolean = true

        private fun iconSize(image: Drawable?, style: CYLMenuStyle): CYLSize {
            if (image == null) return CYLSize.ZERO
            if (style.imageSize != CYLSize.ZERO) {
                return style.imageSize
            }
            return CYLSize(image.intrinsicWidth / systemDensity, image.intrinsicHeight / systemDensity)
        }

        /** `+iconSizeForImage:animated:style:`. */
        @JvmStatic
        fun iconSizeForImage(image: Drawable?, animated: Boolean, style: CYLMenuStyle): CYLSize {
            if (animated && isAnimationEngineAvailable()) {
                return style.resolvedAnimationSize
            }
            return iconSize(image, style)
        }

        /** `+widthForTitle:image:style:traitCollection:`. */
        @JvmStatic
        fun widthForTitle(title: String?, image: Drawable?, style: CYLMenuStyle): Float = widthForTitle(title, iconSize(image, style), false, style)

        /** `+widthForTitle:iconSize:style:traitCollection:`. */
        @JvmStatic
        fun widthForTitle(title: String?, iconSize: CYLSize, style: CYLMenuStyle): Float = widthForTitle(title, iconSize, false, style)

        /** The cap height of `font`, dp (the height of "H"). */
        internal fun fontCapHeight(font: CYLFont): Float {
            val bounds = android.graphics.Rect()
            paintFor(font).getTextBounds("H", 0, 1, bounds)
            // Without glyph bounds (a test runtime), about 0.7 of the size, as HarmonyOS and the mini program use.
            if (bounds.height() <= 0) return font.size * 0.7f
            return bounds.height() / Resources.getSystem().displayMetrics.density
        }

        /** The side of one editing icon (the pencil or the cross): the title's cap height x 1.25 (iOS 3af1b7cd). */
        internal fun editingIconSide(state: Int, style: CYLMenuStyle): Float = ceil(fontCapHeight(style.titleFontForState(state)) * 1.25f)

        /** The width of the two editing icons with the space between and around them, dp. */
        private fun editingIndicatorsWidth(state: Int, style: CYLMenuStyle): Float {
            val m = style.editingIndicatorInsets
            return max(0f, m.left) + 2 * editingIconSide(state, style) + max(0f, style.editingIndicatorSpacing) + max(0f, m.right)
        }

        private fun deleteIndicatorWidthForState(state: Int, style: CYLMenuStyle): Float {
            if (style.deleteIndicatorWidth > 0) return style.deleteIndicatorWidth
            val font = style.deleteIndicatorFontForState(state)
            if (style.deleteIndicatorLineWidth > 0) return ceil(fontLineHeight(font) * 0.75f) + 2 * style.deleteIndicatorPadding
            return ceil(textWidth(style.deleteIndicatorTitle, font))
        }

        /** `+widthForTitle:iconSize:showsDeleteIndicator:style:traitCollection:`: the widest of the three states, dp. */
        @JvmStatic
        fun widthForTitle(title: String?, iconSize: CYLSize, showsDeleteIndicator: Boolean, style: CYLMenuStyle): Float =
            widthForTitle(title, iconSize, showsDeleteIndicator, false, style)

        /**
         * `+widthForTitle:iconSize:showsDeleteIndicator:showsRenameIndicator:style:traitCollection:`: with the rename
         * indicator, the two editing icons replace the delete indicator.
         */
        @JvmStatic
        fun widthForTitle(title: String?, iconSize: CYLSize, showsDeleteIndicator: Boolean, showsRenameIndicator: Boolean,
                          style: CYLMenuStyle): Float =
            widthForTitleWithInset(title, iconSize, showsDeleteIndicator, showsRenameIndicator, style, styleContentInset(style))

        /**
         * The space between the border and the content, left and right, that the style's shape asks for: [CYLAnimatedItemLiquidGlassContentInset] for a
         * Liquid Glass style where the glass is really drawn (the same condition as the capsule), else 0. The effective inset is the larger of this
         * and the appearance's content inset.
         */
        internal fun styleContentInset(style: CYLMenuStyle): Float =
            if (style.backgroundStyle == CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass && CYLAnimatedItemView.isLiquidGlassActive()) {
                CYLAnimatedItemLiquidGlassContentInset
            } else {
                0f
            }

        private fun widthForTitleWithInset(title: String?, iconSize: CYLSize, showsDeleteIndicator: Boolean, showsRenameIndicator: Boolean,
                                           style: CYLMenuStyle, sideInset: Float): Float {
            val editingIcons = showsDeleteIndicator && showsRenameIndicator
            val text = style.displayedTitleForTitle(title)
            var width = style.minimumTagSize.width
            for (state in states) {
                val appearance = style.appearanceForState(state)
                val titleWidth = if (text.isNotEmpty()) ceil(textWidth(text, style.titleFontForState(state))) else 0f
                var content = titleWidth + iconSize.width
                if (style.imagePlacement.isVertical) {
                    // Stacked: the wider of the two.
                    content = max(titleWidth, iconSize.width)
                } else if (titleWidth > 0 && iconSize.width > 0) {
                    content += style.imageTitleSpacing
                } else if (titleWidth > 0 && !style.layoutCentered && style.contentAlignment == CYLTagContentAlignment.CYLTagContentAlignmentCenter) {
                    content += style.imageSize.width + style.imageTitleSpacing
                }
                content += trailingRoom(state, showsDeleteIndicator, editingIcons, style)
                width = max(width, ceil(content + max(appearance.contentInsets.left, sideInset) + max(appearance.contentInsets.right, sideInset)))
            }
            return width
        }

        /**
         * `+heightForStyle:traitCollection:`: the item height, or the tallest state's text plus insets, dp; with the icon
         * above or below the title, also the icon slot and the spacing.
         */
        @JvmStatic
        fun heightForStyle(style: CYLMenuStyle): Float {
            val iconHeight = if (style.imagePlacement.isVertical) max(style.imageSize.height, style.resolvedAnimationSize.height) else 0f
            val stacked = if (iconHeight > 0) iconHeight + style.imageTitleSpacing else 0f
            var height = max(style.itemHeight, style.minimumTagSize.height)
            for (state in states) {
                val insets = style.appearanceForState(state).contentInsets
                height = max(height, ceil(fontLineHeight(style.titleFontForState(state))) + stacked + insets.top + insets.bottom)
            }
            return height
        }

        /**
         * `+heightForTitle:iconSize:style:traitCollection:`: the height a tag needs for this title and an icon of
         * `iconSize` (`CYLSize.ZERO` for none) in every state, dp: the taller of the two side by side, or both and the
         * spacing when stacked; at least `style.itemHeight`.
         */
        @JvmStatic
        fun heightForTitle(title: String?, iconSize: CYLSize, style: CYLMenuStyle): Float {
            val hasTitle = style.displayedTitleForTitle(title).isNotEmpty()
            var height = max(style.itemHeight, style.minimumTagSize.height)
            for (state in states) {
                val insets = style.appearanceForState(state).contentInsets
                val line = if (hasTitle) ceil(fontLineHeight(style.titleFontForState(state))) else 0f
                val content = if (style.imagePlacement.isVertical) {
                    line + iconSize.height + if (hasTitle && iconSize.height > 0) style.imageTitleSpacing else 0f
                } else {
                    max(line, iconSize.height)
                }
                height = max(height, ceil(content + insets.top + insets.bottom))
            }
            return height
        }
    }
}



/**
 * [EN] Draws `CYLMenuStyle.trailingAccessoryImage` in its tint. The image is shared by the tags of a style, so it is tinted
 * as it is drawn, not once.
 * [CN] 以指定着色绘制 `CYLMenuStyle.trailingAccessoryImage`。同一样式的标签共用图片，因此在绘制时着色。
 */
internal class CYLTagAccessoryView(context: Context) : View(context) {
    var image: Drawable? = null
        set(value) {
            field = value
            invalidate()
        }
    /** null: the image keeps its colors. */
    var tint: Int? = null
        set(value) {
            field = value
            invalidate()
        }

    init {
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    override fun onDraw(canvas: Canvas) {
        val drawable = image ?: return
        val imageWidth = drawable.intrinsicWidth.toFloat()
        val imageHeight = drawable.intrinsicHeight.toFloat()
        if (imageWidth <= 0 || imageHeight <= 0) return
        // Its own size, scaled down to fit a shorter content area.
        val scale = min(1f, min(width / imageWidth, height / imageHeight))
        val w = (imageWidth * scale).roundToInt()
        val h = (imageHeight * scale).roundToInt()
        val x = (width - w) / 2
        val y = (height - h) / 2
        drawable.setBounds(x, y, x + w, y + h)
        drawable.setLayoutDirection(layoutDirection)
        tint?.let { drawable.setColorFilter(it, android.graphics.PorterDuff.Mode.SRC_IN) }
        drawable.draw(canvas)
        if (tint != null) drawable.clearColorFilter()
    }
}

/**
 * The system accessibility settings the core follows: Reduce Motion (Remove animations) and Increase Contrast (High
 * contrast text).
 */
object CYLAccessibility {
    /** `UIAccessibilityIsReduceMotionEnabled()`: the animator duration scale is 0. */
    @JvmStatic
    fun isReduceMotionEnabled(context: Context): Boolean =
        Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f

    /** `UIAccessibilityDarkerSystemColorsEnabled()`: High contrast text. */
    @JvmStatic
    fun isIncreaseContrastEnabled(context: Context): Boolean =
        Settings.Secure.getInt(context.contentResolver, "high_text_contrast_enabled", 0) == 1
}
