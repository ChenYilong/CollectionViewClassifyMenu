package com.cyl.classifymenu

import com.cyl.tabbar.CYLBadgeAccessibilityDescription
import com.cyl.tabbar.CYLBadgeHosting
import android.content.Context
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import android.net.Uri
import android.util.AttributeSet
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import kotlin.math.roundToInt

/**
 * `CYLTagListCell`: the cell of a tag in a `CYLTagListView`: a `CYLTagButton` filling it, a delete control over the
 * button's delete indicator, the touch ripple of the style (AndroidTagView), and the tag's accessibility: its title,
 * the badge as its value, selected / not enabled, and the delete action.
 */
open class CYLTagListCell @JvmOverloads constructor(context: Context, attrs: AttributeSet? = null) : ViewGroup(context, attrs), CYLBadgeHosting {

    val button: CYLTagButton = CYLTagButton(context).apply {
        isClickable = false
        isFocusable = false
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
    }
    /** The view the tag's badge is drawn on: the button's badge anchor, on its icon (iOS `cylBadgeAnchorView`). */
    override val cylBadgeAnchorView: ViewGroup get() = button.badgeAnchorView

    /**
     * True while the tag shows a badge: the cell's `contentDescription` then already holds its description
     * ([configureBadge]), and the button hides its descendants, so the badge is not read twice (iOS
     * `cylBadgeHostDescribesBadge`). It is also true for a badge with an empty label, which adds no text to the
     * description, as on iOS.
     */
    val cylBadgeHostDescribesBadge: Boolean get() = button.badgeValue != null

    /**
     * Set by a list that follows the cell's touches itself: the tap areas below then take none, so that a long press that
     * starts on the title or an icon drags the tag too (iOS: the long-press recognizer sits on the list); the list hands a
     * tap on one of them to [performTapAreaClickAt].
     */
    internal var touchesGoToList: Boolean = false

    /** A tap area over the button; clicked through the touch, or through the list while [touchesGoToList]. */
    private inner class TapArea(context: Context) : View(context) {
        override fun onTouchEvent(event: MotionEvent): Boolean = !touchesGoToList && super.onTouchEvent(event)
    }

    private val deleteControl: View = TapArea(context).apply {
        visibility = GONE
        cyl_accessibilityIdentifier = CYLTagListDeleteAccessibilityIdentifier
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
        setOnClickListener { delete() }
    }
    private val ripple = CYLTagRipple(this)

    /** The style last applied to `button` (held weakly on iOS: compared by identity only). */
    var appliedStyle: CYLMenuStyle? = null

    var deletable: Boolean = false
        set(value) {
            field = value
            button.showsDeleteIndicator = value
            deleteControl.visibility = if (value) VISIBLE else GONE
            updateAccessibility()
            requestLayout()
        }

    var deleteHandler: (() -> Unit)? = null

    private val renameControl: View = TapArea(context).apply {
        visibility = GONE
        cyl_accessibilityIdentifier = CYLTagListRenameAccessibilityIdentifier
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
        setOnClickListener { rename() }
    }
    private val titleControl: View = TapArea(context).apply {
        visibility = GONE
        cyl_accessibilityIdentifier = CYLTagListRenameTitleAccessibilityIdentifier
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
        setOnClickListener { rename() }
    }

    /**
     * `isRenamable`: shows the rename indicator (a pencil before the cross, `CYLTagButton.showsRenameIndicator`) and
     * makes it tappable; also adds a TalkBack "Edit" action. Needs `deletable`. False by default.
     */
    var isRenamable: Boolean = false
        set(value) {
            field = value
            button.showsRenameIndicator = value
            renameControl.visibility = if (value) VISIBLE else GONE
            titleControl.visibility = if (renamesOnTitleTap && value) VISIBLE else GONE
            updateAccessibility()
            requestLayout()
        }

    /** `renameHandler`: called when the rename indicator is tapped (or the TalkBack action), and on a title tap while `renamesOnTitleTap`. */
    var renameHandler: (() -> Unit)? = null

    /** `renamesOnTitleTap`: a tap on the title (outside the editing icons) renames too. Needs `isRenamable`. False by default. */
    var renamesOnTitleTap: Boolean = false
        set(value) {
            field = value
            titleControl.visibility = if (value && isRenamable) VISIBLE else GONE
            requestLayout()
        }

    var additionalAccessibilityActions: List<CYLAccessibilityAction>? = null
        set(value) {
            field = value?.toList()
            updateAccessibility()
        }

    private var accessibilityHintText: String? = null
    private var selectedForAccessibility: Boolean = false

    init {
        addView(button)
        addView(titleControl)
        addView(deleteControl)
        addView(renameControl)
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_YES
        isFocusable = true
        setWillNotDraw(false)
        updateAccessibility()
    }

    /** `accessibilityHint` of the cell. */
    var accessibilityHint: String?
        get() = accessibilityHintText
        set(value) {
            accessibilityHintText = value
            updateAccessibility()
        }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        button.measure(widthMeasureSpec, heightMeasureSpec)
        setMeasuredDimension(resolveSize(button.measuredWidth, widthMeasureSpec), resolveSize(button.measuredHeight, heightMeasureSpec))
        button.measure(MeasureSpec.makeMeasureSpec(measuredWidth, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(measuredHeight, MeasureSpec.EXACTLY))
        deleteControl.measure(MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED), MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
        renameControl.measure(MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED), MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
        titleControl.measure(MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED), MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
    }

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        button.layout(0, 0, r - l, b - t)
        val density = resources.displayMetrics.density
        val hit = if (deletable) button.deleteIndicatorHitFrame else CYLRect()
        deleteControl.layout((hit.x * density).roundToInt(), (hit.y * density).roundToInt(), (hit.maxX * density).roundToInt(), (hit.maxY * density).roundToInt())
        val rename = if (isRenamable) button.renameIndicatorHitFrame else CYLRect()
        renameControl.layout((rename.x * density).roundToInt(), (rename.y * density).roundToInt(), (rename.maxX * density).roundToInt(), (rename.maxY * density).roundToInt())
        if (isRenamable && renamesOnTitleTap) {
            // The title's frame, kept clear of the icons' tap areas.
            val title = button.titleLabel
            var right = title.right
            val iconsLeft = minOf(renameControl.left, deleteControl.left)
            if (right > iconsLeft && title.left < iconsLeft) right = iconsLeft
            val slop = (4 * density).roundToInt()
            titleControl.layout(title.left, maxOf(0, title.top - slop), right, minOf(b - t, title.bottom + slop))
        } else {
            titleControl.layout(0, 0, 0, 0)
        }
    }

    /** Clicks the topmost shown tap area at (`x`, `y`), px in the cell; false when there is none there. */
    internal fun performTapAreaClickAt(x: Float, y: Float): Boolean {
        val area = listOf(renameControl, deleteControl, titleControl).firstOrNull {
            it.visibility == VISIBLE && x >= it.left && x < it.right && y >= it.top && y < it.bottom
        } ?: return false
        area.performClick()
        return true
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_DOWN) showRippleAtPoint(CYLPoint(event.x / resources.displayMetrics.density, event.y / resources.displayMetrics.density))
        return super.onTouchEvent(event)
    }

    override fun setPressed(pressed: Boolean) {
        super.setPressed(pressed)
        button.isPressed = pressed
    }

    /** `-showRippleAtPoint:`: the style's ripple from `point` (dp), unless there is no ripple color or Reduce Motion. */
    fun showRippleAtPoint(point: CYLPoint) {
        ripple.show(point, button.style)
    }

    override fun dispatchDraw(canvas: Canvas) {
        super.dispatchDraw(canvas)
        ripple.draw(canvas)
    }

    private fun delete() {
        deleteHandler?.invoke()
    }

    private fun rename() {
        renameHandler?.invoke()
    }

    private fun updateAccessibility() {
        val actions = ArrayList<CYLAccessibilityAction>()
        if (deletable) actions.add(CYLAccessibilityAction(CYLMenuLocalizedString("CYLMenuDeleteTag", "Deletes a tag")) { delete(); true })
        if (isRenamable) actions.add(CYLAccessibilityAction(CYLMenuLocalizedString("CYLMenuRenameTag", "Renames a tag")) { rename(); true })
        additionalAccessibilityActions?.let { actions.addAll(it) }
        CYLAccessibilityNode.apply(this, true, selectedForAccessibility, accessibilityHintText, actions)
    }

    /** `-prepareForReuse`. */
    open fun prepareForReuse() {
        deleteHandler = null
        renameHandler = null
        additionalAccessibilityActions = null
        renamesOnTitleTap = false
        isRenamable = false
        deletable = false
        button.subtitle = null
    }

    /**
     * The item's badge, after `configureWithTitle` (null removes the one a reused cell showed). The cell is what a screen
     * reader reads, so the badge's description joins the cell's.
     */
    internal fun configureBadge(value: String?, attributes: Map<String, Any?>?, label: String?) {
        button.cylSetListBadge(value, attributes)
        val spoken = value?.let { label ?: CYLBadgeAccessibilityDescription(context, it) }
        if (!spoken.isNullOrEmpty()) contentDescription = "$contentDescription, $spoken"
    }

    /** `-configureWithTitle:image:selectedImage:animationURL:style:selected:enabled:`. */
    fun configureWithTitle(title: String, image: Drawable?, selectedImage: Drawable?, animationURL: Uri?, style: CYLMenuStyle, selected: Boolean, enabled: Boolean) {
        if (appliedStyle !== style) {
            button.style = style
            appliedStyle = style
        }
        // Issue #9: one appearance pass for the whole bind, not one per setter.
        button.updatingAppearanceOnce {
            button.animationURL = animationURL?.toString()
            button.title = title
            button.image = image
            button.selectedImage = selectedImage
            button.isEnabled = enabled
            button.isSelected = selected
        }
        // A space (a word picker cell) is read as "Space", not as silence.
        val spoken = if (title.isNotEmpty() && title.isBlank()) CYLMenuLocalizedString("CYLMenuSpaceCharacter", "A space character") else title
        contentDescription = spoken
        cyl_accessibilityIdentifier = CYLTagListItemAccessibilityIdentifier
        accessibilityHintText = null
        selectedForAccessibility = selected
        isEnabled = enabled
        updateAccessibility()
    }
}
