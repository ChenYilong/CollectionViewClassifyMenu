import { CYLAccessibilitySelectedModifier } from '../core/CYLAccessibilitySelected';
/**
 * The cell of the tag list (iOS CYLTagListCell.swift; Android CYLTagListCell.kt): one `CYLTagButton` (the tag view);
 * the cell is the accessibility element, a button whose label is the tag's title. It shows the style's touch ripple
 * and makes the delete indicator tappable.
 *
 * `CYLTagListCell` holds the state and the API; `CYLTagListCellComponent` draws it.
 */
import { CYLMenuLocalizedString } from '../core/CYLMenuResources';
import { CYLRect } from '../core/CYLTypes';
import { CYLMenuStyle } from '../core/CYLMenuStyle';
import { CYLImage, CYLPoint } from '../core/CYLTypes';
import { CYLTagButton, CYLTagButtonComponent } from './CYLTagButton';
import { CYLAnimatedItemBackgroundModifier } from 'cyl-animated-item';
import { CYLBadge, CYLBadgeView } from 'cyl-badge';
import { CYLTagListAccessibilityIdentifier } from './CYLTagListAccessibility';

/** A ripple to play: a circle from the touch point to the farthest corner, fading out. */
export class CYLTagRipple {
  x: number = 0;
  y: number = 0;
  radius: number = 0;
  color: string = '';
  alpha: number = 0;
  /** Seconds. */
  duration: number = 1;

  /**
   * `style`'s touch ripple from `point` in a tag of that size, or undefined without a `rippleColor`. A tag and the
   * list's inline fold cell play it.
   */
  static of(style: CYLMenuStyle, width: number, height: number, point: CYLPoint): CYLTagRipple | undefined {
    const rippleColor = style.rippleColor;
    if (rippleColor === undefined) {
      return undefined;
    }
    // AndroidTagView's ripple: a circle from the touch point to the farthest corner, fading out.
    const dx = Math.max(point.x, width - point.x);
    const dy = Math.max(point.y, height - point.y);
    const ripple = new CYLTagRipple();
    ripple.x = point.x;
    ripple.y = point.y;
    ripple.radius = Math.sqrt(dx * dx + dy * dy);
    ripple.color = rippleColor;
    ripple.alpha = Math.min(1, Math.max(0, style.rippleAlpha));
    ripple.duration = style.rippleDuration > 0 ? style.rippleDuration : 1;
    return ripple;
  }
}

@Observed
export class CYLTagListCell {
  /** Bumped on every change the component draws. */
  revision: number = 0;
  /** The tag view. The cell handles touches, so the button ignores them. */
  readonly button: CYLTagButton = new CYLTagButton();
  /** The list's style object last applied, so that a style is copied into the button only when it changes. */
  appliedStyle?: CYLMenuStyle;
  /** Called when the delete indicator is tapped. */
  deleteHandler?: () => void;
  /** The cell's screen reader label (the tag's title). */
  accessibilityLabel: string = '';
  accessibilityHint?: string;
  /** The component id (`CYLTagListAccessibilityIdentifier`). */
  accessibilityIdentifier: string = CYLTagListAccessibilityIdentifier.item;
  /** Whether the cell reads as selected. */
  accessibilitySelected: boolean = false;
  accessibilityEnabled: boolean = true;
  /** Set by the component to play ripples. */
  rippleListener?: (ripple: CYLTagRipple) => void;
  /** What `CYLTagListState.playsAnimationsOnDisplay` last started in this cell (the list's reload and the animation), '' for none. */
  startedAnimation: string = '';
  /** The item the tag list bound this cell to, for the frame its icon keeps when the cell is dropped; '' for none. */
  frameKey: string = '';
  private deletableValue: boolean = false;
  private renamableValue: boolean = false;
  /** `renameHandler`: called when the rename indicator is tapped, and on a title tap while `renamesOnTitleTap`. */
  renameHandler?: () => void;
  /** `renamesOnTitleTap`: a tap on the title (outside the editing icons) renames too. Needs `isRenamable`. */
  renamesOnTitleTap: boolean = false;

  /**
   * `isRenamable`: shows the rename indicator (an edit icon before the cross, `CYLTagButton.showsRenameIndicator`) and
   * makes it tappable. Needs `isDeletable`. False by default.
   */
  get isRenamable(): boolean {
    return this.renamableValue;
  }

  set isRenamable(value: boolean) {
    this.renamableValue = value;
    this.button.showsRenameIndicator = value;
    this.revision++;
  }

  /** The label of the rename indicator for screen readers ("Edit"). */
  get renameAccessibilityLabel(): string {
    return CYLMenuLocalizedString('CYLMenuRenameTag');
  }

  /** The title's tap area while `renamesOnTitleTap`: the title, clear of the editing icons, 4 vp taller each way. */
  get renameTitleFrame(): CYLRect {
    if (!this.renamableValue || !this.renamesOnTitleTap) {
      return new CYLRect();
    }
    const title = this.button.titleLabel.frame;
    const icons = Math.min(this.button.renameIndicatorHitFrame.x, this.button.deleteIndicatorHitFrame.x);
    const right = title.maxX > icons && title.x < icons ? icons : title.maxX;
    const top = Math.max(0, title.y - 4);
    return new CYLRect(title.x, top, Math.max(0, right - title.x), Math.min(this.button.bounds.height, title.maxY + 4) - top);
  }

  /** Shows the delete indicator and makes it tappable. False by default. */
  get isDeletable(): boolean {
    return this.deletableValue;
  }

  set isDeletable(value: boolean) {
    this.deletableValue = value;
    this.button.showsDeleteIndicator = value;
    this.revision++;
  }

  /** The label of the delete indicator for screen readers. */
  get deleteAccessibilityLabel(): string {
    return CYLMenuLocalizedString('CYLMenuDeleteTag');
  }

  /** Pressed: `CYLMenuStyle.highlightedBackgroundColor`. */
  get isHighlighted(): boolean {
    return this.button.isHighlighted;
  }

  set isHighlighted(value: boolean) {
    this.button.isHighlighted = value;
  }

  /**
   * Plays `CYLMenuStyle`'s touch ripple (`rippleColor`) from `point`, in the tag's coordinates; a touch plays it
   * too.
   */
  showRipple(point: CYLPoint): void {
    const bounds = this.button.bounds;
    const ripple = CYLTagRipple.of(this.button.style, bounds.width, bounds.height, point);
    if (ripple !== undefined) {
      this.rippleListener?.(ripple);
    }
  }

  /**
   * [EN] Shows a tag: its title (also its accessibility label), icons, look and state, and `subtitle` under the title, which
   *      joins the label ("title, subtitle").
   * [CN] 显示一个标签：标题（同时是无障碍标签）、图标、外观与状态，以及标题下方的 `subtitle`，它并入无障碍标签（“标题, 副标题”）。
   */
  configure(title: string, image: CYLImage | undefined, selectedImage: CYLImage | undefined,
    animationURL: string | undefined, style: CYLMenuStyle, isSelected: boolean, isEnabled: boolean,
    subtitle?: string): void {
    if (this.appliedStyle !== style) {
      this.button.style = style;
      this.appliedStyle = style;
    }
    this.button.animationURL = animationURL;
    this.button.title = title;
    this.button.subtitle = subtitle;
    this.button.image = image;
    this.button.selectedImage = selectedImage;
    this.button.isEnabled = isEnabled;
    this.button.isSelected = isSelected;
    // A space (a word picker cell) is read as "Space", not as silence.
    this.accessibilityLabel = title.length > 0 && title.trim().length === 0 ?
      CYLMenuLocalizedString('CYLMenuSpaceCharacter') : title;
    if (subtitle !== undefined && subtitle.length > 0) {
      this.accessibilityLabel = `${this.accessibilityLabel}, ${subtitle}`;
    }
    this.accessibilityIdentifier = CYLTagListAccessibilityIdentifier.item;
    this.accessibilityHint = undefined;
    this.accessibilitySelected = isSelected;
    this.accessibilityEnabled = isEnabled;
    this.revision++;
  }

  /**
   * The frame, in the tag's coordinates, the tag's badge is drawn in: the button's badge anchor, on its icon (the view
   * `cylBadgeAnchorView` on iOS, where CYLBadge draws the badge).
   */
  get cylBadgeAnchorFrame(): CYLRect {
    return this.button.badgeAnchorFrame;
  }

  /**
   * True while the tag shows a badge: the cell's accessibility label then already holds the badge's description
   * (`configureBadge`), so the badge itself is hidden from the screen reader (iOS `cylBadgeHostDescribesBadge`).
   */
  get cylBadgeHostDescribesBadge(): boolean {
    return this.button.badge !== undefined;
  }

  /**
   * The item's badge, after `configure` (undefined removes the one a reused cell showed). The cell is what a screen
   * reader reads, so the badge's description (`spoken`, else the badge's own) joins the cell's.
   */
  configureBadge(value: string | undefined, attributes: Record<string, Object> | undefined,
    spoken: string | undefined): void {
    this.button.setItemBadge(value, attributes);
    const described = this.cylBadgeHostDescribesBadge ? (spoken ?? this.button.accessibilityValue) : undefined;
    if (described !== undefined && described.length > 0) {
      this.accessibilityLabel = this.accessibilityLabel.length > 0 ? `${this.accessibilityLabel}, ${described}` : described;
    }
    this.revision++;
  }

  /**
   * A tap at (`x`, `y`) in the cell: on the rename indicator (or the title while `renamesOnTitleTap`) it calls
   * `renameHandler`, on the delete indicator `deleteHandler`; returns whether it did. The list takes every physical tap
   * on an item in one gesture (ahead of the views inside it), so it asks the cell first.
   */
  performTapAt(x: number, y: number): boolean {
    const inside = (frame: CYLRect): boolean => frame.width > 0 && frame.height > 0 && x >= frame.x &&
      x < frame.x + frame.width && y >= frame.y && y < frame.y + frame.height;
    if (this.renamableValue && inside(this.button.renameIndicatorHitFrame)) {
      this.renameHandler?.();
      return true;
    }
    if (this.deletableValue && inside(this.button.deleteIndicatorHitFrame)) {
      this.deleteHandler?.();
      return true;
    }
    if (this.renamableValue && this.renamesOnTitleTap && inside(this.renameTitleFrame)) {
      this.renameHandler?.();
      return true;
    }
    return false;
  }

  /** Clears what a reused cell must not keep (`prepareForReuse`). */
  prepareForReuse(): void {
    this.deleteHandler = undefined;
    this.renameHandler = undefined;
    this.button.subtitle = undefined;
    this.renamesOnTitleTap = false;
    this.isRenamable = false;
    this.isDeletable = false;
  }
}

/** Draws a `CYLTagListCell`; `onCellClick` gets the taps outside the delete indicator. */
/**
 * Issue #9 (many tags): reusable. A tag list shows only the tags near the screen, so scrolling removes cells at one edge
 * and adds them at the other; ArkUI hands a removed cell to the next one added instead of building a new one (building
 * them cost about 15 ms each on the x86 emulator, the most of a slow frame).
 */
@Reusable
@Component
export struct CYLTagListCellComponent {
  @ObjectLink cell: CYLTagListCell;
  @Prop cellWidth?: number;
  @Prop cellHeight?: number;
  onCellClick?: () => void;
  @State private rippleVisible: boolean = false;
  @State private rippleX: number = 0;
  @State private rippleY: number = 0;
  @State private rippleRadius: number = 0;
  @State private rippleColor: string = '';
  @State private rippleScale: number = 0.05;
  @State private rippleOpacity: number = 0;

  aboutToAppear(): void {
    this.cell.rippleListener = (ripple: CYLTagRipple) => this.play(ripple);
  }

  aboutToDisappear(): void {
    this.cell.rippleListener = undefined;
  }

  /** Reused for another item: its cell, size and tap handler, and no ripple left from the item before. */
  aboutToReuse(params: Record<string, Object>): void {
    const cell = params['cell'] as CYLTagListCell;
    this.onCellClick = params['onCellClick'] as (() => void) | undefined;
    this.rippleVisible = false;
    this.rippleOpacity = 0;
    cell.rippleListener = (ripple: CYLTagRipple) => this.play(ripple);
  }

  /** Put in the reuse pool: the item it showed no longer plays its ripple here. */
  aboutToRecycle(): void {
    this.cell.rippleListener = undefined;
  }

  private play(ripple: CYLTagRipple): void {
    this.rippleX = ripple.x;
    this.rippleY = ripple.y;
    this.rippleRadius = ripple.radius;
    this.rippleColor = ripple.color;
    this.rippleScale = 0.05;
    this.rippleOpacity = ripple.alpha;
    this.rippleVisible = true;
    this.getUIContext().animateTo({
      duration: ripple.duration * 1000,
      curve: Curve.EaseOut,
      onFinish: () => {
        this.rippleVisible = false;
      }
    }, () => {
      this.rippleScale = 1;
      this.rippleOpacity = 0;
    });
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      CYLTagButtonComponent({
        button: this.cell.button,
        tagWidth: this.cellWidth,
        tagHeight: this.cellHeight,
        interactive: false
      })
      if (this.rippleVisible) {
        Circle()
          .width(2 * this.rippleRadius)
          .height(2 * this.rippleRadius)
          .fill(this.rippleColor)
          .position({ x: this.rippleX - this.rippleRadius, y: this.rippleY - this.rippleRadius })
          .scale({ x: this.rippleScale, y: this.rippleScale })
          .opacity(this.rippleOpacity)
          .hitTestBehavior(HitTestMode.Transparent)
          .accessibilityLevel('no')
      }
      if (this.cell.revision >= 0 && this.cell.isDeletable) {
        Column()
          .width(this.cell.button.deleteIndicatorHitFrame.width)
          .height(this.cell.button.deleteIndicatorHitFrame.height)
          .position({ x: this.cell.button.deleteIndicatorHitFrame.x, y: this.cell.button.deleteIndicatorHitFrame.y })
          .id(CYLTagListAccessibilityIdentifier.deleteButton)
          .accessibilityText(this.cell.deleteAccessibilityLabel)
          .onClick(() => this.cell.deleteHandler?.())
      }
      if (this.cell.revision >= 0 && this.cell.isRenamable) {
        Column()
          .width(this.cell.button.renameIndicatorHitFrame.width)
          .height(this.cell.button.renameIndicatorHitFrame.height)
          .position({ x: this.cell.button.renameIndicatorHitFrame.x, y: this.cell.button.renameIndicatorHitFrame.y })
          .id(CYLTagListAccessibilityIdentifier.renameButton)
          .accessibilityText(this.cell.renameAccessibilityLabel)
          .onClick(() => this.cell.renameHandler?.())
        if (this.cell.renamesOnTitleTap) {
          Column()
            .width(this.cell.renameTitleFrame.width)
            .height(this.cell.renameTitleFrame.height)
            .position({ x: this.cell.renameTitleFrame.x, y: this.cell.renameTitleFrame.y })
            .id(CYLTagListAccessibilityIdentifier.renameTitle)
            .accessibilityLevel('no')
            .onClick(() => this.cell.renameHandler?.())
        }
      }
    }
    .clip(true)
    .id(this.cell.accessibilityIdentifier)
    .accessibilityGroup(true)
    .accessibilityText(this.cell.accessibilityLabel)
    .accessibilityDescription(this.cell.accessibilityHint ?? '')
    .attributeModifier(new CYLAccessibilitySelectedModifier(this.cell.accessibilitySelected))
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.cell.isHighlighted = this.cell.accessibilityEnabled;
        if (event.touches.length > 0) {
          this.cell.showRipple(new CYLPoint(event.touches[0].x, event.touches[0].y));
        }
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.cell.isHighlighted = false;
      }
    })
    .onClick(() => this.onCellClick?.())
  }
}

/**
 * Issue #9: a tag list cell whose tag draws only its title and maybe a badge (`CYLTagButton.drawsTitleAndBadgeOnly`, no delete or rename hit
 * area): the title and the tag's background in one component, where `CYLTagListCellComponent` nests
 * `CYLTagButtonComponent` and its icon, badge and indicator branches. Flat tags only (glass needs the background
 * modifier). The same look (the button's title part and colours), ripple, touches and accessibility. The list gives the button its size before drawing
 * (`setBounds`), so the title's frame is ready on the first layout.
 */
@Reusable
@Component
export struct CYLTagListPlainCellComponent {
  @ObjectLink cell: CYLTagListCell;
  @Prop cellWidth?: number;
  @Prop cellHeight?: number;
  onCellClick?: () => void;
  @State private rippleVisible: boolean = false;
  @State private rippleX: number = 0;
  @State private rippleY: number = 0;
  @State private rippleRadius: number = 0;
  @State private rippleColor: string = '';
  @State private rippleScale: number = 0.05;
  @State private rippleOpacity: number = 0;

  aboutToAppear(): void {
    this.cell.rippleListener = (ripple: CYLTagRipple) => this.play(ripple);
  }

  aboutToDisappear(): void {
    this.cell.rippleListener = undefined;
  }

  aboutToReuse(params: Record<string, Object>): void {
    const cell = params['cell'] as CYLTagListCell;
    this.onCellClick = params['onCellClick'] as (() => void) | undefined;
    this.rippleVisible = false;
    this.rippleOpacity = 0;
    cell.rippleListener = (ripple: CYLTagRipple) => this.play(ripple);
  }

  aboutToRecycle(): void {
    this.cell.rippleListener = undefined;
  }

  private play(ripple: CYLTagRipple): void {
    this.rippleX = ripple.x;
    this.rippleY = ripple.y;
    this.rippleRadius = ripple.radius;
    this.rippleColor = ripple.color;
    this.rippleScale = 0.05;
    this.rippleOpacity = ripple.alpha;
    this.rippleVisible = true;
    this.getUIContext().animateTo({
      duration: ripple.duration * 1000,
      curve: Curve.EaseOut,
      onFinish: () => {
        this.rippleVisible = false;
      }
    }, () => {
      this.rippleScale = 1;
      this.rippleOpacity = 0;
    });
  }

  // Reading `revision` first makes every attribute update when the button changes (as CYLTagButtonComponent).
  private button(): CYLTagButton {
    return this.cell.button.revision >= 0 ? this.cell.button : this.cell.button;
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (!this.button().titleLabel.isHidden) {
        Text(this.button().titleLabel.text ?? '')
          .fontSize(this.button().titleLabel.font.size)
          .fontWeight(this.button().titleLabel.font.weight)
          .fontColor(this.button().resolvedTitleColor())
          .maxLines(this.button().titleLabel.maxLines)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width(this.button().titleLabel.frame.width)
          .height(this.button().titleLabel.frame.height)
          .position({ x: this.button().titleLabel.frame.x, y: this.button().titleLabel.frame.y })
      }
      // The badge as CYLTagButtonComponent draws it (a ForEach for the same reason: a reused cell that loses its badge).
      ForEach(this.button().badge !== undefined ? [this.button().badge] : [], (badge: CYLBadge) => {
        Stack({ alignContent: Alignment.TopStart }) {
          CYLBadgeView({ badge: badge, anchorWidth: this.cell.cylBadgeAnchorFrame.width })
        }
        .width(this.cell.cylBadgeAnchorFrame.width)
        .height(this.cell.cylBadgeAnchorFrame.height)
        .position({ x: this.cell.cylBadgeAnchorFrame.x, y: this.cell.cylBadgeAnchorFrame.y })
        .clip(false)
        .hitTestBehavior(HitTestMode.None)
        .accessibilityLevel('no-hide-descendants')
      }, (badge: CYLBadge) => `${this.button().badgeIdentity}`)
      if (this.rippleVisible) {
        Circle()
          .width(2 * this.rippleRadius)
          .height(2 * this.rippleRadius)
          .fill(this.rippleColor)
          .position({ x: this.rippleX - this.rippleRadius, y: this.rippleY - this.rippleRadius })
          .scale({ x: this.rippleScale, y: this.rippleScale })
          .opacity(this.rippleOpacity)
          .hitTestBehavior(HitTestMode.Transparent)
          .accessibilityLevel('no')
      }
    }
    .width(this.cellWidth ?? this.button().intrinsicSize().width)
    .height(this.cellHeight ?? this.button().intrinsicSize().height)
    // A flat background (the list draws glass tags with the full cell): the colour, radius and border as
    // CYLAnimatedItemBackgroundModifier sets them for flat, as plain attributes (no modifier object per update).
    .backgroundColor(this.button().backgroundColor)
    .borderRadius(CYLAnimatedItemBackgroundModifier.resolvedCornerRadius(this.button().itemBackgroundStyle,
      this.button().appearanceCornerRadius))
    .borderWidth(this.button().borderWidth)
    .borderColor(this.button().borderColor)
    .clip(true)
    .id(this.cell.accessibilityIdentifier)
    .accessibilityGroup(true)
    .accessibilityText(this.cell.accessibilityLabel)
    .accessibilityDescription(this.cell.accessibilityHint ?? '')
    .attributeModifier(new CYLAccessibilitySelectedModifier(this.cell.accessibilitySelected))
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.cell.isHighlighted = this.cell.accessibilityEnabled;
        if (event.touches.length > 0) {
          this.cell.showRipple(new CYLPoint(event.touches[0].x, event.touches[0].y));
        }
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.cell.isHighlighted = false;
      }
    })
    .onClick(() => this.onCellClick?.())
  }
}
