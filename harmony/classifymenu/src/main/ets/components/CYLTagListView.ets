import { hilog } from '@kit.PerformanceAnalysisKit';
import { accessibility } from '@kit.AccessibilityKit';
import { i18n } from '@kit.LocalizationKit';
import { display } from '@kit.ArkUI';
import { CYLTagListAddItemView } from './CYLTagListAddItemView';
import { CYLContentHeightReporter } from './CYLContentHeightReporter';
import { CYLUIContext } from '../core/CYLUIContext';
import { CYLAnimationPlayer } from './CYLAnimationPlayer';
import { CYLTagAnimatedIcon, cylTagAnimationImage } from './CYLTagAnimatedIcon';
import {
  CYLTagListElementKindSectionFooter, CYLTagListElementKindSectionHeader, CYLTagListSupplementaryView
} from './CYLTagListSupplementaryView';
import { CYLTagButton, CYLTagButtonComponent, CYLTagListGlassModifier } from '../tagviews/CYLTagButton';
import { CYLTagListCell, CYLTagListCellComponent, CYLTagListPlainCellComponent, CYLTagRipple } from '../tagviews/CYLTagListCell';
import { CYLIndexPath, CYLTagListController, CYLTagTap } from './CYLTagListModel';
import {
  CYLTagButtonMetrics, CYLTagFoldMetrics, CYLTagListItemFrame, CYLTagListSectionFrame, CYLTagListState,
  HEADER_ITEM_SPACING
} from './CYLTagListState';
import { CYLMenuFoldControl, CYLMenuFoldControlPosition } from '../core/CYLMenuFoldControl';
import { CYLMenuLocalizedString, CYLMenuResources } from '../core/CYLMenuResources';
import { CYLTagListAccessibilityIdentifier } from '../tagviews/CYLTagListAccessibility';
import { CYLAnimatedItemBackgroundStyle } from 'cyl-animated-item';
import { CYLAnimatedItemContrastKindIcon, CYLAnimatedItemContrastKindText } from 'cyl-animated-item';
import {
  CYLLayoutDirection, CYLMenuStyle, CYLSectionStyleColors, CYLTagBackgroundStyle, CYLTagContentAlignment,
  CYLTagDeleteIndicatorPlacement, CYLTagImagePlacement
} from '../core/CYLMenuStyle';
import { CYLConfiguration, CYLConfigurationValue } from '../core/CYLTagListConfiguration';
import { CYLColor, CYLColorKey, CYLControlState, CYLImage, CYLImageIsSymbol, CYLRect, CYLSize, CYLPoint } from '../core/CYLTypes';

/** The most lines a header title is given to ArkUI (`CYLHeaderTitleMaxLines.unlimited` is too large for a Text). */
const HEADER_TITLE_LINES_CEILING: number = 1000;

/** What a tag (or a fold control, or the title) shows, resolved from the list's state for one render. */
/** Issue #9: how many tags bound during a scroll load their animation per step once it stops, and the step (ms). */
const DEFERRED_LOADS_PER_FRAME: number = 4;
const DEFERRED_LOAD_INTERVAL_MS: number = 32;

class CYLTagRenderItem {
  key: string = '';
  section: number = 0;
  item: number = 0;
  x: number = 0;
  y: number = 0;
  width: number = 0;
  height: number = 0;
  isFoldCell: boolean = false;
  title: string = '';
  fontSize: number = 14;
  fontWeight: FontWeight = FontWeight.Normal;
  textColor: ResourceColor = CYLColor.BLACK;
  backgroundColor: ResourceColor = CYLColor.CLEAR;
  highlightedBackgroundColor?: ResourceColor;
  backgroundImage?: ResourceStr;
  borderColor: ResourceColor = CYLColor.CLEAR;
  borderWidth: number = 0;
  cornerRadius: number = 0;
  /** The inline fold cell: the background style a tag of its list draws (glass or flat). */
  itemBackgroundStyle: CYLAnimatedItemBackgroundStyle = CYLAnimatedItemBackgroundStyle.flat;
  /** The inline fold cell: the appearance's radius as it is (the capsule constant by default), as `CYLTagButton`. */
  appearanceCornerRadius: number = 0;
  /** The inline fold cell: the explicit glass tint (the normal appearance's explicit background), undefined for the frosted default. */
  glassTint?: ResourceColor = undefined;
  /** The inline fold cell: the glass tint while pressed (`CYLTagButton.itemGlassTint`). */
  pressedGlassTint?: ResourceColor = undefined;
  /** The inline fold cell: the background image while pressed (`CYLTagButton.itemBackgroundImage`). */
  pressedBackgroundImage?: ResourceStr = undefined;
  /** The inline fold cell: the shadow under it (`CYLMenuStyle.elevation`). */
  elevation: number = 0;
  /** The inline fold cell: its style, which has the touch ripple. */
  foldStyle?: CYLMenuStyle = undefined;

  /**
   * The dark-glass rule for a colour this item draws (`CYLTagButton.adaptedOnGlassOf`, the tag's own rule):
   * the colour itself outside dark mode; there lifted against the glass this item draws, else against its flat fill,
   * to 4.5:1 (text) or 3:1 (icon). Read when the item draws, so a light / dark switch re-resolves it.
   */
  adaptedOnGlass(color: ResourceColor, kind: string, pressed: boolean): ResourceColor {
    // The flat fill is the one `itemBackground` draws: the pressed highlight where there is one.
    const fill: ResourceColor = pressed ? (this.highlightedBackgroundColor ?? this.backgroundColor) : this.backgroundColor;
    return CYLTagButton.adaptedOnGlassOf(color, kind, this.itemBackgroundStyle,
      pressed ? this.pressedGlassTint : this.glassTint, undefined, fill);
  }

  /** The title colour to draw. */
  resolvedTextColor(pressed: boolean): ResourceColor {
    return this.adaptedOnGlass(this.textColor, CYLAnimatedItemContrastKindText, pressed);
  }

  /** The icon colour to draw (the fold control's own colour stays explicit, and is lifted like any explicit icon colour). */
  resolvedIconColor(pressed: boolean): ResourceColor {
    return this.adaptedOnGlass(this.iconColor, CYLAnimatedItemContrastKindIcon, pressed);
  }
  paddingLeft: number = 0;
  paddingRight: number = 0;
  image?: CYLImage;
  animation?: string;
  iconWidth: number = 0;
  iconHeight: number = 0;
  iconColor: ResourceColor = CYLColor.BLACK;
  iconRotation: number = 0;
  imageTrailing: boolean = false;
  alignLeading: boolean = false;
  spacing: number = 0;
  selected: boolean = false;
  enabled: boolean = true;
  deletable: boolean = false;
  deleteTitle: string = '×';
  deleteColor: ResourceColor = CYLColor.BLACK;
  deleteFontSize: number = 14;
  deleteLeading: boolean = false;
  speed: number = 1;
  accessibilityText: string = '';
  accessibilityHint: string = '';
  /** A tag: the cell it is drawn from (`CYLTagListState.cellForItemAt`). */
  cell?: CYLTagListCell;
  /** Issue #9: the tag draws only its title and maybe a badge (`CYLTagButton.drawsTitleAndBadgeOnly`, not deletable or renamable): the plain cell. */
  plain: boolean = false;
}

/** A section card, header band or header divider, resolved for one render: a filled, optionally rounded rectangle. */
class CYLSectionDecoration {
  key: string = '';
  x: number = 0;
  y: number = 0;
  width: number = 0;
  height: number = 0;
  color: ResourceColor = CYLColor.CLEAR;
  radius: number = 0;
  /** The drawn background: flat, or the core's Liquid Glass tinted with `color`. */
  background: CYLAnimatedItemBackgroundStyle = CYLAnimatedItemBackgroundStyle.flat;
  /** Whether a glass board blurs and brightens what is behind it (`CYLTagListState.samplesGlassBackdrop`). */
  samplesBackdrop: boolean = true;
}

/** A section header or footer, resolved for one render. */
class CYLSectionRender {
  key: string = '';
  section: number = 0;
  y: number = 0;
  height: number = 0;
  showsTitle: boolean = true;
  title: string = '';
  fontSize: number = 14;
  fontWeight: FontWeight = FontWeight.Normal;
  textColor: ResourceColor = CYLColor.GRAY;
  insetLeft: number = 16;
  insetRight: number = 16;
  /** Right to left: the header row is mirrored (its views in reverse order, the title aligned to its right end). */
  rtl: boolean = false;
  /** The most lines of the title. */
  maxLines: number = 1;
  indicatorColor?: string;
  indicatorWidth: number = 3;
  indicatorHeight: number = 16;
  icon?: CYLImage;
  showsFold: boolean = false;
  foldLeading: boolean = false;
  fold: CYLTagRenderItem = new CYLTagRenderItem();
  showsMore: boolean = false;
  moreImage?: ResourceStr;
  moreColor: ResourceColor = CYLColor.GRAY;
  /** The section icon's tint (`CYLMenuStyle.resolvedTintColor`). */
  iconColor: ResourceColor = CYLColor.BLACK;
  moreLabel: string = '';
  /** The clear button (`menuShowsClearButtonForSection`): a square as tall as a line of the title. */
  showsClear: boolean = false;
  clearImage?: ResourceStr;
  clearColor: ResourceColor = CYLColor.GRAY;
  clearLabel: string = '';
  clearSide: number = 0;
  accessory?: WrappedBuilder<[number]>;
  /** The title's width (`CYLTagListSectionFrame.headerTitleWidth`): the width the header height was computed for. */
  titleMaxWidth: number = 0;
  /** The accessory's maximum width (`CYLTagListSectionFrame.headerAccessoryMaxWidth`). */
  accessoryMaxWidth: number = 0;
}

function imageKey(image: CYLImage | undefined): string {
  if (image === undefined) {
    return '-';
  }
  if (typeof image === 'string') {
    return image as string;
  }
  return `r${(image as Resource).id}`;
}

/** The default display's height in vp (a list that has not been laid out yet draws about that much). */
function screenHeight(): number {
  try {
    const screen = display.getDefaultDisplaySync();
    return screen.height / Math.max(1, screen.densityPixels);
  } catch (error) {
    return 800;
  }
}

function pathKey(p: CYLIndexPath): string {
  return `${p.section}-${p.item}`;
}

/** Copies a parsed JSON value into a configuration, reading the cross-platform JSON's older keys. */
function legacyConfiguration(raw: CYLConfiguration): CYLConfiguration {
  const configuration: CYLConfiguration = {};
  Object.keys(raw).forEach((k: string) => configuration[k] = raw[k]);
  // `selected`: the selected items ([{section, item}]).
  if (configuration['selectedItems'] === undefined && configuration['selected'] !== undefined) {
    configuration['selectedItems'] = configuration['selected'];
  }
  // `defaultVisibleRows` alone folds behind the header's "更多" button.
  if (configuration['foldStyle'] === undefined && configuration['foldControl'] === undefined &&
    (CYLConfigurationValue.number(configuration['defaultVisibleRows']) ?? 0) > 0) {
    configuration['foldStyle'] = 'headerButton';
  }
  const style = CYLConfigurationValue.dictionary(configuration['style']);
  if (style !== undefined) {
    const copy: CYLConfiguration = {};
    Object.keys(style).forEach((k: string) => copy[k] = style[k]);
    // `fontSize`: the title size of every state; `spacing`: the space between tags and rows.
    const fontSize = CYLConfigurationValue.number(copy['fontSize']);
    if (fontSize !== undefined) {
      ['normal', 'selected', 'disabled'].forEach((state: string) => {
        const appearance: CYLConfiguration = {};
        const old = CYLConfigurationValue.dictionary(copy[state]);
        if (old !== undefined) {
          Object.keys(old).forEach((k: string) => appearance[k] = old[k]);
        }
        if (appearance['font'] === undefined) {
          appearance['font'] = fontSize;
        }
        copy[state] = appearance;
      });
    }
    const spacing = CYLConfigurationValue.number(copy['spacing']);
    if (spacing !== undefined) {
      if (copy['interitemSpacing'] === undefined) {
        copy['interitemSpacing'] = spacing;
      }
      if (copy['lineSpacing'] === undefined) {
        copy['lineSpacing'] = spacing;
      }
    }
    configuration['style'] = copy;
  }
  return configuration;
}

/**
 * A tag list: sections of tags in left-aligned rows, with single or multiple selection, folding, a title, deletion,
 * long presses and reordering, as iOS `CYLTagListView`. Its state and API are a `CYLTagListState` (`tagList`, made
 * by the view when not given); `configuration` is the JSON of the Flutter and React Native components and of iOS
 * `init(configuration:)`, applied over that state whenever it changes.
 */
@Component
export struct CYLTagListView {
  /** The configuration, as JSON text; a new value is applied over the state. */
  @Prop @Watch('reload') configuration: string = '';
  /** The playback speed of the animated icons; 0 (the default) uses each item's `style.animationSpeed`. */
  @Prop @Watch('applyAnimation') animationSpeed: number = 0;
  /** Repeats the animated icons; false plays them once. */
  @Prop @Watch('applyAnimation') animationLoops: boolean = false;
  /** Plays the animated icons again (`playAll()`). */
  controller?: CYLTagListController;
  /** The layout direction; undefined (the default) follows the system language. */
  layoutDirection?: CYLLayoutDirection;
  /** The list's state and API; made by the view when not given. */
  tagList?: CYLTagListState;
  onTagTap?: (tap: CYLTagTap) => void;
  onSelectionChange?: (selected: CYLIndexPath[]) => void;
  /**
   * The content's height, `bottomOverlayInset` included, when it changes: for a host that sizes the list to its content.
   * The list's own height is that of the room it is given. UNVERIFIED (static, not run on a device).
   */
  onContentHeightChange?: (height: number) => void;
  private contentHeightReporter: CYLContentHeightReporter = new CYLContentHeightReporter();
  @State private items: CYLTagRenderItem[] = [];
  @State private headers: CYLSectionRender[] = [];
  @State private decorations: CYLSectionDecoration[] = [];
  @State private footers: CYLSectionRender[] = [];
  @State private titleItem?: CYLTagRenderItem = undefined;
  @State private contentHeight: number = 0;
  /** `addItemView`'s frame [x, y, width, height] while editing (`CYLTagListState.addItemViewFrame`), else empty. */
  @State private addItemFrame: number[] = [];
  @State private addItemText: string = '';
  @State private backgroundColorValue: ResourceColor = CYLSectionStyleColors.listBackground;
  @State private borderWidthValue: number = 0;
  @State private borderColorValue: string = CYLColor.CLEAR;
  @State private cornerRadiusValue: number = 0;
  @State private scrollEnabled: boolean = true;
  @State private bottomInset: number = 0;
  @State private playToken: number = 0;
  @State private loops: boolean = false;
  @State private pressedKey: string = '';
  /** The inline fold cell's touch ripple, in the section it plays in (-1: none). */
  @State private rippleSection: number = -1;
  @State private rippleScale: number = 0.05;
  @State private rippleOpacity: number = 0;
  @State private ripple?: CYLTagRipple = undefined;
  private rippleToken: number = 0;
  @State private draggedKey: string = '';
  /** The item the long-press callout points at (`CYLTagLongPressHost.showCallout`), '' while none shows, and its text. */
  @State private calloutKey: string = '';
  @State private calloutText: string = '';
  /** The item whose next tap is the release of a long press: it is ignored; the next touch down clears it. */
  private suppressedTapKey: string = '';
  @State private dragX: number = 0;
  @State private dragY: number = 0;
  @State private longPressDuration: number = 500;
  /**
   * Whether the list knows its width. Animated icons are created only then: the first pass (width 0) is laid out again
   * at once, and creating Rive views in it only to dispose them a moment later hit @ohos/rive's dispose crash.
   */
  @State private widthKnown: boolean = false;
  /** Each item's current frame by key (x, y, width, height); see `finishKey`. */
  @State private frames: Map<string, number[]> = new Map<string, number[]>();
  private model: CYLTagListState = new CYLTagListState();
  /** Per item: `playTokenForItem - playToken` last seen (a tap raises it: the icon plays). */
  private seenItemPlays: Map<string, number> = new Map<string, number>();
  private seenPlayToken: number = 0;
  private cellInputs: Map<string, string> = new Map<string, string>();
  /** Issue #9: the user is scrolling the list (between `onScrollStart` and `onScrollStop`). */
  private scrolling: boolean = false;
  /** Issue #9: the cells whose animation waits for the scroll to stop (`CYLTagButton.animationDeferred`). */
  private deferredCells: Set<CYLTagListCell> = new Set<CYLTagListCell>();
  /** The cells whose icons hold their frame until the scroll stops. */
  private pausedCells: Set<CYLTagListCell> = new Set<CYLTagListCell>();
  /** The cells showing a saved frame whose icons start again when the scroll stops. */
  private replayCells: Set<CYLTagListCell> = new Set<CYLTagListCell>();
  /** Issue #9: the timer that loads the deferred animations a few at a time after a scroll stops. */
  private deferredTimer: number = -1;
  private titleInputs: string = '';
  private titleStyleApplied?: CYLMenuStyle;
  private scroller: Scroller = new Scroller();
  /**
   * Issue #9 (many tags): only the views near the visible part exist. The list's scroll offset and height; the window is
   * re-cut (`refresh`) only when the offset crosses half a screen (`windowBase`), not on every scroll frame.
   */
  private scrollOffset: number = 0;
  private visibleHeight: number = 0;
  private windowBase: number = Number.NaN;
  /** The height the window of the last refresh was cut for: a new height re-cuts it also at the same base (offset 0). */
  private windowHeight: number = Number.NaN;
  /** The model's frames of the last refresh: a scroll that only moves the window cuts it again from these. */
  private laidOutSections?: CYLTagListSectionFrame[] = undefined;

  aboutToAppear(): void {
    const hadContext = CYLUIContext.hasContext;
    CYLUIContext.remember(this.getUIContext());
    if (this.tagList !== undefined) {
      this.model = this.tagList;
    }
    if (!hadContext) {
      // A state built before any view appeared (a page's field) was measured without a UI context: measure again.
      this.model.invalidateMeasurements();
    }
    this.model.attach(() => this.refresh(), (offset: number, animated: boolean) => {
      this.scroller.scrollTo({ xOffset: 0, yOffset: offset, animation: animated });
    });
    this.controller?.attach(() => this.model.playAllAnimations());
    this.model.layoutDirection = this.layoutDirection ??
      (i18n.isRTL(i18n.System.getSystemLanguage()) ? CYLLayoutDirection.rtl : CYLLayoutDirection.ltr);
    this.applyAnimation();
    this.reload();
    this.refresh();
  }

  aboutToDisappear(): void {
    // A list that goes away in the middle of a drag or a smear releases its share of the gesture state.
    this.model.clearGestureState();
    this.model.detach();
  }

  private reload(): void {
    if (this.configuration.trim().length === 0) {
      return;
    }
    try {
      const raw = CYLConfigurationValue.dictionary(JSON.parse(this.configuration) as Object);
      if (raw !== undefined) {
        this.model.applyConfiguration(legacyConfiguration(raw));
      }
    } catch (e) {
      // An invalid configuration (JSON or selection) leaves the list as it was.
    }
  }

  private applyAnimation(): void {
    this.model.animationSpeed = this.animationSpeed > 0 ? this.animationSpeed : undefined;
    this.model.animationLoops = this.animationLoops;
  }

  /**
   * Resolves everything the list shows from its state. `windowOnly`: only the scroll offset moved the window, so the
   * frames of the last refresh still hold (laying out 10,000 tags again on each half screen took hundreds of ms).
   */
  private refresh(windowOnly: boolean = false): void {
    const m = this.model;
    this.widthKnown = m.width > 0;
    const style = m.style;
    const titleHeight = m.titleHeight();
    const window = this.renderWindow();
    this.windowBase = window[2];
    this.windowHeight = window[1] - window[0];
    // Issue #9: sections and tags outside the window get no view (frames come from the model, not from views). Nothing
    // before the width is known: at width 0 every tag is a row of its own, which is not a layout to draw (10,000 tags
    // would be 10,000 rows per refresh).
    if (!windowOnly || this.laidOutSections === undefined) {
      this.laidOutSections = this.widthKnown ? m.layoutSections() : [];
    }
    const sections = this.laidOutSections.filter((frame: CYLTagListSectionFrame) =>
      frame.y + titleHeight <= window[1] && frame.y + frame.height + titleHeight >= window[0]);
    const items: CYLTagRenderItem[] = [];
    const headers: CYLSectionRender[] = [];
    const footers: CYLSectionRender[] = [];
    sections.forEach((frame: CYLTagListSectionFrame) => {
      frame.items.forEach((cell: CYLTagListItemFrame) => {
        const y = cell.y + titleHeight;
        if (y > window[1] || y + cell.height < window[0]) {
          return;
        }
        items.push(cell.isFoldCell ? this.foldCell(cell, frame, titleHeight) : this.tagItem(cell, titleHeight));
      });
      if (frame.headerHeight > 0) {
        headers.push(this.header(frame, titleHeight));
      }
      if (frame.footerHeight > 0) {
        footers.push(this.footer(frame, titleHeight));
      }
    });
    m.setShownViews(items.filter((r: CYLTagRenderItem) => r.cell !== undefined)
      .map((r: CYLTagRenderItem): CYLIndexPath => ({ section: r.section, item: r.item })),
      headers.map((h: CYLSectionRender) => h.section), footers.map((f: CYLSectionRender) => f.section));
    if (m.playToken !== this.seenPlayToken) {
      // `playAllAnimations()`: every shown animated icon from progress 0.
      this.seenPlayToken = m.playToken;
      items.forEach((r: CYLTagRenderItem) => {
        if (r.cell !== undefined && r.animation !== undefined) {
          this.playButton(r.cell);
        }
      });
    }
    const frames = new Map<string, number[]>();
    items.forEach((it: CYLTagRenderItem) => frames.set(it.key, [it.x, it.y, it.width, it.height]));
    this.frames = frames;
    this.items = items;
    this.headers = headers;
    this.decorations = this.sectionDecorations(sections, titleHeight);
    this.footers = footers;
    this.titleItem = m.hasTitle ? this.title() : undefined;
    this.contentHeight = m.contentHeight;
    const addFrame = m.addItemViewFrame;
    this.addItemFrame = addFrame !== undefined ? [addFrame.x, addFrame.y, addFrame.width, addFrame.height] : [];
    if (addFrame !== undefined) {
      this.addItemText = m.addItemView.text;
    }
    this.backgroundColorValue = style.resolvedBackgroundColor();
    this.borderWidthValue = m.containerBorderWidth;
    this.borderColorValue = m.containerBorderColor ?? CYLColor.CLEAR;
    this.cornerRadiusValue = m.containerCornerRadius;
    this.scrollEnabled = m.isScrollEnabled;
    this.bottomInset = m.appliedBottomOverlayInset;
    const report = this.contentHeightReporter.next(this.contentHeight + this.bottomInset, this.widthKnown);
    if (report !== undefined) {
      this.onContentHeightChange?.(report);
    }
    this.playToken = m.playToken;
    this.loops = m.animationLoops;
    this.longPressDuration = m.longPressDuration;
    const callout = m.calloutIndexPath;
    this.calloutKey = callout !== undefined ? `${callout.section}-${callout.item}` : '';
    this.calloutText = m.calloutText;
  }

  /** The look of `style` in `state` on a render item. */
  private applyStyle(r: CYLTagRenderItem, style: CYLMenuStyle, state: number,
    fontScale: number = this.model.fontScale): void {
    const appearance = style.appearance(state);
    const font = style.titleFont(state, fontScale);
    r.fontSize = font.size;
    r.fontWeight = font.weight;
    r.textColor = appearance.textColor;
    r.backgroundColor = appearance.backgroundColor;
    r.backgroundImage = appearance.backgroundImage;
    r.highlightedBackgroundColor = style.highlightedBackgroundColor;
    r.borderColor = appearance.borderColor ?? CYLColor.CLEAR;
    r.borderWidth = appearance.borderWidth;
    r.cornerRadius = appearance.cornerRadius;
    r.paddingLeft = appearance.contentInsets.left;
    r.paddingRight = appearance.contentInsets.right;
    r.iconColor = style.iconColor(state);
    r.imageTrailing = style.imagePlacement === CYLTagImagePlacement.trailing;
    r.alignLeading = style.contentAlignment === CYLTagContentAlignment.leading;
    r.spacing = style.imageTitleSpacing;
  }

  private finishKey(r: CYLTagRenderItem, extra: string): void {
    const rive = (r.animation ?? '').split('#')[0].toLowerCase().endsWith('.riv');
    // A Rive item's key leaves out its frame: the first relayouts move every tag, and a key change destroyed and rebuilt
    // the item, disposing its Rive view, which crashes in @ohos/rive (eglDestroySurface on a dead window). Its frame is
    // read from `frames` instead, so a relayout updates it in place.
    r.key = [extra, r.section, r.item, rive ? 'riv' : r.x, rive ? '' : r.y, rive ? '' : r.width, rive ? '' : r.height,
      r.title, r.fontSize, r.fontWeight, CYLColorKey(r.textColor),
      CYLColorKey(r.backgroundColor), CYLColorKey(r.highlightedBackgroundColor), CYLColorKey(r.borderColor),
      r.borderWidth, r.cornerRadius, r.itemBackgroundStyle, r.appearanceCornerRadius,
      r.paddingLeft, r.paddingRight, imageKey(r.image), r.animation ?? '', r.iconWidth, r.iconHeight,
      CYLColorKey(r.iconColor),
      r.iconRotation, r.imageTrailing, r.alignLeading, r.spacing, r.selected, r.enabled, r.deletable, r.deleteTitle,
      CYLColorKey(r.deleteColor), r.deleteLeading,
      // @ohos/rive has no speed: a Rive item keeps its key (and its view) while the speed slider moves.
      (r.animation ?? '').split('#')[0].toLowerCase().endsWith('.riv') ? '' : r.speed,
      r.accessibilityText, r.accessibilityHint].join('|');
  }

  /**
   * The part of the content that gets views: from one screen above the visible part to two below, cut at half-screen
   * steps; [top, bottom, base]. Before the list knows its height, the screen's height. Everything when the list does not
   * scroll itself (a host scrolls it): its own offset says nothing about what is visible then, so that mode keeps one view
   * per tag ("no reuse").
   */
  private renderWindow(): number[] {
    if (!this.model.isScrollEnabled) {
      return [Number.NEGATIVE_INFINITY, Number.POSITIVE_INFINITY, -1];
    }
    const height = this.visibleHeight > 0 ? this.visibleHeight : screenHeight();
    const step = height / 4;
    const base = Math.floor(Math.max(0, this.scrollOffset) / step) * step;
    return [base - height / 2, base + step + 1.5 * height, base];
  }

  /**
   * Re-cuts the window when the offset or the height moved it. The base alone does not say so: at offset 0 it is 0 for
   * every height, so a list that grew (a rotation, a split screen) kept the window of its old height (PR #74 review,
   * item 11).
   */
  private updateWindow(): void {
    const window = this.renderWindow();
    if (window[2] !== this.windowBase || window[1] - window[0] !== this.windowHeight) {
      this.refresh(true);
    }
  }

  private tagItem(cell: CYLTagListItemFrame, titleHeight: number): CYLTagRenderItem {
    const m = this.model;
    const p: CYLIndexPath = { section: cell.section, item: cell.item };
    const style = m.styleForItem(p);
    const selected = m.isSelected(p);
    const enabled = m.isEnabled(p);
    let state = CYLControlState.NORMAL;
    if (!enabled) {
      state |= CYLControlState.DISABLED;
    }
    if (selected) {
      state |= CYLControlState.SELECTED;
    }
    const r = new CYLTagRenderItem();
    r.section = cell.section;
    r.item = cell.item;
    r.x = cell.x;
    r.y = cell.y + titleHeight;
    r.width = cell.width;
    r.height = cell.height;
    this.applyStyle(r, style, state);
    r.title = style.displayedTitle(m.titleForItem(p));
    r.animation = m.animationURLForItem(p);
    const image = selected ? (m.selectedImageForItem(p) ?? m.imageForItem(p)) : m.imageForItem(p);
    r.image = r.animation === undefined ? image : undefined;
    const icon = CYLTagButtonMetrics.iconSize(image, r.animation !== undefined, style);
    r.iconWidth = icon.width;
    r.iconHeight = icon.height;
    r.selected = selected;
    r.enabled = enabled;
    r.deletable = m.isDeletable(p) && enabled;
    r.deleteTitle = style.deleteIndicatorTitle;
    r.deleteColor = style.deleteIndicatorColor ?? r.textColor;
    r.deleteFontSize = style.deleteIndicatorFontFor(state, m.fontScale).size;
    r.deleteLeading = style.deleteIndicatorPlacement === CYLTagDeleteIndicatorPlacement.leading;
    r.speed = m.animationSpeedForItem(p);
    r.accessibilityText = m.titleForItem(p);
    r.accessibilityHint = m.accessibilityHintForItem(p) ?? '';
    r.cell = this.configureCell(p, style, selected, enabled, r.deletable);
    // Issue #9: the button gets its size now, so its title is laid out before the first draw (the tag component's
    // onAreaChange then finds the same size); a title-only tag is drawn by the plain cell.
    r.cell.button.setBounds(r.width, r.height);
    r.plain = r.cell.button.drawsTitleAndBadgeOnly && !r.cell.isDeletable && !r.cell.isRenamable;
    // The cell redraws itself (it is observed): the key only places it (and picks the plain or the full cell).
    r.key = ['t', r.section, r.item, r.x, r.y, r.width, r.height, r.enabled, r.plain ? 'p' : 'f'].join('|');
    return r;
  }

  /** Issue #9: lets `DEFERRED_LOADS_PER_FRAME` deferred tags load their animation, then the next ones a frame later. */
  private loadDeferredAnimations(): void {
    clearTimeout(this.deferredTimer);
    let count = 0;
    for (const cell of this.deferredCells) {
      if (count >= DEFERRED_LOADS_PER_FRAME) {
        break;
      }
      this.deferredCells.delete(cell);
      cell.button.animationDeferred = false;
      // It showed its saved frame's place until now: play it once its animation is being loaded.
      if (this.replayCells.delete(cell)) {
        this.playButton(cell);
      }
      count++;
    }
    if (this.deferredCells.size > 0 && !this.scrolling) {
      this.deferredTimer = setTimeout(() => this.loadDeferredAnimations(), DEFERRED_LOAD_INTERVAL_MS);
    }
  }

  private pauseCell(cell: CYLTagListCell): void {
    cell.button.pauseForScroll();
    this.pausedCells.add(cell);
  }

  /** Plays a tag's animated icon from the start (or once it is loaded). */
  private playButton(cell: CYLTagListCell): void {
    if (cell.button.animationPlayer === undefined) {
      cell.button.pendingPlay = true;
    }
    cell.button.playAnimation();
  }

  /**
   * `collectionView(_:cellForItemAt:)`: the state's cell for the item, configured again only when what it shows
   * changes (data, state, style, a reload), so that changes made to it in between stay drawn.
   */
  private configureCell(p: CYLIndexPath, style: CYLMenuStyle, selected: boolean, enabled: boolean,
    deletable: boolean): CYLTagListCell {
    const m = this.model;
    const cell = m.dequeueCell(p);
    const k = pathKey(p);
    const title = m.titleForItem(p);
    const image = m.imageForItem(p);
    const selectedImage = m.selectedImageForItem(p);
    const animation = m.animationURLForItem(p);
    const resting = m.animationRestingProgressForItem(p);
    const renamable = deletable && m.isRenamable(p);
    const badge = m.badgeValueForItem(p);
    const badgeAttributes = m.badgeAttributesForItem(p);
    const badgeLabel = m.badgeAccessibilityLabelForItem(p);
    const inputs = [m.viewGeneration, title, imageKey(image), imageKey(selectedImage), animation ?? '', selected,
      enabled, deletable, renamable, m.fontScale, resting, badge ?? '\u0000', JSON.stringify(badgeAttributes ?? null),
      badgeLabel ?? ''].join('|');
    const fresh = this.cellInputs.get(k) !== inputs || cell.appliedStyle !== style;
    // Issue #9: a tag bound (or bound to another item) while the user scrolls loads its animation when the scroll
    // stops, as Android's CYLTagScrollPause; tags already playing keep their player.
    // A cell made again for an item gets the frame saved when its last cell was dropped.
    const frameKey = animation === undefined ? '' : `${p.section}\n${title ?? ''}\n${animation}`;
    const saved = cell.frameKey === frameKey ? undefined : m.takeHeldFrame(frameKey);
    // A tag with a saved frame is deferred like any other: loading them all at once stalls the scroll.
    const defer = cell.button.animationPlayer === undefined &&
      CYLTagListState.defersAnimation(animation !== undefined, this.scrolling, m.pausesAnimationsWhileScrolling,
        cell.button.pausesAnimationWhileScrolling, fresh, cell.button.animationDeferred);
    cell.button.animationDeferred = defer;
    if (defer) {
      this.deferredCells.add(cell);
    }
    cell.button.samplesGlassBackdrop = m.samplesGlassBackdrop;
    if (fresh) {
      this.cellInputs.set(k, inputs);
      cell.button.fontScale = m.fontScale;
      cell.button.animationRestingProgress = resting;
      cell.button.contentModeHost = m;
      cell.configure(title, image, selectedImage, animation, style, selected, enabled);
      cell.configureBadge(badge, badgeAttributes, badgeLabel);
      cell.isDeletable = deletable;
      cell.isRenamable = renamable;
      cell.accessibilityHint = m.accessibilityHintForItem(p);
    }
    // After the configuration: a new file, resting frame or selection drops the frame a button holds.
    if (cell.frameKey !== frameKey) {
      cell.frameKey = frameKey;
      cell.button.restoreFrame(saved);
    }
    cell.deleteHandler = () => m.deleteItem(p);
    cell.renamesOnTitleTap = renamable && m.renamesOnTitleTapWhileEditing;
    cell.renameHandler = renamable ? () => m.beginRenaming(p) : undefined;
    cell.button.animationSpeed = m.animationSpeed;
    cell.button.animationLoops = m.animationLoops;
    if (this.scrolling && m.pausesAnimationsWhileScrolling) {
      this.pauseCell(cell);
    }
    // `playsAnimationsOnDisplay`: the icon plays once it is loaded (a tag bound while scrolling waits for the end); a
    // cell bound again in place (a selection change) does not start a looping icon again.
    const displayed = `${m.viewGeneration}|${animation ?? ''}`;
    if (m.startsAnimationOnDisplay(p, cell.startedAnimation === displayed)) {
      cell.startedAnimation = displayed;
      // `play()` starts at 0: a saved frame stays on screen until the scroll stops.
      if (this.scrolling && cell.button.heldProgress !== undefined) {
        this.replayCells.add(cell);
      } else {
        this.playButton(cell);
      }
    }
    const plays = m.playTokenForItem(p) - m.playToken;
    const seen = this.seenItemPlays.get(k);
    this.seenItemPlays.set(k, plays);
    if (seen !== undefined && plays > seen && animation !== undefined) {
      this.playButton(cell);
    }
    return cell;
  }

  /** A fold control drawn as a borderless tag (`CYLTagFoldButton`). */
  private foldItem(control: CYLMenuFoldControl, style: CYLMenuStyle, expanded: boolean, size: CYLSize,
    section: number, fontScale: number): CYLTagRenderItem {
    const r = new CYLTagRenderItem();
    r.section = section;
    // A fold / More control does not grow beyond `CYLFoldControlMaxFontScale` (a control that is not size-capped,
    // `CYLFoldControlMaxUncappedFontScale`): the scale its size was measured at.
    this.applyStyle(r, style, CYLControlState.NORMAL, fontScale);
    r.title = control.titleWhenExpanded(expanded) ?? '';
    r.image = control.showsImage(expanded) ? control.image : undefined;
    r.iconWidth = r.image !== undefined ? style.imageSize.width : 0;
    r.iconHeight = r.image !== undefined ? style.imageSize.height : 0;
    r.iconRotation = expanded && control.rotatesImageWhenExpanded && r.image !== undefined ? 180 : 0;
    r.width = size.width;
    r.height = size.height;
    r.accessibilityText = this.model.foldAccessibilityLabel(section);
    r.accessibilityHint = expanded ? '' : CYLMenuLocalizedString('CYLMenuExpandHint');
    return r;
  }

  private foldCell(cell: CYLTagListItemFrame, frame: CYLTagListSectionFrame, titleHeight: number): CYLTagRenderItem {
    const m = this.model;
    const control = m.displayedFoldControl;
    const style = CYLTagFoldMetrics.inlineStyle(control, m.styleForSection(cell.section));
    const r = this.foldItem(control, style, frame.expanded, new CYLSize(cell.width, cell.height), cell.section,
      CYLTagFoldMetrics.cappedFontScale(m.fontScale));
    r.item = cell.item;
    r.isFoldCell = true;
    // The same background strategy as a tag (CYLTagButton): the list's glass or flat style, only an explicit normal
    // background tints the glass, the tag's radius and border. foldControlColor tints the icon only.
    const normal = style.normalAppearance;
    r.itemBackgroundStyle = CYLTagButton.itemBackgroundStyleOf(style);
    r.backgroundColor = CYLTagButton.itemBackgroundColor(style, normal);
    r.appearanceCornerRadius = normal.cornerRadius;
    r.glassTint = CYLTagButton.itemGlassTint(style, normal, false);
    r.pressedGlassTint = CYLTagButton.itemGlassTint(style, normal, true);
    r.backgroundImage = CYLTagButton.itemBackgroundImage(style, normal, false);
    r.pressedBackgroundImage = CYLTagButton.itemBackgroundImage(style, normal, true);
    r.elevation = Math.max(0, style.elevation);
    r.foldStyle = style;
    // As CYLTagButton: no border (and under glass no unset default border) means width 0.
    r.borderColor = CYLTagButton.itemBorderColor(style, normal);
    r.borderWidth = CYLTagButton.itemBorderWidth(style, normal);
    // Pressed, as a tag: only a style with a highlighted color changes, by the same rule (a cleared one is no glass tint).
    if (style.highlightedBackgroundColor !== undefined) {
      r.highlightedBackgroundColor = CYLTagButton.itemBackgroundColor(style, normal, true);
    }
    r.x = cell.x;
    r.y = cell.y + titleHeight;
    // The key also has what only the fold cell draws from this item: a changed one rebuilds it, as a tag's cell updates.
    this.finishKey(r, `f ${JSON.stringify(r.backgroundImage)} ${r.elevation} ${style.rippleColor} ${style.rippleAlpha} ` +
      `${style.rippleDuration} ${this.model.samplesGlassBackdrop}`);
    return r;
  }

  /** `onBand`: a header whose section has a band (the fold control is drawn on the band color). */
  private sectionFold(frame: CYLTagListSectionFrame, onBand: boolean): CYLTagRenderItem {
    const m = this.model;
    const control = m.displayedFoldControl;
    const style = CYLTagFoldMetrics.style(control, m.style.resolvedFoldControlColor(onBand));
    const r = this.foldItem(control, style, frame.expanded,
      m.headerFoldSize(frame.expanded, m.width, frame.section), frame.section,
      CYLTagFoldMetrics.cappedFontScale(m.fontScale, control));
    this.finishKey(r, 's');
    return r;
  }

  /** The cards, header bands and header dividers of the sections, behind the headers and the tags. */
  private sectionDecorations(sections: CYLTagListSectionFrame[], titleHeight: number): CYLSectionDecoration[] {
    const style = this.model.style;
    const result: CYLSectionDecoration[] = [];
    const add = (kind: string, section: number, rect: CYLRect | undefined, color: ResourceColor,
      radius: number, background: CYLAnimatedItemBackgroundStyle = CYLAnimatedItemBackgroundStyle.flat): void => {
      if (rect === undefined) {
        return;
      }
      const d = new CYLSectionDecoration();
      d.x = rect.x;
      d.y = rect.y + titleHeight;
      d.width = rect.width;
      d.height = rect.height;
      d.color = color;
      d.radius = radius;
      d.background = background;
      d.samplesBackdrop = this.model.samplesGlassBackdrop;
      d.key = [kind, section, d.x, d.y, d.width, d.height, CYLColorKey(color), radius, background, d.samplesBackdrop].join('|');
      result.push(d);
    };
    sections.forEach((frame: CYLTagListSectionFrame) => {
      add('band', frame.section, frame.headerBand, style.headerBackgroundColor ?? CYLColor.CLEAR,
        style.headerCornerRadius);
      const glass = style.resolvedSectionBackgroundStyle() === CYLTagBackgroundStyle.liquidGlass;
      add('card', frame.section, frame.card, style.resolvedSectionBackgroundColor(), style.sectionCornerRadius,
        glass ? CYLAnimatedItemBackgroundStyle.liquidGlass : CYLAnimatedItemBackgroundStyle.flat);
      add('line', frame.section, frame.headerSeparator, style.resolvedHeaderSeparatorColor(), 0);
    });
    return result;
  }

  private header(frame: CYLTagListSectionFrame, titleHeight: number): CYLSectionRender {
    const m = this.model;
    const style = m.style;
    const onBand = frame.headerBand !== undefined;
    const view = this.configureHeader(frame.section, onBand);
    const h = new CYLSectionRender();
    h.section = frame.section;
    h.y = frame.y + titleHeight;
    h.height = frame.headerHeight;
    h.showsTitle = !view.titleLabel.isHidden;
    h.title = view.titleLabel.text ?? '';
    h.fontSize = view.titleLabel.font.size;
    h.fontWeight = view.titleLabel.font.weight;
    h.textColor = view.titleLabel.textColor;
    // A plain header without a band keeps `horizontalInset` (the view's own, which an app may change).
    const styled = style.isInsetGrouped || style.headerBackgroundColor !== undefined;
    h.insetLeft = styled ? frame.headerInsetLeft : view.horizontalInset;
    h.insetRight = styled ? frame.headerInsetRight : view.horizontalInset;
    h.rtl = frame.isRtl;
    h.maxLines = Math.min(style.headerMaxLines, HEADER_TITLE_LINES_CEILING);
    h.indicatorColor = view.indicatorColor;
    h.indicatorWidth = view.indicatorWidth;
    h.indicatorHeight = view.indicatorHeight;
    h.icon = view.iconView.isHidden ? undefined : view.iconView.image;
    h.showsFold = view.showsFoldButton;
    h.foldLeading = view.foldAtLeadingEdge;
    if (h.showsFold) {
      h.fold = this.sectionFold(frame, frame.headerBand !== undefined);
    }
    h.showsMore = view.showsMoreButton;
    h.moreImage = view.moreImage;
    h.moreColor = view.moreColor;
    h.iconColor = view.iconView.tintColor;
    h.moreLabel = view.moreAccessibilityLabel;
    h.accessory = view.accessoryView;
    h.titleMaxWidth = frame.headerTitleWidth;
    h.accessoryMaxWidth = frame.headerAccessoryMaxWidth;
    h.showsClear = m.showsClearButton(h.section);
    if (h.showsClear) {
      h.clearImage = (style.clearButtonImage ?? CYLMenuResources.image('cyl_trash')) as ResourceStr;
      h.clearColor = style.resolvedClearButtonColor(onBand);
      h.clearLabel = m.clearButtonLabel(h.section);
      h.clearSide = Math.min(h.height, Math.ceil(CYLTagButtonMetrics.lineHeight(style.headerFontFor(m.fontScale))));
    }
    h.key = ['h', h.showsClear, h.clearLabel, h.clearSide, CYLColorKey(h.clearColor), h.section, h.y, h.height, h.showsTitle, h.title, h.fontSize, h.fontWeight, CYLColorKey(h.textColor),
      h.insetLeft, h.insetRight, h.rtl, h.maxLines,
      h.indicatorColor ?? '', h.indicatorWidth, h.indicatorHeight, imageKey(h.icon), h.showsFold, h.foldLeading,
      h.fold.key, h.showsMore, CYLColorKey(h.moreColor), CYLColorKey(h.iconColor), h.moreLabel, h.accessory !== undefined,
      h.titleMaxWidth, h.accessoryMaxWidth].join('|');
    return h;
  }

  /**
   * `collectionView(_:viewForSupplementaryElementOfKind:at:)` for a header (`configureHeader`): configured again only
   * when its inputs change, so that changes made to it (then `setNeedsDisplay()`) stay drawn.
   */
  private configureHeader(section: number, onBand: boolean): CYLTagListSupplementaryView {
    const m = this.model;
    const style = m.style;
    const view = m.dequeueSupplementaryView(CYLTagListElementKindSectionHeader, section);
    const title = m.menuDataSource?.menuTitleForSection(section) ?? '';
    const icon = m.menuDataSource?.menuImageForSection?.(section);
    const accessory = m.menuDataSource?.menuAccessoryViewForSection?.(section);
    const inputs = [m.viewGeneration, m.showsSectionHeaders, title, imageKey(icon), m.fontScale,
      m.showsHeaderFoldControl(section), m.foldControl.position, m.showsMoreButton(section),
      m.moreButtonAccessibilityLabel(section), accessory !== undefined, onBand].join('|');
    if (view.configuredInputs === inputs) {
      return view;
    }
    view.configuredInputs = inputs;
    view.section = section;
    view.horizontalInset = style.headerHorizontalInset;
    view.indicatorColor = style.headerIndicatorColor;
    view.indicatorWidth = style.headerIndicatorSize.width;
    view.indicatorHeight = style.headerIndicatorSize.height;
    view.titleLabel.text = title;
    view.titleLabel.font = style.headerFontFor(m.fontScale);
    view.titleLabel.textColor = style.resolvedHeaderTextColor(onBand);
    view.iconView.tintColor = style.resolvedTintColor(onBand);
    view.iconView.image = icon;
    // Section titles hidden: the header only holds the fold control.
    view.titleLabel.isHidden = !m.showsSectionHeaders;
    view.iconView.isHidden = !m.showsSectionHeaders || icon === undefined;
    view.accessoryView = accessory;
    view.showsFoldButton = m.showsHeaderFoldControl(section);
    view.foldAtLeadingEdge = m.foldControl.position === CYLMenuFoldControlPosition.headerLeading;
    view.showsMoreButton = m.showsMoreButton(section);
    view.moreImage = style.moreButtonImage ?? CYLMenuResources.image('cyl_more');
    view.moreColor = style.resolvedMoreButtonColor(onBand);
    view.moreAccessibilityLabel = m.moreButtonAccessibilityLabel(section);
    return view;
  }

  private footer(frame: CYLTagListSectionFrame, titleHeight: number): CYLSectionRender {
    const view = this.model.dequeueSupplementaryView(CYLTagListElementKindSectionFooter, frame.section);
    view.section = frame.section;
    view.showsFoldButton = true;
    const f = new CYLSectionRender();
    f.section = frame.section;
    f.y = frame.y + frame.height - frame.footerHeight + titleHeight;
    f.height = frame.footerHeight;
    f.showsFold = true;
    f.fold = this.sectionFold(frame, false);
    f.key = ['f', f.section, f.y, f.height, f.fold.key].join('|');
    return f;
  }

  private title(): CYLTagRenderItem {
    const m = this.model;
    const frame = m.titleFrame();
    // `titleView`: configured from title, titleImage and titleStyle when they change; drawn by CYLTagButtonComponent.
    const titleView = m.titleView;
    titleView.samplesGlassBackdrop = m.samplesGlassBackdrop;
    const inputs = [m.viewGeneration, m.title ?? '', imageKey(m.titleImage), m.fontScale].join('|');
    if (inputs !== this.titleInputs || this.titleStyleApplied !== m.titleStyle) {
      this.titleInputs = inputs;
      titleView.fontScale = m.fontScale;
      if (this.titleStyleApplied !== m.titleStyle) {
        titleView.style = m.titleStyle;
        this.titleStyleApplied = m.titleStyle;
      }
      titleView.title = m.title;
      titleView.image = m.titleImage;
    }
    const r = new CYLTagRenderItem();
    this.applyStyle(r, m.titleStyle, CYLControlState.NORMAL);
    r.title = m.titleStyle.displayedTitle(m.title);
    r.image = m.titleImage;
    const icon = CYLTagButtonMetrics.iconSize(m.titleImage, false, m.titleStyle);
    r.iconWidth = icon.width;
    r.iconHeight = icon.height;
    r.x = frame.x;
    r.y = frame.y;
    r.width = frame.width;
    r.height = frame.height;
    r.accessibilityText = (m.title ?? '').length > 0 ? (m.title ?? '') : '';
    this.finishKey(r, 'title');
    return r;
  }

  private frameOf(r: CYLTagRenderItem): number[] {
    return this.frames.get(r.key) ?? [r.x, r.y, r.width, r.height];
  }

  private fx(r: CYLTagRenderItem): number {
    return this.frameOf(r)[0];
  }

  private fy(r: CYLTagRenderItem): number {
    return this.frameOf(r)[1];
  }

  private fw(r: CYLTagRenderItem): number {
    return this.frameOf(r)[2];
  }

  private fh(r: CYLTagRenderItem): number {
    return this.frameOf(r)[3];
  }

  private tap(r: CYLTagRenderItem): void {
    const m = this.model;
    hilog.info(0x0000, 'CYLTagList', 'tap %{public}d-%{public}d enabled %{public}s', r.section, r.item,
      `${m.isEnabled({ section: r.section, item: r.item })}`);
    const p: CYLIndexPath = { section: r.section, item: r.item };
    if (r.isFoldCell) {
      m.tapItem(p);
      return;
    }
    const before = m.selectedIndexPaths.map(pathKey).join(',');
    const title = m.menuDataSource?.menuTitleForItem(p) ?? r.accessibilityText;
    m.tapItem(p);
    if (m.allowsTapping) {
      const tap: CYLTagTap = { section: r.section, item: r.item, title: title };
      this.onTagTap?.(tap);
    }
    const after = m.selectedIndexPaths;
    if (after.map(pathKey).join(',') !== before) {
      this.onSelectionChange?.(after);
    }
  }

  /** Where the finger went down in the item a smear started on (its local point). */
  private smearStartX: number = 0;
  private smearStartY: number = 0;

  /** The item under the finger, in the list's content, extends the smear. */
  private smearMove(r: CYLTagRenderItem, event: GestureEvent): void {
    const x = this.fx(r) + this.smearStartX + event.offsetX;
    const y = this.fy(r) - this.model.titleHeight() + this.smearStartY + event.offsetY;
    this.model.smearTo(this.model.indexPathAtPoint(x, y));
  }

  private endDrag(r: CYLTagRenderItem, offsetX: number, offsetY: number, moved: boolean): void {
    const target = this.model.indexPathAtPoint(r.x + r.width / 2 + offsetX,
      r.y - this.model.titleHeight() + r.height / 2 + offsetY);
    this.draggedKey = '';
    this.dragX = 0;
    this.dragY = 0;
    const before = this.model.selectedIndexPaths.map(pathKey).join(',');
    this.model.endLongPress(target, moved);
    const after = this.model.selectedIndexPaths;
    if (after.map(pathKey).join(',') !== before) {
      this.onSelectionChange?.(after);
    }
  }

  @Builder
  icon(r: CYLTagRenderItem) {
    if (r.animation !== undefined && !this.widthKnown) {
      // The icon's place, empty until the width is known (see `widthKnown`).
      Column()
        .width(r.iconWidth > 0 ? r.iconWidth : undefined)
        .height(r.iconHeight > 0 ? r.iconHeight : undefined)
        .accessibilityLevel('no')
    } else if (r.animation !== undefined) {
      // CYLTabBarController's CYLAnimatedItemView, with the view the app registered for the file's type; it is larger
      // than the icon (its padding and 44 vp minimum height), so it is centered in the icon's place and clipped.
      Stack() {
        CYLTagAnimatedIcon({
          animationURL: r.animation,
          image: cylTagAnimationImage(r.image),
          isSelected: r.selected,
          iconWidth: r.iconWidth,
          iconHeight: r.iconHeight,
          onPlayer: (player: CYLAnimationPlayer | undefined) => {
            if (player !== undefined) {
              player.speed = r.speed;
              player.loops = this.loops;
              player.stopAtProgress(r.selected ? 1 : 0);
            }
          }
        })
      }
      .width(r.iconWidth)
      .height(r.iconHeight > 0 ? r.iconHeight : r.iconWidth)
      .clip(true)
      .accessibilityLevel('no-hide-descendants')
    } else if (r.image !== undefined) {
      Image(r.image)
        .width(r.iconWidth > 0 ? r.iconWidth : undefined)
        .height(r.iconHeight > 0 ? r.iconHeight : undefined)
        .fillColor(r.resolvedIconColor(this.pressedKey === r.key))
        .colorFilter(new ColorFilter(CYLMenuResources.templateFilter(r.image,
          r.resolvedIconColor(this.pressedKey === r.key))))
        .objectFit(ImageFit.Contain)
        .rotate({ angle: r.iconRotation })
        .animation({ duration: 250 })
        .accessibilityLevel('no')
    }
  }

  @Builder
  deleteIndicator(r: CYLTagRenderItem) {
    Text(r.deleteTitle)
      .fontSize(r.deleteFontSize)
      .fontColor(r.deleteColor)
      .accessibilityText(CYLMenuLocalizedString('CYLMenuDeleteTag'))
      .id(`CYLTagListDelete-${r.section}-${r.item}`)
      .onClick(() => this.model.deleteItem({ section: r.section, item: r.item }))
  }

  /** The content of a tag: the delete indicator, the icon and the title, in their placements. */
  @Builder
  content(r: CYLTagRenderItem) {
    if (r.deletable && r.deleteLeading) {
      this.deleteIndicator(r)
    }
    if (!r.imageTrailing) {
      this.icon(r)
    }
    if (r.title.length > 0) {
      Text(r.title)
        .fontSize(r.fontSize)
        .fontWeight(r.fontWeight)
        .fontColor(r.resolvedTextColor(this.pressedKey === r.key))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .flexShrink(1)
    }
    if (r.imageTrailing) {
      this.icon(r)
    }
    if (r.deletable && !r.deleteLeading) {
      this.deleteIndicator(r)
    }
  }

  private itemBackground(r: CYLTagRenderItem): ResourceColor {
    return this.pressedKey === r.key && r.highlightedBackgroundColor !== undefined ? r.highlightedBackgroundColor :
    r.backgroundColor;
  }

  /** Plays the inline fold cell's touch ripple from `point`, as `CYLTagListCellComponent` plays a tag's. */
  private playFoldRipple(r: CYLTagRenderItem, point: CYLPoint): void {
    const style = r.foldStyle;
    const ripple = style === undefined ? undefined : CYLTagRipple.of(style, r.width, r.height, point);
    if (ripple === undefined) {
      return;
    }
    // By section: a tap opens or closes it, which changes the fold item's key.
    this.rippleSection = r.section;
    this.ripple = ripple;
    this.rippleScale = 0.05;
    this.rippleOpacity = ripple.alpha;
    const token = ++this.rippleToken;
    this.getUIContext().animateTo({
      duration: ripple.duration * 1000,
      curve: Curve.EaseOut,
      onFinish: () => {
        // A newer touch owns the ripple now.
        if (token === this.rippleToken) {
          this.rippleSection = -1;
        }
      }
    }, () => {
      this.rippleScale = 1;
      this.rippleOpacity = 0;
    });
  }

  /** A fold control in a header or footer. */
  @Builder
  foldButton(r: CYLTagRenderItem) {
    Row({ space: r.spacing }) {
      this.content(r)
    }
    .width(r.width)
    .height(r.height)
    .padding({ left: r.paddingLeft, right: r.paddingRight })
    .justifyContent(FlexAlign.Center)
    // The fold control keeps its width; the title is the one that shrinks.
    .flexShrink(0)
    .id(`CYLTagListFold-${r.section}`)
    .accessibilityGroup(true)
    .accessibilityText(r.accessibilityText)
    .accessibilityDescription(r.accessibilityHint)
    .onClick(() => this.model.toggleSection(r.section))
  }

  /** The inline fold control, the last item of a section. */
  @Builder
  foldCellButton(r: CYLTagRenderItem) {
    // As CYLTagListCellComponent: the tag, then its ripple, clipped at the tag's size.
    Stack({ alignContent: Alignment.TopStart }) {
      Row({ space: r.spacing }) {
        this.content(r)
      }
      .width(r.width)
      .height(r.height)
      .padding({ left: r.paddingLeft, right: r.paddingRight })
      .justifyContent(FlexAlign.Center)
      // Background, radius and border: cylanimateditem's one interface, as a tag (CYLTagButtonComponent).
      .attributeModifier(new CYLTagListGlassModifier(this.model.samplesGlassBackdrop, r.itemBackgroundStyle,
        this.itemBackground(r), r.appearanceCornerRadius, r.borderWidth, r.borderColor))
      .backgroundImage(this.pressedKey === r.key ? r.pressedBackgroundImage : r.backgroundImage)
      .backgroundImageSize(ImageSize.Cover)
      .shadow(CYLTagButton.itemShadow(r.elevation))
      .clip(r.elevation <= 0)
      if (this.rippleSection === r.section && this.ripple !== undefined) {
        Circle()
          .width(2 * this.ripple.radius)
          .height(2 * this.ripple.radius)
          .fill(this.ripple.color)
          .position({ x: this.ripple.x - this.ripple.radius, y: this.ripple.y - this.ripple.radius })
          .scale({ x: this.rippleScale, y: this.rippleScale })
          .opacity(this.rippleOpacity)
          .hitTestBehavior(HitTestMode.Transparent)
          .accessibilityLevel('no')
      }
    }
    .width(r.width)
    .height(r.height)
    .clip(true)
    .position({ x: r.x, y: r.y })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.pressedKey = r.key;
        if (event.touches.length > 0) {
          this.playFoldRipple(r, new CYLPoint(event.touches[0].x, event.touches[0].y));
        }
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressedKey = '';
      }
    })
    .id(`CYLTagListFold-${r.section}`)
    .accessibilityGroup(true)
    .accessibilityText(r.accessibilityText)
    .accessibilityDescription(r.accessibilityHint)
    .onClick(() => this.tap(r))
  }

  /**
   * The list's title. It reads `titleItem` itself: a builder's parameter is passed by value and never updated, and the
   * title is first resolved before the list has a width (its width is then 0), so a title handed over as a parameter
   * stayed 0 wide and was never seen.
   */
  @Builder
  titleView() {
    Stack() {
      CYLTagButtonComponent({ button: this.model.titleView, tagWidth: this.titleItem?.width ?? 0,
        tagHeight: this.titleItem?.height ?? 0, interactive: false })
    }
    .width(this.titleItem?.width ?? 0)
    .height(this.titleItem?.height ?? 0)
    .position({ x: this.titleItem?.x ?? 0, y: this.titleItem?.y ?? 0 })
    .id('CYLTagListTitle')
    .accessibilityGroup(true)
    .accessibilityText(this.titleItem?.accessibilityText ?? '')
  }

  /**
   * The long-press callout: a small bubble with an arrow pointing at the item, above it (below when there is no room). One
   * anchor over that item for the whole list, not a popup bound to every tag (issue #9: binding it on each of the tags
   * shown cost part of every frame that adds tags while scrolling).
   */
  @Builder
  calloutAnchor(r: CYLTagRenderItem) {
    Column()
      .width(this.fw(r))
      .height(this.fh(r))
      .position({ x: this.fx(r), y: this.fy(r) })
      .hitTestBehavior(HitTestMode.Transparent)
      .accessibilityLevel('no')
      .bindPopup(true, {
        message: this.calloutText,
        // Below the item when the bubble above would cover its section header (CYLTagListState.calloutPlacesBelowItem).
        placement: this.model.calloutPlacesBelowItem({ section: r.section, item: r.item }) ? Placement.Bottom : Placement.Top,
        enableArrow: true,
        showInSubWindow: false,
        autoCancel: true,
        messageOptions: { textColor: $r('sys.color.font_primary'), font: { size: 13 } },
        onStateChange: (event: PopupStateChangeParam) => {
          if (!event.isVisible) {
            this.model.dismissCallout();
          }
        }
      })
  }

  /** The shown item the callout points at, if any. */
  private calloutItem(): CYLTagRenderItem[] {
    if (this.calloutKey.length === 0 || this.calloutText.length === 0) {
      return [];
    }
    const item = this.items.find((r: CYLTagRenderItem) => !r.isFoldCell && `${r.section}-${r.item}` === this.calloutKey);
    return item !== undefined ? [item] : [];
  }

  @Builder
  tagButton(r: CYLTagRenderItem) {
    Stack() {
      if (r.cell !== undefined && r.plain) {
        CYLTagListPlainCellComponent({
          cell: r.cell,
          cellWidth: this.fw(r),
          cellHeight: this.fh(r),
          onCellClick: () => {
            hilog.info(0x0000, 'CYLTagList', 'cell click %{public}d-%{public}d', r.section, r.item);
            this.tap(r);
          }
        })
      } else if (r.cell !== undefined) {
        CYLTagListCellComponent({
          cell: r.cell,
          cellWidth: this.fw(r),
          cellHeight: this.fh(r),
          onCellClick: () => {
            hilog.info(0x0000, 'CYLTagList', 'cell click %{public}d-%{public}d', r.section, r.item);
            this.tap(r);
          }
        })
      }
    }
    .width(this.fw(r))
    .height(this.fh(r))
    .position({ x: this.fx(r), y: this.fy(r) })
    .opacity(r.enabled ? 1 : 0.6)
    .translate({ x: this.draggedKey === r.key ? this.dragX : 0, y: this.draggedKey === r.key ? this.dragY : 0 })
    .zIndex(this.draggedKey === r.key ? 1 : 0)
    .id(`CYLTagListItem-${r.section}-${r.item}`)
    // A physical tap is taken here, once, ahead of the views inside the item (their layout changes with the
    // selection); the cell's own onClick stays for screen readers, which activate without gestures.
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.suppressedTapKey = '';
      }
    })
    .priorityGesture(TapGesture().onAction((event: GestureEvent) => {
      if (this.suppressedTapKey === r.key) {
        this.suppressedTapKey = '';
        return;
      }
      hilog.info(0x0000, 'CYLTagList', 'tap gesture %{public}d-%{public}d', r.section, r.item);
      // The rename indicator, the title while renaming on a title tap, and the delete indicator take their taps
      // first: this gesture runs ahead of the cell's own controls.
      const finger = event.fingerList.length > 0 ? event.fingerList[0] : undefined;
      if (finger !== undefined && r.cell !== undefined && r.cell.performTapAt(finger.localX, finger.localY)) {
        return;
      }
      this.tap(r);
    }))
    // `allowsSmearSelection`: a drag from this tag selects (or deselects) the tags it crosses; off, the pan does not
    // recognize (no direction) and the list scrolls as before.
    .parallelGesture(PanGesture({
      distance: 8,
      direction: this.model.canSmearFrom({ section: r.section, item: r.item }) ? PanDirection.All : PanDirection.None
    })
      .onActionStart((event: GestureEvent) => {
        const finger = event.fingerList.length > 0 ? event.fingerList[0] : undefined;
        this.smearStartX = (finger?.localX ?? 0) - event.offsetX;
        this.smearStartY = (finger?.localY ?? 0) - event.offsetY;
        this.model.beginSmear({ section: r.section, item: r.item });
        this.smearMove(r, event);
      })
      .onActionUpdate((event: GestureEvent) => this.smearMove(r, event))
      .onActionEnd(() => this.model.endSmear())
      .onActionCancel(() => this.model.endSmear()))
    .gesture(GestureGroup(GestureMode.Sequence,
      LongPressGesture({ duration: this.longPressDuration })
        .onAction(() => {
          // The release that ends a recognized long press must not also tap the item (it would select it and dismiss the callout).
          this.suppressedTapKey = r.key;
          if (this.model.beginLongPress({ section: r.section, item: r.item })) {
            this.draggedKey = r.key;
          }
        }),
      PanGesture({ distance: 8 })
        .onActionUpdate((event: GestureEvent) => {
          if (this.draggedKey === r.key) {
            this.dragX = event.offsetX;
            this.dragY = event.offsetY;
          }
        })
        .onActionEnd((event: GestureEvent) => {
          if (this.draggedKey === r.key) {
            this.endDrag(r, event.offsetX, event.offsetY, true);
          }
        })
    ).onCancel(() => {
      if (this.draggedKey === r.key) {
        this.endDrag(r, 0, 0, false);
      }
    }))
  }

  /** `CYLTagListAddItemView` while editing: a text field and an Add button below the last section. */
  @Builder
  addItemControl() {
    Row({ space: 12 }) {
      TextInput({ text: this.addItemText, placeholder: this.model.addItemView.placeholder })
        .id(CYLTagListAddItemView.textFieldIdentifier)
        .accessibilityText(this.model.addItemView.placeholder)
        .enterKeyType(EnterKeyType.Done)
        .borderRadius(8)
        .layoutWeight(1)
        .height('100%')
        .onChange((value: string) => {
          this.addItemText = value;
          this.model.addItemView.text = value;
        })
        .onSubmit(() => this.submitAddItem())
      Button(this.model.addItemView.addTitle)
        .id(CYLTagListAddItemView.addButtonIdentifier)
        .type(ButtonType.Normal)
        .borderRadius(8)
        .fontWeight(FontWeight.Medium)
        .height('100%')
        .enabled(this.addItemText.trim().length > 0)
        .onClick(() => this.submitAddItem())
    }
    .width(this.addItemFrame[2])
    .height(this.addItemFrame[3])
    .position({ x: this.addItemFrame[0], y: this.addItemFrame[1] })
  }

  private submitAddItem(): void {
    const announcement = this.model.addItemView.submit();
    this.addItemText = this.model.addItemView.text;
    if (announcement.length > 0) {
      // "Tag added: <name>" for screen readers, as iOS posts it (`CYLMenuTagAdded`).
      try {
        accessibility.sendAccessibilityEvent({
          type: 'announceForAccessibility', bundleName: '', triggerAction: 'common',
          textAnnouncedForAccessibility: announcement
        } as accessibility.EventInfo).catch(() => {
        });
      } catch (error) {
        // No accessibility service: nothing to announce.
      }
    }
  }

  build() {
    Scroll(this.scroller) {
      Stack({ alignContent: Alignment.TopStart }) {
        if (this.titleItem !== undefined) {
          this.titleView()
        }
        ForEach(this.decorations, (d: CYLSectionDecoration) => {
          Column()
            .width(d.width)
            .height(d.height)
            // Flat color, or the core's Liquid Glass (the tags' modifier) with the card's corners.
            .attributeModifier(new CYLTagListGlassModifier(d.samplesBackdrop, d.background, d.color, d.radius))
            .accessibilityLevel('no')
            .position({ x: d.x, y: d.y })
        }, (d: CYLSectionDecoration) => d.key)
        ForEach(this.headers, (h: CYLSectionRender) => {
          Row({ space: HEADER_ITEM_SPACING }) {
            if (h.showsFold && h.foldLeading) {
              this.foldButton(h.fold)
            }
            if (h.showsTitle && h.indicatorColor !== undefined) {
              Column().width(h.indicatorWidth).height(h.indicatorHeight).backgroundColor(h.indicatorColor).flexShrink(0)
            }
            if (h.showsTitle && h.icon !== undefined && CYLImageIsSymbol(h.icon)) {
              // A system symbol (`$r('sys.symbol...')`): `Image.fillColor` draws nothing for it, `SymbolGlyph` takes the tint as its font color.
              SymbolGlyph(h.icon as Resource).fontSize(h.indicatorHeight).fontColor([h.iconColor]).width(h.indicatorHeight)
                .height(h.indicatorHeight).accessibilityLevel('no').flexShrink(0)
            } else if (h.showsTitle && h.icon !== undefined) {
              Image(h.icon).width(h.indicatorHeight).height(h.indicatorHeight).fillColor(h.iconColor).accessibilityLevel('no')
                .flexShrink(0)
            }
            Text(h.showsTitle ? h.title : '')
              .fontSize(h.fontSize)
              .fontWeight(h.fontWeight)
              .fontColor(h.textColor)
              .maxLines(h.maxLines)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .textAlign(TextAlign.Start)
              // The width the header height was computed for (`headerTitleRoom`), explicit: not left to the flex weight.
              .constraintSize({ maxWidth: h.titleMaxWidth })
              .layoutWeight(1)
            if (h.showsClear && h.clearImage !== undefined && CYLImageIsSymbol(h.clearImage)) {
              // A symbol clear button: `SymbolGlyph` in the clear colour, the same size, tap area and identifier as the image below.
              SymbolGlyph(h.clearImage as Resource)
                .fontSize(h.clearSide)
                .fontColor([h.clearColor])
                .width(h.clearSide)
                .height(h.clearSide)
                .flexShrink(0)
                .responseRegion({ x: -Math.max(0, (44 - h.clearSide) / 2), y: -Math.max(0, (44 - h.clearSide) / 2),
                  width: Math.max(44, h.clearSide), height: Math.max(44, h.clearSide) })
                .id(CYLTagListAccessibilityIdentifier.clearButton)
                .accessibilityText(h.clearLabel)
                .onClick(() => this.model.tapClearButton(h.section))
            } else if (h.showsClear && h.clearImage !== undefined) {
              // The section's clear button: its top and bottom the title text's, a 44 vp tap area around it.
              Image(h.clearImage)
                .width(h.clearSide)
                .height(h.clearSide)
                .objectFit(ImageFit.Contain)
                .fillColor(h.clearColor)
                .colorFilter(new ColorFilter(CYLMenuResources.templateFilter(h.clearImage, h.clearColor)))
                .flexShrink(0)
                .responseRegion({ x: -Math.max(0, (44 - h.clearSide) / 2), y: -Math.max(0, (44 - h.clearSide) / 2),
                  width: Math.max(44, h.clearSide), height: Math.max(44, h.clearSide) })
                .id(CYLTagListAccessibilityIdentifier.clearButton)
                .accessibilityText(h.clearLabel)
                .onClick(() => this.model.tapClearButton(h.section))
            }
            if (h.showsMore && h.moreImage !== undefined && CYLImageIsSymbol(h.moreImage)) {
              // A symbol More button: `SymbolGlyph` in the More colour.
              SymbolGlyph(h.moreImage as Resource)
                .fontSize(24)
                .fontColor([h.moreColor])
                .width(24)
                .height(24)
                .flexShrink(0)
                .id(`CYLTagListMore-${h.section}`)
                .accessibilityText(h.moreLabel)
                .onClick(() => this.model.tapMoreButton(h.section))
            } else if (h.showsMore && h.moreImage !== undefined) {
              Image(h.moreImage)
                .width(24)
                .height(24)
                .fillColor(h.moreColor)
                .colorFilter(new ColorFilter(CYLMenuResources.templateFilter(h.moreImage, h.moreColor)))
                .flexShrink(0)
                .id(`CYLTagListMore-${h.section}`)
                .accessibilityText(h.moreLabel)
                .onClick(() => this.model.tapMoreButton(h.section))
            }
            if (h.accessory !== undefined) {
              Row() {
                h.accessory.builder(h.section)
              }
              // At most `CYLHeaderAccessoryMaxFraction` of the inner width, the part the room math reserves for it.
              .constraintSize({ maxWidth: h.accessoryMaxWidth })
              .flexShrink(0)
              .height('100%')
              .alignItems(VerticalAlign.Center)
            }
            if (h.showsFold && !h.foldLeading) {
              this.foldButton(h.fold)
            }
          }
          .width('100%')
          .height(h.height)
          .alignItems(VerticalAlign.Center)
          // The insets are physical (the state mirrored them); the direction reverses the views and aligns the title.
          .direction(h.rtl ? Direction.Rtl : Direction.Ltr)
          .padding({ left: h.insetLeft, right: h.insetRight })
          .position({ x: 0, y: h.y })
        }, (h: CYLSectionRender) => h.key)
        ForEach(this.footers, (f: CYLSectionRender) => {
          Row() {
            this.foldButton(f.fold)
          }
          .width('100%')
          .height(f.height)
          .justifyContent(FlexAlign.Center)
          .position({ x: 0, y: f.y })
        }, (f: CYLSectionRender) => f.key)
        ForEach(this.items, (r: CYLTagRenderItem) => {
          if (r.isFoldCell) {
            this.foldCellButton(r)
          } else {
            this.tagButton(r)
          }
        }, (r: CYLTagRenderItem) => r.key)
        ForEach(this.calloutItem(), (r: CYLTagRenderItem) => {
          this.calloutAnchor(r)
        }, (r: CYLTagRenderItem) => `${r.key}|${this.calloutText}`)
        if (this.addItemFrame.length === 4) {
          this.addItemControl()
        }
      }
      .width('100%')
      .height(this.contentHeight + this.bottomInset) // room to scroll the last row above the host's overlay
    }
    .width('100%')
    .scrollable(this.scrollEnabled ? ScrollDirection.Vertical : ScrollDirection.None)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.None)
    .nestedScroll({ scrollForward: NestedScrollMode.SELF_FIRST, scrollBackward: NestedScrollMode.SELF_FIRST })
    .onScrollStart(() => {
      this.model.dismissCallout();
      this.scrolling = true;
      clearTimeout(this.deferredTimer);
      // The playing icons hold their frame while the list scrolls (iOS: CYLTagButton+ScrollPause).
      if (this.model.pausesAnimationsWhileScrolling) {
        this.items.forEach((r: CYLTagRenderItem) => {
          if (r.cell !== undefined) {
            this.pauseCell(r.cell);
          }
        });
      }
    })
    .onScrollStop(() => {
      // Issue #9: the scroll stopped: the tags bound meanwhile load their animation, a few per frame (creating about
      // 40 players in one frame stalled the emulator for up to 470 ms).
      this.scrolling = false;
      this.pausedCells.forEach((cell: CYLTagListCell) => cell.button.resumeAfterScroll());
      this.pausedCells.clear();
      // A deferred cell plays when `loadDeferredAnimations()` loads it: playing drops its frame, and the loading image
      // would show until then.
      this.replayCells.forEach((cell: CYLTagListCell) => {
        if (!cell.button.animationDeferred) {
          this.playButton(cell);
          this.replayCells.delete(cell);
        }
      });
      this.loadDeferredAnimations();
    })
    .onDidScroll(() => {
      this.scrollOffset = this.scroller.currentOffset().yOffset;
      this.updateWindow();
    })
    .align(Alignment.Top)
    .backgroundColor(this.backgroundColorValue)
    .border({ width: this.borderWidthValue, color: this.borderColorValue, radius: this.cornerRadiusValue })
    // Clipped to its bounds (and its corners): scrolled tags (positioned children) drew over the status bar and the page
    // title. One clip call only: a later `.clip(this.cornerRadiusValue > 0)` here undid an earlier `.clip(true)` (the last
    // call wins), so a list without corners was not clipped (seen on the x100 animations screen, issue #9).
    .clip(true)
    .onAreaChange((oldArea: Area, newArea: Area) => {
      // The height first: a new width refreshes the whole list, and that refresh cuts its window with this height.
      this.visibleHeight = Number(newArea.height);
      this.model.setViewportHeight(Number(newArea.height));
      this.model.setLayoutWidth(Number(newArea.width));
      this.updateWindow();
    })
  }
}
