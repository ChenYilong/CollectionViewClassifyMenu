/**
 * One tag (iOS CYLTagButton.swift; Android CYLTagButton.kt): an icon and a title side by side (the icon after, above or
 * below the title with `imagePlacement`), in a box drawn from the style's appearance for the current state, with an
 * optional delete indicator, an optional badge and an optional animated icon (Lottie, PAG, Rive, SVGA or GIF, by the
 * file's extension). It is also the one icon + title + animated icon component of the libraries built on this one (a
 * search bar item, a placeholder's icon): `new CYLTagButton(title, image, animationURL)` makes one for use on its own.
 *
 * The animated icon is CYLTabBarController's shared component, `CYLAnimatedItemView` (`CYLTagAnimatedIcon`): iOS and
 * Android subclass it, and ArkTS structs cannot subclass, so the tag wraps it in its icon slot and keeps its own
 * layout, measuring, title, delete indicator and badge. The library depends on no animation library: the app registers
 * the types it plays (`CYLAnimatedItemEngines.register(type)`) and the views that play them
 * (`CYLTagAnimationBuilder.register(builder)`); a type nobody registered shows the static image, or the placeholder.
 *
 * `CYLTagButton` holds the state, the layout and the API (as the iOS class); `CYLTagButtonComponent` draws it, and
 * `CYLTagButtonHost` draws it inside an ArkUI V2 (`@ComponentV2`) parent. The icon may be a pixel image, a rawfile, a
 * pixel map or a system symbol (`$r('sys.symbol.camera')`, drawn with `SymbolGlyph`); every color takes a
 * `ResourceColor`, so theme colors (`$r('sys.color.font_primary')`) follow the color mode.
 */
import {
  CYLAnimatedItemEngines, CYLAnimatedItemStackItem, CYLAnimatedItemStackModel, CYLAnimatedItemStackView, cylIconColorFilter
} from 'cyl-animated-item';
import { CYLBadge, CYLBadgeView } from 'cyl-badge';
import { LifecycleRegistry } from 'cyl-utils';
import { CYLAnimatedItemBackgroundModifier, CYLAnimatedItemBackgroundStyle } from 'cyl-animated-item';
import { CYLAnimatedItemColorInput, CYLAnimatedItemColorResolver, CYLLiquidGlass } from 'cyl-animated-item';
import { CYLAnimatedItemContrast, CYLAnimatedItemContrastKindIcon, CYLAnimatedItemContrastKindText } from 'cyl-animated-item';
import { CYLAnimationPlayer, CYLAnimationSource } from '../components/CYLAnimationPlayer';
import { CYLTagBadgeMetrics, cylMakeTagBadge } from './CYLTagBadgeMetrics';
import {
  CYLTagAnimatedIcon, cylTagAnimatedIconOuterHeight, cylTagAnimatedIconOuterWidth, cylTagAnimationImage
} from '../components/CYLTagAnimatedIcon';
import { CYLTagAnimationContentMode, CYLTagAnimationContentModeProviding } from '../core/CYLTagAnimationContentMode';
import { CYL_TAG_SUBTITLE_SPACING, CYLTagButtonMetrics } from '../components/CYLTagListState';
import {
  CYLMenuStyle, CYLSectionStyleColors, CYLTagBackgroundStyle, CYLTagContentAlignment, CYLTagDeleteIndicatorPlacement, CYLTagImagePlacement,
  CYLTagImagePlacementIsVertical, CYLTagTitleMaxLines
} from '../core/CYLMenuStyle';
import { CYLTagAppearance } from '../core/CYLTagAppearance';
import { CYLMenuLocalizedString } from '../core/CYLMenuResources';
import { CYLUIContext } from '../core/CYLUIContext';
import {
  CYLColor, CYLColorKey, CYLControlState, CYLEdgeInsets, CYLFont, CYLImage, CYLImageIsSymbol, CYLOffset, CYLRect, CYLSize
} from '../core/CYLTypes';

const DISABLED_ANIMATION_ALPHA: number = 0.4;
/**
 * The side of a system symbol drawn without an icon slot (a zero `imageSize`), SymbolGlyph's default font size.
 */
const SYMBOL_DEFAULT_SIDE: number = 16;

/** CYLBadgeView centres the badge this far right of its anchor's trailing top corner, vp. */
const INLINE_BADGE_CORNER_GAP: number = 2;
/** CYLBadge shows a badge only on an anchor wider than 10 vp. */
const INLINE_BADGE_ANCHOR_WIDTH: number = 12;

/** Posted on `CYLTagButton.lifecycle` when the animated icon has loaded (CYLDeallocBlockExecutor custom event). */
export const CYLTagButtonAnimationDidLoadEvent: string = 'cyl.tagButton.animationDidLoad';

/** Counts the badges tags made (`CYLTagButton.badgeIdentity`). */
let badgeIdentities: number = 0;

/**
 * A subview of the tag as last laid out (`imageView`, `titleLabel`, `deleteIndicatorLabel`): its frame in the tag's
 * coordinates and what it shows. The component draws each part from it.
 */
export class CYLTagButtonPart {
  frame: CYLRect = new CYLRect();
  isHidden: boolean = true;
  text?: string;
  font: CYLFont = CYLFont.systemFont(14);
  textColor: ResourceColor = CYLColor.BLACK;
  image?: CYLImage;
  tintColor: ResourceColor = CYLColor.BLACK;
  /**
   * Whether the style sets an icon color for the state (`CYLMenuStyle.setIconColor`): then bitmap icons are tinted
   * too, as template images are on iOS; without one, a bitmap keeps its own colors (an original image).
   */
  tintsImage: boolean = false;
  cornerRadius: number = 0;
  /**
   * Degrees (the fold chevron's turn).
   */
  rotation: number = 0;
  /**
   * The most lines of a title (`CYLMenuStyle.titleMaxLines`): 1 by default, `CYLTagTitleMaxLines.unlimited` for as many
   * as it needs.
   */
  maxLines: number = CYLTagTitleMaxLines.single;
}

/**
 * The background of a glass the tag list draws (a tag, the inline fold cell, the list title, a section board):
 * `CYLAnimatedItemBackgroundModifier`, and with `samplesBackdrop` false the glass of Android's `CYLLiquidGlassView` inside
 * a list that has no `backdropSource` (the Android default): the tint, the sheen and the rim over what is behind it,
 * without the blur, saturation and brightness of the sampled backdrop. Behind such a glass there is only the list's own
 * flat default background, and brightening it turned a light gray board and its tags white, where the white rim cannot
 * be seen. A flat background and `samplesBackdrop` true are `CYLAnimatedItemBackgroundModifier` unchanged.
 */
export class CYLTagListGlassModifier extends CYLAnimatedItemBackgroundModifier {
  /**
   * Whether the glass blurs and brightens what is behind it (`CYLTagListState.samplesGlassBackdrop`).
   */
  samplesBackdrop: boolean;

  constructor(samplesBackdrop: boolean, style: CYLAnimatedItemBackgroundStyle, color: ResourceColor, cornerRadius: number = -1,
    borderWidth: number = 0, borderColor: ResourceColor = Color.Transparent, tintAlpha: number = -1) {
    super(style, color, cornerRadius, borderWidth, borderColor, tintAlpha);
    this.samplesBackdrop = samplesBackdrop;
  }

  /**
   * Whether the backdrop effect (blur, saturation, brightness) is drawn: only for a drawn glass that samples.
   */
  static drawsBackdropEffect(samplesBackdrop: boolean, style: CYLAnimatedItemBackgroundStyle): boolean {
    return samplesBackdrop && CYLAnimatedItemBackgroundModifier.isGlassDrawn(style);
  }

  applyNormalAttribute(instance: CommonAttribute): void {
    super.applyNormalAttribute(instance);
    // A drawn glass that does not sample: the tint, the sheen and the rim stay, the effect on what is behind goes.
    if (CYLAnimatedItemBackgroundModifier.isGlassDrawn(this.style) &&
      !CYLTagListGlassModifier.drawsBackdropEffect(this.samplesBackdrop, this.style)) {
      instance.backgroundEffect({ radius: 0 });
    }
  }
}

@Observed
export class CYLTagButton {
  /**
   * Bumped on every change the component draws.
   */
  revision: number = 0;
  private samplesGlassBackdropValue: boolean = true;

  /**
   * Whether this tag's Liquid Glass blurs and brightens what is behind it (true, the default: a tag on its own). A tag
   * list sets it from `CYLTagListState.samplesGlassBackdrop` for its tags and its title (`CYLTagListGlassModifier`).
   */
  get samplesGlassBackdrop(): boolean {
    return this.samplesGlassBackdropValue;
  }

  set samplesGlassBackdrop(value: boolean) {
    if (value === this.samplesGlassBackdropValue) {
      return;
    }
    this.samplesGlassBackdropValue = value;
    this.changed();
  }
  /**
   * The host that chooses the display mode of this tag's animated icon when its style has none (the list, the classify menu or
   * the filter sets itself; `CYLTagAnimationContentMode`).
   */
  contentModeHost?: CYLTagAnimationContentModeProviding;

  /**
   * The image fit this tag's animated icon is drawn with: the value injected in its style (a section's style can differ
   * from its list's), else its host's `tagItemAnimationViewContentMode()`, else `ImageFit.Contain`. A subclass may override it
   * (iOS / Android `tagItemAnimationViewContentMode()`).
   */
  tagItemAnimationViewContentMode(): ImageFit {
    return this.style.animationContentMode ?? this.contentModeHost?.tagItemAnimationViewContentMode() ??
    CYLTagAnimationContentMode.defaultMode;
  }
  /**
   * The icon (as laid out).
   */
  readonly imageView: CYLTagButtonPart = new CYLTagButtonPart();
  /**
   * The title (as laid out).
   */
  readonly titleLabel: CYLTagButtonPart = new CYLTagButtonPart();
  /**
   * [EN] The second line under the title (`subtitle`), as laid out.
   * [CN] 标题下方的第二行（`subtitle`）的布局结果。
   */
  readonly subtitleLabel: CYLTagButtonPart = new CYLTagButtonPart();
  /**
   * [EN] `CYLMenuStyle.trailingAccessoryImage`, as laid out: decoration only.
   * [CN] `CYLMenuStyle.trailingAccessoryImage` 的布局结果：仅作装饰。
   */
  readonly trailingAccessoryView: CYLTagButtonPart = new CYLTagButtonPart();
  private subtitleValue?: string;
  private rightToLeftValue: boolean = false;
  /**
   * The delete indicator (hidden unless `showsDeleteIndicator`, or while a cross is drawn).
   */
  readonly deleteIndicatorLabel: CYLTagButtonPart = new CYLTagButtonPart();
  /**
   * Where CYLBadge draws the badge: on this frame's trailing top corner (the icon, or the title without an icon). Empty
   * without a badge.
   */
  badgeAnchorFrame: CYLRect = new CYLRect();
  /**
   * The system font scale (iOS: the trait collection's content size category).
   */
  fontScale: number = 1;

  private titleValue?: string;
  private imageValue?: CYLImage;
  private selectedImageValue?: CYLImage;
  private animationURLValue?: string;
  private restingProgressValue: number = 0;
  private animationSpeedValue?: number;
  private animationLoopsValue: boolean = false;
  private showsDeleteIndicatorValue: boolean = false;
  private showsRenameIndicatorValue: boolean = false;
  private renameHitFrame: CYLRect = new CYLRect();
  private editingIndicatorsModel?: CYLAnimatedItemStackModel;
  private badgeValueStorage?: string;
  private badgeAttributesStorage?: Record<string, Object>;
  private badgeModel?: CYLBadge;
  private badgeIdentityStorage: number = 0;
  private minimumSizeStorage: CYLSize = CYLSize.ZERO;
  private accessibilityLabelStorage?: string;
  private styleStorage: CYLMenuStyle = new CYLMenuStyle();
  private selectedValue: boolean = false;
  private enabledValue: boolean = true;
  private highlightedValue: boolean = false;
  private hitFrame: CYLRect = new CYLRect();
  private player?: CYLAnimationPlayer;
  /** The frame (progress) the icon showed when it was paused or its view went away; undefined: none. */
  private heldProgressValue?: number;
  /** The user is scrolling the list: the icon holds its frame. */
  private scrollPaused: boolean = false;
  /** The player `pauseForScroll()` paused: it goes on by itself. */
  private pausedPlayer?: CYLAnimationPlayer;
  /**
   * Called on every change the component draws (the tag list re-renders from the button).
   */
  changeHandler?: () => void;
  private boundsWidth: number = 0;
  private boundsHeight: number = 0;
  /**
   * Bumped by `playAnimation()`.
   */
  playToken: number = 0;
  /**
   * Bumped when the animated icon's view must be made again (a new file or size).
   */
  animationViewToken: number = 0;
  private static animationViewOwners: number = 0;
  private readonly animationViewOwner: number = ++CYLTagButton.animationViewOwners;

  /**
   * What the animated icon's view is kept under: this tag and its `animationViewToken`. The token alone is 1 for almost
   * every tag, so a reused tag list cell (issue #9) kept the icon view of the tag it showed before, made for that tag's
   * file and reporting its player to that tag (PR #74 second review).
   */
  get animationViewKey(): string {
    return `${this.animationViewOwner}-${this.animationViewToken}`;
  }
  /**
   * The two lines of the drawn cross ([x1, y1, x2, y2] each), or empty.
   */
  crossLines: number[][] = [];
  /**
   * `CYLMenuStyle.deleteIndicatorImage` and its frame in the tag: a square inside the indicator, the padding beside it,
   * not above it, so a one-line tag keeps the full line height for it.
   */
  deleteIndicatorImage?: CYLImage = undefined;
  deleteIndicatorImageFrame: CYLRect = new CYLRect();
  /**
   * `CYLMenuStyle.elevation`: a shadow under the tag (vp); the tag stops clipping its content then.
   */
  elevation: number = 0;
  crossLineWidth: number = 0;
  crossColor: ResourceColor = CYLColor.BLACK;
  showsCross: boolean = false;
  /** The frames of the two editing icons (the edit icon, then the cross) while `showsRenameIndicator`, or empty. */
  editingIconFrames: CYLRect[] = [];
  /** The frame of `editingIndicatorsView` (the two icon slots and the space between them), or empty. */
  editingIndicatorsFrame: CYLRect = new CYLRect();
  /** The color of the editing icons (`CYLMenuStyle.deleteIndicatorColor`, else the text color). */
  editingIconColor: ResourceColor = CYLColor.BLACK;
  /**
   * Whether `crossColor`, `editingIconColor` and the delete label's colour are EXPLICIT (the style's `deleteIndicatorColor`, or an
   * explicit title colour they follow) rather than the built-in default text colour. Only an explicit colour is lifted on a disabled
   * tag (the built-in disabled look is never adapted); the `resolvedCrossColor` family reads it.
   */
  indicatorColorIsExplicit: boolean = false;
  cornerRadius: number = 0;
  /** The appearance's radius as it is (the capsule constant by default): `cylanimateditem` implements the capsule. */
  appearanceCornerRadius: number = 0;
  /** A selected Liquid Glass tag keeps its full color (tint alpha 1, still glass); -1 is the modifier's default share. */
  glassTintAlpha: number = -1;
  /**
   * What a glass tag with no explicit background color hands to `CYLAnimatedItemBackgroundModifier`: a transparent color means
   * "no color", and the glass draws its frosted default tint (225, 222, 220 at 0.5; white at 0.14 in dark mode).
   */
  static readonly GLASS_DEFAULT_TINT: ResourceColor = Color.Transparent;

  /**
   * The color a glass tag hands to the modifier: the explicit color, or `GLASS_DEFAULT_TINT` ("no color") when there is none
   * or it is fully transparent (a cleared color means "unset" under glass, as on iOS).
   */
  static glassTintColor(explicitColor: ResourceColor | undefined): ResourceColor {
    if (explicitColor === undefined || explicitColor === Color.Transparent || explicitColor === CYLColor.CLEAR) {
      return CYLTagButton.GLASS_DEFAULT_TINT;
    }
    return explicitColor;
  }

  /** The background style a tag of `style` hands to `CYLAnimatedItemBackgroundModifier` (also the inline fold cell's). */
  static itemBackgroundStyleOf(style: CYLMenuStyle): CYLAnimatedItemBackgroundStyle {
    return style.resolvedBackgroundStyle() === CYLTagBackgroundStyle.liquidGlass ?
    CYLAnimatedItemBackgroundStyle.liquidGlass : CYLAnimatedItemBackgroundStyle.flat;
  }

  /**
   * The color a tag in `appearance` hands to `CYLAnimatedItemBackgroundModifier`. Where glass is drawn only an EXPLICIT color
   * tints it (`glassTintColor`; an unset one means no tint); flat keeps the effective color. `pressed` uses the style's
   * highlighted color. The inline fold cell shares this rule, so it has the tags' background.
   */
  static itemBackgroundColor(style: CYLMenuStyle, appearance: CYLTagAppearance, pressed: boolean = false): ResourceColor {
    const glass = style.resolvedBackgroundStyle() === CYLTagBackgroundStyle.liquidGlass;
    const explicitBackground: ResourceColor | undefined = pressed ? style.highlightedBackgroundColor :
    appearance.explicitBackgroundColor;
    return glass ? CYLTagButton.glassTintColor(explicitBackground) :
      (pressed ? (style.highlightedBackgroundColor ?? CYLColor.CLEAR) : appearance.backgroundColor);
  }
  /**
   * The glass tint a tag's colors are judged against on dark glass: while pressed the style's highlighted color, else
   * the appearance's explicit background (undefined: the frosted default). The inline fold cell shares it.
   */
  static itemGlassTint(style: CYLMenuStyle, appearance: CYLTagAppearance, pressed: boolean): ResourceColor | undefined {
    return pressed && style.highlightedBackgroundColor !== undefined ? style.highlightedBackgroundColor :
    appearance.explicitBackgroundColor;
  }

  /** The background image a tag draws: none while a highlighted color shows. */
  static itemBackgroundImage(style: CYLMenuStyle, appearance: CYLTagAppearance,
    highlighted: boolean): ResourceStr | undefined {
    return highlighted && style.highlightedBackgroundColor !== undefined ? undefined : appearance.backgroundImage;
  }

  /**
   * The shadow of a tag with `CYLMenuStyle.elevation` (offset down by half of it, blurred by it); none for 0. A tag with
   * one stops clipping its content, since the shadow is outside its bounds.
   */
  static itemShadow(elevation: number): ShadowOptions {
    return elevation > 0 ? { radius: elevation / 2, color: '#40000000', offsetX: 0, offsetY: elevation / 2 } :
      { radius: 0, color: Color.Transparent };
  }

  /**
   * Whether a tag in `appearance` hands a border to `CYLAnimatedItemBackgroundModifier`. Flat: any border colour. Where glass
   * is drawn: only a colour the app / configuration / preset set (the built-in default is dropped so the shared glass rim
   * shows); a width set without a colour draws none. The inline fold cell shares this rule.
   */
  static hasItemBorder(style: CYLMenuStyle, appearance: CYLTagAppearance): boolean {
    const glass = style.resolvedBackgroundStyle() === CYLTagBackgroundStyle.liquidGlass;
    return glass ? appearance.glassBorderColor !== undefined : appearance.borderColor !== undefined;
  }

  /** The border colour a tag in `appearance` hands to the modifier (clear when `hasItemBorder` is false). */
  static itemBorderColor(style: CYLMenuStyle, appearance: CYLTagAppearance): ResourceColor {
    const glass = style.resolvedBackgroundStyle() === CYLTagBackgroundStyle.liquidGlass;
    const color: ResourceColor | undefined = glass ? appearance.glassBorderColor : appearance.borderColor;
    return color ?? CYLColor.CLEAR;
  }

  /** The border width a tag in `appearance` hands to the modifier: 0 without a border (the shared glass rim then applies). */
  static itemBorderWidth(style: CYLMenuStyle, appearance: CYLTagAppearance): number {
    const glass = style.resolvedBackgroundStyle() === CYLTagBackgroundStyle.liquidGlass;
    return glass ? appearance.glassBorderWidth : (appearance.borderColor !== undefined ? appearance.borderWidth : 0);
  }
  backgroundColor: ResourceColor = CYLColor.CLEAR;
  /**
   * The background, radius and border are `cylanimateditem`'s (`CYLAnimatedItemBackgroundModifier`, the interface of
   * `CYLAnimatedItemView.itemBackgroundStyle…`): the style; the radius is `cornerRadius` (the appearance's, the capsule constant by default).
   */
  itemBackgroundStyle: CYLAnimatedItemBackgroundStyle = CYLAnimatedItemBackgroundStyle.flat;
  /**
   * The glass tint the item's colour resolution judges a colour against: the explicit (or pressed) background color, undefined
   * while there is none (the frosted default tint). Not `backgroundColor`, which holds `GLASS_DEFAULT_TINT` for "none".
   */
  glassTint?: ResourceColor = undefined;
  /**
   * The CHANNELS of the title colour, handed to `CYLAnimatedItemColorResolver` (the item's one precedence and adaptation path):
   * the EXPLICIT colour of the current state (set by the app / configuration / preset: the subclass-explicit level), undefined
   * while there is none; and the BUILT-IN one (the style's default: the subclass built-in level). The tag never writes the
   * integrator-owned `titleColor` / `iconColor`.
   */
  subclassTitleColor?: ResourceColor = undefined;
  builtInTitleColor: ResourceColor = CYLTagAppearance.defaultTextColor;
  /**
   * The same two channels of the icon colour: the style's icon color, or, while that is unset, an explicit title color the icon
   * follows; and the style's built-in colour (the icon follows the title's).
   */
  subclassIconColor?: ResourceColor = undefined;
  builtInIconColor: ResourceColor = CYLTagAppearance.defaultTextColor;
  backgroundImage?: ResourceStr;
  borderColor: ResourceColor = CYLColor.CLEAR;
  borderWidth: number = 0;
  animationOpacity: number = 1;
  /**
   * Milliseconds over which a change of `imageView.rotation` is animated (the fold chevron); 0: at once.
   */
  imageRotationDuration: number = 0;
  /**
   * The animated icon's frame (when `animationURL` is set).
   */
  animationFrame: CYLRect = new CYLRect();
  /**
   * The static image under the animated icon while it loads and after it fails (`CYLAnimatedItemView.image`), or ''.
   */
  animationImage: ResourceStr = '';
  /**
   * The explicit color `CYLAnimatedItemView` tints the animated icon's static image with (its `subclassIconColor` channel:
   * `animationImage` / `animationSelectedImage` while the animation loads and after it fails): the state's `CYLMenuStyle.iconColor` when
   * the style sets one, as the tag's own static icon is tinted; '' (the image's own colors) otherwise or without an
   * animation.
   */
  animationIconColor: ResourceColor = '';
  /**
   * The static image under the animated icon while selected (`CYLAnimatedItemView.selectedImage`), or ''.
   */
  animationSelectedImage: ResourceStr = '';

  /**
   * `init(frame:)` without arguments; `init(title:image:)` / `init(title:image:animationURL:)` with them: a tag for use
   * on its own (a search bar item, a toolbar button), drawn with the default style, sized to fit (`intrinsicSize()`).
   */
  constructor(title?: string, image?: CYLImage, animationURL?: string) {
    this.titleValue = title;
    this.imageValue = image;
    this.animationURLValue = animationURL;
    if (animationURL !== undefined) {
      this.animationViewToken++;
    }
    this.updateAppearance();
  }

  /**
   * `badgeValue`, as `UITabBarItem.badgeValue`: undefined (the default) hides the badge, '' shows a dot, any other text
   * ('3', '99+') a capsule with it, on the trailing top corner of the icon (of the title when there is no icon). CYLBadge
   * draws it: a number of 0 or below hides it, one above the maximum shows "99+". The screen reader reads it as the tag's
   * value (`accessibilityValue`).
   */
  get badgeValue(): string | undefined {
    return this.badgeValueStorage;
  }

  set badgeValue(value: string | undefined) {
    if (value !== this.badgeValueStorage) {
      this.badgeValueStorage = value;
      this.reloadBadge();
    }
  }

  /**
   * The badge's style, by `CYLBadgeAttributeKey` (`color`, `textColor`, `font` (a size), `centerOffset`, `animation`, …);
   * undefined is CYLBadge's own look.
   */
  get badgeAttributes(): Record<string, Object> | undefined {
    return this.badgeAttributesStorage;
  }

  set badgeAttributes(value: Record<string, Object> | undefined) {
    this.badgeAttributesStorage = value;
    this.reloadBadge();
  }

  /**
   * A tag list's badge for the item a cell now shows: both at once, and nothing when neither changed, so that a redraw
   * does not make (and replay) the badge again.
   */
  setItemBadge(value: string | undefined, attributes: Record<string, Object> | undefined): void {
    if (value === this.badgeValueStorage &&
      JSON.stringify(attributes ?? null) === JSON.stringify(this.badgeAttributesStorage ?? null)) {
      return;
    }
    this.badgeValueStorage = value;
    this.badgeAttributesStorage = attributes;
    this.reloadBadge();
  }

  /**
   * The CYLBadge the tag shows; undefined without one.
   */
  get badge(): CYLBadge | undefined {
    return this.badgeModel;
  }

  /** A number for the badge made last, unique across every tag (the key of the badge view, issue #9). */
  get badgeIdentity(): number {
    return this.badgeIdentityStorage;
  }

  // A new CYLBadge for a new value or style: it starts from CYLBadge's defaults, and a state change does not replay it.
  private reloadBadge(): void {
    const badge = cylMakeTagBadge(this.badgeValueStorage, this.badgeAttributesStorage);
    this.badgeModel = badge;
    badgeIdentities++;
    this.badgeIdentityStorage = badgeIdentities;
    this.updateAppearance();
  }

  /**
   * What the screen reader reads first: the label that was set, else the title.
   */
  get accessibilityLabel(): string | undefined {
    if (this.accessibilityLabelStorage !== undefined) {
      return this.accessibilityLabelStorage;
    }
    const displayed = this.styleStorage.displayedTitle(this.titleValue);
    if (displayed.length === 0) {
      return undefined;
    }
    const subtitle = this.subtitleValue ?? '';
    return subtitle.length > 0 ? `${displayed}, ${subtitle}` : displayed;
  }

  set accessibilityLabel(value: string | undefined) {
    this.accessibilityLabelStorage = value;
    this.changed();
  }

  /**
   * The badge as the screen reader reads it: its text, or "New" (localized) for a dot; undefined without a badge.
   */
  get accessibilityValue(): string | undefined {
    const badge = this.badgeModel;
    if (badge === undefined) {
      return undefined;
    }
    return badge.displayText() ?? CYLMenuLocalizedString('CYLTagBadgeDot');
  }

  // MARK: - API

  get title(): string | undefined {
    return this.titleValue;
  }

  set title(value: string | undefined) {
    this.titleValue = value;
    this.updateAppearance();
  }

  /**
   * [EN] The second line under the title; undefined (the default) for none. The tag list sets it on a tag that shows one
   *      (`CYLMenuStyle.showsSubtitle`).
   * [CN] 标题下方的第二行；undefined（默认）表示没有。标签列表为需要显示的标签设置它（`CYLMenuStyle.showsSubtitle`）。
   */
  get subtitle(): string | undefined {
    return this.subtitleValue;
  }

  set subtitle(value: string | undefined) {
    if (value !== this.subtitleValue) {
      this.subtitleValue = value;
      this.updateAppearance();
    }
  }

  /**
   * [EN] True mirrors a tag that shows a trailing accessory, so the accessory is at the left. Default false. The tag list sets
   *      it from its layout direction.
   * [CN] 为 true 时镜像带后沿装饰图的标签，使装饰图位于左侧。默认 false。标签列表按其布局方向设置。
   */
  get isRightToLeft(): boolean {
    return this.rightToLeftValue;
  }

  set isRightToLeft(value: boolean) {
    if (value !== this.rightToLeftValue) {
      this.rightToLeftValue = value;
      this.updateAppearance();
    }
  }

  /**
   * The icon: a pixel image, a rawfile, a pixel map, or a system symbol (`$r('sys.symbol.camera')`), which is drawn
   * with `SymbolGlyph` in the state's icon color (`CYLMenuStyle.iconColor(state)`).
   */
  get image(): CYLImage | undefined {
    return this.imageValue;
  }

  set image(value: CYLImage | undefined) {
    this.imageValue = value;
    this.updateAppearance();
  }

  /**
   * Shown while selected; undefined keeps `image`.
   */
  get selectedImage(): CYLImage | undefined {
    return this.selectedImageValue;
  }

  set selectedImage(value: CYLImage | undefined) {
    this.selectedImageValue = value;
    this.updateAppearance();
  }

  /**
   * Animated icon: `asset:<rawfile>` (`.json` Lottie, `.pag` PAG, `.riv` Rive, `.gif` GIF, `.svga` SVGA; options after
   * `#`), drawn by `CYLAnimatedItemView` with the view the app registered for its type. Without it, `image` is shown;
   * with it, `image` (`selectedImage` while selected) shows while it loads, after it fails and when no engine of its
   * type is registered (a pixel map or a symbol cannot: the component's placeholder shows instead).
   */
  get animationURL(): string | undefined {
    return this.animationURLValue;
  }

  set animationURL(value: string | undefined) {
    if (value === this.animationURLValue) {
      return;
    }
    this.animationURLValue = value;
    // Another file: the saved frame is not its frame.
    this.heldProgressValue = undefined;
    this.reloadAnimationView();
  }

  /**
   * The frame (0...1) of the animated icon shown while not selected. Default 0, the first frame.
   */
  get animationRestingProgress(): number {
    return this.restingProgressValue;
  }

  set animationRestingProgress(value: number) {
    if (value !== this.restingProgressValue) {
      this.restingProgressValue = value;
      this.heldProgressValue = undefined;
      this.updateAnimationState();
    }
  }

  /**
   * The playback speed of the animated icon; undefined (the default) uses `style.animationSpeed`.
   */
  get animationSpeed(): number | undefined {
    return this.animationSpeedValue;
  }

  set animationSpeed(value: number | undefined) {
    this.animationSpeedValue = value;
    this.applyAnimationSpeed();
  }

  /** `resetAnimationSpeed()`: follows `style.animationSpeed` again. */
  resetAnimationSpeed(): void {
    this.animationSpeed = undefined;
  }

  /**
   * True repeats the animated icon after `playAnimation()`; false (the default) plays once.
   */
  get animationLoops(): boolean {
    return this.animationLoopsValue;
  }

  set animationLoops(value: boolean) {
    if (value === this.animationLoopsValue) {
      return;
    }
    this.animationLoopsValue = value;
    if (this.player !== undefined) {
      this.player.loops = value;
    }
    this.changed();
  }

  /**
   * `animationView`: the live player of the animated icon, the one the app's animation view handed over with
   * `CYLTagAnimationContext.ready(player)` (the example's players expose `lottieItem`, `pagController`,
   * `gifFrames`, `svgaMovie`), or undefined while there is none (no `animationURL`, not drawn yet, no engine). It is
   * always undefined for a type drawn by a component-level builder (Rive): that one is driven through
   * `CYLAnimatedItemView`'s own props.
   */
  get animationView(): CYLAnimationPlayer | undefined {
    return this.player;
  }

  /**
   * The player of the animated icon (`animationView`).
   */
  get animationPlayer(): CYLAnimationPlayer | undefined {
    return this.player;
  }

  /**
   * Shows the style's delete indicator ("×") after the title. False by default.
   */
  get showsDeleteIndicator(): boolean {
    return this.showsDeleteIndicatorValue;
  }

  set showsDeleteIndicator(value: boolean) {
    if (value !== this.showsDeleteIndicatorValue) {
      this.showsDeleteIndicatorValue = value;
      this.updateAppearance();
    }
  }

  /**
   * The area a tap on the delete indicator should cover, in the tag's coordinates: from the space before it to the
   * trailing edge, the tag's full height. Empty while it is hidden.
   */
  get deleteIndicatorHitFrame(): CYLRect {
    return this.hitFrame;
  }

  /**
   * `showsRenameIndicator`: shows a rename indicator (an edit icon, `sys.symbol.square_and_pencil`) before the delete
   * indicator, for a tag that can be renamed in editing mode; with `showsDeleteIndicator`, the two icons are drawn by
   * `editingIndicatorsView` instead of the style's indicator. False by default.
   */
  get showsRenameIndicator(): boolean {
    return this.showsRenameIndicatorValue;
  }

  set showsRenameIndicator(value: boolean) {
    if (value !== this.showsRenameIndicatorValue) {
      this.showsRenameIndicatorValue = value;
      this.updateAppearance();
    }
  }

  /** `renameIndicatorHitFrame`: the area a tap on the rename indicator covers, the tag's full height; empty while hidden. */
  get renameIndicatorHitFrame(): CYLRect {
    return this.renameHitFrame;
  }

  /**
   * `editingIndicatorsView`: the two editing icons while `showsRenameIndicator` (the edit icon, then the cross): the
   * model of a CYLTabBarController `CYLAnimatedItemStackView` laid out in a row (`axis` 'horizontal'),
   * `CYLMenuStyle.editingIndicatorSpacing` apart, tinted with the indicator color (`iconColor`).
   */
  get editingIndicatorsView(): CYLAnimatedItemStackModel {
    if (this.editingIndicatorsModel === undefined) {
      const rename = new CYLAnimatedItemStackItem('', $r('sys.symbol.square_and_pencil'));
      rename.accessibilityText = CYLMenuLocalizedString('CYLMenuRenameTag');
      const remove = new CYLAnimatedItemStackItem('', $r('sys.symbol.xmark'));
      remove.accessibilityText = CYLMenuLocalizedString('CYLMenuDeleteTag');
      const model = new CYLAnimatedItemStackModel([rename, remove]);
      model.axis = 'horizontal';
      model.contentMargin = 0;
      this.editingIndicatorsModel = model;
    }
    return this.editingIndicatorsModel;
  }

  /** Whether the two editing icons replace the delete indicator. */
  get showsEditingIcons(): boolean {
    return this.showsDeleteIndicatorValue && this.showsRenameIndicatorValue;
  }

  /**
   * Issue #9: the tag draws only its title on a flat background (no glass, icon, animation, badge, delete or editing
   * indicator, cross, shadow or background image), so a tag list can draw it with `CYLTagListPlainCellComponent`, one component
   * instead of two. Binding the full tag cost several ms each on the emulator while flinging.
   */
  get drawsTitleOnly(): boolean {
    return this.badge === undefined && this.drawsTitleAndBadgeOnly;
  }

  /**
   * Issue #9: as `drawsTitleOnly`, but the tag may show a badge: `CYLTagListPlainCellComponent` draws the badge too (in
   * the 10,000-tag demo every seventh tag has one, and the full cell made those binds the slow ones).
   */
  get drawsTitleAndBadgeOnly(): boolean {
    return this.animationURL === undefined && (this.imageView.isHidden || this.imageView.image === undefined)
      && this.subtitleLabel.isHidden && this.trailingAccessoryView.isHidden
      && this.deleteIndicatorLabel.isHidden && this.deleteIndicatorImage === undefined
      && !this.showsEditingIcons && !this.showsCross && this.elevation <= 0 && this.backgroundImage === undefined
      && !CYLAnimatedItemBackgroundModifier.isGlassDrawn(this.itemBackgroundStyle);
  }

  /**
   * The style the tag is drawn with. Setting copies it; set it again after changing it.
   */
  get style(): CYLMenuStyle {
    return this.styleStorage;
  }

  set style(value: CYLMenuStyle) {
    const oldSize = this.animationSize;
    this.styleStorage = value.copy();
    const size = this.animationSize;
    if (this.animationURLValue !== undefined && (size.width !== oldSize.width || size.height !== oldSize.height)) {
      this.reloadAnimationView();
    } else {
      this.applyAnimationSpeed();
    }
    this.updateAppearance();
  }

  get isSelected(): boolean {
    return this.selectedValue;
  }

  set isSelected(value: boolean) {
    const changed = value !== this.selectedValue;
    this.selectedValue = value;
    if (changed) {
      this.heldProgressValue = undefined;
      this.updateAnimationState();
    }
    this.updateAppearance();
  }

  get isEnabled(): boolean {
    return this.enabledValue;
  }

  set isEnabled(value: boolean) {
    this.enabledValue = value;
    this.updateAppearance();
  }

  get isHighlighted(): boolean {
    return this.highlightedValue;
  }

  set isHighlighted(value: boolean) {
    this.highlightedValue = value;
    this.updateAppearance();
  }

  /**
   * Whether the app registered an animation engine (`CYLAnimatedItemEngines.register(type)`). The library depends on
   * no animation library; the example registers Lottie, PAG, Rive, SVGA and GIF.
   */
  static get isAnimationEngineAvailable(): boolean {
    return CYLAnimatedItemEngines.registeredTypes().length > 0;
  }

  /**
   * Plays the animated icon from the start, as a tab icon plays when the tab is tapped; called before the icon is
   * loaded (a tag shown for the first time), it plays once the icon is loaded.
   */
  playAnimation(): void {
    this.heldProgressValue = undefined;
    this.applyAnimationSpeed();
    if (this.player !== undefined) {
      this.player.loops = this.animationLoopsValue;
      this.player.play();
    } else if (this.animationURLValue !== undefined) {
      this.pendingPlay = true;
    }
    this.playToken++;
    this.changed();
  }

  // MARK: - Measurement

  /**
   * `width(forTitle:image:style:traitCollection:)`: the width a tag needs in every state.
   */
  static widthWithImage(title: string | undefined, image: CYLImage | undefined, style: CYLMenuStyle,
    fontScale: number = 1): number {
    return CYLTagButtonMetrics.widthWithImage(title, image, style, fontScale);
  }

  /**
   * `width(forTitle:iconSize:showsDeleteIndicator:style:traitCollection:)`.
   */
  static widthWithRenameIndicator(title: string | undefined, iconSize: CYLSize, showsDeleteIndicator: boolean,
    showsRenameIndicator: boolean, style: CYLMenuStyle, fontScale: number = 1): number {
    return CYLTagButtonMetrics.width(title, iconSize, showsDeleteIndicator, style, fontScale, showsRenameIndicator);
  }

  static width(title: string | undefined, iconSize: CYLSize, showsDeleteIndicator: boolean, style: CYLMenuStyle,
    fontScale: number = 1): number {
    return CYLTagButtonMetrics.width(title, iconSize, showsDeleteIndicator, style, fontScale);
  }

  /**
   * `iconSize(for:animated:style:)`.
   */
  static iconSize(image: CYLImage | undefined, animated: boolean, style: CYLMenuStyle): CYLSize {
    return CYLTagButtonMetrics.iconSize(image, animated && CYLTagButton.isAnimationEngineAvailable, style);
  }

  /**
   * `height(for:traitCollection:)`.
   */
  static height(style: CYLMenuStyle, fontScale: number = 1): number {
    return CYLTagButtonMetrics.height(style, fontScale);
  }

  /**
   * `height(forTitle:iconSize:style:traitCollection:)`.
   */
  static heightForTitle(title: string | undefined, iconSize: CYLSize, style: CYLMenuStyle, fontScale: number = 1): number {
    return CYLTagButtonMetrics.heightForTitle(title, iconSize, style, fontScale);
  }

  /**
   * The smallest size `intrinsicSize()` returns, such as a touch target (36 x 36 for a search bar item); zero (the
   * default) adds nothing. The content is centered in the extra room.
   */
  get minimumSize(): CYLSize {
    return this.minimumSizeStorage;
  }

  set minimumSize(value: CYLSize) {
    this.minimumSizeStorage = value;
    this.changed();
  }

  /**
   * `intrinsicContentSize`: the size the tag needs for its content (its width in every state and its height), at
   * least `minimumSize`.
   */
  intrinsicSize(): CYLSize {
    const animated = this.animationURLValue !== undefined;
    const icon = CYLTagButton.iconSize(this.imageValue ?? this.selectedImageValue, animated, this.styleStorage);
    // The badge's room is part of the icon slot; without an icon, of the width.
    const measured = CYLTagBadgeMetrics.ofBadge(this.badgeModel);
    // An inline badge (`CYLMenuStyle.badgePlacement`) sits after the title: it needs no room beside the icon or above
    // the title, and only one taller than the tag makes the tag taller.
    const inline = measured.inlineSpace(this.styleStorage, this.styleStorage.displayedTitle(this.titleValue).length > 0, icon);
    const badge = measured.placed(inline);
    const slot = badge.slot(icon);
    let own = CYLTagButtonMetrics.width(this.titleValue, slot, this.showsDeleteIndicatorValue, this.styleStorage,
      this.fontScale, this.showsRenameIndicatorValue);
    const subtitle = this.subtitleValue ?? '';
    if (subtitle.length > 0) {
      own = Math.max(own, CYLTagButtonMetrics.widthForSubtitle(subtitle, slot, this.showsDeleteIndicatorValue,
        this.styleStorage, this.fontScale, this.showsRenameIndicatorValue));
    }
    const width = own + badge.widthAfterTitle(icon) + inline;
    const content = subtitle.length > 0 ?
      CYLTagButtonMetrics.heightForSubtitle(this.titleValue, subtitle, slot, own, this.showsDeleteIndicatorValue,
        this.styleStorage, this.fontScale, this.showsRenameIndicatorValue) :
      CYLTagButton.heightForTitle(this.titleValue, slot, this.styleStorage, this.fontScale);
    const height = Math.max(content,
      badge.heightAroundTitle(icon, this.styleStorage, this.fontScale), inline > 0 ? Math.ceil(measured.size.height) : 0);
    const minimum = this.minimumSizeStorage;
    return new CYLSize(Math.max(width, minimum.width), Math.max(height, minimum.height));
  }

  /**
   * The tag's size, from the component; lays the parts out again.
   */
  setBounds(width: number, height: number): void {
    if (width === this.boundsWidth && height === this.boundsHeight) {
      return;
    }
    this.boundsWidth = width;
    this.boundsHeight = height;
    this.layoutSubviews();
    this.changed();
  }

  get bounds(): CYLRect {
    return new CYLRect(0, 0, this.boundsWidth, this.boundsHeight);
  }

  /**
   * Called by the component once the animated icon is loaded (or undefined when it is gone).
   */
  setAnimationPlayer(player: CYLAnimationPlayer | undefined): void {
    if (player !== this.player) {
      // The view of the old player goes away: keep its frame for the next one.
      this.holdFrame();
    }
    this.player = player;
    if (player !== undefined) {
      player.loops = this.animationLoopsValue;
      if (this.pendingPlay) {
        this.pendingPlay = false;
        this.applyAnimationSpeed();
        player.play();
        // The play was asked for before the icon loaded: the engine view restarts when the token changes after it
        // exists, so raise it now (as `playAnimation()` does for a loaded icon), or the icon stays still.
        this.playToken++;
        this.changed();
      } else {
        this.updateAnimationState();
      }
      if (this.scrollPaused) {
        player.setPaused(true);
      }
      this.lifecycle.postLifecycleEvent(CYLTagButtonAnimationDidLoadEvent);
    }
  }

  /**
   * The frame saved for this tag's item: an icon loaded again shows it, not the resting frame. A list does not defer
   * the loading of a tag that has one.
   */
  get heldProgress(): number | undefined {
    return this.heldProgressValue;
  }

  /** The frame to keep when this tag's cell is dropped; undefined for a selected tag and an icon never shown. */
  savedFrame(): number | undefined {
    if (this.selectedValue || this.animationURLValue === undefined) {
      return undefined;
    }
    // Paused by the scroll: the frame saved at the pause. No player yet: the one still held.
    if (this.scrollPaused || this.player === undefined) {
      return this.heldProgressValue;
    }
    return this.player.progress ?? this.restingProgressValue;
  }

  /** A new cell of an item shown before: its icon loads on the saved frame (undefined: none). */
  restoreFrame(progress: number | undefined): void {
    this.heldProgressValue = this.selectedValue ? undefined : progress;
    this.updateAnimationState();
  }

  /** The list's user scroll begins (or the tag is shown during one): the icon holds its frame. */
  pauseForScroll(): void {
    if (this.scrollPaused || !this.pausesAnimationWhileScrolling) {
      return;
    }
    this.holdFrame();
    this.scrollPaused = true;
    this.pausedPlayer = this.player;
    this.player?.setPaused(true);
  }

  /**
   * The scroll ended: a player that lived through it goes on from its frame. One made during the scroll stays on the
   * saved frame (the shared component cannot play from a frame, only from the start).
   */
  resumeAfterScroll(): void {
    if (!this.scrollPaused) {
      return;
    }
    this.scrollPaused = false;
    if (this.player !== undefined && this.player === this.pausedPlayer) {
      this.heldProgressValue = undefined;
    }
    this.pausedPlayer = undefined;
    this.player?.setPaused(false);
  }

  private holdFrame(): void {
    const player = this.player;
    // A player of another file (the tag shows another animation now) has no frame of this one.
    if (player === undefined || this.selectedValue || this.animationURLValue === undefined ||
      player.source.path !== CYLAnimationSource.parse(this.animationURLValue).path) {
      return;
    }
    // A player paused during the scroll already saved its frame; one made during it shows the saved one.
    if (!this.scrollPaused) {
      this.heldProgressValue = player.progress ?? this.restingProgressValue;
    }
  }

  /**
   * The animated icon of a builder-drawn type has loaded: a `playAnimation()` made before that replays now.
   */
  itemDidLoad(): void {
    if (this.pendingPlay) {
      this.pendingPlay = false;
      this.playToken++;
      this.changed();
    }
    this.lifecycle.postLifecycleEvent(CYLTagButtonAnimationDidLoadEvent);
  }

  /**
   * Plays once the animated icon is loaded (a tap made it again).
   */
  pendingPlay: boolean = false;

  /**
   * CYLDeallocBlockExecutor registry of this tag view. It posts `CYLTagButtonAnimationDidLoadEvent` each time the animated
   * icon goes from not loaded to loaded; the list's blocks (CYLTagListState) apply the actions it remembers (Play All, the
   * loop switch) to the icon then, so an icon that loads after the action loses nothing.
   */
  readonly lifecycle: LifecycleRegistry = new LifecycleRegistry(this);

  /**
   * [EN] `pausesAnimationWhileScrolling` (issue #9): true (the default) lets the list that shows this tag load its animation
   *      only when a scroll stops; false loads it at once. The list's own `pausesAnimationsWhileScrolling` must be true too.
   * [CN] `pausesAnimationWhileScrolling`（issue #9）：true（默认）时，显示本标签的列表在滚动停止后才加载其动效；false 则立即加载。
   *      列表自己的 `pausesAnimationsWhileScrolling` 也须为 true。
   */
  pausesAnimationWhileScrolling: boolean = true;
  private animationDeferredValue: boolean = false;

  /**
   * Issue #9 (Android's rule, the owner's decision of 2026-12-09: "pause animation of icons during fast flings and
   * animate again when scrolling stops"): while true, a tag with an `animationURL` keeps its icon slot but draws its
   * static image (`animationImage`), or CYLAnimatedItemView's placeholder, instead of creating the animation player.
   * The tag list sets it on tags bound while the user scrolls and clears it when the scroll stops.
   */
  get animationDeferred(): boolean {
    return this.animationDeferredValue;
  }

  set animationDeferred(value: boolean) {
    if (value === this.animationDeferredValue) {
      return;
    }
    this.animationDeferredValue = value;
    this.changed();
  }

  private changed(): void {
    this.revision++;
    this.changeHandler?.();
  }

  // MARK: - Private

  /**
   * Disabled wins over selected.
   */
  get currentState(): number {
    if (!this.enabledValue) {
      return CYLControlState.DISABLED;
    }
    return this.selectedValue ? CYLControlState.SELECTED : CYLControlState.NORMAL;
  }

  get animationSize(): CYLSize {
    return this.styleStorage.resolvedAnimationSize;
  }

  get resolvedAnimationSpeed(): number {
    const speed = this.animationSpeedValue ?? this.styleStorage.animationSpeed;
    return speed > 0 ? speed : 1;
  }

  private static centeredY(size: number, contentTop: number, contentHeight: number, height: number): number {
    return size <= contentHeight ? contentTop + Math.floor((contentHeight - size) / 2) : Math.floor((height - size) / 2);
  }

  /**
   * CYLFlatDesignTabBarButton's `_updateLayout`, with the icon and title side by side.
   */
  protected layoutSubviews(): void {
    let width = this.boundsWidth;
    const height = this.boundsHeight;
    const style = this.styleStorage;
    const state = this.currentState;
    // Left and right at least the shape's inset (14 on a drawn Liquid Glass tag, 0 on flat), as the measured width counted it.
    const appearanceInsets = style.appearance(state).contentInsets;
    const sideInset: number = CYLTagButtonMetrics.contentInset(style);
    const insets = new CYLEdgeInsets(appearanceInsets.top, Math.max(appearanceInsets.left, sideInset), appearanceInsets.bottom,
      Math.max(appearanceInsets.right, sideInset));
    const deleteWidth = this.layOutDeleteIndicator(state, insets);
    const indicatorFirst = this.showsDeleteIndicatorValue &&
      style.deleteIndicatorPlacement === CYLTagDeleteIndicatorPlacement.leading;
    const margin = insets.left + (indicatorFirst ? deleteWidth : 0);
    const accessoryRoom = this.layOutTrailingAccessory(insets);
    this.subtitleLabel.frame = new CYLRect();
    this.subtitleLabel.isHidden = true;
    const badgeSizing = CYLTagBadgeMetrics.ofBadge(this.badgeModel);
    const hasIcon = this.animationURLValue !== undefined || this.imageView.image !== undefined;
    // An inline badge (`CYLMenuStyle.badgePlacement`) sits after the content: its room is kept at the end, and the
    // title is cut before it.
    const inlineIcon = this.animationURLValue !== undefined ? this.animationSize :
    CYLTagButtonMetrics.iconSize(this.imageView.image, false, style);
    const inlineSpace = badgeSizing.inlineSpace(style, (this.titleLabel.text ?? '').length > 0, inlineIcon);
    const badge = badgeSizing.placed(inlineSpace);
    const room = badge.room;
    // Between an icon and the title after it, the spacing holds the badge; otherwise the trailing edge keeps its room.
    const badgeInSpacing = inlineSpace === 0 && hasIcon && (this.titleLabel.text ?? '').length > 0 &&
      !CYLTagImagePlacementIsVertical(style.imagePlacement) && style.imagePlacement !== CYLTagImagePlacement.trailing;
    // Without an icon the whole badge comes after the title.
    const badgeWidth = inlineSpace > 0 ? inlineSpace : (hasIcon ? room.width : badge.titleSpace.width);
    const trailing = insets.right + (indicatorFirst ? 0 : deleteWidth) + (badgeInSpacing ? 0 : badgeWidth) +
      accessoryRoom;
    const contentTop = insets.top;
    const contentHeight = Math.max(0, height - insets.top - insets.bottom);
    width -= trailing - margin;
    const animated = this.animationURLValue !== undefined;
    const showsImage = animated || this.imageView.image !== undefined;
    const titleText = this.titleLabel.text ?? '';
    const showsTitle = titleText.length > 0;
    // With a zero `imageSize` iOS uses the image's own size, which ArkUI knows only once the image has loaded: the
    // icon slot is then empty and the image sizes itself (as in `CYLTagListView`).
    const iconSize = animated ? this.animationSize : CYLTagButtonMetrics.iconSize(this.imageView.image, false, style);
    if (showsImage && style.fillsTagHeight(iconSize)) {
      this.layOutTagHeightImage(showsTitle, titleText, margin, trailing, insets, animated);
      this.mirrorForRightToLeft(false);
      return;
    }
    const spacing = (showsImage && showsTitle ? style.imageTitleSpacing : 0) + (badgeInSpacing ? room.width : 0);
    const available = Math.max(0, width - 2 * margin - (showsImage ? iconSize.width + spacing : 0));
    const font = this.titleLabel.font;
    const measured = showsTitle ? CYLTagButtonMetrics.textMeasurer(titleText, font) : 0;
    let titleWidth = Math.min(available, Math.ceil(measured));
    // A wrapping title (`CYLMenuStyle.titleWraps`) is measured at the width it can have; otherwise on one line.
    const lineHeight = style.titleWraps ? CYLTagButtonMetrics.wrappedTextHeight(titleText, font, available,
      style.titleMaxLines) :
      CYLTagButtonMetrics.lineHeight(font);
    const titleHeight = showsTitle ? Math.min(height, Math.ceil(lineHeight)) : 0;

    // The title and the subtitle under it are one block, placed where a title alone is placed.
    const vertical = CYLTagImagePlacementIsVertical(style.imagePlacement);
    let secondLine = showsTitle ? this.subtitleValue ?? '' : '';
    const subtitleFont = style.subtitleFontFor(this.fontScale);
    // A title kept after an empty icon slot has that much less room.
    const emptySlot = !showsImage && style.contentAlignment === CYLTagContentAlignment.center && !style.layoutCentered ?
      style.imageSize.width + style.imageTitleSpacing : 0;
    const textRoom = Math.max(1, vertical ? width - 2 * margin : available - emptySlot);
    let subtitleWidth = 0;
    let subtitleHeight = 0;
    if (secondLine.length > 0) {
      subtitleWidth = Math.ceil(CYLTagButtonMetrics.textMeasurer(secondLine, subtitleFont));
      subtitleHeight = CYLTagButtonMetrics.wrappedTextHeight(secondLine, subtitleFont, textRoom);
      // In a tag too short for it (`maxItemHeight`): the whole lines that fit under the title. A point short is rounding.
      const stackedIcon = vertical && showsImage ? iconSize.height + spacing : 0;
      const room = contentHeight - stackedIcon - titleHeight - CYL_TAG_SUBTITLE_SPACING;
      if (subtitleHeight > room + 1) {
        const line = Math.ceil(CYLTagButtonMetrics.lineHeight(subtitleFont));
        subtitleHeight = Math.max(0, Math.floor(room / line)) * line;
      }
      if (subtitleHeight <= 0) {
        secondLine = '';
        subtitleWidth = 0;
      }
    }
    let blockWidth = Math.max(titleWidth, Math.min(textRoom, subtitleWidth));
    const blockHeight = titleHeight + (secondLine.length > 0 ? CYL_TAG_SUBTITLE_SPACING + subtitleHeight : 0);

    let imageX = 0;
    let titleX = 0;
    let imageY = CYLTagButton.centeredY(iconSize.height, contentTop, contentHeight, height);
    let titleY = CYLTagButton.centeredY(blockHeight, contentTop, contentHeight, height);
    const leading = style.contentAlignment === CYLTagContentAlignment.leading;
    if (vertical) {
      // Stacked: each centered (or at the leading margin), the group centered between the insets.
      titleWidth = Math.min(Math.ceil(measured), Math.max(0, width - 2 * margin));
      blockWidth = Math.min(Math.max(Math.ceil(measured), subtitleWidth), Math.max(0, width - 2 * margin));
      imageX = leading ? margin : Math.floor((width - iconSize.width) / 2);
      titleX = leading ? margin : Math.floor((width - blockWidth) / 2);
      const group = (showsImage ? iconSize.height : 0) + spacing + (showsTitle ? blockHeight : 0);
      const top = CYLTagButton.centeredY(group, contentTop, contentHeight, height);
      if (style.imagePlacement === CYLTagImagePlacement.bottom) {
        titleY = top;
        imageY = top + (showsTitle ? blockHeight + spacing : 0);
      } else {
        imageY = top;
        titleY = top + (showsImage ? iconSize.height + spacing : 0);
      }
    } else if (showsImage && showsTitle) {
      const group = iconSize.width + spacing + blockWidth;
      const start = leading ? margin : Math.floor((width - group) / 2);
      if (style.imagePlacement === CYLTagImagePlacement.trailing) {
        titleX = start;
        imageX = titleX + blockWidth + spacing;
      } else {
        imageX = start;
        titleX = imageX + iconSize.width + spacing;
      }
    } else if (showsImage && leading) {
      imageX = margin;
    } else if (showsTitle && leading) {
      titleX = margin;
      blockWidth = Math.min(blockWidth, Math.max(0, width - 2 * margin));
    } else if (showsImage) {
      imageX = style.layoutCentered ? Math.floor((width - iconSize.width) / 2) : margin;
    } else if (showsTitle) {
      titleX = style.layoutCentered ? Math.floor((width - blockWidth) / 2) :
        margin + style.imageSize.width + style.imageTitleSpacing;
      blockWidth = Math.min(blockWidth, Math.max(0, width - margin - titleX));
    }
    // Within the block both lines are centred, or start at its leading edge.
    const lineWidth = Math.min(titleWidth, blockWidth);
    const lineX = titleX + (leading ? 0 : Math.floor((blockWidth - lineWidth) / 2));

    this.titleLabel.frame = showsTitle ? new CYLRect(lineX + style.titlePositionAdjustment.horizontal,
      titleY + style.titlePositionAdjustment.vertical, lineWidth, titleHeight) : new CYLRect();
    this.titleLabel.isHidden = !showsTitle;
    if (secondLine.length > 0) {
      const line = Math.ceil(CYLTagButtonMetrics.lineHeight(subtitleFont));
      // Leading and on one line: as wide as its text, so that it mirrors as the title does.
      const shownWidth = leading && subtitleHeight <= line ? Math.min(blockWidth, subtitleWidth) : blockWidth;
      this.subtitleLabel.text = secondLine;
      this.subtitleLabel.font = subtitleFont;
      this.subtitleLabel.maxLines = Math.max(1, Math.round(subtitleHeight / line));
      this.subtitleLabel.frame = new CYLRect(titleX + style.titlePositionAdjustment.horizontal,
        this.titleLabel.frame.maxY + CYL_TAG_SUBTITLE_SPACING, shownWidth, subtitleHeight);
      this.subtitleLabel.isHidden = false;
    }
    let inlineContentRight = Math.max(this.titleLabel.frame.maxX, this.subtitleLabel.frame.maxX);
    if (showsImage) {
      const imageInsets = style.imageInsets;
      // Only the size changes; x and y stay, as CYLFlatDesignTabBarItem.imageInsets.
      const frame = new CYLRect(imageX + style.imagePositionAdjustment.horizontal,
        imageY + style.imagePositionAdjustment.vertical,
        Math.max(0, iconSize.width - imageInsets.left - imageInsets.right),
        Math.max(0, iconSize.height - imageInsets.top - imageInsets.bottom));
      if (animated) {
        this.animationFrame = frame;
        this.imageView.frame = new CYLRect();
      } else {
        this.imageView.frame = frame;
      }
      if (inlineSpace === 0) {
        this.layOutBadge(frame);
      } else if (!CYLTagImagePlacementIsVertical(style.imagePlacement)) {
        // An icon on the same line may follow the title: the badge goes after both.
        inlineContentRight = Math.max(inlineContentRight, frame.x + iconSize.width);
      }
    } else {
      this.imageView.frame = new CYLRect();
      if (inlineSpace === 0) {
        // The anchor is wider than the title by the part of the badge CYLBadge draws inside it.
        const title = this.titleLabel.frame;
        const inside = Math.max(0, badge.titleSpace.width - room.width);
        this.layOutBadge(showsTitle ? new CYLRect(title.x, title.y, title.width + inside, title.height) :
          new CYLRect(insets.left, insets.top, Math.max(0, width - 2 * margin), contentHeight));
      }
    }
    if (inlineSpace > 0) {
      this.layOutInlineBadge(inlineContentRight, badgeSizing.size.width, style);
    }
    this.mirrorForRightToLeft(inlineSpace > 0);
    // Points, limited to half the height: 0 is square, half the height or more a capsule.
    const radius = style.appearance(state).cornerRadius;
    this.cornerRadius = Math.min(radius, height / 2);
  }

  /**
   * The accessory at the trailing inset, centred vertically; returns the width it takes with the space before it
   * (0 without one or while the delete indicator shows).
   */
  private layOutTrailingAccessory(insets: CYLEdgeInsets): number {
    const style = this.styleStorage;
    const image = this.showsDeleteIndicatorValue ? undefined : style.trailingAccessoryImage;
    this.trailingAccessoryView.image = image;
    this.trailingAccessoryView.isHidden = image === undefined;
    if (image === undefined) {
      this.trailingAccessoryView.frame = new CYLRect();
      return 0;
    }
    const size = CYLTagButtonMetrics.trailingAccessorySize(style);
    const height = Math.min(size.height, Math.max(0, this.boundsHeight - insets.top - insets.bottom));
    this.trailingAccessoryView.frame = new CYLRect(this.boundsWidth - insets.right - size.width,
      (this.boundsHeight - height) / 2, size.width, height);
    return CYLTagButtonMetrics.trailingAccessoryRoom(style);
  }

  /**
   * Right to left, a tag with an accessory is mirrored: its parts were placed from the left edge. Other tags keep their
   * placement, and the accessory never shows with the delete indicator. `inlineBadge`: the badge is centred beside the
   * anchor's right edge (`layOutInlineBadge`), not on it.
   */
  private mirrorForRightToLeft(inlineBadge: boolean): void {
    if (!this.rightToLeftValue || this.trailingAccessoryView.isHidden) {
      return;
    }
    const width = this.boundsWidth;
    const mirrored = (r: CYLRect): CYLRect =>
    r.width <= 0 && r.height <= 0 ? r : new CYLRect(width - r.x - r.width, r.y, r.width, r.height);
    this.titleLabel.frame = mirrored(this.titleLabel.frame);
    this.subtitleLabel.frame = mirrored(this.subtitleLabel.frame);
    this.imageView.frame = mirrored(this.imageView.frame);
    this.animationFrame = mirrored(this.animationFrame);
    this.trailingAccessoryView.frame = mirrored(this.trailingAccessoryView.frame);
    const anchor = this.badgeAnchorFrame;
    this.badgeAnchorFrame = inlineBadge && this.badgeModel !== undefined ?
      new CYLRect(width - anchor.x - 2 * anchor.width - 2 * INLINE_BADGE_CORNER_GAP, anchor.y, anchor.width,
        anchor.height) : mirrored(anchor);
  }

  /**
   * `CYLMenuStyle.imageFillsTagHeight`: the image (or animated icon) a circle as tall as the tag at its leading edge,
   * the title after it, from the leading margin; the delete indicator is already in place.
   */
  private layOutTagHeightImage(showsTitle: boolean, titleText: string, margin: number, trailing: number,
    insets: CYLEdgeInsets, animated: boolean): void {
    const style = this.styleStorage;
    const height = this.boundsHeight;
    const indicatorFirst = margin > insets.left;
    const frame = new CYLRect(indicatorFirst ? margin - insets.left : 0, 0, height, height);
    if (animated) {
      this.animationFrame = frame;
      this.imageView.frame = new CYLRect();
    } else {
      this.imageView.frame = frame;
    }
    this.imageView.cornerRadius = height / 2;
    this.layOutBadge(frame);
    this.titleLabel.isHidden = !showsTitle;
    if (showsTitle) {
      const x = frame.x + frame.width + style.imageTitleSpacing + CYLTagBadgeMetrics.ofBadge(this.badgeModel).room.width;
      const font = this.titleLabel.font;
      let titleHeight = Math.min(height, Math.ceil(CYLTagButtonMetrics.lineHeight(font)));
      const contentHeight = Math.max(0, height - insets.top - insets.bottom);
      const measured = Math.ceil(CYLTagButtonMetrics.textMeasurer(titleText, font));
      const room = Math.max(0, this.boundsWidth - trailing - x);
      if (style.titleWraps) {
        titleHeight = Math.min(height, Math.ceil(CYLTagButtonMetrics.wrappedTextHeight(titleText, font, room,
          style.titleMaxLines)));
      }
      this.titleLabel.frame = new CYLRect(x + style.titlePositionAdjustment.horizontal,
        CYLTagButton.centeredY(titleHeight, insets.top, contentHeight, height) + style.titlePositionAdjustment.vertical,
        Math.min(measured, Math.max(0, this.boundsWidth - trailing - x)), titleHeight);
    } else {
      this.titleLabel.frame = new CYLRect();
    }
    const radius = style.appearance(this.currentState).cornerRadius;
    this.cornerRadius = Math.min(radius, height / 2);
  }

  /**
   * The delete indicator at the trailing (or leading) inset, its hit area and its cross; returns the width it takes
   * with the space before it (0 while hidden).
   */
  private layOutDeleteIndicator(state: number, insets: CYLEdgeInsets): number {
    const style = this.styleStorage;
    const width = this.boundsWidth;
    const height = this.boundsHeight;
    this.renameHitFrame = new CYLRect();
    this.editingIconFrames = [];
    if (!this.showsDeleteIndicatorValue) {
      this.deleteIndicatorLabel.frame = new CYLRect();
      this.hitFrame = new CYLRect();
      this.crossLines = [];
      return 0;
    }
    if (this.showsRenameIndicatorValue) {
      return this.layOutEditingIndicators(state, insets);
    }
    const indicatorWidth = CYLTagButtonMetrics.deleteIndicatorWidth(state, style, this.fontScale);
    const leadingIndicator = style.deleteIndicatorPlacement === CYLTagDeleteIndicatorPlacement.leading;
    const indicatorX = leadingIndicator ? insets.left : Math.max(insets.left, width - insets.right - indicatorWidth);
    const indicator = new CYLRect(indicatorX, insets.top, indicatorWidth, Math.max(0, height - insets.top - insets.bottom));
    this.deleteIndicatorLabel.frame = indicator;
    if (leadingIndicator) {
      this.hitFrame = new CYLRect(0, 0, Math.min(width, indicator.maxX + style.imageTitleSpacing), height);
    } else {
      const hitX = Math.max(0, indicatorX - style.imageTitleSpacing);
      this.hitFrame = new CYLRect(hitX, 0, width - hitX, height);
    }
    // A drawn cross: a square centered in the area, inset by the padding.
    let side = Math.max(0, Math.min(indicator.width, indicator.height) - 2 * style.deleteIndicatorPadding);
    if (style.deleteIndicatorLineWidth > 0 && style.deleteIndicatorWidth <= 0) {
      side = Math.max(0, indicator.width - 2 * style.deleteIndicatorPadding);
    }
    const midX = indicator.x + indicator.width / 2;
    const midY = indicator.y + indicator.height / 2;
    const minX = midX - side / 2;
    const minY = midY - side / 2;
    this.crossLines = [[minX, minY, minX + side, minY + side], [minX + side, minY, minX, minY + side]];
    // The image: a square inside the indicator, the padding beside it, not above it, so a one-line tag keeps the full
    // line height for it (iOS 00760142: with the padding above too it vanished on a one-line tag).
    const imageSide = Math.max(0, Math.min(indicator.width - 2 * style.deleteIndicatorPadding, indicator.height));
    this.deleteIndicatorImageFrame = new CYLRect(indicator.x + (indicator.width - imageSide) / 2,
      indicator.y + (indicator.height - imageSide) / 2, imageSide, imageSide);
    return indicatorWidth + style.imageTitleSpacing;
  }

  /**
   * The two editing icons (iOS 3af1b7cd): each slot the title's cap height x 1.25 with the glyph filling it,
   * `editingIndicatorSpacing` between them, `editingIndicatorInsets` around them; the rename hit area runs to the
   * middle of the space between them, the delete one from there.
   */
  private layOutEditingIndicators(state: number, insets: CYLEdgeInsets): number {
    const style = this.styleStorage;
    const width = this.boundsWidth;
    const height = this.boundsHeight;
    const side = CYLTagButtonMetrics.editingIconSide(state, style, this.fontScale);
    const spacing = Math.max(0, style.editingIndicatorSpacing);
    const m = style.editingIndicatorInsets;
    const left = Math.max(0, m.left);
    const right = Math.max(0, m.right);
    const top = Math.max(0, m.top);
    const bottom = Math.max(0, m.bottom);
    const total = left + 2 * side + spacing + right;
    const leading = style.deleteIndicatorPlacement === CYLTagDeleteIndicatorPlacement.leading;
    const x = leading ? insets.left : Math.max(insets.left, width - insets.right - total);
    const outerHeight = Math.max(0, height - insets.top - insets.bottom);
    const areaY = insets.top + top;
    const areaHeight = Math.max(0, outerHeight - top - bottom);
    const glyph = Math.max(0, Math.min(side, areaHeight));
    const model = this.editingIndicatorsView;
    // Each glyph is centered in its slot: the space between the glyphs is the spacing plus what the slots add.
    model.spacing = spacing + (side - glyph);
    model.items.forEach((item: CYLAnimatedItemStackItem) => {
      item.iconSize = glyph;
      item.spacingBefore = -1;
    });
    const glyphY = areaY + (areaHeight - glyph) / 2;
    const firstX = x + left;
    this.editingIndicatorsFrame = new CYLRect(firstX, areaY, 2 * side + spacing, areaHeight);
    this.editingIconFrames = [new CYLRect(firstX + (side - glyph) / 2, glyphY, glyph, glyph),
      new CYLRect(firstX + side + spacing + (side - glyph) / 2, glyphY, glyph, glyph)];
    this.deleteIndicatorLabel.frame = new CYLRect();
    this.crossLines = [];
    const middle = firstX + side + spacing / 2;
    if (leading) {
      this.renameHitFrame = new CYLRect(0, 0, middle, height);
      this.hitFrame = new CYLRect(middle, 0, Math.max(0, x + total + style.imageTitleSpacing - middle), height);
    } else {
      const start = Math.max(0, x - style.imageTitleSpacing);
      this.renameHitFrame = new CYLRect(start, 0, Math.max(0, middle - start), height);
      this.hitFrame = new CYLRect(middle, 0, Math.max(0, width - middle), height);
    }
    return total + style.imageTitleSpacing;
  }

  /**
   * The badge's anchor: `anchor` (the icon, or the title), its top low enough that the badge is not cut.
   */
  private layOutBadge(anchor: CYLRect): void {
    if (this.badgeModel === undefined) {
      this.badgeAnchorFrame = new CYLRect();
      return;
    }
    const top = Math.max(anchor.y, CYLTagBadgeMetrics.ofBadge(this.badgeModel).room.height);
    this.badgeAnchorFrame = new CYLRect(anchor.x, top, anchor.width, Math.max(0, anchor.maxY - top));
  }

  /**
   * An inline badge (`CYLMenuStyle.badgePlacement`): `imageTitleSpacing` after `contentRight`, centred on the title.
   * CYLBadgeView centres its badge `BADGE_CORNER_GAP` right of the anchor's top trailing corner and shows it only on an
   * anchor wider than 10, so the anchor is `INLINE_BADGE_ANCHOR_WIDTH` wide, ends that gap before the badge's centre
   * and has its top at the title's centre line.
   */
  private layOutInlineBadge(contentRight: number, badgeWidth: number, style: CYLMenuStyle): void {
    const left = contentRight + style.imageTitleSpacing;
    const title = this.titleLabel.frame;
    this.badgeAnchorFrame = new CYLRect(left + badgeWidth / 2 - INLINE_BADGE_CORNER_GAP - INLINE_BADGE_ANCHOR_WIDTH,
      title.y + title.height / 2, INLINE_BADGE_ANCHOR_WIDTH, 1);
  }

  private reloadAnimationView(): void {
    this.player = undefined;
    this.animationViewToken++;
    this.updateAnimationState();
    this.updateAppearance();
  }

  /**
   * Selected: the last frame (a selected tab's icon); otherwise the first frame, or the resting progress.
   */
  private updateAnimationState(): void {
    this.applyAnimationSpeed();
    const player = this.player;
    if (player === undefined) {
      return;
    }
    // A paused pass goes on when the scroll ends: stopping it here would end it.
    if (player.isPlaying || (this.scrollPaused && player === this.pausedPlayer)) {
      return;
    }
    const resting = this.heldProgressValue ?? this.restingProgressValue;
    player.stopAtProgress(this.selectedValue ? 1 : Math.min(1, Math.max(0, resting)));
  }

  private applyAnimationSpeed(): void {
    if (this.player !== undefined) {
      this.player.speed = this.resolvedAnimationSpeed;
    }
  }

  /**
   * The input of the item's colour resolution for the current state (the title, or the icon): the tag's channels in the slot of
   * the current state only (so the resolver's "missing selected value falls back to the normal one" never lends the normal
   * state's explicit colour to a selected tag that has none), and the glass state the colour is judged against.
   */
  private colorInput(title: boolean): CYLAnimatedItemColorInput {
    const input = new CYLAnimatedItemColorInput();
    const explicit: ResourceColor = (title ? this.subclassTitleColor : this.subclassIconColor) ?? '';
    const builtIn: ResourceColor = title ? this.builtInTitleColor : this.builtInIconColor;
    input.enabled = this.enabledValue;
    input.selected = this.selectedValue;
    if (!this.enabledValue) {
      input.subclassExplicit.disabled = explicit;
    } else if (this.selectedValue) {
      input.subclassExplicit.selected = explicit;
      input.subclassBuiltIn.selected = builtIn;
    } else {
      input.subclassExplicit.normal = explicit;
      input.subclassBuiltIn.normal = builtIn;
    }
    input.dark = CYLLiquidGlass.isDark();
    input.drawsGlass = CYLAnimatedItemBackgroundModifier.isGlassDrawn(this.itemBackgroundStyle);
    input.glassTint = this.glassTint;
    input.tintAlpha = this.glassTintAlpha;
    input.flatFill = this.backgroundColor;
    return input;
  }

  /**
   * The title color to draw: the item's resolution (`CYLAnimatedItemColorResolver.resolvedTitleColor`) of the tag's channels.
   * Read when the tag draws, so a light / dark switch re-resolves it.
   */
  resolvedTitleColor(): ResourceColor {
    return CYLAnimatedItemColorResolver.resolvedTitleColor(this.colorInput(true));
  }

  /**
   * [EN] The subtitle color to draw: `CYLMenuStyle.subtitleTextColor`, else the secondary font color; see `decorationColor`.
   * [CN] 副标题绘制颜色：`CYLMenuStyle.subtitleTextColor`，否则为次要文字颜色。
   */
  resolvedSubtitleColor(): ResourceColor {
    return this.decorationColor(this.styleStorage.subtitleTextColor, $r('sys.color.font_secondary'));
  }

  /**
   * [EN] The accessory tint to draw: `CYLMenuStyle.trailingAccessoryColor`, else the tertiary font color.
   * [CN] 装饰图绘制颜色：`CYLMenuStyle.trailingAccessoryColor`，否则为三级文字颜色。
   */
  resolvedTrailingAccessoryColor(): ResourceColor {
    return this.decorationColor(this.styleStorage.trailingAccessoryColor, $r('sys.color.font_tertiary'));
  }

  /**
   * A disabled tag draws both in its title's color. A selected tag with a filled background gives an unset one the
   * title's color (the grays are unreadable there).
   */
  private decorationColor(color: ResourceColor | undefined, fallback: ResourceColor): ResourceColor {
    if (!this.enabledValue) {
      return this.resolvedTitleColor();
    }
    if (color !== undefined) {
      return color;
    }
    const fill = this.styleStorage.selectedAppearance.backgroundColor;
    const clear = fill === Color.Transparent ||
      (typeof fill === 'string' && fill.length === 9 && fill.startsWith('#00'));
    return this.selectedValue && !clear ? this.resolvedTitleColor() : fallback;
  }

  /**
   * The icon color to draw (a symbol's font color, a bitmap's tint when `imageView.tintsImage`): the item's resolution
   * (`CYLAnimatedItemColorResolver.resolvedIconColor`) of the tag's channels.
   */
  resolvedIconColor(): ResourceColor {
    return CYLAnimatedItemColorResolver.resolvedIconColor(this.colorInput(false));
  }

  /**
   * The dark-glass rule for a colour the tag draws itself (the item's `adaptedOnGlass`, `CYLAnimatedItemContrast.adaptedOnGlassState`),
   * judged against the tag's own glass state: `color` itself unless glass is drawn in dark mode, then lifted to 4.5:1 (`kind` text)
   * or 3:1 (icon). A built-in colour (`explicit` false) of a disabled tag is never adapted; a dynamic colour (a resource) is never changed.
   */
  adaptedOnGlass(color: ResourceColor, kind: string, explicit: boolean): ResourceColor {
    if (!explicit && !this.enabledValue) {
      return color;
    }
    return CYLTagButton.adaptedOnGlassOf(color, kind, this.itemBackgroundStyle, this.glassTint, this.glassTintAlpha,
      this.backgroundColor);
  }

  /**
   * The same rule for any view that draws a glass of `backgroundStyle` (the inline fold cell shares it): `color` itself unless the
   * mode is dark; then lifted against the glass of `glassTint` / `tintAlpha` where glass is really drawn, else against `flatFill`, the
   * flat fill the view draws (CYLTabBarController d5f1b436 `adaptedForContrastState`; no fill, a clear one or a resource: unchanged).
   */
  static adaptedOnGlassOf(color: ResourceColor, kind: string, backgroundStyle: CYLAnimatedItemBackgroundStyle,
    glassTint: ResourceColor | undefined, tintAlpha: number | undefined, flatFill?: ResourceColor): ResourceColor {
    return CYLAnimatedItemContrast.adaptedForContrastState(color, kind, CYLAnimatedItemBackgroundModifier.isGlassDrawn(backgroundStyle),
      CYLLiquidGlass.isDark(), glassTint, tintAlpha, flatFill);
  }

  /**
   * The icon colour as a bitmap's colour filter can take it. The filter is a matrix of numbers and cannot read a resource, so
   * the system's primary font colour (`CYLSectionStyleColors.systemTint`, the default list title's icon colour) is given as
   * the label colour of the mode: black, white in dark mode. Any other colour is returned as it is.
   */
  resolvedIconFilterColor(): ResourceColor {
    const color: ResourceColor = this.resolvedIconColor();
    if (typeof color !== 'object' || CYLColorKey(color) !== CYLColorKey(CYLSectionStyleColors.systemTint)) {
      return color;
    }
    return CYLLiquidGlass.isDark() ? CYLColor.WHITE : CYLColor.BLACK;
  }

  /** The delete cross's colour to draw (an icon: 3:1 on drawn dark glass). Read when the tag draws, so a light / dark switch re-resolves it. */
  resolvedCrossColor(): ResourceColor {
    return this.adaptedOnGlass(this.crossColor, CYLAnimatedItemContrastKindIcon, this.indicatorColorIsExplicit);
  }

  /** The delete label's colour to draw (a text: 4.5:1 on drawn dark glass). */
  resolvedDeleteLabelColor(): ResourceColor {
    return this.adaptedOnGlass(this.deleteIndicatorLabel.textColor, CYLAnimatedItemContrastKindText, this.indicatorColorIsExplicit);
  }

  /** The delete symbol image's colour to draw (an icon: 3:1). A delete bitmap keeps its own colours. */
  resolvedDeleteSymbolColor(): ResourceColor {
    return this.adaptedOnGlass(this.deleteIndicatorLabel.textColor, CYLAnimatedItemContrastKindIcon, this.indicatorColorIsExplicit);
  }

  /** The editing icons' colour (an icon: 3:1), the value `editingIndicatorsView.iconColor` gets when it is a static colour. */
  resolvedEditingIconColor(): ResourceColor {
    return this.adaptedOnGlass(this.editingIconColor, CYLAnimatedItemContrastKindIcon, this.indicatorColorIsExplicit);
  }

  /**
   * The explicit icon colour handed to the animated icon (`CYLTagAnimatedIcon.subclassIconColor`), '' while there is none. The
   * tag lifts it itself (3:1) because the inner `CYLAnimatedItemView` stays flat: giving it the glass state would make it draw a
   * second glass inside the tag. The item then judges the lifted colour as flat and leaves it as it is.
   */
  resolvedAnimationIconColor(): ResourceColor {
    return CYLAnimatedItemColorResolver.isSet(this.animationIconColor) ?
    this.adaptedOnGlass(this.animationIconColor, CYLAnimatedItemContrastKindIcon, true) : '';
  }

  /** The built-in icon colour handed to the animated icon (`CYLTagAnimatedIcon.builtInIconColor`), lifted like `resolvedAnimationIconColor`. */
  resolvedAnimationBuiltInIconColor(): ResourceColor {
    return this.adaptedOnGlass(this.builtInIconColor, CYLAnimatedItemContrastKindIcon, false);
  }

  protected updateAppearance(): void {
    const style = this.styleStorage;
    const state = this.currentState;
    const appearance = style.appearance(state);
    const animated = this.animationURLValue !== undefined;
    const icon = state === CYLControlState.SELECTED && this.selectedImageValue !== undefined ?
      this.selectedImageValue : this.imageValue;
    // An animated icon takes the icon slot: CYLAnimatedItemView draws the static image under it.
    this.imageView.image = animated ? undefined : icon;
    this.imageView.isHidden = animated || icon === undefined;
    this.animationImage = animated ? cylTagAnimationImage(this.imageValue) : '';
    this.animationSelectedImage = animated ? cylTagAnimationImage(this.selectedImageValue) : '';
    this.animationOpacity = state === CYLControlState.DISABLED ? DISABLED_ANIMATION_ALPHA : 1;
    this.titleLabel.text = style.displayedTitle(this.titleValue);
    this.titleLabel.font = style.titleFont(state, this.fontScale);
    this.titleLabel.textColor = appearance.textColor;
    this.subclassTitleColor = appearance.explicitTextColor;
    this.builtInTitleColor = appearance.textColor;

    const pressed = this.highlightedValue && state !== CYLControlState.DISABLED &&
      style.highlightedBackgroundColor !== undefined;
    // Pressed, as android-tagview's layoutColorPress.
    // Liquid Glass: the state's background color tints the glass (CYLAnimatedItemBackgroundModifier, see build()). Where glass is
    // drawn only an EXPLICIT color tints it: an unset background (the built-in default, which would hide the backdrop) hands no
    // color, so the modifier uses the glass's frosted default tint. The pressed color is always explicit. Flat (also where the
    // system draws no glass) keeps the effective color.
    const stateBackground: ResourceColor = CYLTagButton.itemBackgroundColor(style, appearance, pressed);
    this.itemBackgroundStyle = CYLTagButton.itemBackgroundStyleOf(style);
    this.appearanceCornerRadius = appearance.cornerRadius;
    this.glassTintAlpha = state === CYLControlState.SELECTED ? 1 : -1;
    this.glassTint = CYLTagButton.itemGlassTint(style, appearance, pressed);
    this.backgroundColor = stateBackground;
    // The icon tint: the style's icon color as set is the EXPLICIT channel; an unset one follows the title color, explicit only
    // when that is, else the built-in channel. The item's resolution (`resolvedIconColor`) picks and adapts; the animated icon's
    // static image gets the same channels (`CYLTagAnimatedIcon`).
    const explicitIcon = style.explicitIconColor(state);
    this.subclassIconColor = explicitIcon ?? appearance.explicitTextColor;
    this.builtInIconColor = appearance.textColor;
    this.imageView.tintColor = style.iconColor(state);
    this.imageView.tintsImage = explicitIcon !== undefined;
    this.animationIconColor = animated && this.imageView.tintsImage ? this.imageView.tintColor : '';
    this.backgroundImage = CYLTagButton.itemBackgroundImage(style, appearance, this.highlightedValue);
    // With the rename indicator, the two editing icons are drawn instead of the style's indicator.
    const editingIcons = this.showsDeleteIndicatorValue && this.showsRenameIndicatorValue;
    const indicatorImage: CYLImage | undefined = editingIcons ? undefined : style.deleteIndicatorImage;
    const drawsCross = style.deleteIndicatorLineWidth > 0 && indicatorImage === undefined && !editingIcons;
    this.editingIconColor = style.deleteIndicatorColor ?? appearance.textColor;
    this.indicatorColorIsExplicit = style.deleteIndicatorColor !== undefined || appearance.explicitTextColor !== undefined;
    if (editingIcons) {
      const color = this.resolvedEditingIconColor();
      this.editingIndicatorsView.iconColor = typeof color === 'string' ? color : '';
    }
    this.deleteIndicatorLabel.isHidden = !this.showsDeleteIndicatorValue || drawsCross || indicatorImage !== undefined ||
      editingIcons;
    this.deleteIndicatorLabel.text = this.showsDeleteIndicatorValue && !drawsCross && indicatorImage === undefined &&
      !editingIcons ?
    style.deleteIndicatorTitle : undefined;
    this.showsCross = this.showsDeleteIndicatorValue && drawsCross;
    this.deleteIndicatorImage = this.showsDeleteIndicatorValue ? indicatorImage : undefined;
    // A wrapping title (`CYLMenuStyle.titleWraps`) takes as many lines as it needs.
    this.titleLabel.maxLines = style.titleMaxLines;
    this.elevation = Math.max(0, style.elevation);
    this.crossLineWidth = style.deleteIndicatorLineWidth;
    this.crossColor = style.deleteIndicatorColor ?? appearance.textColor;
    const imageRadius = style.imageCornerRadius;
    this.imageView.cornerRadius = imageRadius > 0 ?
      Math.min(imageRadius, Math.min(style.imageSize.width, style.imageSize.height) / 2) : 0;
    this.deleteIndicatorLabel.font = style.deleteIndicatorFontFor(state, this.fontScale);
    this.deleteIndicatorLabel.textColor = style.deleteIndicatorColor ?? appearance.textColor;
    // Liquid Glass hands only an explicit border; the built-in default is dropped so the shared glass rim shows.
    this.borderColor = CYLTagButton.itemBorderColor(style, appearance);
    this.borderWidth = CYLTagButton.itemBorderWidth(style, appearance);
    this.layoutSubviews();
    this.changed();
  }
}

/**
 * Draws a `CYLTagButton`. Without `tagWidth` / `tagHeight` it takes the tag's intrinsic size. `interactive` (the
 * default) shows the pressed look while touched; a cell that handles touches itself turns it off.
 */
@Component
export struct CYLTagButtonComponent {
  @ObjectLink button: CYLTagButton;
  // @Prop, so a reused tag list cell (issue #9, `@Reusable`) passes its new size down.
  @Prop tagWidth?: number;
  @Prop tagHeight?: number;
  interactive: boolean = true;
  onTagClick?: () => void;

  /**
   * A tag drawn on its own (no tag list or controller around it) still measures its title with the window's text
   * metrics: without them the width came from an estimate, far too narrow for CJK titles ("SVG…").
   */
  aboutToAppear(): void {
    CYLUIContext.remember(this.getUIContext());
  }

  private part(p: CYLTagButtonPart): CYLRect {
    return p.frame;
  }

  // The parts are plain objects: reading `revision` first makes every attribute update when the button changes.
  private tl(): CYLTagButtonPart {
    return this.button.revision >= 0 ? this.button.titleLabel : this.button.titleLabel;
  }

  private sl(): CYLTagButtonPart {
    return this.button.revision >= 0 ? this.button.subtitleLabel : this.button.subtitleLabel;
  }

  private ta(): CYLTagButtonPart {
    return this.button.revision >= 0 ? this.button.trailingAccessoryView : this.button.trailingAccessoryView;
  }

  private iv(): CYLTagButtonPart {
    return this.button.revision >= 0 ? this.button.imageView : this.button.imageView;
  }

  private dl(): CYLTagButtonPart {
    return this.button.revision >= 0 ? this.button.deleteIndicatorLabel : this.button.deleteIndicatorLabel;
  }

  private badgeAnchor(): CYLRect {
    return this.button.revision >= 0 ? this.button.badgeAnchorFrame : this.button.badgeAnchorFrame;
  }

  private af(): CYLRect {
    return this.button.revision >= 0 ? this.button.animationFrame : this.button.animationFrame;
  }

  // A symbol is drawn at the icon slot's smaller side; without a slot (a zero `imageSize`), at the default 16 vp.
  private symbolSide(): number {
    const frame = this.part(this.iv());
    const side = Math.min(frame.width, frame.height);
    return side > 0 ? side : SYMBOL_DEFAULT_SIDE;
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.button.revision >= 0 && !this.tl().isHidden) {
        Text(this.tl().text ?? '')
          .fontSize(this.tl().font.size)
          .fontWeight(this.tl().font.weight)
          .fontColor(this.button.resolvedTitleColor())
          // `CYLMenuStyle.titleMaxLines` lines at most (`CYLTagTitleMaxLines.unlimited`: as many as the title needs).
          .maxLines(this.tl().maxLines)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width(this.part(this.tl()).width)
          .height(this.part(this.tl()).height)
          .position({ x: this.part(this.tl()).x, y: this.part(this.tl()).y })
      }
      if (this.button.revision >= 0 && !this.sl().isHidden) {
        Text(this.sl().text ?? '')
          .fontSize(this.sl().font.size)
          .fontWeight(this.sl().font.weight)
          .fontColor(this.button.resolvedSubtitleColor())
          .maxLines(this.sl().maxLines)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .direction(this.button.isRightToLeft ? Direction.Rtl : Direction.Ltr)
          .textAlign(this.button.style.contentAlignment === CYLTagContentAlignment.leading ? TextAlign.Start :
            TextAlign.Center)
          .width(this.part(this.sl()).width)
          .height(this.part(this.sl()).height)
          .position({ x: this.part(this.sl()).x, y: this.part(this.sl()).y })
          .accessibilityLevel('no')
      }
      // `CYLMenuStyle.trailingAccessoryImage`: decoration, flipped right to left.
      if (!this.ta().isHidden && CYLImageIsSymbol(this.ta().image)) {
        SymbolGlyph(this.ta().image as Resource)
          .fontSize(Math.min(this.part(this.ta()).width, this.part(this.ta()).height))
          .fontColor([this.button.resolvedTrailingAccessoryColor()])
          .direction(Direction.Ltr)
          .width(this.part(this.ta()).width)
          .height(this.part(this.ta()).height)
          .position({ x: this.part(this.ta()).x, y: this.part(this.ta()).y })
          .scale({ x: this.button.isRightToLeft ? -1 : 1 })
          .hitTestBehavior(HitTestMode.None)
          .accessibilityLevel('no')
      } else if (!this.ta().isHidden) {
        Image(this.ta().image)
          .width(this.part(this.ta()).width)
          .height(this.part(this.ta()).height)
          .position({ x: this.part(this.ta()).x, y: this.part(this.ta()).y })
          .fillColor(this.button.resolvedTrailingAccessoryColor())
          .objectFit(ImageFit.Contain)
          .scale({ x: this.button.isRightToLeft ? -1 : 1 })
          .hitTestBehavior(HitTestMode.None)
          .accessibilityLevel('no')
      }
      if (!this.iv().isHidden && this.iv().image !== undefined && CYLImageIsSymbol(this.iv().image)) {
        // A system symbol (`$r('sys.symbol.camera')`): `SymbolGlyph`, its font color the icon color of the state.
        SymbolGlyph(this.iv().image as Resource)
          .fontSize(this.symbolSide())
          .fontColor([this.button.resolvedIconColor()])
          .width(this.part(this.iv()).width > 0 ? this.part(this.iv()).width : this.symbolSide())
          .height(this.part(this.iv()).height > 0 ? this.part(this.iv()).height : this.symbolSide())
          .position({ x: this.part(this.iv()).x, y: this.part(this.iv()).y })
          .rotate({ angle: this.iv().rotation })
          .animation({ duration: this.button.imageRotationDuration })
          .accessibilityLevel('no')
      } else if (!this.iv().isHidden && this.iv().image !== undefined) {
        Image(this.iv().image)
          .width(this.part(this.iv()).width > 0 ? this.part(this.iv()).width : undefined)
          .height(this.part(this.iv()).height > 0 ? this.part(this.iv()).height : undefined)
          .position({ x: this.part(this.iv()).x, y: this.part(this.iv()).y })
          .fillColor(this.button.resolvedIconColor())
          // Bitmaps too, when the style sets an icon color (see `tintsImage`): an orange PNG on an orange selected tag
          // stayed orange and invisible (HarmonyOS issue Y2). A drawing color filter (`ColorFilter`) applies to every
          // image source; the matrix form had no effect after `fillColor` on the emulator. The filter is the shared
          // component's (`cylIconColorFilter`, `CYLAnimatedItemView.iconColor`), as for the animated icon's static image.
          .colorFilter(new ColorFilter(cylIconColorFilter(this.iv().tintsImage ? this.button.resolvedIconFilterColor() : '')))
          .objectFit(this.iv().cornerRadius > 0 ? ImageFit.Cover : ImageFit.Contain)
          .borderRadius(this.iv().cornerRadius)
          .clip(this.iv().cornerRadius > 0)
          .rotate({ angle: this.iv().rotation })
          .animation({ duration: this.button.imageRotationDuration })
          .accessibilityLevel('no')
      }
      if (this.button.animationURL !== undefined && this.button.animationDeferred) {
        // Issue #9: bound during a scroll, the animation loads when it stops; its still meanwhile (the icon stays).
        // A tag with a saved frame and no still shows nothing rather than the loading image.
        if (this.button.animationImage !== '' || this.button.heldProgress === undefined) {
          Image(this.button.animationImage !== '' ? this.button.animationImage : $r('app.media.cyl_animated_item_placeholder'))
            .width(this.af().width)
            .height(this.af().height)
            .position({ x: this.af().x, y: this.af().y })
            .objectFit(ImageFit.Contain)
            .opacity(this.button.animationOpacity)
            .accessibilityLevel('no')
        }
      } else if (this.button.animationURL !== undefined) {
        // CYLAnimatedItemView (in CYLTagAnimatedIcon) is larger than the icon (its padding and 44 vp minimum height):
        // centered on the icon's frame, the tag clipping the transparent rest.
        ForEach([this.button.animationViewKey], (key: string) => {
          CYLTagAnimatedIcon({
            animationURL: this.button.animationURL ?? '',
            image: this.button.animationImage,
            selectedImage: this.button.animationSelectedImage,
            subclassIconColor: this.button.resolvedAnimationIconColor(),
            subclassSelectedIconColor: this.button.resolvedAnimationIconColor(),
            builtInIconColor: this.button.resolvedAnimationBuiltInIconColor(),
            builtInSelectedIconColor: this.button.resolvedAnimationBuiltInIconColor(),
            isSelected: this.button.isSelected,
            iconWidth: this.af().width,
            iconHeight: this.af().height,
            animationSpeed: this.button.resolvedAnimationSpeed,
            animationLoops: this.button.animationLoops,
            animationRestartToken: this.button.playToken,
            onItemLoaded: () => this.button.itemDidLoad(),
            onPlayer: (player: CYLAnimationPlayer | undefined) => {
              if (player !== undefined || this.button.animationPlayer !== undefined) {
                this.button.setAnimationPlayer(player);
              }
            },
            onTap: () => this.onTagClick?.()
          })
            .position({
              x: this.af().x + (this.af().width - cylTagAnimatedIconOuterWidth(this.af().width, this.af().height)) / 2,
              y: this.af().y + (this.af().height - cylTagAnimatedIconOuterHeight(this.af().width, this.af().height)) / 2
            })
            .opacity(this.button.animationOpacity)
        }, (key: string) => key)
      }
      if (!this.dl().isHidden) {
        Text(this.dl().text ?? '')
          .fontSize(this.dl().font.size)
          .fontWeight(this.dl().font.weight)
          .fontColor(this.button.resolvedDeleteLabelColor())
          .textAlign(TextAlign.Center)
          .width(this.part(this.dl()).width)
          .height(this.part(this.dl()).height)
          .position({ x: this.part(this.dl()).x, y: this.part(this.dl()).y })
          .accessibilityLevel('no')
      }
      // CYLBadge draws the badge on the anchor's trailing top corner; the tag's value reads it. A ForEach over [badge] or []
      // (not `if`): when a reused tag list cell (issue #9) gets a tag without a badge, ArkUI updated the badge view with the
      // new `undefined` before removing it, and CYLBadgeView's watcher crashed reading it.
      ForEach(this.button.revision >= 0 && this.button.badge !== undefined ? [this.button.badge] : [], (badge: CYLBadge) => {
        Stack({ alignContent: Alignment.TopStart }) {
          CYLBadgeView({ badge: badge, anchorWidth: this.badgeAnchor().width })
        }
        .width(this.badgeAnchor().width)
        .height(this.badgeAnchor().height)
        .position({ x: this.badgeAnchor().x, y: this.badgeAnchor().y })
        .clip(false)
        .hitTestBehavior(HitTestMode.None)
        .accessibilityLevel('no-hide-descendants')
      }, (badge: CYLBadge) => `${this.button.badgeIdentity}`)
      if (this.button.deleteIndicatorImage !== undefined && CYLImageIsSymbol(this.button.deleteIndicatorImage)) {
        // `CYLMenuStyle.deleteIndicatorImage` as a system symbol ($r('sys.symbol.xmark_circle_fill')), in the indicator color.
        SymbolGlyph(this.button.deleteIndicatorImage as Resource)
          .fontSize(this.button.deleteIndicatorImageFrame.height)
          .fontColor([this.button.resolvedDeleteSymbolColor()])
          .width(this.button.deleteIndicatorImageFrame.width)
          .height(this.button.deleteIndicatorImageFrame.height)
          .position({ x: this.button.deleteIndicatorImageFrame.x, y: this.button.deleteIndicatorImageFrame.y })
          .accessibilityLevel('no')
      } else if (this.button.deleteIndicatorImage !== undefined) {
        // `CYLMenuStyle.deleteIndicatorImage`: the image in place of the cross.
        Image(this.button.deleteIndicatorImage)
          .objectFit(ImageFit.Contain)
          .width(this.button.deleteIndicatorImageFrame.width)
          .height(this.button.deleteIndicatorImageFrame.height)
          .position({ x: this.button.deleteIndicatorImageFrame.x, y: this.button.deleteIndicatorImageFrame.y })
          .accessibilityLevel('no')
      }
      if (this.button.showsEditingIcons) {
        // `editingIndicatorsView`: CYLTabBarController's stack view in a row; the cell's hit areas take the taps.
        Column() {
          CYLAnimatedItemStackView({ model: this.button.editingIndicatorsView })
        }
        .width(this.button.editingIndicatorsFrame.width)
        .height(this.button.editingIndicatorsFrame.height)
        .position({ x: this.button.editingIndicatorsFrame.x, y: this.button.editingIndicatorsFrame.y })
        .hitTestBehavior(HitTestMode.None)
        .accessibilityLevel('no-hide-descendants')
      }
      if (this.button.showsCross) {
        ForEach(this.button.crossLines, (line: number[]) => {
          Line()
            .startPoint([line[0], line[1]])
            .endPoint([line[2], line[3]])
            .stroke(this.button.resolvedCrossColor())
            .strokeWidth(this.button.crossLineWidth)
            .strokeLineCap(LineCapStyle.Round)
            .position({ x: 0, y: 0 })
            .width('100%')
            .height('100%')
            .accessibilityLevel('no')
        }, (line: number[]) => line.join(','))
      }
    }
    .width(this.tagWidth ?? this.button.intrinsicSize().width)
    .height(this.tagHeight ?? this.button.intrinsicSize().height)
    // Background, radius and border (the tint over the glass for Liquid Glass): cylanimateditem's one interface.
    .attributeModifier(new CYLTagListGlassModifier(this.button.samplesGlassBackdrop, this.button.itemBackgroundStyle,
      this.button.backgroundColor, this.button.appearanceCornerRadius, this.button.borderWidth, this.button.borderColor,
      this.button.glassTintAlpha))
    .backgroundImage(this.button.backgroundImage)
    .backgroundImageSize(ImageSize.Cover)
    // `CYLMenuStyle.elevation`: a shadow under the tag (offset down by half of it, blurred by it); the tag stops
    // clipping its content then, since the shadow is outside its bounds.
    .shadow(CYLTagButton.itemShadow(this.button.elevation))
    .clip(this.button.elevation <= 0)
    .onAreaChange((oldArea: Area, newArea: Area) => {
      this.button.setBounds(Number(newArea.width), Number(newArea.height));
    })
    .onTouch((event: TouchEvent) => {
      if (!this.interactive) {
        return;
      }
      if (event.type === TouchType.Down) {
        this.button.isHighlighted = true;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.button.isHighlighted = false;
      }
    })
    .accessibilityGroup(true)
    .accessibilityText(this.button.accessibilityLabel ?? '')
    .accessibilityDescription(this.button.accessibilityValue ?? '')
    // No click handler without onTagClick: a parent that handles the tap itself (a row around the tag) receives it.
    .onClick(this.onTagClick === undefined ? undefined : () => this.onTagClick?.())
  }
}

/**
 * Draws a `CYLTagButton` inside an ArkUI V2 parent (`@ComponentV2`), which cannot link a V1 `@Observed` object
 * itself: the host holds the button as V1 state and links it to `CYLTagButtonComponent` (the bridge that
 * CYLSearchViewController uses for CYLTableViewPlaceHolder's V1 placeholders). The host keeps the button it was
 * created with: change that button's properties to redraw it, and give the host another key (a `ForEach` key) to draw
 * another button. Without `tagWidth` / `tagHeight` the tag takes its intrinsic size (`intrinsicSize()`).
 */
@Component
export struct CYLTagButtonHost {
  /**
   * The button to draw, passed once by the parent.
   */
  @State button: CYLTagButton = new CYLTagButton();
  /**
   * The width; undefined uses the button's intrinsic width.
   */
  tagWidth?: number;
  /**
   * The height; undefined uses the button's intrinsic height.
   */
  tagHeight?: number;
  /**
   * Shows the pressed look while touched (the default); off when the parent handles touches.
   */
  interactive: boolean = true;
  /**
   * Called on a tap.
   */
  onTagClick?: () => void;

  build() {
    CYLTagButtonComponent({
      button: this.button,
      tagWidth: this.tagWidth,
      tagHeight: this.tagHeight,
      interactive: this.interactive,
      onTagClick: this.onTagClick
    })
  }
}
