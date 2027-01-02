import { CYLAnimatedItemLiquidGlassContentInset } from 'cyl-animated-item';
import { CYLMenuGestureState } from '../core/CYLMenuGestureState';
import { CYLTagListCacheItem } from '../core/CYLTagListCache';
import { CYLUIContext } from '../core/CYLUIContext';
import { CYLImageOwnSize } from '../core/CYLImageOwnSize';
import {
  CYLHeaderTitleMaxLines, CYLLayoutDirection, CYLSectionStyleColors, CYLTagBackgroundStyle, CYLTagTitleMaxLines
} from '../core/CYLMenuStyle';
/**
 * The model and controller of a `CYLTagListView`, as iOS `CYLTagListView.swift` without its UIKit views: the data
 * source and delegate, the style, selection, folding, measurement and row layout, the title, the android-tagview tag
 * methods and reordering. It needs no UI to be used or tested; `CYLTagListView` renders it and calls back into it.
 * Lengths are vp.
 */
import { MeasureOptions, MeasureText } from '@kit.ArkUI';
import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { CYLIndexPath } from './CYLTagListModel';
import {
  CYLTagListElementKindSectionFooter, CYLTagListElementKindSectionHeader, CYLTagListSupplementaryView
} from './CYLTagListSupplementaryView';
import { CYLTagButton, CYLTagButtonAnimationDidLoadEvent, CYLTagButtonPart } from '../tagviews/CYLTagButton';
import { CYLTagListCell } from '../tagviews/CYLTagListCell';
import { CYLTagBadgeMetrics } from '../tagviews/CYLTagBadgeMetrics';
import { CYLMenuDataSource, CYLMenuDefaults, CYLMenuDelegate, CYLMenuItemType } from '../core/CYLMenuDataSource';
import { CYLTagLongPressAction, CYLTagLongPressActions, CYLTagLongPressHost } from '../core/CYLTagLongPressAction';
import {
  CYLFoldControlMaxFontScale, CYLFoldControlMaxUncappedFontScale, CYLHeaderAccessoryMaxFraction,
  CYLHeaderFoldAloneMaxFraction, CYLHeaderFoldSharedMaxFraction, CYLMenuFoldControl, CYLMenuFoldControlContent,
  CYLMenuFoldControlPosition
} from '../core/CYLMenuFoldControl';
import { CYLMenuLocalizedString, CYLMenuResources } from '../core/CYLMenuResources';
import {
  CYLHeaderSeparatorStyle, CYLMenuStyle, CYLSectionStyleMetrics, CYLTagContentAlignment, CYLTagImagePlacement,
  CYLTagImagePlacementIsVertical, CYLTagRowAlignment
} from '../core/CYLMenuStyle';
import { CYLTag, CYLTagDataSource } from '../core/CYLTag';
import { CYLTagAppearance } from '../core/CYLTagAppearance';
import { CYLTagColors, CYLTagColorTheme } from '../core/CYLTagColors';
import {
  CYLConfiguration, CYLConfigurationValue, CYLMenuConfiguration, CYLMenuConfigurationError,
  CYLMenuConfigurationErrorCode, CYLTagItemKey, CYLTagListKey, CYLTagSectionKey, cylAddingAnimationOptions
} from '../core/CYLTagListConfiguration';
import { CYLColor, CYLControlState, CYLEdgeInsets, CYLFont, CYLImage, CYLRect, CYLSize } from '../core/CYLTypes';
import {
  CYLTagListCache, CYLTagListCachePolicy, CYLTagListDataOrigin, CYLTagListLoadPolicy, CYLTagListRemoteSource, CYLTagListStore
} from '../core/CYLTagListCache';
import { CYLTagListAddItemView } from './CYLTagListAddItemView';
import { CYLTagAnimationContentMode, CYLTagAnimationContentModeProviding } from '../core/CYLTagAnimationContentMode';

/** How taps select items. */
export enum CYLMenuSelectionMode {
  /** Items behave like buttons: taps are reported, nothing stays selected. */
  none = 0,
  /** At most one selected item per section. */
  single = 1,
  /** Any number of selected items; exclusive items clear the others. */
  multiple = 2
}

/** Where the list's title is: above every section, at the leading edge or centered. */
export enum CYLMenuTitlePosition {
  topLeading = 0,
  topCenter = 1
}

/** The older way of choosing a fold control; `foldControl` gives the position and content separately. */
export enum CYLMenuFoldStyle {
  /** Every row is always visible. */
  none = 0,
  /** A "更多/收起" button at the trailing edge of the section header. */
  headerButton = 1,
  /** A chevron below the section. */
  footerChevron = 2,
  /** Shows only `defaultVisibleRows` rows with no control; the host may still call `setExpanded`. */
  truncate = 3
}

// MARK: - Metrics (CYLTagButton, CYLTagFoldButton, CYLTagCreateCell)

/** The line height of the system font per point of size (as `CYLTagMetrics`). */
const LINE_HEIGHT_RATIO: number = 1.2;
const STATES: number[] = [CYLControlState.NORMAL, CYLControlState.SELECTED, CYLControlState.DISABLED];
/** `UIFont.TextStyle.footnote` and `.headline` point sizes at the default content size. */
const FOOTNOTE_SIZE: number = 13;
const HEADLINE_SIZE: number = 17;
const FOLD_ICON_SIDE: number = 12;
const FOLD_CONTENT_MARGIN: number = 6;
const FOLD_MINIMUM_HEIGHT: number = 28;
const FOLD_MINIMUM_TOUCH_WIDTH: number = 44;
const FOLD_IMAGE_TITLE_SPACING: number = 3;
/** The passes that size the inline fold cell beside a narrowed tag (`foldRoom`). */
const FOLD_NARROW_PASSES: number = 3;
/** The vertical padding of a section header around its title lines, vp. */
const HEADER_VERTICAL_PADDING: number = 12;
/** The padding around the title lines of a header sized to its text (under `insetGrouped`, no divider), vp. */
const HEADER_BOARD_TITLE_PADDING: number = CYLSectionStyleMetrics.headerBoardTitlePadding;
/** The space between that header's bottom and the board's top, vp. */
const HEADER_BOARD_SPACING: number = CYLSectionStyleMetrics.headerBoardSpacing;
/**
 * The space between every two adjacent views of a header row, vp. The room math (`headerTitleRoom`) and `CYLTagListView`'s
 * header Row both use this one constant.
 */
export const HEADER_ITEM_SPACING: number = 8;
/** The gap between a long-press callout's arrow tip and the tag, vp (iOS `gap`). */
export const CALLOUT_GAP: number = 4;
/** The height of a one-line callout bubble with its arrow, vp: a 13 vp line, 8 vp padding twice, an 8 vp arrow. */
export const CALLOUT_ESTIMATED_HEIGHT: number = 40;
/** The least width a header's title has regardless of the other views (`HEADER_TITLE_MIN_WIDTH`: one em, at least this), vp. */
const HEADER_TITLE_MIN_WIDTH_FLOOR: number = 1;
/** The side of a header's More button, vp. */
const HEADER_MORE_BUTTON_SIDE: number = 24;
const CREATE_ICON_SIDE: number = 14;
const FOOTER_HEIGHT: number = 28;
const TITLE_VERTICAL_INSET: number = 10;
/** Seconds. */
const LONG_PRESS_DURATION: number = 0.5;
/** `UIColor.separator`, `.secondaryLabel`, `.tertiaryLabel`, `.label` in their light appearance. */
const SEPARATOR: string = CYLColor.argb(73, 60, 60, 67);
const SECONDARY_LABEL: string = CYLColor.argb(153, 60, 60, 67);
const TERTIARY_LABEL: string = CYLColor.argb(76, 60, 60, 67);
/**
 * iOS `UIColor.label`: the system's primary font color, black in light mode and white in dark mode (the section header's
 * default too). It was a fixed black: the default list title could not be seen in dark mode.
 */
const LABEL: ResourceColor = CYLSectionStyleColors.systemTint;

/** Measures a line of text in vp. */
export type CYLTextMeasurer = (text: string, font: CYLFont) => number;

/**
 * Issue #9 (many tags): the widths measured so far, by font and text. A tag's width is asked for every control state
 * and in every layout pass, so 10,000 tags were measured about 165,000 times (8 s on the main thread; the system ended
 * the app for blocking it). The key holds the system font size (`fpScale`); cleared when the measurements are
 * invalidated and when it is full.
 */
const measuredWidths: Map<string, number> = new Map<string, number>();
const MEASURED_WIDTHS_LIMIT: number = 50000;
// Wrapped text heights, kept like the widths: measuring a list asks for the same title once per control state.
const measuredHeights: Map<string, number> = new Map<string, number>();

/** Forgets every measured width (`CYLTagListState.invalidateMeasurements`). */
export function CYLClearMeasuredTextWidths(): void {
  measuredWidths.clear();
  measuredHeights.clear();
}

function measureHeightWithArkUI(text: string, font: CYLFont, width: number): number {
  const key = `${CYLUIContext.fpScale()}|${font.size}|${font.weight}|${width}|${text}`;
  const known = measuredHeights.get(key);
  if (known !== undefined) {
    return known;
  }
  const height = CYLUIContext.measureTextSize({ textContent: text, fontSize: font.size, fontWeight: font.weight,
    constraintWidth: width } as MeasureOptions, font.size, font.weight, width).height;
  if (measuredHeights.size >= MEASURED_WIDTHS_LIMIT) {
    measuredHeights.clear();
  }
  measuredHeights.set(key, height);
  return height;
}

function measureWithArkUI(text: string, font: CYLFont): number {
  if (text.length === 0) {
    return 0;
  }
  const key = `${CYLUIContext.fpScale()}|${font.size}|${font.weight}|${text}`;
  const known = measuredWidths.get(key);
  if (known !== undefined) {
    return known;
  }
  let width: number;
  try {
    width = CYLUIContext.measureTextWidth({ textContent: text, fontSize: `${font.size}fp`, fontWeight: font.weight },
      font.size, font.weight);
  } catch (e) {
    // Without a UI context (a unit test): an estimate of half an em per character, not kept.
    return Array.from(text).length * font.size * 0.5;
  }
  if (!CYLUIContext.hasContext) {
    // Measured on the canvas before any UI context: measured again once there is one.
    return width;
  }
  if (measuredWidths.size >= MEASURED_WIDTHS_LIMIT) {
    measuredWidths.clear();
  }
  measuredWidths.set(key, width);
  return width;
}

/** The measurements of a tag (`CYLTagButton`'s static methods). */
/** The cap height of HarmonyOS Sans, as a share of the font size. */
const CAP_HEIGHT_RATIO: number = 0.7;

export class CYLTagButtonMetrics {
  /**
   * The space between the border and the content, left and right, that the style's shape asks for: `CYLAnimatedItemLiquidGlassContentInset` for a
   * Liquid Glass style where the glass is really drawn (the same condition as the capsule), else 0. The effective inset is the larger of this and
   * the appearance's content inset.
   */
  static contentInset(style: CYLMenuStyle): number {
    return style.resolvedBackgroundStyle() === CYLTagBackgroundStyle.liquidGlass ? CYLAnimatedItemLiquidGlassContentInset : 0;
  }

  /** Replaced in tests that run without a UI context. */
  static textMeasurer: CYLTextMeasurer = measureWithArkUI;

  /**
   * Whether a width from `textMeasurer` can be kept by a caller's own cache. The library's measurer answers with an
   * estimate, or a canvas measurement, until a UI context exists; a width kept then stayed after the real measurement
   * became possible (PR #74 review, third round). A measurer set by a test is always final.
   */
  static get measurementsAreFinal(): boolean {
    return CYLTagButtonMetrics.textMeasurer !== measureWithArkUI || CYLUIContext.hasContext;
  }

  static lineHeight(font: CYLFont): number {
    return font.size * LINE_HEIGHT_RATIO;
  }

  /** `width(forTitle:image:style:)`. */
  static widthWithImage(title: string | undefined, image: CYLImage | undefined, style: CYLMenuStyle,
    fontScale: number = 1): number {
    return CYLTagButtonMetrics.width(title, CYLTagButtonMetrics.imageIconSize(image, style), false, style, fontScale);
  }

  /** The width a tag needs in every state, before any limit on the available width. */
  static width(title: string | undefined, iconSize: CYLSize, showsDeleteIndicator: boolean, style: CYLMenuStyle,
    fontScale: number = 1, showsRenameIndicator: boolean = false): number {
    const displayed = style.displayedTitle(title);
    // With the rename indicator, the two editing icons replace the delete indicator.
    const editingIcons = showsDeleteIndicator && showsRenameIndicator;
    const indicatorWidth = (state: number): number => editingIcons ?
      CYLTagButtonMetrics.editingIndicatorsWidth(state, style, fontScale) :
      CYLTagButtonMetrics.deleteIndicatorWidth(state, style, fontScale);
    let width = style.minimumTagSize.width;
    if (style.fillsTagHeight(iconSize)) {
      // The image is as wide as the tag is tall, from the leading edge; the title and the indicator follow it.
      const side = CYLTagButtonMetrics.heightForTitle(title, CYLSize.ZERO, style, fontScale);
      STATES.forEach((state: number) => {
        const font = style.titleFont(state, fontScale);
        const titleWidth = displayed.length === 0 ? 0 :
          Math.ceil(CYLTagButtonMetrics.textMeasurer(displayed, font)) + style.imageTitleSpacing;
        const indicator = showsDeleteIndicator ? style.imageTitleSpacing + indicatorWidth(state) : 0;
        width = Math.max(width, Math.ceil(side + titleWidth + indicator +
          Math.max(style.appearance(state).contentInsets.right, CYLTagButtonMetrics.contentInset(style))));
      });
      return width;
    }
    STATES.forEach((state: number) => {
      const appearance = style.appearance(state);
      const font = style.titleFont(state, fontScale);
      const titleWidth = displayed.length === 0 ? 0 : Math.ceil(CYLTagButtonMetrics.textMeasurer(displayed, font));
      let content = titleWidth + iconSize.width;
      if (CYLTagImagePlacementIsVertical(style.imagePlacement)) {
        // Stacked: the wider of the two.
        content = Math.max(titleWidth, iconSize.width);
      } else if (titleWidth > 0 && iconSize.width > 0) {
        content += style.imageTitleSpacing;
      } else if (titleWidth > 0 && !style.layoutCentered && style.contentAlignment === CYLTagContentAlignment.center) {
        content += style.imageSize.width + style.imageTitleSpacing;
      }
      if (showsDeleteIndicator) {
        content += style.imageTitleSpacing + indicatorWidth(state);
      }
      const sideInset: number = CYLTagButtonMetrics.contentInset(style);
      width = Math.max(width, Math.ceil(content + Math.max(appearance.contentInsets.left, sideInset) +
        Math.max(appearance.contentInsets.right, sideInset)));
    });
    return width;
  }

  /** The icon slot of an image, or of an animated icon when `animated`. */
  static iconSize(image: CYLImage | undefined, animated: boolean, style: CYLMenuStyle): CYLSize {
    if (animated) {
      return style.resolvedAnimationSize;
    }
    return CYLTagButtonMetrics.imageIconSize(image, style);
  }

  private static imageIconSize(image: CYLImage | undefined, style: CYLMenuStyle): CYLSize {
    if (image === undefined) {
      return CYLSize.ZERO;
    }
    const size = style.imageSize;
    if (size.width !== 0 || size.height !== 0) {
      return size;
    }
    // iOS uses the image's own size, which ArkUI knows only once the image has loaded: the icon then sizes itself.
    return CYLSize.ZERO;
  }

  /**
   * `style.itemHeight`, or more when a line of the title font plus the content insets needs it; with the icon above or
   * below the title, also the icon slot and the spacing.
   */
  static height(style: CYLMenuStyle, fontScale: number = 1): number {
    const iconHeight = CYLTagImagePlacementIsVertical(style.imagePlacement) ?
      Math.max(style.imageSize.height, style.resolvedAnimationSize.height) : 0;
    const stacked = iconHeight > 0 ? iconHeight + style.imageTitleSpacing : 0;
    let height = Math.max(style.itemHeight, style.minimumTagSize.height);
    STATES.forEach((state: number) => {
      const insets = style.appearance(state).contentInsets;
      const font = style.titleFont(state, fontScale);
      height = Math.max(height, Math.ceil(CYLTagButtonMetrics.lineHeight(font)) + stacked + insets.top + insets.bottom);
    });
    return height;
  }

  /**
   * `height(forTitle:iconSize:style:traitCollection:)`: the height a tag needs for this title and an icon of `iconSize`
   * in every state: the taller of the two side by side, or both and the spacing when stacked; at least `itemHeight`.
   */
  static heightForTitle(title: string | undefined, iconSize: CYLSize, style: CYLMenuStyle, fontScale: number = 1): number {
    // An image that fills the tag's height takes the height of the rest.
    if (style.fillsTagHeight(iconSize)) {
      iconSize = CYLSize.ZERO;
    }
    const hasTitle = style.displayedTitle(title).length > 0;
    const vertical = CYLTagImagePlacementIsVertical(style.imagePlacement);
    let height = Math.max(style.itemHeight, style.minimumTagSize.height);
    STATES.forEach((state: number) => {
      const insets = style.appearance(state).contentInsets;
      const line = hasTitle ? Math.ceil(CYLTagButtonMetrics.lineHeight(style.titleFont(state, fontScale))) : 0;
      const content = vertical ?
        line + iconSize.height + (hasTitle && iconSize.height > 0 ? style.imageTitleSpacing : 0) :
        Math.max(line, iconSize.height);
      height = Math.max(height, Math.ceil(content + insets.top + insets.bottom));
    });
    return height;
  }

  /**
   * The height of `text` in `font` wrapped to `width` vp. With the window's text metrics, ArkUI measures it; without
   * (host tests), the lines are the single-line width (`textMeasurer`) over `width`, rounded up.
   */
  static wrappedTextHeight: (text: string, font: CYLFont, width: number, maxLines?: number) => number =
    (text: string, font: CYLFont, width: number, maxLines: number = CYLTagTitleMaxLines.unlimited): number => {
      const line = Math.ceil(CYLTagButtonMetrics.lineHeight(font));
      if (CYLUIContext.hasContext) {
        const height = measureHeightWithArkUI(text, font, Math.max(1, width));
        return Math.min(Math.max(line, Math.ceil(height)), Math.max(1, maxLines) * line);
      }
      const lines = Math.max(1, Math.ceil(CYLTagButtonMetrics.textMeasurer(text, font) / Math.max(1, width)));
      return Math.min(lines, Math.max(1, maxLines)) * line;
    };

  /**
   * `height(forTitle:iconSize:width:showsDeleteIndicator:style:traitCollection:)`: the height of a tag `width` wide; with
   * `CYLMenuStyle.titleWraps` the title wrapped to the room it has beside the icon and the delete indicator, otherwise
   * `heightForTitle`.
   */
  static heightForTitleWidth(title: string | undefined, iconSize: CYLSize, width: number, showsDeleteIndicator: boolean,
    style: CYLMenuStyle, fontScale: number = 1, showsRenameIndicator: boolean = false): number {
    const single = CYLTagButtonMetrics.heightForTitle(title, iconSize, style, fontScale);
    const displayed = style.displayedTitle(title);
    if (!style.titleWraps || displayed.length === 0 || CYLTagImagePlacementIsVertical(style.imagePlacement)) {
      return single;
    }
    let height = single;
    STATES.forEach((state: number) => {
      const insets = style.appearance(state).contentInsets;
      const sideInset: number = CYLTagButtonMetrics.contentInset(style);
      const leftInset: number = Math.max(insets.left, sideInset);
      let room = width - leftInset - Math.max(insets.right, sideInset);
      if (style.fillsTagHeight(iconSize)) {
        room -= single - leftInset + style.imageTitleSpacing;
      } else if (iconSize.width > 0) {
        room -= iconSize.width + style.imageTitleSpacing;
      }
      if (showsDeleteIndicator) {
        // With the rename indicator, the two editing icons replace the delete indicator, as in `width`.
        room -= style.imageTitleSpacing + (showsRenameIndicator ?
          CYLTagButtonMetrics.editingIndicatorsWidth(state, style, fontScale) :
          CYLTagButtonMetrics.deleteIndicatorWidth(state, style, fontScale));
      }
      const text = CYLTagButtonMetrics.wrappedTextHeight(displayed, style.titleFont(state, fontScale), room,
        style.titleMaxLines);
      height = Math.max(height, Math.ceil(text + insets.top + insets.bottom));
    });
    return height;
  }

  /** The cap height of `font` (HarmonyOS Sans: 0.7 of the size). */
  static capHeight(font: CYLFont): number {
    return font.size * CAP_HEIGHT_RATIO;
  }

  /** The side of one editing icon (the edit icon or the cross): the title's cap height x 1.25 (iOS 3af1b7cd). */
  static editingIconSide(state: number, style: CYLMenuStyle, fontScale: number = 1): number {
    return Math.ceil(CYLTagButtonMetrics.capHeight(style.titleFont(state, fontScale)) * 1.25);
  }

  /** The width of the two editing icons with the space between and around them. */
  static editingIndicatorsWidth(state: number, style: CYLMenuStyle, fontScale: number = 1): number {
    const m = style.editingIndicatorInsets;
    return Math.max(0, m.left) + 2 * CYLTagButtonMetrics.editingIconSide(state, style, fontScale) +
      Math.max(0, style.editingIndicatorSpacing) + Math.max(0, m.right);
  }

  static deleteIndicatorWidth(state: number, style: CYLMenuStyle, fontScale: number = 1): number {
    if (style.deleteIndicatorWidth > 0) {
      return style.deleteIndicatorWidth;
    }
    const font = style.deleteIndicatorFontFor(state, fontScale);
    if (style.deleteIndicatorImage !== undefined) {
      // A square image as tall as a line of the font, the padding beside it.
      return Math.ceil(CYLTagButtonMetrics.lineHeight(font)) + 2 * style.deleteIndicatorPadding;
    }
    if (style.deleteIndicatorLineWidth > 0) {
      return Math.ceil(CYLTagButtonMetrics.lineHeight(font) * 0.75) + 2 * style.deleteIndicatorPadding;
    }
    return Math.ceil(CYLTagButtonMetrics.textMeasurer(style.deleteIndicatorTitle, font));
  }
}

/** The looks and sizes of the fold controls (`CYLTagFoldButton`). */
export class CYLTagFoldMetrics {
  /**
   * The system font scale a fold / More control is sized and drawn at: at most `CYLFoldControlMaxFontScale`; for a
   * `control` that is not size-capped (`isSizeCapped`: a footer or tail control that is not title-and-icon), at most
   * `CYLFoldControlMaxUncappedFontScale`.
   */
  static cappedFontScale(fontScale: number, control?: CYLMenuFoldControl): number {
    const cap = control === undefined || control.isSizeCapped ? CYLFoldControlMaxFontScale :
    CYLFoldControlMaxUncappedFontScale;
    return Math.min(fontScale, cap);
  }

  /**
   * `font(for:traitCollection:)`: the control's font as drawn at the system font scale `fontScale`: its own font
   * unchanged, else the footnote font scaled, a size-capped control no larger than at `CYLFoldControlMaxFontScale`.
   */
  static font(control: CYLMenuFoldControl, fontScale: number = 1): CYLFont {
    return CYLTagFoldMetrics.style(control).titleFont(CYLControlState.NORMAL,
      CYLTagFoldMetrics.cappedFontScale(fontScale, control));
  }

  /** A borderless tag: no background, the title then the icon, in `color`. */
  static style(control: CYLMenuFoldControl, color?: ResourceColor): CYLMenuStyle {
    const style = new CYLMenuStyle();
    const font = control.font ?? CYLFont.systemFont(FOOTNOTE_SIZE);
    const tint = control.color ?? color ?? SECONDARY_LABEL;
    STATES.forEach((state: number) => {
      const appearance = style.appearance(state);
      appearance.backgroundColor = CYLColor.CLEAR;
      appearance.borderWidth = 0;
      appearance.borderColor = undefined;
      appearance.margin = FOLD_CONTENT_MARGIN;
      appearance.font = font;
      appearance.textColor = tint;
      style.setIconColor(tint, state);
    });
    style.imagePlacement = CYLTagImagePlacement.trailing;
    style.imageSize = new CYLSize(FOLD_ICON_SIDE, FOLD_ICON_SIDE);
    style.imageTitleSpacing = FOLD_IMAGE_TITLE_SPACING;
    style.layoutCentered = true;
    style.adjustsFontForContentSizeCategory = control.font === undefined;
    style.itemHeight = FOLD_MINIMUM_HEIGHT;
    return style;
  }

  /** The inline control: the tags' normal look in every state, the icon after the title. */
  static inlineStyle(control: CYLMenuFoldControl, itemStyle: CYLMenuStyle): CYLMenuStyle {
    const style = itemStyle.copy();
    const normal = itemStyle.normalAppearance;
    const tint = control.color ?? itemStyle.resolvedFoldControlColor();
    [CYLControlState.SELECTED, CYLControlState.DISABLED].forEach((state: number) => {
      const appearance = style.appearance(state);
      // The normal state's UNSET background stays unset: under Liquid Glass only an explicit color tints the glass.
      if (normal.isBackgroundColorSet) {
        appearance.backgroundColor = normal.backgroundColor;
      } else {
        appearance.resetBackgroundColor();
      }
      // The normal border exactly, explicit flags included: an unset border stays unset (none under Liquid Glass).
      appearance.inheritBorder(normal);
      appearance.cornerRadius = normal.cornerRadius;
      appearance.margin = normal.margin;
      appearance.font = normal.font;
      // The normal title color exactly, explicit flag included: the tail cell adapts on dark glass as a plain tag does.
      appearance.inheritTextColor(normal);
    });
    STATES.forEach((state: number) => style.setIconColor(tint, state));
    const font = control.font;
    if (font !== undefined) {
      [style.normalAppearance, style.selectedAppearance, style.disabledAppearance].forEach(
        (appearance: CYLTagAppearance) => appearance.font = font);
    }
    style.imagePlacement = CYLTagImagePlacement.trailing;
    style.imageSize = new CYLSize(FOLD_ICON_SIDE + 4, FOLD_ICON_SIDE + 4);
    style.imageTitleSpacing = FOLD_IMAGE_TITLE_SPACING;
    style.layoutCentered = true;
    // Never the list's leading alignment: the chevron stays in the middle (unverified).
    style.contentAlignment = CYLTagContentAlignment.center;
    return style;
  }

  /**
   * The width of the control's content in that state. A title-and-icon-always control measures both of its states and
   * takes the wider (the longer of "More" and "Less"), so its size does not jump when it toggles.
   */
  private static contentWidth(control: CYLMenuFoldControl, expanded: boolean, style: CYLMenuStyle,
    scale: number): number {
    const states: boolean[] = control.content === CYLMenuFoldControlContent.titleAndIcon ? [false, true] : [expanded];
    let width = 0;
    states.forEach((state: boolean) => {
      const icon = control.showsImage(state) ? control.image : undefined;
      width = Math.max(width, CYLTagButtonMetrics.widthWithImage(control.titleWhenExpanded(state), icon, style, scale));
    });
    return width;
  }

  /** The size the control needs in that state (at least a 44 vp wide touch target). */
  static size(control: CYLMenuFoldControl, expanded: boolean, fontScale: number = 1): CYLSize {
    const scale = CYLTagFoldMetrics.cappedFontScale(fontScale, control);
    const borderless = CYLTagFoldMetrics.style(control);
    const width = CYLTagFoldMetrics.contentWidth(control, expanded, borderless, scale);
    return new CYLSize(Math.max(FOLD_MINIMUM_TOUCH_WIDTH, Math.ceil(width)),
      Math.max(FOLD_MINIMUM_HEIGHT, CYLTagButtonMetrics.height(borderless, scale)));
  }

  /** The inline control's size: the tags' height, as wide as it is high; a titled control at least its content. */
  static inlineSize(control: CYLMenuFoldControl, itemStyle: CYLMenuStyle, expanded: boolean,
    fontScale: number = 1): CYLSize {
    const scale = CYLTagFoldMetrics.cappedFontScale(fontScale);
    const inline = CYLTagFoldMetrics.inlineStyle(control, itemStyle);
    const side = CYLTagButtonMetrics.height(inline, scale);
    const width = CYLTagFoldMetrics.contentWidth(control, expanded, inline, scale);
    const custom = Number.isFinite(control.minimumWidth) ? control.minimumWidth : 0;
    const titled = control.titleWhenExpanded(expanded) !== undefined;
    return new CYLSize(Math.max(side, custom, titled ? Math.ceil(width) : 0), side);
  }
}

/** "+ 新建标签" (`CYLTagCreateCell`). */
export class CYLTagCreateItem {
  static get plusImage(): CYLImage {
    return CYLMenuResources.image('cyl_tag_plus') as Resource;
  }

  /** "新建标签" for an empty name, "新建标签：<name>" otherwise. */
  static title(name?: string): string {
    if (name === undefined || name.length === 0) {
      return CYLMenuLocalizedString('CYLMenuNewTag');
    }
    return CYLMenuLocalizedString('CYLMenuNewTagNamed').replace('%@', name);
  }

  /** The outlined look of the item: the list's background, a hairline border and secondary text. */
  static outlinedStyle(style: CYLMenuStyle): CYLMenuStyle {
    const outlined = style.copy();
    const normal = outlined.normalAppearance;
    // The list's own background, when the app set one; otherwise the tag's built-in (unset: frosted under Liquid Glass).
    if (style.isBackgroundColorSet) {
      normal.backgroundColor = style.backgroundColor;
    } else {
      normal.resetBackgroundColor();
    }
    normal.borderColor = SEPARATOR;
    normal.borderWidth = 1;
    normal.textColor = SECONDARY_LABEL;
    outlined.setIconColor(TERTIARY_LABEL, CYLControlState.NORMAL);
    normal.resetFont();
    outlined.imagePlacement = CYLTagImagePlacement.leading;
    if (outlined.imageSize.width === 0 && outlined.imageSize.height === 0) {
      outlined.imageSize = new CYLSize(CREATE_ICON_SIDE, CREATE_ICON_SIDE);
    }
    return outlined;
  }
}

// MARK: - Layout

/** The measured width of an item that is not displayed (`isEmptyItem`): no real width has this value. */
const CYLHiddenItemWidth: number = Number.NEGATIVE_INFINITY;

/** The displayed rows of a section: each tag's height (aligned per row) and the number of tags per row. */
class CYLDisplayedRows {
  heights: number[];
  rows: number[];

  constructor(heights: number[], rows: number[]) {
    this.heights = heights;
    this.rows = rows;
  }
}

/** The inline fold cell's room beside a section's last row (`foldRoom`): the tag narrowed to leave it room. */
class CYLFoldNarrowedTag {
  /** The narrowed tag's item; -1: no tag is narrowed. */
  item: number = -1;
  /** The narrowed tag's width, and its height measured at that width (before `maxItemHeight`). */
  width: number = 0;
  height: number = 0;
  /** The inline fold cell's width: its round width when it joins the last row, else its base width (a row of its own). */
  foldWidth: number = 0;
  /** True when the inline fold cell joins the last row at `foldWidth` (checked at the final widths); else it is a row of its own. */
  joinsLastRow: boolean = false;
}

/** Where an item (or the inline fold control) is, in the list's content (below the title). */
export class CYLTagListItemFrame {
  section: number = 0;
  item: number = 0;
  x: number = 0;
  y: number = 0;
  width: number = 0;
  height: number = 0;
  /** The inline fold control (`CYLMenuFoldControlPosition.tail`), after the visible items. */
  isFoldCell: boolean = false;
}


/**
 * The characters of `text` as a reader sees them (graphemes): a code point with the marks, variation selectors, skin
 * tones and zero-width-joined parts that follow it (ArkTS has no `Intl.Segmenter` on every target).
 */
export function cylCharacters(text: string): string[] {
  // Code points by hand: `Array.from` splits a string into UTF-16 units on some ArkTS runtimes (an emoji fell apart).
  const points: string[] = [];
  for (let i = 0; i < text.length; i++) {
    const unit = text.charCodeAt(i);
    if (unit >= 0xD800 && unit <= 0xDBFF && i + 1 < text.length) {
      const next = text.charCodeAt(i + 1);
      if (next >= 0xDC00 && next <= 0xDFFF) {
        points.push(text.substring(i, i + 2));
        i++;
        continue;
      }
    }
    points.push(text.charAt(i));
  }
  const result: string[] = [];
  let joinNext = false;
  for (const ch of points) {
    const cp = ch.codePointAt(0) ?? 0;
    const extends_ = (cp >= 0x0300 && cp <= 0x036F) || (cp >= 0xFE00 && cp <= 0xFE0F) || (cp >= 0x1F3FB && cp <= 0x1F3FF) ||
      (cp >= 0xE0020 && cp <= 0xE007F) || cp === 0x20E3;
    if (result.length > 0 && (extends_ || joinNext || cp === 0x200D)) {
      result[result.length - 1] += ch;
      joinNext = cp === 0x200D;
      continue;
    }
    result.push(ch);
    joinNext = false;
  }
  return result;
}

/** The next id of a tag list in `CYLMenuGestureState.shared`. */
let cylNextGestureOwner: number = 1;

/** A section as laid out: its header, items and footer. */
export class CYLTagListSectionFrame {
  section: number = 0;
  /** The section's top, in the list's content (below the title). */
  y: number = 0;
  headerHeight: number = 0;
  footerHeight: number = 0;
  height: number = 0;
  foldable: boolean = false;
  expanded: boolean = false;
  items: CYLTagListItemFrame[] = [];
  /** The section card (`CYLSectionStyle.insetGrouped`), in the list's content (below the title); undefined: none (a plain list, or a section without items). */
  card?: CYLRect = undefined;
  /** The header band (`CYLMenuStyle.headerBackgroundColor`); undefined: none. */
  headerBand?: CYLRect = undefined;
  /** The header divider, at the header's bottom edge inside `headerHeight` (it adds no height); undefined: none. */
  headerSeparator?: CYLRect = undefined;
  /** The distances from the list's leading and trailing edges to the header's title and fold control. */
  headerInsetLeft: number = 0;
  headerInsetRight: number = 0;
  /** True when the list lays out right to left (`CYLTagListState.layoutDirection`). */
  isRtl: boolean = false;
  /**
   * The x (from the list's left edge) of the header title's leading edge: the left inset in ltr, the list width minus
   * the right inset in rtl, where the title is aligned to its right end. Under `insetGrouped` it is the tags' leading edge.
   */
  headerTitleLeadingX: number = 0;
  /**
   * The x of the header fold control's left edge when the section's header shows one, else undefined. The control sits
   * at the trailing side (`headerTrailing`) or the leading side (`headerLeading`); rtl mirrors both.
   */
  headerFoldX?: number = undefined;
  /**
   * The title's maximum width (`CYLTagListState.headerTitleRoom`): the width the header height is computed for and the
   * width the title is drawn at.
   */
  headerTitleWidth: number = 0;
  /** The header accessory's maximum width (`CYLHeaderAccessoryMaxFraction` of the inner width); 0 without an accessory. */
  headerAccessoryMaxWidth: number = 0;
}

function key(section: number, item: number): string {
  return `${section}-${item}`;
}

function makePath(section: number, item: number): CYLIndexPath {
  const p: CYLIndexPath = { section: section, item: item };
  return p;
}

function comparePaths(a: CYLIndexPath, b: CYLIndexPath): number {
  return a.section !== b.section ? a.section - b.section : a.item - b.item;
}

class CYLStyleCacheEntry {
  base: CYLMenuStyle;
  style: CYLMenuStyle;

  constructor(base: CYLMenuStyle, style: CYLMenuStyle) {
    this.base = base;
    this.style = style;
  }
}

// MARK: - Tag list

export class CYLTagListState implements CYLTagLongPressHost, CYLTagAnimationContentModeProviding {
  /**
   * The image fit of this list's animated icons: by default the injected `style.animationContentMode`, else `ImageFit.Contain`
   * (the tab bar has no such API on HarmonyOS yet). A subclass may override it (iOS / Android `tagItemAnimationViewContentMode()`).
   */
  tagItemAnimationViewContentMode(): ImageFit {
    return CYLTagAnimationContentMode.defaultFor(this.style.animationContentMode ?? this.hostContentMode);
  }

  /**
   * The mode a wrapper gives this list (Flutter's `CylTagListView.tagItemAnimationViewContentMode()`), used when the
   * style has none; undefined (the default): aspect fit.
   */
  hostContentMode?: ImageFit;

  /** The sections and items. */
  menuDataSource?: CYLMenuDataSource;
  /** Receives taps, selection changes, folding and size changes. */
  menuDelegate?: CYLMenuDelegate;
  /** When false, a tap never removes the last selected item of a section. */
  allowsEmptySelection: boolean = true;
  /** False ignores taps on tags (tag_clickable); long presses still work. */
  allowsTapping: boolean = true;
  /** The icon of every item without one of its own (setDefaultImageDrawableID). */
  defaultTagImage?: CYLImage;
  /** False makes a tap on a delete indicator only report it; the host removes the item. */
  removesItemsOnDelete: boolean = true;
  /** Every accepted tap on one of `tags`, after the menu delegate. */
  tagClickHandler?: (index: number, tag: CYLTag) => void;
  /** A tap on a tag's delete indicator removed it, after the menu delegate. */
  tagDeleteHandler?: (index: number, tag: CYLTag) => void;
  /** One of `tags` moved (after `menuDidMoveItem`). */
  tagMoveHandler?: (from: number, to: number) => void;
  /** A selected tag started moving, after `menuDidBeginDraggingSelectedItem`. */
  selectedTagDragHandler?: (index: number, tag: CYLTag) => void;
  private fontScaleStorage: number = 1;

  private layoutDirectionStorage: CYLLayoutDirection = CYLLayoutDirection.ltr;

  /**
   * The layout direction: `ltr` by default. `rtl` mirrors the header (title, icon, fold / More control), the section
   * insets, the card, band and divider insets and starts the rows at the trailing edge; `CYLTagListView` sets it from the
   * system language unless the app gave one. Left-to-right frames are never changed by it.
   */
  get layoutDirection(): CYLLayoutDirection {
    return this.layoutDirectionStorage;
  }

  set layoutDirection(value: CYLLayoutDirection) {
    if (value === this.layoutDirectionStorage) {
      return;
    }
    this.layoutDirectionStorage = value;
    this.reloadLayout();
  }

  private get isRtl(): boolean {
    return this.layoutDirectionStorage === CYLLayoutDirection.rtl;
  }

  /** `insets` with leading / trailing as left / right: right to left swaps the two sides. */
  private physical(insets: CYLEdgeInsets): CYLEdgeInsets {
    return this.isRtl ? new CYLEdgeInsets(insets.top, insets.right, insets.bottom, insets.left) : insets;
  }

  /** The row alignment as physical: right to left reads leading as right and trailing as left. */
  private effectiveRowAlignment(): CYLTagRowAlignment {
    const alignment = this.styleStorage.rowAlignment;
    if (!this.isRtl || alignment === CYLTagRowAlignment.center) {
      return alignment;
    }
    return alignment === CYLTagRowAlignment.leading ? CYLTagRowAlignment.trailing : CYLTagRowAlignment.leading;
  }

  private styleStorage: CYLMenuStyle = new CYLMenuStyle();
  private titleStyleStorage: CYLMenuStyle = CYLTagListState.defaultTitleStyle();
  private foldControlStorage: CYLMenuFoldControl = new CYLMenuFoldControl();
  private foldStyleStorage: CYLMenuFoldStyle = CYLMenuFoldStyle.none;
  private selectionModeStorage: CYLMenuSelectionMode = CYLMenuSelectionMode.single;
  private showsSectionHeadersStorage: boolean = true;
  private defaultVisibleRowsStorage: number = 1;
  private titleStorage?: string;
  private titleImageStorage?: CYLImage;
  private titlePositionStorage: CYLMenuTitlePosition = CYLMenuTitlePosition.topLeading;
  private scrollEnabledStorage: boolean = true;
  private maxItemHeightStorage: number = Number.MAX_VALUE;
  private contentHeightStorage: number = 0;
  private bottomOverlayInsetStorage: number = 0;
  private animationSpeedStorage?: number;
  private animationLoopsStorage: boolean = false;
  private playsAnimationsOnDisplayStorage: boolean = false;
  private pausesAnimationsWhileScrollingStorage: boolean = true;
  /** `playAllAnimations()` was called: a tag bound later (scrolled into the window, not loaded before) plays too. */
  private playAllRequestedStorage: boolean = false;
  private containerBorderWidthStorage: number = 0;
  private containerBorderColorStorage?: string;
  private containerCornerRadiusStorage: number = 0;
  private colorThemeStorage: CYLTagColorTheme = CYLTagColorTheme.none;
  private tagLongPressHandlerStorage?: (index: number, tag: CYLTag) => void;
  private longPressActionNameStorage?: string;
  private allowsReorderingStorage: boolean = false;
  private reorderingSensitivityStorage: number = 1;
  private isReorderingStorage: boolean = false;

  private titles: string[][] = [];
  private itemWidths: number[][] = [];
  private itemHeights: number[][] = [];
  /** Each item's own height (before `maxItemHeight` and the row alignment): the displayed rows align these. */
  private ownHeights: number[][] = [];
  private rows: number[][] = [];
  private selection: Map<string, CYLIndexPath> = new Map<string, CYLIndexPath>();
  private expandedSections: Set<number> = new Set<number>();
  private layoutWidth: number = 0;
  private measuredWidth: number = -1;
  private measuredWithoutWidth: boolean = false;
  private viewportHeight: number = 0;
  private tagDataSourceStorage?: CYLTagDataSource;
  private configurationDataSourceStorage?: CYLMenuDataSource;
  private themeStyles: Map<string, CYLStyleCacheEntry> = new Map<string, CYLStyleCacheEntry>();
  private createItemStyle?: CYLStyleCacheEntry;
  /** The styles of `keepsImageSize` items, by base style and size. */
  private readonly ownImageSizeStyles: Map<CYLMenuStyle, Map<string, CYLMenuStyle>> =
    new Map<CYLMenuStyle, Map<string, CYLMenuStyle>>();
  private pressedIndexPath?: CYLIndexPath;
  private longPressActionValue: CYLTagLongPressAction = CYLTagLongPressActions.makeDefault();
  /** The item the callout points at and its text, or undefined while no callout shows (read by the view). */
  calloutIndexPath?: CYLIndexPath;
  calloutText: string = '';
  private changeListener?: () => void;
  private scrollHandler?: (offset: number, animated: boolean) => void;
  private playTokenStorage: number = 0;
  private itemPlayCounts: Map<string, number> = new Map<string, number>();
  private cells: Map<string, CYLTagListCell> = new Map<string, CYLTagListCell>();
  /** The frames (progress) of the tags whose cells were dropped, by item (`CYLTagListCell.frameKey`). */
  private heldFrames: Map<string, number> = new Map<string, number>();
  private headerViews: Map<number, CYLTagListSupplementaryView> = new Map<number, CYLTagListSupplementaryView>();
  private footerViews: Map<number, CYLTagListSupplementaryView> = new Map<number, CYLTagListSupplementaryView>();
  private titleButton: CYLTagButton = new CYLTagButton();
  private shownItems: Set<string> = new Set<string>();
  private shownHeaders: Set<number> = new Set<number>();
  private shownFooters: Set<number> = new Set<number>();
  private viewGenerationStorage: number = 0;

  /**
   * `init(foldControl:)` and `init(foldControl:title:titleImage:titlePosition:)`: a tag list with its fold control
   * (undefined: none), title and title icon.
   */
  constructor(foldControl?: CYLMenuFoldControl, title?: string, titleImage?: CYLImage,
    titlePosition: CYLMenuTitlePosition = CYLMenuTitlePosition.topLeading) {
    if (foldControl !== undefined) {
      this.foldControl = foldControl;
    }
    this.titlePositionStorage = titlePosition;
    this.titleImageStorage = titleImage;
    this.titleStorage = title;
  }

  /** `init(foldPosition:content:)`: a tag list with a fold control at this position showing this content. */
  static withFoldPosition(position: CYLMenuFoldControlPosition, content: CYLMenuFoldControlContent): CYLTagListState {
    return new CYLTagListState(new CYLMenuFoldControl(position, content));
  }

  // MARK: Editing

  private isEditingStorage: boolean = false;
  private showsAddItemViewWhileEditingStorage: boolean = true;
  private addItemViewStorage?: CYLTagListAddItemView;
  private cachePolicyStorage: CYLTagListCachePolicy = CYLTagListCachePolicy.none;
  private cacheNameStorage: string = 'CYLTagListView';
  /** `cache`: the store the list saves to, the built-in store of `cachePolicy` or one of yours; undefined: no cache. */
  cache?: CYLTagListCache = undefined;
  /** `remoteSource`: the server the sections are also kept on, for `loadSectionsWithKeys`; undefined: the cache only. */
  remoteSource?: CYLTagListRemoteSource = undefined;
  /**
   * `loadPolicy`: how `loadSectionsWithKeys` combines the cache and `remoteSource`; `cacheThenNetwork` (the cache at
   * once, then a refresh from the server) by default.
   */
  loadPolicy: CYLTagListLoadPolicy = CYLTagListLoadPolicy.cacheThenNetwork;
  /**
   * `editingFinishHandler`: called when editing ends (`setEditing(false)`) with the edited sections by cache key, after
   * `menuDidFinishEditingWithTitles`: the place to upload them.
   */
  editingFinishHandler?: (titles: Map<string, string[]>) => void = undefined;

  /**
   * `editableSectionTitles()`: the titles of every editable section by cache key (`cacheKeyForSection`), without
   * "+ New tag" items: what the list saves and what `menuDidFinishEditingWithTitles` reports.
   */
  editableSectionTitles(): Map<string, string[]> {
    const result = new Map<string, string[]>();
    const source = this.menuDataSource;
    if (source === undefined) {
      return result;
    }
    for (let section = 0; section < source.numberOfSectionsInMenu(); section++) {
      if (!this.sectionAllowsEditing(section)) {
        continue;
      }
      const titles: string[] = [];
      for (let item = 0; item < source.menuNumberOfItemsInSection(section); item++) {
        const p = makePath(section, item);
        if (this.itemType(p) !== CYLMenuItemType.create) {
          titles.push(source.menuTitleForItem(p));
        }
      }
      result.set(this.cacheKeyForSection(section), titles);
    }
    return result;
  }

  /**
   * `loadSections(withKeys:completion:)`: reads the sections saved under `keys` from the cache and `remoteSource`, in the
   * order of `loadPolicy`, and calls `completion` with the titles by key and where they come from: once or twice
   * (`cacheThenNetwork`: the cache at once, then the server). Downloaded sections are saved to the cache first. Without
   * a remote source it reads the cache only; nothing saved anywhere calls nothing. (ArkTS runs callbacks on the UI
   * thread's event loop, iOS's main queue.)
   */
  loadSectionsWithKeys(keys: string[], completion: (sections: Map<string, string[]>, origin: CYLTagListDataOrigin) => void): void {
    const cached = new Map<string, string[]>();
    keys.forEach((key: string) => {
      const titles = this.cache?.cachedTitles(key);
      if (titles !== undefined) {
        cached.set(key, titles);
      }
    });
    const fetch = (done: (ok: boolean) => void): void => {
      const remote = this.remoteSource;
      if (remote === undefined) {
        done(false);
        return;
      }
      remote.fetchSectionsWithKeys(keys, (sections: Map<string, string[]> | undefined, error: Error | undefined) => {
        if (sections === undefined || error !== undefined) {
          done(false);
          return;
        }
        const downloaded = new Map<string, string[]>();
        sections.forEach((titles: string[], key: string) => {
          if (keys.includes(key)) {
            downloaded.set(key, titles);
            this.cache?.saveTitles(titles, key);
          }
        });
        completion(downloaded, CYLTagListDataOrigin.network);
        done(true);
      });
    };
    const fallBack = (ok: boolean): void => {
      if (!ok && cached.size > 0) {
        completion(cached, CYLTagListDataOrigin.cache);
      }
    };
    if (this.loadPolicy === CYLTagListLoadPolicy.cacheThenNetwork) {
      if (cached.size > 0) {
        completion(cached, CYLTagListDataOrigin.cache);
      }
      fetch(() => {
      });
    } else if (this.loadPolicy === CYLTagListLoadPolicy.cacheFirst) {
      if (cached.size === keys.length) {
        completion(cached, CYLTagListDataOrigin.cache);
      } else {
        fetch(fallBack);
      }
    } else {
      fetch(fallBack);
    }
  }

  /**
   * `isEditing`: whether the list is in editing mode (`setEditing`). While editing, the items of the editable sections
   * (`menuSectionAllowsEditing`, every section by default) show the delete indicator and can be dragged to reorder; a
   * tap no longer selects an item but still calls `menuDidSelectItem`, so the host can open the item; folded sections
   * show every item; and `addItemView` appears below the last section. False by default.
   */
  get isEditing(): boolean {
    return this.isEditingStorage;
  }

  /** `showsAddItemViewWhileEditing`: shows `addItemView` below the last section while editing. True by default. */
  get showsAddItemViewWhileEditing(): boolean {
    return this.showsAddItemViewWhileEditingStorage;
  }

  set showsAddItemViewWhileEditing(value: boolean) {
    this.showsAddItemViewWhileEditingStorage = value;
    this.reloadLayout();
  }

  /**
   * `addItemView`: the "add tag" control shown while editing. A submitted name is reported through
   * `menuDidRequestNewItemWithName` with the index path after the last item of the first editable section.
   */
  get addItemView(): CYLTagListAddItemView {
    if (this.addItemViewStorage === undefined) {
      const view = new CYLTagListAddItemView();
      view.submitHandler = (name: string) => this.requestNewItem(name);
      view.textChangeHandler = () => this.setNeedsDisplay();
      this.addItemViewStorage = view;
    }
    return this.addItemViewStorage;
  }

  /**
   * `cachePolicy`: where the list saves its editable sections after an edit (a drag, a delete or an added tag in
   * editing mode), so the order survives a relaunch: none (the default), a database, the app's preferences or a file.
   * The host restores it when it builds its data (`cachedTitlesInSection`). Setting it makes `cache` the built-in store
   * of the policy and `cacheName`.
   */
  get cachePolicy(): CYLTagListCachePolicy {
    return this.cachePolicyStorage;
  }

  set cachePolicy(value: CYLTagListCachePolicy) {
    this.cachePolicyStorage = value;
    this.cache = CYLTagListStore.cache(value, this.cacheNameStorage);
  }

  /** `cacheName`: separates the caches of different lists ("CYLTagListView" by default); set it before `cachePolicy`. */
  get cacheName(): string {
    return this.cacheNameStorage;
  }

  set cacheName(value: string) {
    this.cacheNameStorage = value;
    this.cache = CYLTagListStore.cache(this.cachePolicyStorage, value);
  }

  /** `cachedTitles(inSection:)`: the titles saved for `section`, in order; undefined when nothing was saved or no cache. */
  cachedTitlesInSection(section: number): string[] | undefined {
    return this.cache?.cachedTitles(this.cacheKeyForSection(section));
  }

  /** `cacheKey(forSection:)`: the data source's `menuCacheKeyForSection`, else the section's index. */
  cacheKeyForSection(section: number): string {
    const source = this.menuDataSource;
    return source?.menuCacheKeyForSection !== undefined ? source.menuCacheKeyForSection(section) : `${section}`;
  }

  /** `saveEditableSectionsToCache()`: saves the current titles of every editable section to `cache` (after each edit). */
  saveEditableSectionsToCache(): void {
    const cache = this.cache;
    const source = this.menuDataSource;
    if (cache === undefined || source === undefined) {
      return;
    }
    const saveItems = cache.saveItems;
    if (saveItems !== undefined) {
      // With identifiers, so a renamed item stays the same item.
      this.editableSectionItems().forEach((items: CYLTagListCacheItem[], key: string) => saveItems(items, key));
      return;
    }
    this.editableSectionTitles().forEach((titles: string[], key: string) => cache.saveTitles(titles, key));
  }

  // MARK: Renaming (iOS 990cf115)

  private renamingIndexPathStorage?: CYLIndexPath;
  private renamesOnTitleTapWhileEditingStorage: boolean = true;

  /** `renamingIndexPath`: the item being renamed in editing mode (its rename indicator was tapped); undefined otherwise. */
  get renamingIndexPath(): CYLIndexPath | undefined {
    return this.renamingIndexPathStorage;
  }

  /**
   * `renamesOnTitleTapWhileEditing`: in editing mode, a tap on a renamable item's title (outside its two icons) renames
   * it too; a tap elsewhere still selects. True by default; it needs the data source's `menuRenameItem`.
   */
  get renamesOnTitleTapWhileEditing(): boolean {
    return this.renamesOnTitleTapWhileEditingStorage;
  }

  set renamesOnTitleTapWhileEditing(value: boolean) {
    this.renamesOnTitleTapWhileEditingStorage = value;
    this.setNeedsDisplay();
  }

  /**
   * `renameRequestHandler`: your own editor for renaming: when set, a rename indicator or title tap calls it with the
   * item and its title instead of filling `addItemView`; finish with `finishRenaming` or `cancelRenaming`.
   */
  renameRequestHandler?: (indexPath: CYLIndexPath, title: string) => void = undefined;

  /** `clearButtonHandler`: called with the section when its header's clear button is tapped (after the delegate). */
  clearButtonHandler?: (section: number) => void = undefined;

  /** The items (identifier and title) of every editable section, by cache key, without "+ New tag" items. */
  editableSectionItems(): Map<string, CYLTagListCacheItem[]> {
    const result = new Map<string, CYLTagListCacheItem[]>();
    const source = this.menuDataSource;
    if (source === undefined) {
      return result;
    }
    for (let section = 0; section < source.numberOfSectionsInMenu(); section++) {
      if (!this.sectionAllowsEditing(section)) {
        continue;
      }
      const items: CYLTagListCacheItem[] = [];
      for (let item = 0; item < source.menuNumberOfItemsInSection(section); item++) {
        const p = makePath(section, item);
        if (this.itemType(p) !== CYLMenuItemType.create) {
          const title = source.menuTitleForItem(p);
          items.push(new CYLTagListCacheItem(source.menuIdentifierForItem?.(p) ?? title, title));
        }
      }
      result.set(this.cacheKeyForSection(section), items);
    }
    return result;
  }

  /** Whether the item can be renamed now: editing, an editable section, deletable, a data source that renames. */
  isRenamable(indexPath: CYLIndexPath): boolean {
    return this.isEditingStorage && this.sectionAllowsEditing(indexPath.section) &&
      this.itemType(indexPath) !== CYLMenuItemType.create && this.isDeletable(indexPath) &&
      this.menuDataSource?.menuRenameItem !== undefined;
  }

  /**
   * `beginRenaming(at:)`: starts renaming (the rename indicator does this): `addItemView` shows the title, its submit
   * renames the item through the data source's `menuRenameItem`; or `renameRequestHandler` gets it.
   */
  beginRenaming(indexPath: CYLIndexPath): void {
    if (!this.isValid(indexPath) || !this.isRenamable(indexPath)) {
      return;
    }
    this.renamingIndexPathStorage = indexPath;
    const title = this.menuDataSource?.menuTitleForItem(indexPath) ?? '';
    const handler = this.renameRequestHandler;
    if (handler !== undefined) {
      handler(indexPath, title);
      return;
    }
    this.addItemView.beginRenaming(title);
    this.invalidateMeasurements();
    // The field is below the last section: bring it into view.
    const frame = this.addItemViewFrame;
    if (frame !== undefined) {
      this.requestScroll(frame.y + frame.height - this.viewportHeight + this.appliedBottomOverlayInset, true);
    }
  }

  /** `cancelRenaming()`: ends renaming without a change. */
  cancelRenaming(): void {
    if (this.renamingIndexPathStorage === undefined) {
      return;
    }
    this.renamingIndexPathStorage = undefined;
    this.addItemView.endRenaming();
    this.invalidateMeasurements();
  }

  /** `submitNewItem(named:)`: adds an item from your own editor, as `addItemView`'s submit does (trimmed). */
  submitNewItem(name: string): void {
    const trimmed = name.trim();
    if (trimmed.length === 0) {
      return;
    }
    this.cancelRenaming();
    this.requestNewItem(trimmed);
  }

  /**
   * `finishRenaming(to:)`: renames the item being renamed to `title` (trimmed; an empty or unchanged one only ends
   * renaming): the data source renames it, the list reloads, saves its cache and calls `menuDidRenameItem`.
   */
  finishRenaming(title: string): void {
    const indexPath = this.renamingIndexPathStorage;
    if (indexPath === undefined) {
      return;
    }
    this.renamingIndexPathStorage = undefined;
    this.addItemView.endRenaming();
    const name = title.trim();
    const source = this.menuDataSource;
    if (!this.isValid(indexPath) || name.length === 0 || source === undefined || name === source.menuTitleForItem(indexPath)) {
      this.invalidateMeasurements();
      return;
    }
    source.menuRenameItem?.(indexPath, name);
    this.reloadMenuData();
    this.saveEditableSectionsToCache();
    this.menuDelegate?.menuDidRenameItem?.(this, indexPath, name);
  }

  /** Whether the section's header shows the clear button (`menuShowsClearButtonForSection`). */
  showsClearButton(section: number): boolean {
    return this.menuDataSource?.menuShowsClearButtonForSection?.(section) ?? false;
  }

  /** The clear button's accessibility label: "Clear <section title>". */
  clearButtonLabel(section: number): string {
    const title = this.menuDataSource?.menuTitleForSection?.(section) ?? '';
    const clear = CYLMenuLocalizedString('CYLMenuClearSection');
    return title.length > 0 ? `${clear} ${title}` : clear;
  }

  /** A tap on a section header's clear button. */
  tapClearButton(section: number): void {
    this.menuDelegate?.menuDidTapClearButtonInSection?.(this, section);
    this.clearButtonHandler?.(section);
  }

  /**
   * `loadItems(withKeys:completion:)`: `loadSectionsWithKeys` with identifiers: the cache's items and the remote
   * source's (`fetchItemsWithKeys`, else its titles, each its own identifier); downloaded items are saved first.
   */
  loadItemsWithKeys(keys: string[],
    completion: (items: Map<string, CYLTagListCacheItem[]>, origin: CYLTagListDataOrigin) => void): void {
    const cached = new Map<string, CYLTagListCacheItem[]>();
    keys.forEach((key: string) => {
      const cache = this.cache;
      const items = cache?.cachedItems !== undefined ? cache.cachedItems(key) :
        cache?.cachedTitles(key)?.map((title: string) => new CYLTagListCacheItem(title, title));
      if (items !== undefined) {
        cached.set(key, items);
      }
    });
    const fetch = (done: (ok: boolean) => void): void => {
      const remote = this.remoteSource;
      if (remote === undefined) {
        done(false);
        return;
      }
      const received = (items: Map<string, CYLTagListCacheItem[]> | undefined, error: Error | undefined): void => {
        if (items === undefined || error !== undefined) {
          done(false);
          return;
        }
        const downloaded = new Map<string, CYLTagListCacheItem[]>();
        items.forEach((sectionItems: CYLTagListCacheItem[], key: string) => {
          if (!keys.includes(key)) {
            return;
          }
          downloaded.set(key, sectionItems);
          const cache = this.cache;
          if (cache?.saveItems !== undefined) {
            cache.saveItems(sectionItems, key);
          } else {
            cache?.saveTitles(sectionItems.map((item: CYLTagListCacheItem) => item.title), key);
          }
        });
        completion(downloaded, CYLTagListDataOrigin.network);
        done(true);
      };
      if (remote.fetchItemsWithKeys !== undefined) {
        remote.fetchItemsWithKeys(keys, received);
      } else {
        remote.fetchSectionsWithKeys(keys, (sections: Map<string, string[]> | undefined, error: Error | undefined) => {
          let items: Map<string, CYLTagListCacheItem[]> | undefined = undefined;
          if (sections !== undefined) {
            const mapped = new Map<string, CYLTagListCacheItem[]>();
            sections.forEach((titles: string[], key: string) => mapped.set(key,
              titles.map((title: string) => new CYLTagListCacheItem(title, title))));
            items = mapped;
          }
          received(items, error);
        });
      }
    };
    const fallBack = (ok: boolean): void => {
      if (!ok && cached.size > 0) {
        completion(cached, CYLTagListDataOrigin.cache);
      }
    };
    if (this.loadPolicy === CYLTagListLoadPolicy.cacheThenNetwork) {
      if (cached.size > 0) {
        completion(cached, CYLTagListDataOrigin.cache);
      }
      fetch(() => {
      });
    } else if (this.loadPolicy === CYLTagListLoadPolicy.cacheFirst) {
      if (cached.size === keys.length) {
        completion(cached, CYLTagListDataOrigin.cache);
      } else {
        fetch(fallBack);
      }
    } else {
      fetch(fallBack);
    }
  }

  /**
   * `setEditing(_:animated:)`: enters or leaves editing mode; the delete indicators, reordering, the selection rules,
   * folding and `addItemView` change together; then `menuDidChangeEditing` is called. The list itself does not move or
   * open anything. (`animated` is accepted for parity; the view redraws the list either way.)
   */
  setEditing(editing: boolean, animated: boolean = false): void {
    if (editing === this.isEditingStorage) {
      return;
    }
    this.isEditingStorage = editing;
    if (!editing) {
      // The edited sections, for the host to upload (the cache already has them).
      this.renamingIndexPathStorage = undefined;
      this.addItemView.endRenaming();
      const titles = this.editableSectionTitles();
      this.menuDelegate?.menuDidFinishEditingWithTitles?.(this, titles);
      this.menuDelegate?.menuDidFinishEditingWithItems?.(this, this.editableSectionItems());
      this.editingFinishHandler?.(titles);
    }
    this.addItemView.fontScale = this.fontScale;
    this.reloadMenuData();
    this.menuDelegate?.menuDidChangeEditing?.(this, editing);
  }

  /** `sectionAllowsEditing(_:)`: the data source's `menuSectionAllowsEditing`, else true. */
  sectionAllowsEditing(section: number): boolean {
    const source = this.menuDataSource;
    return source?.menuSectionAllowsEditing !== undefined ? source.menuSectionAllowsEditing(section) : true;
  }

  /** Whether `addItemView` is shown (editing, and `showsAddItemViewWhileEditing`). */
  get showsAddItemView(): boolean {
    // Renaming needs the field even when the add control is hidden, unless the host's editor takes it.
    return this.isEditingStorage && (this.showsAddItemViewWhileEditingStorage ||
      (this.renamingIndexPathStorage !== undefined && this.renameRequestHandler === undefined));
  }

  /** The height `addItemView` takes below the sections, vp (with the bottom section inset), or 0. */
  private addItemViewHeight(): number {
    return this.showsAddItemView ? this.addItemView.preferredHeight + this.styleStorage.sectionInsets.bottom : 0;
  }

  /** Where the view draws `addItemView`: right below the sections, inside the scrolling content; undefined when hidden. */
  get addItemViewFrame(): CYLRect | undefined {
    if (!this.showsAddItemView) {
      return undefined;
    }
    const sections = this.layoutSections();
    const last = sections.length > 0 ? sections[sections.length - 1] : undefined;
    const insets = this.physical(this.styleStorage.sectionInsets);
    const top = (last !== undefined ? last.y + last.height : 0) + this.titleHeight();
    return new CYLRect(insets.left, top, Math.max(0, this.layoutWidth - insets.left - insets.right),
      this.addItemView.preferredHeight);
  }

  /** A name submitted in `addItemView`: reported at the end of the first editable section. */
  private requestNewItem(name: string): void {
    if (this.renamingIndexPathStorage !== undefined) {
      // A submit while renaming renames.
      this.finishRenaming(name);
      return;
    }
    let section = 0;
    for (let s = 0; s < this.titles.length; s++) {
      if (this.sectionAllowsEditing(s)) {
        section = s;
        break;
      }
    }
    const item = section < this.titles.length ? this.titles[section].length : 0;
    this.menuDelegate?.menuDidRequestNewItemWithName?.(this, name, makePath(section, item));
    this.saveEditableSectionsToCache();
  }

  // MARK: View plumbing

  /** Called by the view that renders the list: `listener` runs whenever it must render again. */
  attach(listener: () => void, scrollHandler?: (offset: number, animated: boolean) => void): void {
    this.changeListener = listener;
    this.scrollHandler = scrollHandler;
  }

  detach(): void {
    this.changeListener = undefined;
    this.scrollHandler = undefined;
  }

  /** The view's width; a new width lays the tags out again. */
  setLayoutWidth(width: number): void {
    if (width === this.layoutWidth) {
      return;
    }
    this.layoutWidth = width;
    this.reloadLayout();
  }

  get width(): number {
    return this.layoutWidth;
  }

  /** The height of the area the list scrolls in. */
  setViewportHeight(height: number): void {
    this.viewportHeight = height;
  }

  /** Changes each time `playAllAnimations()` is called. */
  get playToken(): number {
    return this.playTokenStorage;
  }

  /** Changes each time the item's animated icon must play from its start (a tap, `playAllAnimations()`). */
  playTokenForItem(indexPath: CYLIndexPath): number {
    return this.playTokenStorage + (this.itemPlayCounts.get(key(indexPath.section, indexPath.item)) ?? 0);
  }

  // MARK: Views (the objects the list view draws from)

  /**
   * `titleView`: the `CYLTagButton` that draws the title (every public API of `CYLTagButton`, e.g. an animated
   * icon with `animationURL`). The list sets its title, icon and style from `title`, `titleImage` and `titleStyle`;
   * other changes to it are drawn at once.
   */
  get titleView(): CYLTagButton {
    return this.titleButton;
  }

  /** `titleLabel`: the title's label (`titleView.titleLabel`), as last laid out. */
  get titleLabel(): CYLTagButtonPart {
    return this.titleButton.titleLabel;
  }

  /**
   * `tagButton(at:)`: the tag view of a shown item (the `CYLTagButton` the list draws), or undefined when the item is
   * not shown. The list configures it when the item's data, state or style changes; changes made in between are
   * drawn at once.
   */
  tagButton(indexPath: CYLIndexPath): CYLTagButton | undefined {
    return this.cellForItemAt(indexPath)?.button;
  }

  /** `collectionView(_:cellForItemAt:)`: the cell of a shown item (`CYLTagListCell`), or undefined. */
  cellForItemAt(indexPath: CYLIndexPath): CYLTagListCell | undefined {
    const k = key(indexPath.section, indexPath.item);
    return this.shownItems.has(k) ? this.cells.get(k) : undefined;
  }

  /**
   * `collectionView(_:viewForSupplementaryElementOfKind:at:)`: the header (`CYLTagListElementKindSectionHeader`) or
   * footer (`CYLTagListElementKindSectionFooter`) of a shown section, or undefined.
   */
  viewForSupplementaryElementOfKind(kind: string, indexPath: CYLIndexPath): CYLTagListSupplementaryView | undefined {
    if (kind === CYLTagListElementKindSectionHeader) {
      return this.shownHeaders.has(indexPath.section) ? this.headerViews.get(indexPath.section) : undefined;
    }
    if (kind === CYLTagListElementKindSectionFooter) {
      return this.shownFooters.has(indexPath.section) ? this.footerViews.get(indexPath.section) : undefined;
    }
    return undefined;
  }

  /**
   * The system font scale the tags are measured at (Dynamic Type). A change measures every tag again (issue #9: the
   * sizes measured at the old scale were kept until the width changed).
   */
  get fontScale(): number {
    return this.fontScaleStorage;
  }

  set fontScale(value: number) {
    if (value === this.fontScaleStorage) {
      return;
    }
    this.fontScaleStorage = value;
    this.invalidateMeasurements();
  }

  /** Changes when the data or the style is reloaded: the views are configured again. */
  get viewGeneration(): number {
    return this.viewGenerationStorage;
  }

  /** For the list view: the cell of an item it draws (made on first use), kept until the item goes away. */
  dequeueCell(indexPath: CYLIndexPath): CYLTagListCell {
    const k = key(indexPath.section, indexPath.item);
    let cell = this.cells.get(k);
    if (cell === undefined) {
      cell = new CYLTagListCell();
      this.rememberActionsForLoadedIcon(cell.button);
      this.cells.set(k, cell);
    }
    return cell;
  }

  /** Keeps the frame of a cell that is about to be dropped, for the cell made for the same item later. */
  private saveHeldFrame(cell: CYLTagListCell | undefined): void {
    if (cell === undefined || cell.frameKey === '') {
      return;
    }
    const frame = cell.button.savedFrame();
    if (frame !== undefined) {
      this.heldFrames.set(cell.frameKey, frame);
    }
  }

  /** The saved frame of an item, which leaves the store: the item's button holds it from now on. */
  takeHeldFrame(frameKey: string): number | undefined {
    const frame = this.heldFrames.get(frameKey);
    this.heldFrames.delete(frameKey);
    return frame;
  }

  /**
   * CYLDeallocBlockExecutor: the tag's icon goes from not loaded to loaded (its lifecycle posts the event), and this block
   * applies the actions the list remembers, as they are then: the loop switch and Play All. An icon that was not loaded when
   * the action was made (a tag outside the window, an animation still loading) so loses nothing. The block holds the list
   * weakly through the registry's owner (the button), and goes with the button.
   */
  private rememberActionsForLoadedIcon(button: CYLTagButton): void {
    button.lifecycle.addCustomCallback<CYLTagButton>(CYLTagButtonAnimationDidLoadEvent, (owner: CYLTagButton) => {
      owner.animationLoops = this.animationLoopsStorage;
      if ((this.playAllRequestedStorage || this.playsAnimationsOnDisplayStorage) && owner.playToken === 0) {
        owner.playAnimation();
      }
    }, { key: 'cyl.tagList.rememberedActions' });
  }

  /** For the list view: the header or footer of a section it draws. */
  dequeueSupplementaryView(kind: string, section: number): CYLTagListSupplementaryView {
    const views = kind === CYLTagListElementKindSectionFooter ? this.footerViews : this.headerViews;
    let view = views.get(section);
    if (view === undefined) {
      view = new CYLTagListSupplementaryView(kind);
      view.section = section;
      view.setDisplayHandler(() => this.setNeedsDisplay());
      views.set(section, view);
    }
    return view;
  }

  /** For the list view: what it draws now (the other cells and views are dropped). */
  /** How many tags have a view now (issue #9: bounded by the visible part when the list scrolls itself). */
  get shownItemCount(): number {
    return this.shownItems.size;
  }

  setShownViews(items: CYLIndexPath[], headers: number[], footers: number[]): void {
    this.shownItems = new Set<string>(items.map((p: CYLIndexPath) => key(p.section, p.item)));
    this.shownHeaders = new Set<number>(headers);
    this.shownFooters = new Set<number>(footers);
    Array.from(this.cells.keys()).forEach((k: string) => {
      if (!this.shownItems.has(k)) {
        this.saveHeldFrame(this.cells.get(k));
        this.cells.delete(k);
      }
    });
    Array.from(this.headerViews.keys()).forEach((section: number) => {
      if (!this.shownHeaders.has(section)) {
        this.headerViews.delete(section);
      }
    });
    Array.from(this.footerViews.keys()).forEach((section: number) => {
      if (!this.shownFooters.has(section)) {
        this.footerViews.delete(section);
      }
    });
  }

  private setNeedsDisplay(): void {
    this.changeListener?.();
  }

  // MARK: Appearance

  /** Appearance. Setting copies the style; set it again after changing it. */
  get style(): CYLMenuStyle {
    return this.styleStorage;
  }

  set style(value: CYLMenuStyle) {
    this.styleStorage = value.copy();
    this.viewGenerationStorage += 1;
    if (this.tagDataSourceStorage !== undefined) {
      this.tagDataSourceStorage.baseStyle = this.styleStorage;
    }
    this.themeStyles.clear();
    this.ownImageSizeStyles.clear();
    this.invalidateMeasurements();
  }

  /** How taps select items; `.single` by default. */
  get selectionMode(): CYLMenuSelectionMode {
    return this.selectionModeStorage;
  }

  set selectionMode(value: CYLMenuSelectionMode) {
    this.selectionModeStorage = value;
    if (value === CYLMenuSelectionMode.none) {
      this.selection.clear();
    } else if (value === CYLMenuSelectionMode.single) {
      const seen = new Set<number>();
      this.selectedIndexPaths.forEach((p: CYLIndexPath) => {
        if (seen.has(p.section)) {
          this.selection.delete(key(p.section, p.item));
        }
        seen.add(p.section);
      });
    }
    this.setNeedsDisplay();
  }

  /**
   * Whether the Liquid Glass the list draws (tags, the inline fold cell, the title, the section boards) blurs and
   * brightens what is behind it. False while the app never set the list's `backgroundColor`: the list then paints its
   * own flat default background, so there is nothing to sample, and the glass is the tint, the sheen and the rim over
   * that background, as Android's glass in a list without a `backdropSource` (its default). True once the app set a
   * background (a clear one over the app's page included): the glass samples, as before.
   */
  get samplesGlassBackdrop(): boolean {
    return this.styleStorage.isBackgroundColorSet;
  }

  /** True by default. When false, sections are laid out back to back without titles. */
  get showsSectionHeaders(): boolean {
    return this.showsSectionHeadersStorage;
  }

  set showsSectionHeaders(value: boolean) {
    this.showsSectionHeadersStorage = value;
    this.reloadLayout();
  }

  /**
   * The fold control of a foldable section. Setting copies it and also sets `foldStyle` (footer: `.footerChevron`,
   * header: `.headerButton`, none: `.none`, or `.truncate` when `foldStyle` was `.truncate`).
   */
  get foldControl(): CYLMenuFoldControl {
    return this.foldControlStorage;
  }

  set foldControl(value: CYLMenuFoldControl) {
    this.foldControlStorage = value.copy();
    switch (this.foldControlStorage.position) {
      case CYLMenuFoldControlPosition.footer:
        this.foldStyleStorage = CYLMenuFoldStyle.footerChevron;
        break;
      case CYLMenuFoldControlPosition.headerTrailing:
      case CYLMenuFoldControlPosition.headerLeading:
        this.foldStyleStorage = CYLMenuFoldStyle.headerButton;
        break;
      case CYLMenuFoldControlPosition.none:
        if (this.foldStyleStorage !== CYLMenuFoldStyle.truncate) {
          this.foldStyleStorage = CYLMenuFoldStyle.none;
        }
        break;
      default:
        this.foldStyleStorage = CYLMenuFoldStyle.none;
        break;
    }
    this.reloadLayout();
  }

  /** `.none` by default. Setting it also sets `foldControl`. */
  get foldStyle(): CYLMenuFoldStyle {
    return this.foldStyleStorage;
  }

  set foldStyle(value: CYLMenuFoldStyle) {
    this.foldStyleStorage = value;
    if (value === CYLMenuFoldStyle.headerButton) {
      this.foldControlStorage = new CYLMenuFoldControl(CYLMenuFoldControlPosition.headerTrailing,
        CYLMenuFoldControlContent.title);
    } else if (value === CYLMenuFoldStyle.footerChevron) {
      this.foldControlStorage = new CYLMenuFoldControl(CYLMenuFoldControlPosition.footer,
        CYLMenuFoldControlContent.icon);
    } else {
      this.foldControlStorage = new CYLMenuFoldControl();
    }
    this.reloadLayout();
  }

  /** Rows shown while a foldable section is collapsed. 0 shows every row. 1 by default. */
  get defaultVisibleRows(): number {
    return this.defaultVisibleRowsStorage;
  }

  set defaultVisibleRows(value: number) {
    this.defaultVisibleRowsStorage = Math.max(0, Math.trunc(value));
    this.reloadLayout();
  }

  // MARK: Title

  /** A title above every section (undefined, the default, for none). */
  get title(): string | undefined {
    return this.titleStorage;
  }

  set title(value: string | undefined) {
    this.titleStorage = value;
    this.titleDidChange();
  }

  /** The title's icon; undefined for none. */
  get titleImage(): CYLImage | undefined {
    return this.titleImageStorage;
  }

  set titleImage(value: CYLImage | undefined) {
    this.titleImageStorage = value;
    this.titleDidChange();
  }

  get titlePosition(): CYLMenuTitlePosition {
    return this.titlePositionStorage;
  }

  set titlePosition(value: CYLMenuTitlePosition) {
    this.titlePositionStorage = value;
    this.setNeedsDisplay();
  }

  /** The title's look; default `defaultTitleStyle()`. Setting copies the style. */
  get titleStyle(): CYLMenuStyle {
    return this.titleStyleStorage;
  }

  set titleStyle(value: CYLMenuStyle) {
    this.titleStyleStorage = value.copy();
    this.titleDidChange();
  }

  /**
   * The default title look: the headline font in the label color (the system's primary font color, which follows light
   * and dark mode), an 18 vp icon in the same color, no background or border.
   */
  static defaultTitleStyle(): CYLMenuStyle {
    const style = new CYLMenuStyle();
    const font = new CYLFont(HEADLINE_SIZE, FontWeight.Bold);
    STATES.forEach((state: number) => {
      const appearance = style.appearance(state);
      appearance.backgroundColor = CYLColor.CLEAR;
      appearance.borderWidth = 0;
      appearance.borderColor = undefined;
      appearance.margin = 0;
      appearance.font = font;
      appearance.textColor = LABEL;
      style.setIconColor(LABEL, state);
    });
    style.imageSize = new CYLSize(18, 18);
    style.imageTitleSpacing = 6;
    style.layoutCentered = true;
    style.adjustsFontForContentSizeCategory = true;
    style.itemHeight = 24;
    return style;
  }

  get hasTitle(): boolean {
    return (this.titleStorage ?? '').length > 0 || this.titleImageStorage !== undefined;
  }

  private titleDidChange(): void {
    this.updateContentHeight();
    this.setNeedsDisplay();
  }

  /** The height of the title's box: a tag of the title style, vp. */
  private titleBoxHeight(): number {
    return Math.ceil(CYLTagButtonMetrics.height(this.titleStyleStorage, this.fontScale));
  }

  /**
   * Whether the list's title is the header of the board right below it: the title has text, the header is sized to its
   * text (`headerIsSizedToText`: insetGrouped with no header divider), the title style does not stack the icon and the
   * text (the text is not centered in the box then) and the first section shows no header of its own (`firstHeader`,
   * its header height, is 0; default: the first section's at the current width). The board then follows the title's
   * text as closely as it follows a section header's (`titleBottomInset`, `headerToBoardOffset`). The one place
   * that decides it (Android `CYLTagListView.titleIsBoardHeader`).
   * See docs/tag-section-style.md "The list title is the header of the board below it".
   */
  private titleIsBoardHeader(firstHeader?: number): boolean {
    if ((this.titleStorage ?? '').length === 0 || !this.headerIsSizedToText() ||
      CYLTagImagePlacementIsVertical(this.titleStyleStorage.imagePlacement)) {
      return false;
    }
    if (firstHeader !== undefined) {
      return firstHeader === 0;
    }
    if (this.titles.length === 0) {
      return false;
    }
    // Without a width nothing can fold (`canFoldSection`): said here, so that no measuring pass runs for the answer.
    return this.headerHeight(0, this.layoutWidth, this.layoutWidth > 0 ? undefined : false) === 0;
  }

  /**
   * The space between the title's box and the list: `TITLE_VERTICAL_INSET`, or, when the title is the header of the
   * first board (`titleIsBoardHeader`), what leaves half of `HEADER_BOARD_TITLE_PADDING` below the title's text, as
   * below a header's text. The text is centered in the box, which is taller than its line, so the value can be
   * negative: the list then starts inside the box's empty lower part.
   */
  private titleBottomInset(): number {
    if (!this.titleIsBoardHeader()) {
      return TITLE_VERTICAL_INSET;
    }
    const line = Math.ceil(CYLTagButtonMetrics.lineHeight(
      this.titleStyleStorage.titleFont(CYLControlState.NORMAL, this.fontScale)));
    return HEADER_BOARD_TITLE_PADDING / 2 - (this.titleBoxHeight() - line) / 2;
  }

  /** The height of the title area (the list starts below it), 0 without a title or an icon. */
  titleHeight(): number {
    if (!this.hasTitle) {
      return 0;
    }
    return TITLE_VERTICAL_INSET + this.titleBoxHeight() + this.titleBottomInset();
  }

  /** The title's frame: as wide as its content (no wider than the list), at the leading edge or centered. */
  titleFrame(): CYLTagListItemFrame {
    const frame = new CYLTagListItemFrame();
    if (!this.hasTitle) {
      return frame;
    }
    const width = this.layoutWidth;
    const inset = this.physical(this.styleStorage.sectionInsets).left;
    const available = Math.max(0, width - 2 * inset);
    frame.width = Math.min(available, Math.ceil(CYLTagButtonMetrics.widthWithImage(this.titleStorage,
      this.titleImageStorage, this.titleStyleStorage, this.fontScale)));
    frame.x = this.titlePositionStorage === CYLMenuTitlePosition.topCenter ? Math.floor((width - frame.width) / 2) :
      (this.isRtl ? width - inset - frame.width : inset);
    frame.y = TITLE_VERTICAL_INSET;
    frame.height = this.titleBoxHeight();
    return frame;
  }

  // MARK: Size

  /**
   * The tallest a tag may be, for every tag of the list; `Number.MAX_VALUE` (the default) sets no limit. Rows are always
   * as tall as their tallest tag and every other tag of the row is stretched to that height; a tag that needs more than
   * this is cut to it. Values below 1 are treated as 1 (iOS `CYLTagListView.maxItemHeight`).
   */
  get maxItemHeight(): number {
    return this.maxItemHeightStorage;
  }

  set maxItemHeight(value: number) {
    if (this.maxItemHeightStorage === value) {
      return;
    }
    this.maxItemHeightStorage = value;
    this.invalidateMeasurements();
  }

  /** False to embed the list in another scroll view and size it with `contentHeight`. True by default. */
  get isScrollEnabled(): boolean {
    return this.scrollEnabledStorage;
  }

  set isScrollEnabled(value: boolean) {
    this.scrollEnabledStorage = value;
    this.setNeedsDisplay();
  }

  /**
   * How much of the list's bottom edge its host covers with something the list does not know about, for example a tab
   * bar drawn over it, in vp from the view's bottom edge, the system's bottom area included. The list still draws and
   * scrolls under it, and its last row can be scrolled above it. Nothing is added while `isScrollEnabled` is false, and
   * `contentHeight` does not include it. 0 by default. iOS and Android: `bottomOverlayInset`.
   */
  get bottomOverlayInset(): number {
    return this.bottomOverlayInsetStorage;
  }

  set bottomOverlayInset(value: number) {
    this.bottomOverlayInsetStorage = value;
    this.setNeedsDisplay();
  }

  /** What the view adds below the content for `bottomOverlayInset`, vp. */
  get appliedBottomOverlayInset(): number {
    return this.scrollEnabledStorage ? Math.max(0, this.bottomOverlayInsetStorage) : 0;
  }

  /** The height the current content needs at the current width (also reported by `menuDidChangeContentHeight`). */
  get contentHeight(): number {
    return this.contentHeightStorage;
  }

  // MARK: Spacing

  /** The space between rows (`style.lineSpacing`). */
  get lineSpacing(): number {
    return this.styleStorage.lineSpacing;
  }

  set lineSpacing(value: number) {
    const copy = this.styleStorage.copy();
    copy.lineSpacing = value;
    this.style = copy;
  }

  /** The space between tags in a row (`style.interitemSpacing`). */
  get interitemSpacing(): number {
    return this.styleStorage.interitemSpacing;
  }

  set interitemSpacing(value: number) {
    const copy = this.styleStorage.copy();
    copy.interitemSpacing = value;
    this.style = copy;
  }

  /** The space inside every tag (`style.tagContentInsets`). */
  get tagContentInsets(): CYLEdgeInsets {
    return this.styleStorage.tagContentInsets;
  }

  set tagContentInsets(value: CYLEdgeInsets) {
    const copy = this.styleStorage.copy();
    copy.tagContentInsets = value;
    this.style = copy;
  }

  get tagContentInsetTop(): number {
    return this.tagContentInsets.top;
  }

  set tagContentInsetTop(value: number) {
    const i = this.tagContentInsets;
    this.tagContentInsets = new CYLEdgeInsets(value, i.left, i.bottom, i.right);
  }

  get tagContentInsetLeft(): number {
    return this.tagContentInsets.left;
  }

  set tagContentInsetLeft(value: number) {
    const i = this.tagContentInsets;
    this.tagContentInsets = new CYLEdgeInsets(i.top, value, i.bottom, i.right);
  }

  get tagContentInsetBottom(): number {
    return this.tagContentInsets.bottom;
  }

  set tagContentInsetBottom(value: number) {
    const i = this.tagContentInsets;
    this.tagContentInsets = new CYLEdgeInsets(i.top, i.left, value, i.right);
  }

  get tagContentInsetRight(): number {
    return this.tagContentInsets.right;
  }

  set tagContentInsetRight(value: number) {
    const i = this.tagContentInsets;
    this.tagContentInsets = new CYLEdgeInsets(i.top, i.left, i.bottom, value);
  }

  // MARK: Animated icons

  /** The playback speed of every animated icon; undefined (the default) uses each item's `style.animationSpeed`. */
  get animationSpeed(): number | undefined {
    return this.animationSpeedStorage;
  }

  set animationSpeed(value: number | undefined) {
    this.animationSpeedStorage = value;
    this.setNeedsDisplay();
  }

  /** True repeats the animated icons after they start playing; false (the default) plays them once. */
  get animationLoops(): boolean {
    return this.animationLoopsStorage;
  }

  set animationLoops(value: boolean) {
    this.animationLoopsStorage = value;
    this.setNeedsDisplay();
  }

  /**
   * [EN] Issue #9: true (the default) makes a tag that is bound while the user scrolls load its animation when the scroll
   *      stops; false loads it at once. It lives on the state, like the other list switches, so an app that holds only the
   *      state can set it. It is read when a tag is bound (as on Android, where it is a plain property): a tag already
   *      waiting when it is turned off during a scroll loads when that scroll stops, and later tags load at once. The
   *      tag's own `pausesAnimationWhileScrolling` must be true too (`CYLTagListState.defersAnimation`).
   * [CN] issue #9：true（默认）时，用户滚动期间绑定的标签在滚动停止后才加载动效；false 则立即加载。和其它列表开关一样放在 state 上，
   *      只持有 state 的 App 也能设置。绑定标签时读取（与 Android 的普通属性一致）：滚动中关闭时，已在等待的标签在滚动停止时加载，
   *      之后绑定的标签立即加载。标签自己的 `pausesAnimationWhileScrolling` 也须为 true（`CYLTagListState.defersAnimation`）。
   */
  get pausesAnimationsWhileScrolling(): boolean {
    return this.pausesAnimationsWhileScrollingStorage;
  }

  set pausesAnimationsWhileScrolling(value: boolean) {
    this.pausesAnimationsWhileScrollingStorage = value;
  }

  /**
   * Whether a tag's animation waits for the scroll to stop: it has an animation, the user is scrolling, BOTH switches (the
   * list's and the tag's) are on, and the tag was just bound or is already waiting. An AND of the two switches: false on
   * either side loads at once (`CYLTagScrollDeferTest`).
   */
  static defersAnimation(hasAnimation: boolean, scrolling: boolean, listSwitch: boolean, buttonSwitch: boolean,
    fresh: boolean, alreadyDeferred: boolean): boolean {
    return hasAnimation && scrolling && listSwitch && buttonSwitch && (fresh || alreadyDeferred);
  }

  /**
   * True plays every animated icon as soon as its tag is shown (with `animationLoops`, it repeats); false (the default)
   * plays them on a tap or `playAllAnimations()`. Turning it on plays the icons on screen at once.
   */
  get playsAnimationsOnDisplay(): boolean {
    return this.playsAnimationsOnDisplayStorage;
  }

  set playsAnimationsOnDisplay(value: boolean) {
    const wasOn = this.playsAnimationsOnDisplayStorage;
    this.playsAnimationsOnDisplayStorage = value;
    if (!value) {
      this.playAllRequestedStorage = false;
    }
    if (value && !wasOn) {
      this.playAllAnimations();
    }
  }

  /**
   * Whether a tag that is bound now starts its animated icon (`playsAnimationsOnDisplay`): the item has an animation
   * and the cell has not started it yet (`started`), so a cell bound again in place (a selection change) does not
   * start a looping icon again.
   */
  startsAnimationOnDisplay(indexPath: CYLIndexPath, started: boolean): boolean {
    return (this.playsAnimationsOnDisplayStorage || this.playAllRequestedStorage) && !started &&
      this.animationURLForItem(indexPath) !== undefined;
  }

  /**
   * Plays the animated icon of every tag on screen from its start, and remembers the request: a tag that is not loaded
   * yet (outside the window, bound later) plays as soon as it is shown, with `animationLoops` as set then, so the
   * action is not lost for icons that load after it.
   */
  playAllAnimations(): void {
    this.playAllRequestedStorage = true;
    // Play all starts every icon from its first frame.
    this.heldFrames.clear();
    this.playTokenStorage += 1;
    this.setNeedsDisplay();
  }

  /** The speed an item's animated icon plays at. */
  animationSpeedForItem(indexPath: CYLIndexPath): number {
    return this.animationSpeedStorage ?? this.styleForItem(indexPath).animationSpeed;
  }

  // MARK: Container

  /** The list's own border width (container_border_width); 0 by default. */
  get containerBorderWidth(): number {
    return this.containerBorderWidthStorage;
  }

  set containerBorderWidth(value: number) {
    this.containerBorderWidthStorage = Math.max(0, value);
    this.setNeedsDisplay();
  }

  get containerBorderColor(): string | undefined {
    return this.containerBorderColorStorage;
  }

  set containerBorderColor(value: string | undefined) {
    this.containerBorderColorStorage = value;
    this.setNeedsDisplay();
  }

  get containerCornerRadius(): number {
    return this.containerCornerRadiusStorage;
  }

  set containerCornerRadius(value: number) {
    this.containerCornerRadiusStorage = Math.max(0, value);
    this.setNeedsDisplay();
  }

  /** At most this many rows of each section (container_max_lines); 0 shows every row. Sets `.truncate`. */
  get maximumNumberOfRows(): number {
    return this.foldStyleStorage === CYLMenuFoldStyle.truncate ? this.defaultVisibleRowsStorage : 0;
  }

  set maximumNumberOfRows(value: number) {
    if (value > 0) {
      this.foldStyle = CYLMenuFoldStyle.truncate;
      this.defaultVisibleRows = value;
    } else if (this.foldStyleStorage === CYLMenuFoldStyle.truncate) {
      this.foldStyle = CYLMenuFoldStyle.none;
    }
  }

  /** Colors every item without a look of its own from a theme (tag_theme); `.none` by default. */
  get colorTheme(): CYLTagColorTheme {
    return this.colorThemeStorage;
  }

  set colorTheme(value: CYLTagColorTheme) {
    this.colorThemeStorage = value;
    this.themeStyles.clear();
    this.ownImageSizeStyles.clear();
    this.invalidateMeasurements();
  }

  // MARK: Long press and reordering

  /** A long press on an item without moving it: `menuDidLongPressItem`, then this (onTagLongClick). */
  get tagLongPressHandler(): ((index: number, tag: CYLTag) => void) | undefined {
    return this.tagLongPressHandlerStorage;
  }

  set tagLongPressHandler(value: ((index: number, tag: CYLTag) => void) | undefined) {
    this.tagLongPressHandlerStorage = value;
    this.setNeedsDisplay();
  }

  /** The name of the long-press action for assistive technologies; undefined: "长按" (`CYLMenuLongPress`). */
  get longPressAccessibilityActionName(): string | undefined {
    return this.longPressActionNameStorage;
  }

  set longPressAccessibilityActionName(value: string | undefined) {
    this.longPressActionNameStorage = value;
    this.setNeedsDisplay();
  }

  /** A long press and a move reorders the items of a section; needs a data source with `menuMoveItem`. */
  get allowsReordering(): boolean {
    return this.allowsReorderingStorage;
  }

  set allowsReordering(value: boolean) {
    this.allowsReorderingStorage = value;
    this.setNeedsDisplay();
  }

  /** How quickly a press starts reordering: the press lasts 0.5 s divided by it; not positive is 1. */
  get reorderingSensitivity(): number {
    return this.reorderingSensitivityStorage;
  }

  set reorderingSensitivity(value: number) {
    this.reorderingSensitivityStorage = value <= 0 ? 1 : value;
    this.setNeedsDisplay();
  }

  /** Whether an item is being moved (getTagViewState). */
  get isReordering(): boolean {
    return this.isReorderingStorage;
  }

  /** The long press duration in milliseconds. */
  get longPressDuration(): number {
    const seconds = this.allowsReorderingStorage ? LONG_PRESS_DURATION / this.reorderingSensitivityStorage :
      LONG_PRESS_DURATION;
    return Math.round(seconds * 1000);
  }

  // MARK: Data

  /** Reads everything from the data source again; selections and expanded sections still in range are kept. */
  reloadMenuData(): void {
    this.dismissCallout();
    this.viewGenerationStorage += 1;
    const source = this.menuDataSource;
    if (this.tagDataSourceStorage !== undefined && source === this.tagDataSourceStorage) {
      this.tagDataSourceStorage.invalidateStyles();
    }
    const sections = source !== undefined ? Math.max(0, source.numberOfSectionsInMenu()) : 0;
    const titles: string[][] = [];
    for (let section = 0; section < sections; section++) {
      const count = source !== undefined ? Math.max(0, source.menuNumberOfItemsInSection(section)) : 0;
      const items: string[] = [];
      for (let item = 0; item < count; item++) {
        const p = makePath(section, item);
        const title = source !== undefined ? source.menuTitleForItem(p) : '';
        items.push(this.itemType(p) === CYLMenuItemType.create ? CYLTagCreateItem.title(title) : title);
      }
      titles.push(items);
    }
    this.titles = titles;
    const kept = new Map<string, CYLIndexPath>();
    this.selection.forEach((p: CYLIndexPath, k: string) => {
      if (this.isValid(p)) {
        kept.set(k, p);
      }
    });
    this.selection = kept;
    const expanded = new Set<number>();
    this.expandedSections.forEach((s: number) => {
      if (s < sections) {
        expanded.add(s);
      }
    });
    this.expandedSections = expanded;
    this.themeStyles.clear();
    this.ownImageSizeStyles.clear();
    this.invalidateMeasurements();
  }

  /** The height the content needs at `width` with the current data and fold state. */
  heightThatFitsWidth(width: number): number {
    const available = this.contentWidth(width);
    const measured = width === this.measuredWidth || (width <= 0 && this.measuredWithoutWidth);
    const sectionWidths = measured ? this.itemWidths : this.widths(available);
    const sectionRows = measured ? this.rows : this.rowsFor(sectionWidths, available);
    const sectionOwn = measured ? this.ownHeights : this.ownItemHeights(sectionWidths);
    const sectionHeights = measured ? this.itemHeights : this.alignedToRows(sectionOwn, sectionRows);
    const insets = this.styleStorage.sectionInsets;
    const card = this.cardInsets();
    let height = 0;
    for (let section = 0; section < sectionRows.length; section++) {
      let rowCount = sectionRows[section].length;
      const foldable = this.canFold(rowCount);
      if (foldable && !this.expandedSections.has(section)) {
        rowCount = this.defaultVisibleRowsStorage;
      }
      const header = this.headerHeight(section, width, foldable);
      height += header + this.headerToBoardOffset(header, section) + insets.bottom + card.top + card.bottom;
      if (foldable && this.foldControlIsInline) {
        // The fold cell is a tag of its row: the displayed rows (visible items and the cell) set the height.
        const expanded = this.expandedSections.has(section);
        const fold = this.inlineFoldSize(section, expanded);
        const total = sectionWidths[section].length;
        const visible = expanded ? total :
        this.collapsedItemCount(sectionWidths[section], sectionOwn[section] ?? [], sectionRows[section], total,
          available, fold);
        height += this.rowsHeight(this.displayedLayout(section, sectionWidths[section], sectionOwn[section] ?? [],
          visible, fold, available));
      } else {
        height += this.heightOfRows(rowCount, sectionRows[section],
          section < sectionHeights.length ? sectionHeights[section] : []);
      }
      if (foldable && this.foldControlIsInFooter) {
        height += this.footerHeight;
      }
    }
    height += this.addItemViewHeight();
    return Math.ceil(height) + this.titleHeight();
  }

  // MARK: Tags

  /** The list's own tags; the first tag method makes it the data source, hides headers and sets `.none`. */
  get tagDataSource(): CYLTagDataSource {
    if (this.tagDataSourceStorage !== undefined) {
      return this.tagDataSourceStorage;
    }
    const source = new CYLTagDataSource();
    source.baseStyle = this.styleStorage;
    this.tagDataSourceStorage = source;
    return source;
  }

  /** The tags of `tagDataSource`, in order (getTags()). */
  get tags(): CYLTag[] {
    return this.tagDataSourceStorage?.tags ?? [];
  }

  addTag(tag: CYLTag): void {
    this.showTags().addTag(tag);
    this.reloadMenuData();
  }

  addTags(tags: CYLTag[]): void {
    this.showTags().addTags(tags);
    this.reloadMenuData();
  }

  addTagsWithTitles(titles: string[]): void {
    this.addTags(titles.map((title: string) => new CYLTag(0, title)));
  }

  addTagWithTitle(title: string): void {
    this.addTag(new CYLTag(0, title));
  }

  /** Inserts a tag; selections at or after it move down. An index past the end adds it at the end. */
  insertTag(tag: CYLTag, index: number): void {
    const source = this.showTags();
    const position = Math.min(Math.max(0, index), source.tags.length);
    source.insertTag(tag, position);
    this.shiftSelection(0, position, 1);
    this.reloadMenuData();
  }

  insertTagWithTitle(title: string, index: number): void {
    this.insertTag(new CYLTag(0, title), index);
  }

  /** Removes a tag; selections after it move up. Out-of-range indexes are ignored. */
  removeTag(index: number): void {
    const source = this.showTags();
    if (index < 0 || index >= source.tags.length) {
      return;
    }
    source.removeTag(index);
    this.removeSelection(makePath(0, index));
    this.reloadMenuData();
  }

  /** Removes several tags (removeConsecutiveTags). */
  removeTags(indexes: number[]): void {
    const source = this.showTags();
    const sorted = Array.from(new Set<number>(indexes)).sort((a: number, b: number) => b - a);
    sorted.forEach((index: number) => {
      if (index >= 0 && index < source.tags.length) {
        source.removeTag(index);
        this.removeSelection(makePath(0, index));
      }
    });
    this.reloadMenuData();
  }

  removeAllTags(): void {
    this.showTags().removeAllTags();
    this.selection.clear();
    this.reloadMenuData();
  }

  /** Replaces the tags (setTags). */
  replaceTags(tags: CYLTag[]): void {
    this.showTags().tags = tags;
    this.selection.clear();
    this.reloadMenuData();
  }

  /** Replaces the tags with tags of these titles, and colors per tag, in order. */
  setTagsWithTitles(titles: string[], colors: CYLTagColors[] = []): void {
    this.replaceTags(titles.map((title: string, index: number): CYLTag => {
      const tag = new CYLTag(0, title);
      if (index < colors.length) {
        tag.colors = colors[index];
      }
      return tag;
    }));
  }

  /**
   * `setTags(withCharactersOf:)`: one tag per character of `text`, in order: each character (a letter, a Chinese
   * character, an emoji with its modifiers, a space) is one tag, as the word picker's cells (`CYLMenuStyle.wordPicker()`).
   * Unlike the first `setTagsWithTitles`, it keeps `selectionMode` (a word picker selects several cells).
   */
  setTagsWithCharactersOfText(text: string): void {
    const mode = this.selectionMode;
    this.setTagsWithTitles(cylCharacters(text));
    this.selectionMode = mode;
  }

  /** `selectedText`: the titles of the selected items joined in item order (a word picker's picked characters). */
  get selectedText(): string {
    return this.selectedTitles.join('');
  }

  /**
   * `selectItems(from:through:)`: selects every selectable item from `start` through `end` (either order), in item
   * order across sections, as a smear over them does, without calling the delegate. Needs multiple selection.
   */
  selectItemsFrom(start: CYLIndexPath, end: CYLIndexPath): void {
    if (this.selectionModeStorage !== CYLMenuSelectionMode.multiple || !this.isValid(start) || !this.isValid(end)) {
      return;
    }
    this.selection = this.smearedSelection(this.selection, start, end, true);
    this.setNeedsDisplay();
  }

  /**
   * `allowsSmearSelection`: a finger dragged across the items selects them ("smearing", as WeChat's 涂抹选择填入词): the
   * drag starts on the item it touched down on and selects every item from it to the item under the finger, in item
   * order, or deselects them when that item was already selected. A tap still toggles one item, so screen readers select
   * the same items. Needs multiple selection; a drag that starts between items scrolls. The delegate gets
   * `menuDidChangeSelectedItems`. False by default; `CYLMenuStyle.wordPicker()` is the matching look.
   */
  allowsSmearSelection: boolean = false;
  private smearBase?: Map<string, CYLIndexPath>;
  private smearAnchor?: CYLIndexPath;
  private smearSelects: boolean = true;

  /** Every item, in order across sections (the order a smear follows). */
  private itemIndexPathsInOrder(): CYLIndexPath[] {
    const result: CYLIndexPath[] = [];
    this.titles.forEach((items: string[], section: number) => {
      items.forEach((_title: string, item: number) => result.push(makePath(section, item)));
    });
    return result;
  }

  /** `base` with the items from `anchor` to `end` (item order) selected, or deselected when `selects` is false. */
  private smearedSelection(base: Map<string, CYLIndexPath>, anchor: CYLIndexPath, end: CYLIndexPath,
    selects: boolean): Map<string, CYLIndexPath> {
    const order = this.itemIndexPathsInOrder();
    const result = new Map<string, CYLIndexPath>(base);
    const a = order.findIndex((p: CYLIndexPath) => p.section === anchor.section && p.item === anchor.item);
    const b = order.findIndex((p: CYLIndexPath) => p.section === end.section && p.item === end.item);
    if (a < 0 || b < 0) {
      return result;
    }
    for (let i = Math.min(a, b); i <= Math.max(a, b); i++) {
      const p = order[i];
      if (!this.isSelectable(p) || this.itemType(p) === CYLMenuItemType.create || this.isEmptyItem(p)) {
        continue;
      }
      if (selects) {
        result.set(key(p.section, p.item), p);
      } else {
        result.delete(key(p.section, p.item));
      }
    }
    return result;
  }

  /** Whether a smear may start on `indexPath`: smear selection on, multiple selection, not editing, a selectable tag. */
  canSmearFrom(indexPath: CYLIndexPath): boolean {
    return this.allowsSmearSelection && this.selectionModeStorage === CYLMenuSelectionMode.multiple &&
      !this.isEditing && this.isValid(indexPath) && this.isSelectable(indexPath) &&
      this.itemType(indexPath) !== CYLMenuItemType.create;
  }

  /** Starts a smear on `indexPath` (the item the finger went down on). */
  beginSmear(indexPath: CYLIndexPath): void {
    if (!this.canSmearFrom(indexPath)) {
      return;
    }
    this.smearBase = new Map<string, CYLIndexPath>(this.selection);
    this.smearAnchor = indexPath;
    this.menuDelegate?.menuDidChangeSmearing?.(this, true);
    this.reportGestureState();
    this.smearSelects = !this.isSelected(indexPath);
    this.smearTo(indexPath);
  }

  /** The selection the smear began with, with the items from its first item to `indexPath` changed. */
  smearTo(indexPath: CYLIndexPath | undefined): void {
    const base = this.smearBase;
    const anchor = this.smearAnchor;
    if (base === undefined || anchor === undefined || indexPath === undefined || !this.canSmearFrom(indexPath)) {
      return;
    }
    const smeared = this.smearedSelection(base, anchor, indexPath, this.smearSelects);
    const same = smeared.size === this.selection.size &&
      Array.from(smeared.keys()).every((k: string) => this.selection.has(k));
    if (same) {
      return;
    }
    this.selection = smeared;
    this.setNeedsDisplay();
    this.menuDelegate?.menuDidChangeSelectedItems?.(this, this.selectedIndexPaths);
  }

  /** Ends the smear. */
  endSmear(): void {
    const wasSmearing = this.smearAnchor !== undefined;
    this.smearBase = undefined;
    this.smearAnchor = undefined;
    if (wasSmearing) {
      this.menuDelegate?.menuDidChangeSmearing?.(this, false);
      this.reportGestureState();
    }
  }

  /** This list's id in `CYLMenuGestureState.shared`. */
  private readonly gestureOwner: number = cylNextGestureOwner++;

  /** Tells `CYLMenuGestureState.shared` whether this list has a drag or a smear in progress. */
  private reportGestureState(): void {
    CYLMenuGestureState.shared.setActive(this.gestureOwner, this.isReorderingStorage || this.smearAnchor !== undefined);
  }

  /** Ends this list's share of `CYLMenuGestureState.shared` (its view went away in the middle of a gesture). */
  clearGestureState(): void {
    CYLMenuGestureState.shared.setActive(this.gestureOwner, false);
  }

  /** Whether a smear is in progress. */
  get isSmearing(): boolean {
    return this.smearAnchor !== undefined;
  }

  /** Deletes a deletable, enabled item as a tap on its delete indicator does. */
  deleteItem(indexPath: CYLIndexPath): void {
    if (!this.isValid(indexPath) || !this.isDeletable(indexPath) || !this.isEnabled(indexPath)) {
      return;
    }
    const deletedTag = this.tagAt(indexPath);
    const source = this.menuDataSource;
    if (this.removesItemsOnDelete && source !== undefined && source.menuRemoveItem !== undefined) {
      source.menuRemoveItem(indexPath);
      this.removeSelection(indexPath);
      this.reloadMenuData();
    }
    this.menuDelegate?.menuDidDeleteItem?.(this, indexPath);
    if (this.isEditingStorage) {
      this.saveEditableSectionsToCache();
    }
    if (deletedTag !== undefined) {
      this.tagDeleteHandler?.(indexPath.item, deletedTag);
    }
  }

  // MARK: Selection

  /** Selected items in ascending order. Setting applies the selection rules; an item outside the menu throws. */
  get selectedIndexPaths(): CYLIndexPath[] {
    return Array.from(this.selection.values()).sort(comparePaths);
  }

  set selectedIndexPaths(value: CYLIndexPath[]) {
    this.selection.clear();
    if (this.selectionModeStorage !== CYLMenuSelectionMode.none) {
      for (const p of value) {
        if (!this.isValid(p)) {
          this.setNeedsDisplay();
          throw new RangeError(`Invalid menu selection: [${p.section}, ${p.item}]`);
        }
        if (this.isSelectable(p)) {
          this.applySelection(p);
        }
      }
    }
    this.setNeedsDisplay();
  }

  /** The titles of the selected items, in order (getSelectedTagViewText). */
  get selectedTitles(): string[] {
    return this.selectedIndexPaths.map((p: CYLIndexPath) => this.menuDataSource?.menuTitleForItem(p) ?? '');
  }

  isSelected(indexPath: CYLIndexPath): boolean {
    return this.selection.has(key(indexPath.section, indexPath.item));
  }

  /** Applies the selection rules without calling the delegate. */
  selectItem(indexPath: CYLIndexPath): void {
    if (this.selectionModeStorage === CYLMenuSelectionMode.none || !this.isValid(indexPath) ||
      !this.isSelectable(indexPath)) {
      return;
    }
    this.applySelection(indexPath);
    this.setNeedsDisplay();
  }

  deselectItem(indexPath: CYLIndexPath): void {
    this.selection.delete(key(indexPath.section, indexPath.item));
    this.setNeedsDisplay();
  }

  deselectAllItems(): void {
    this.selection.clear();
    this.setNeedsDisplay();
  }

  /** Selects or deselects an item; in `.none` mode it still selects (any number of items). */
  toggleSelection(indexPath: CYLIndexPath): void {
    if (this.isSelected(indexPath)) {
      this.deselectItem(indexPath);
    } else if (this.selectionModeStorage === CYLMenuSelectionMode.none) {
      if (this.isValid(indexPath) && this.isSelectable(indexPath)) {
        this.applySelection(indexPath);
        this.setNeedsDisplay();
      }
    } else {
      this.selectItem(indexPath);
    }
  }

  // MARK: Folding

  isSectionExpanded(section: number): boolean {
    return section >= 0 && this.expandedSections.has(section);
  }

  /** Expands or collapses a section and calls `menuDidChangeExpanded`. */
  setExpanded(expanded: boolean, section: number, animated: boolean = false): void {
    if (section < 0 || section >= this.titles.length || expanded === this.isSectionExpanded(section)) {
      return;
    }
    if (expanded) {
      this.expandedSections.add(section);
    } else {
      this.expandedSections.delete(section);
    }
    this.updateContentHeight();
    this.setNeedsDisplay();
    this.menuDelegate?.menuDidChangeExpanded?.(this, expanded, section);
  }

  /** The fold control's action. */
  toggleSection(section: number): void {
    this.setExpanded(!this.isSectionExpanded(section), section, true);
  }

  /** Whether the section has more rows than `defaultVisibleRows` and can fold. */
  canFoldSection(section: number): boolean {
    this.measureIfNeeded();
    // Without a known width every tag is laid out in a row of its own: that is no layout, so nothing can need a fold yet.
    if (this.layoutWidth <= 0) {
      return false;
    }
    return section >= 0 && section < this.rows.length && this.canFold(this.rows[section].length);
  }

  /** Number of rows the section's items occupy at the current width. */
  numberOfRows(section: number): number {
    this.measureIfNeeded();
    return section >= 0 && section < this.rows.length ? this.rows[section].length : 0;
  }

  /** Number of items currently shown in the section (fewer while collapsed). */
  numberOfVisibleItems(section: number): number {
    this.measureIfNeeded();
    if (section < 0 || section >= this.titles.length) {
      return 0;
    }
    const total = this.titles[section].length;
    if (section >= this.rows.length || !this.canFoldSection(section) || this.isSectionExpanded(section)) {
      return total;
    }
    const fold: CYLSize | undefined = this.foldControlIsInline && section < this.itemWidths.length ?
    this.inlineFoldSize(section, false) : undefined;
    return this.collapsedItemCount(this.itemWidths[section] ?? [], this.ownHeights[section] ?? [], this.rows[section],
      total, this.contentWidth(this.measuredWidth), fold);
  }

  /**
   * The items a collapsed section shows: its first `defaultVisibleRows` rows; with the inline fold cell (`fold`),
   * the last of those rows keeps only the items that leave the cell the room (it joins that row first), so the hidden
   * items are no members of any displayed row.
   */
  private collapsedItemCount(widths: number[], heights: number[], rows: number[], total: number, contentWidth: number,
    fold: CYLSize | undefined): number {
    let visible = 0;
    let lastRowCount = 0;
    rows.slice(0, this.defaultVisibleRowsStorage).forEach((count: number) => {
      lastRowCount = count;
      visible += count;
    });
    visible = Math.min(visible, total);
    if (fold !== undefined && lastRowCount > 0) {
      const spacing = this.styleStorage.interitemSpacing;
      let used = 0;
      let shown = 0;
      for (let item = visible - lastRowCount; item < visible; item++) {
        if (widths[item] !== CYLHiddenItemWidth) {
          used += (used > 0 ? spacing : 0) + widths[item];
          shown += 1;
        }
      }
      // At least one shown tag stays beside the cell: a hidden item in the row does not count as one.
      // The row's tallest tag sets the cell's width, so it changes as tags leave the row.
      while (shown > 1 &&
        used + spacing + this.inlineFoldWidth(fold, heights.slice(visible - lastRowCount, visible)) > contentWidth) {
        if (widths[visible - 1] !== CYLHiddenItemWidth) {
          used -= widths[visible - 1] + spacing;
          shown -= 1;
        }
        lastRowCount -= 1;
        visible -= 1;
      }
    }
    return visible;
  }

  /** Whether a section shows the inline fold control. */
  showsInlineFoldCell(section: number): boolean {
    return this.foldControlIsInline && this.canFoldSection(section);
  }

  /** Whether the section's header shows the fold control. */
  showsHeaderFoldControl(section: number): boolean {
    return this.foldControlIsInHeader && this.canFoldSection(section);
  }

  /** Whether the section's footer shows the fold control. */
  showsFooterFoldControl(section: number): boolean {
    return this.foldControlIsInFooter && this.canFoldSection(section);
  }

  /** "<section title> <expand or collapse title>", so a fold control says which section it changes. */
  foldAccessibilityLabel(section: number): string {
    const titled = this.foldControlStorage.position !== CYLMenuFoldControlPosition.none;
    let action: string;
    if (this.isSectionExpanded(section)) {
      action = titled ? this.foldControlStorage.collapseTitle : this.styleStorage.collapseTitle;
    } else {
      action = titled ? this.foldControlStorage.title : this.styleStorage.expandTitle;
    }
    const title = this.menuDataSource?.menuTitleForSection(section) ?? '';
    return title.length === 0 ? action : `${title} ${action}`;
  }

  /** The fold control as shown: `CYLMenuStyle.foldChevronImage` replaces the default chevron. */
  get displayedFoldControl(): CYLMenuFoldControl {
    const chevron = this.styleStorage.foldChevronImage;
    if (chevron === undefined || !this.foldControlStorage.usesDefaultImage) {
      return this.foldControlStorage;
    }
    const control = this.foldControlStorage.copy();
    control.image = chevron;
    return control;
  }

  // MARK: Scrolling

  /** Scrolls so that the section (its header, or its first row) is at the top, as far as the content allows. */
  scrollToSection(section: number, animated: boolean = true): void {
    const frames = this.layoutSections();
    if (section < 0 || section >= frames.length) {
      return;
    }
    const frame = frames[section];
    let top: number;
    if (frame.headerHeight > 0) {
      top = frame.y;
    } else if (frame.items.length > 0) {
      top = frame.items[0].y - this.styleStorage.sectionInsets.top;
    } else {
      return;
    }
    this.requestScroll(top + this.titleHeight(), animated);
  }

  /** Scrolls so that the item is centered vertically, as far as the content allows. */
  scrollToItem(indexPath: CYLIndexPath, animated: boolean = true): void {
    if (!this.isValid(indexPath) || indexPath.item >= this.numberOfVisibleItems(indexPath.section)) {
      return;
    }
    const frames = this.layoutSections();
    const item = frames[indexPath.section].items.find((f: CYLTagListItemFrame) =>
    !f.isFoldCell && f.item === indexPath.item);
    if (item === undefined) {
      return;
    }
    const visibleHeight = this.viewportHeight - this.appliedBottomOverlayInset;
    this.requestScroll(item.y + item.height / 2 - visibleHeight / 2 + this.titleHeight(), animated);
  }

  private requestScroll(offset: number, animated: boolean): void {
    const maxOffset = Math.max(0, this.contentHeightStorage + this.appliedBottomOverlayInset - this.viewportHeight);
    this.scrollHandler?.(Math.min(Math.max(offset, 0), maxOffset), animated);
  }

  // MARK: Taps, long presses and moves (the collection view delegate's work)

  /** A tap on an item (`collectionView(_:didSelectItemAt:)`): the inline fold control folds, a tag is handled. */
  tapItem(indexPath: CYLIndexPath): void {
    this.dismissCallout();
    if (this.isInlineFoldCell(indexPath)) {
      this.toggleSection(indexPath.section);
      return;
    }
    if (this.allowsTapping) {
      this.handleTap(indexPath);
    }
  }

  /** The section header's More button. */
  tapMoreButton(section: number): void {
    this.menuDelegate?.menuDidTapMoreButtonInSection?.(this, section);
  }

  /** Whether an item highlights when pressed. */
  shouldHighlightItem(indexPath: CYLIndexPath): boolean {
    return this.allowsTapping || this.isInlineFoldCell(indexPath);
  }

  private handleTap(indexPath: CYLIndexPath): void {
    if (!this.isEnabled(indexPath)) {
      return;
    }
    const delegate = this.menuDelegate;
    if (delegate?.menuShouldSelectItem !== undefined && !delegate.menuShouldSelectItem(this, indexPath)) {
      return;
    }
    if (this.itemType(indexPath) === CYLMenuItemType.create && delegate?.menuDidRequestNewItemWithName !== undefined) {
      const name = this.menuDataSource?.menuTitleForItem(indexPath) ?? '';
      delegate.menuDidRequestNewItemWithName(this, name, indexPath);
      return;
    }
    let removed: CYLIndexPath[] = [];
    let selected = false;
    const selectable = this.isSelectable(indexPath);
    const mode = selectable ? this.selectionModeStorage : CYLMenuSelectionMode.none;
    if (mode === CYLMenuSelectionMode.none) {
      selected = true;
    } else if (this.isSelected(indexPath)) {
      if (this.allowsEmptySelection || this.selectedCount(indexPath.section) > 1) {
        this.selection.delete(key(indexPath.section, indexPath.item));
        removed.push(indexPath);
      }
    } else {
      removed = this.applySelection(indexPath);
      selected = true;
    }
    if (selected) {
      // A tapped tag plays its animated icon, as a tapped tab does.
      const k = key(indexPath.section, indexPath.item);
      this.itemPlayCounts.set(k, (this.itemPlayCounts.get(k) ?? 0) + 1);
    }
    this.setNeedsDisplay();
    removed.forEach((p: CYLIndexPath) => delegate?.menuDidDeselectItem?.(this, p));
    if (selected) {
      delegate?.menuDidSelectItem?.(this, indexPath);
    }
    if (removed.length > 0 || (selected && selectable && this.selectionModeStorage !== CYLMenuSelectionMode.none)) {
      delegate?.menuDidChangeSelectedItems?.(this, this.selectedIndexPaths);
    }
    const tag = this.tagAt(indexPath);
    if (tag !== undefined) {
      this.tagClickHandler?.(indexPath.item, tag);
    }
  }

  /** Whether items can be reordered: `allowsReordering` and a data source that moves items. */
  get canReorder(): boolean {
    return (this.allowsReorderingStorage || this.isEditingStorage) && this.menuDataSource !== undefined &&
    CYLMenuDefaults.supportsMovingItems(this.menuDataSource);
  }

  canMoveItem(indexPath: CYLIndexPath): boolean {
    return this.canReorder && this.isValid(indexPath) && !this.isInlineFoldCell(indexPath) &&
      (this.allowsReorderingStorage || this.sectionAllowsEditing(indexPath.section)) &&
      this.itemType(indexPath) !== CYLMenuItemType.create;
  }

  /**
   * A long press began on an item: it starts reordering (reporting a selected item's drag) when the list can
   * reorder, else it is reported as a long press. Returns whether reordering started.
   */
  beginLongPress(indexPath: CYLIndexPath): boolean {
    if (!this.isValid(indexPath) || this.isInlineFoldCell(indexPath)) {
      this.pressedIndexPath = undefined;
      return false;
    }
    this.pressedIndexPath = indexPath;
    const action = this.longPressActionValue;
    if (!action.canBegin(this, indexPath)) {
      this.pressedIndexPath = undefined;
      return false;
    }
    const follows = action.begin(this, indexPath);
    if (!follows) {
      this.pressedIndexPath = undefined;
    }
    return follows;
  }

  /** The press ended: moved onto `destination`, or a press that did not move; the long-press action decides what that does. */
  endLongPress(destination: CYLIndexPath | undefined, moved: boolean): void {
    const action = this.longPressActionValue;
    if (action.end !== undefined) {
      action.end(this, destination, moved);
    }
    this.pressedIndexPath = undefined;
  }

  cancelLongPress(): void {
    this.pressedIndexPath = undefined;
    const action = this.longPressActionValue;
    if (action.cancel !== undefined) {
      action.cancel(this);
    }
  }

  /** A configuration's `longPressAction` (a name or an array of names) as an action; undefined when absent or unknown. */
  private static longPressActionFromConfiguration(value: Object | undefined): CYLTagLongPressAction | undefined {
    if (value === undefined || value === null) {
      return undefined;
    }
    const names: Object[] = Array.isArray(value) ? value as Object[] : [value];
    const actions: CYLTagLongPressAction[] = [];
    for (const name of names) {
      if (name === 'reorder') {
        actions.push(CYLTagLongPressActions.reorder);
      } else if (name === 'callout') {
        actions.push(CYLTagLongPressActions.callout);
      } else if (name === 'report') {
        actions.push(CYLTagLongPressActions.report);
      } else if (name === 'none') {
        actions.push(CYLTagLongPressActions.none);
      } else {
        return undefined;
      }
    }
    if (actions.length === 0) {
      return undefined;
    }
    // The long press is still reported where no listed action takes it (a tag without a subtitle), unless "none".
    if (actions.indexOf(CYLTagLongPressActions.none) < 0 && actions.indexOf(CYLTagLongPressActions.report) < 0) {
      actions.push(CYLTagLongPressActions.report);
    }
    return actions.length === 1 ? actions[0] : CYLTagLongPressActions.first(actions);
  }

  /**
   * What a long press on an item does: `CYLTagLongPressActions.first([reorder, report])` by default (reordering where the list
   * can reorder, else the long press is reported). Set another built-in action, a combination or your own.
   */
  get longPressAction(): CYLTagLongPressAction {
    return this.longPressActionValue;
  }

  set longPressAction(value: CYLTagLongPressAction) {
    this.cancelLongPress();
    this.dismissCallout();
    this.longPressActionValue = value;
  }

  // MARK: CYLTagLongPressHost

  subtitleForItem(indexPath: CYLIndexPath): string | undefined {
    return this.menuDataSource?.menuSubtitleForItem?.(indexPath);
  }

  showCallout(text: string, indexPath: CYLIndexPath): void {
    this.calloutIndexPath = indexPath;
    this.calloutText = text;
    this.setNeedsDisplay();
  }

  /**
   * Whether a callout of `height` goes below the target (iOS `placesBelow`). Above first; below when it does not fit above
   * (`safeTop`) or when it would cover the header (`headerTop`..`headerBottom`, the section header above a first-row tag)
   * and it fits below (`bottomLimit`); above when neither side is free of the header and below does not fit. Pure; all
   * values are in one coordinate space (the list's content).
   */
  static calloutPlacesBelow(targetTop: number, targetBottom: number, height: number, safeTop: number,
    bottomLimit: number, headerTop: number | undefined, headerBottom: number | undefined): boolean {
    const aboveTop = targetTop - height - CALLOUT_GAP;
    const fitsAbove = aboveTop >= safeTop;
    const fitsBelow = targetBottom + CALLOUT_GAP + height <= bottomLimit;
    if (!fitsAbove) {
      return true;
    }
    if (headerTop === undefined || headerBottom === undefined || headerBottom <= headerTop) {
      return false;
    }
    const coversHeader = headerTop < aboveTop + height && headerBottom > aboveTop;
    return coversHeader && fitsBelow;
  }

  /**
   * Whether the callout of the item goes below it: the bubble above would cover the item's section header and fits below.
   * The popup's own flip still handles a lack of room at the window's edges.
   */
  calloutPlacesBelowItem(indexPath: CYLIndexPath, height: number = CALLOUT_ESTIMATED_HEIGHT): boolean {
    const frames = this.layoutSections();
    if (indexPath.section < 0 || indexPath.section >= frames.length) {
      return false;
    }
    const section = frames[indexPath.section];
    const cell = section.items.find((candidate: CYLTagListItemFrame) => candidate.item === indexPath.item);
    if (cell === undefined) {
      return false;
    }
    const headerBottom = section.headerHeight > 0 ? section.y + section.headerHeight : undefined;
    return CYLTagListState.calloutPlacesBelow(cell.y, cell.y + cell.height, height, Number.NEGATIVE_INFINITY,
      this.contentHeightStorage, section.headerHeight > 0 ? section.y : undefined, headerBottom);
  }

  dismissCallout(): void {
    if (this.calloutIndexPath !== undefined) {
      this.calloutIndexPath = undefined;
      this.calloutText = '';
      this.setNeedsDisplay();
    }
  }

  canReorderItem(indexPath: CYLIndexPath): boolean {
    return this.canMoveItem(indexPath);
  }

  beginReordering(indexPath: CYLIndexPath): void {
    this.isReorderingStorage = true;
    this.menuDelegate?.menuDidChangeReordering?.(this, true);
    this.reportGestureState();
    if (this.isSelected(indexPath)) {
      this.reportSelectedDrag(indexPath);
    }
    this.setNeedsDisplay();
  }

  endReordering(destination: CYLIndexPath | undefined, moved: boolean): void {
    const pressed = this.pressedIndexPath;
    this.pressedIndexPath = undefined;
    if (!this.isReorderingStorage) {
      return;
    }
    this.isReorderingStorage = false;
    this.menuDelegate?.menuDidChangeReordering?.(this, false);
    this.reportGestureState();
    if (pressed !== undefined && moved && destination !== undefined) {
      this.moveItem(pressed, this.targetIndexPathForMove(pressed, destination));
    } else if (pressed !== undefined && !moved) {
      this.reportLongPress(pressed);
    }
    this.setNeedsDisplay();
  }

  cancelReordering(): void {
    if (this.isReorderingStorage) {
      this.isReorderingStorage = false;
      this.menuDelegate?.menuDidChangeReordering?.(this, false);
      this.reportGestureState();
      this.setNeedsDisplay();
    }
  }

  /**
   * Where a moved item may go: within its section, among the shown items (not onto the inline fold control, nor onto a
   * create item, which keeps its place: the nearest position before it on the way back is taken).
   */
  targetIndexPathForMove(original: CYLIndexPath, proposed: CYLIndexPath): CYLIndexPath {
    const last = Math.max(0, this.numberOfVisibleItems(original.section) - 1);
    let item: number;
    if (proposed.section === original.section) {
      item = Math.min(proposed.item, last);
    } else {
      item = proposed.section < original.section ? 0 : last;
    }
    while (item !== original.item && this.itemType(makePath(original.section, item)) === CYLMenuItemType.create) {
      item += item > original.item ? -1 : 1;
    }
    return makePath(original.section, item);
  }

  /** `collectionView(_:moveItemAt:to:)`: the data source moves the item; the selection moves with it. */
  moveItem(source: CYLIndexPath, destination: CYLIndexPath): void {
    if ((source.section === destination.section && source.item === destination.item) || !this.canReorder) {
      return;
    }
    this.menuDataSource?.menuMoveItem?.(source, destination);
    const from = source.item;
    const to = destination.item;
    const moved = new Map<string, CYLIndexPath>();
    this.selection.forEach((p: CYLIndexPath) => {
      let item = p.item;
      if (p.section === source.section) {
        if (item === from) {
          item = to;
        } else if (from < to && item > from && item <= to) {
          item -= 1;
        } else if (from > to && item >= to && item < from) {
          item += 1;
        }
      }
      moved.set(key(p.section, item), makePath(p.section, item));
    });
    this.selection = moved;
    this.menuDelegate?.menuDidMoveItem?.(this, source, destination);
    // The new order survives a relaunch when the list has a cache.
    this.saveEditableSectionsToCache();
    if (this.tagMoveHandler !== undefined && this.tagDataSourceStorage !== undefined &&
      this.menuDataSource === this.tagDataSourceStorage) {
      this.tagMoveHandler(from, to);
    }
    this.reloadMenuData();
  }

  /** The item at a point of the list's content (below the title), or undefined. */
  indexPathAtPoint(x: number, y: number): CYLIndexPath | undefined {
    for (const section of this.layoutSections()) {
      for (const frame of section.items) {
        if (!frame.isFoldCell && x >= frame.x && x < frame.x + frame.width && y >= frame.y &&
          y < frame.y + frame.height) {
          return makePath(frame.section, frame.item);
        }
      }
    }
    return undefined;
  }

  reportLongPress(indexPath: CYLIndexPath): void {
    this.menuDelegate?.menuDidLongPressItem?.(this, indexPath);
    const tag = this.tagAt(indexPath);
    if (tag !== undefined) {
      this.tagLongPressHandlerStorage?.(indexPath.item, tag);
    }
  }

  private reportSelectedDrag(indexPath: CYLIndexPath): void {
    this.menuDelegate?.menuDidBeginDraggingSelectedItem?.(this, indexPath);
    const tag = this.tagAt(indexPath);
    if (tag !== undefined) {
      this.selectedTagDragHandler?.(indexPath.item, tag);
    }
  }

  /** Whether a long press is reported for an item (the delegate or `tagLongPressHandler` handles it). */
  reportsLongPress(indexPath: CYLIndexPath): boolean {
    return this.menuDelegate?.menuDidLongPressItem !== undefined ||
      (this.tagLongPressHandlerStorage !== undefined && this.tagAt(indexPath) !== undefined);
  }

  // MARK: Data source queries

  numberOfSections(): number {
    return this.titles.length;
  }

  /** `collectionView(_:numberOfItemsInSection:)`: the visible items and the inline fold control. */
  numberOfDisplayedItems(section: number): number {
    return this.numberOfVisibleItems(section) + (this.showsInlineFoldCell(section) ? 1 : 0);
  }

  /** The title an item shows ("新建标签：<name>" for a create item). */
  titleForItem(indexPath: CYLIndexPath): string {
    return this.isValid(indexPath) ? this.titles[indexPath.section][indexPath.item] : '';
  }

  isValid(indexPath: CYLIndexPath): boolean {
    return indexPath.section >= 0 && indexPath.section < this.titles.length && indexPath.item >= 0 &&
      indexPath.item < this.titles[indexPath.section].length;
  }

  isEnabled(indexPath: CYLIndexPath): boolean {
    return this.menuDataSource === undefined || CYLMenuDefaults.isEnabled(this.menuDataSource, indexPath);
  }

  isDeletable(indexPath: CYLIndexPath): boolean {
    if (this.itemType(indexPath) === CYLMenuItemType.create) {
      return false;
    }
    const source = this.menuDataSource;
    if (this.isEditingStorage && this.sectionAllowsEditing(indexPath.section)) {
      // Editing: every item of an editable section, unless the data source decides.
      return source === undefined || source.menuItemIsDeletable === undefined || source.menuItemIsDeletable(indexPath);
    }
    return source !== undefined && CYLMenuDefaults.isDeletable(source, indexPath);
  }

  /**
   * True for a tag with no title and nothing else to show: no icon, animation, badge or background image. Being deletable
   * shows nothing by itself, so a deletable blank tag is empty too; editing shows one the data source says is deletable
   * (`menuItemIsDeletable`), so the user can see and delete it. A source that does not say shows none.
   * It keeps its index path but is not displayed, and takes no room in its row. A title of spaces is a title.
   */
  private isEmptyItem(indexPath: CYLIndexPath): boolean {
    const source = this.menuDataSource;
    return this.titles[indexPath.section][indexPath.item].length === 0 &&
      this.itemType(indexPath) !== CYLMenuItemType.create && this.imageForItem(indexPath) === undefined &&
      this.selectedImageForItem(indexPath) === undefined && this.animationURLForItem(indexPath) === undefined &&
      this.badgeValueForItem(indexPath) === undefined &&
      source?.menuStyleForItem?.(indexPath)?.normalAppearance.backgroundImage === undefined &&
      !(this.isEditingStorage && source !== undefined && CYLMenuDefaults.isDeletable(source, indexPath));
  }

  isExclusive(indexPath: CYLIndexPath): boolean {
    return this.menuDataSource !== undefined && CYLMenuDefaults.isExclusive(this.menuDataSource, indexPath);
  }

  isSelectable(indexPath: CYLIndexPath): boolean {
    // Editing: a tap reports the item (`menuDidSelectItem`) without changing the selection.
    return !this.isEditingStorage && this.itemType(indexPath) !== CYLMenuItemType.create &&
      (this.menuDataSource === undefined || CYLMenuDefaults.isSelectable(this.menuDataSource, indexPath));
  }

  itemType(indexPath: CYLIndexPath): CYLMenuItemType {
    return this.menuDataSource === undefined ? CYLMenuItemType.tag :
    CYLMenuDefaults.itemType(this.menuDataSource, indexPath);
  }

  imageForItem(indexPath: CYLIndexPath): CYLImage | undefined {
    if (this.itemType(indexPath) === CYLMenuItemType.create) {
      return CYLTagCreateItem.plusImage;
    }
    return this.menuDataSource?.menuImageForItem?.(indexPath) ?? this.defaultTagImage;
  }

  /** The item's badge: undefined none, '' a dot. */
  badgeValueForItem(indexPath: CYLIndexPath): string | undefined {
    return this.menuDataSource?.menuBadgeValueForItem?.(indexPath);
  }

  badgeAttributesForItem(indexPath: CYLIndexPath): Record<string, Object> | undefined {
    return this.menuDataSource?.menuBadgeAttributesForItem?.(indexPath);
  }

  badgeAccessibilityLabelForItem(indexPath: CYLIndexPath): string | undefined {
    return this.menuDataSource?.menuBadgeAccessibilityLabelForItem?.(indexPath);
  }

  private badgeMetricsForItem(indexPath: CYLIndexPath): CYLTagBadgeMetrics {
    return CYLTagBadgeMetrics.of(this.badgeValueForItem(indexPath), this.badgeAttributesForItem(indexPath));
  }

  selectedImageForItem(indexPath: CYLIndexPath): CYLImage | undefined {
    return this.menuDataSource?.menuSelectedImageForItem?.(indexPath);
  }

  animationURLForItem(indexPath: CYLIndexPath): string | undefined {
    return this.menuDataSource?.menuAnimationURLForItem?.(indexPath);
  }

  animationRestingProgressForItem(indexPath: CYLIndexPath): number {
    return this.menuDataSource?.menuAnimationRestingProgressForItem?.(indexPath) ?? 0;
  }

  accessibilityHintForItem(indexPath: CYLIndexPath): string | undefined {
    // A screen-reader user rarely long-presses: the subtitle is the hint when the data source gives none.
    return this.menuDataSource?.menuAccessibilityHintForItem?.(indexPath) ?? this.subtitleForItem(indexPath);
  }

  /**
   * The item's own look, or its section's; with `menuKeepsImageSizeForItem` the same look with `imageSize` the image's
   * own size (`CYLImageOwnSize`; the style's size when it cannot be read), made once per base style and size. An
   * animated icon keeps its size. The measured width and the drawn icon both read `imageSize`, so they agree.
   */
  styleForItem(indexPath: CYLIndexPath): CYLMenuStyle {
    const resolved = this.resolvedStyleForItem(indexPath);
    if (this.menuDataSource?.menuKeepsImageSizeForItem?.(indexPath) !== true) {
      return resolved;
    }
    const own = CYLImageOwnSize.sizeOf(this.imageForItem(indexPath));
    if (own === undefined || (own.width === resolved.imageSize.width && own.height === resolved.imageSize.height)) {
      return resolved;
    }
    const key = `${own.width}x${own.height}`;
    let sizes = this.ownImageSizeStyles.get(resolved);
    if (sizes === undefined) {
      sizes = new Map<string, CYLMenuStyle>();
      this.ownImageSizeStyles.set(resolved, sizes);
    }
    const cached = sizes.get(key);
    if (cached !== undefined) {
      return cached;
    }
    const style = resolved.copy();
    if (style.animationSize.width === 0 && style.animationSize.height === 0) {
      style.animationSize = style.resolvedAnimationSize;
    }
    style.imageSize = own;
    sizes.set(key, style);
    return style;
  }

  private resolvedStyleForItem(indexPath: CYLIndexPath): CYLMenuStyle {
    const own = this.menuDataSource?.menuStyleForItem?.(indexPath);
    if (own !== undefined) {
      return own;
    }
    const sectionStyle = this.styleForSection(indexPath.section);
    if (this.itemType(indexPath) !== CYLMenuItemType.create) {
      return this.themeStyle(indexPath, sectionStyle);
    }
    if (this.createItemStyle !== undefined && this.createItemStyle.base === sectionStyle) {
      return this.createItemStyle.style;
    }
    const outlined = CYLTagCreateItem.outlinedStyle(sectionStyle);
    this.createItemStyle = new CYLStyleCacheEntry(sectionStyle, outlined);
    return outlined;
  }

  /** The section's own look, or the list's style. */
  styleForSection(section: number): CYLMenuStyle {
    return this.menuDataSource?.menuStyleForSection?.(section) ?? this.styleStorage;
  }

  showsMoreButton(section: number): boolean {
    return this.menuDataSource !== undefined && CYLMenuDefaults.showsMoreButton(this.menuDataSource, section);
  }

  /** The More button's label: the data source's, else "<section title> 更多". */
  moreButtonAccessibilityLabel(section: number): string {
    const label = this.menuDataSource?.menuAccessibilityLabelForMoreButtonInSection?.(section) ?? '';
    if (label.length > 0) {
      return label;
    }
    const title = this.menuDataSource?.menuTitleForSection(section) ?? '';
    const more = CYLMenuLocalizedString('CYLMenuMoreActions');
    return title.length === 0 ? more : `${title} ${more}`;
  }

  private themeStyle(indexPath: CYLIndexPath, baseStyle: CYLMenuStyle): CYLMenuStyle {
    if (this.colorThemeStorage === CYLTagColorTheme.none) {
      return baseStyle;
    }
    const k = key(indexPath.section, indexPath.item);
    const cached = this.themeStyles.get(k);
    if (cached !== undefined && cached.base === baseStyle) {
      return cached.style;
    }
    const seed = indexPath.item + indexPath.section * 7;
    const colors = CYLTagColors.fromTheme(this.colorThemeStorage, seed);
    const style = colors !== undefined ? colors.styleByApplying(baseStyle) : baseStyle;
    this.themeStyles.set(k, new CYLStyleCacheEntry(baseStyle, style));
    return style;
  }

  /** One of `tags` when the list shows them. */
  tagAt(indexPath: CYLIndexPath): CYLTag | undefined {
    const source = this.tagDataSourceStorage;
    if (source === undefined || this.menuDataSource !== source || indexPath.section !== 0) {
      return undefined;
    }
    const tags = source.tags;
    return indexPath.item >= 0 && indexPath.item < tags.length ? tags[indexPath.item] : undefined;
  }

  private showTags(): CYLTagDataSource {
    const source = this.tagDataSource;
    if (this.menuDataSource !== source) {
      this.menuDataSource = source;
      this.showsSectionHeadersStorage = false;
      this.selectionMode = CYLMenuSelectionMode.none;
    }
    return source;
  }

  // MARK: Measurement

  get itemHeight(): number {
    return CYLTagButtonMetrics.height(this.styleStorage, this.fontScale);
  }

  /** `maxItemHeight`, at least 1. */
  private get itemHeightLimit(): number {
    return Math.max(1, this.maxItemHeightStorage);
  }

  /** The height of a tag with no wrapped title or own style: the list's item height, within `maxItemHeight`. */
  private get cappedItemHeight(): number {
    return Math.min(this.itemHeight, this.itemHeightLimit);
  }

  private get foldControlIsInHeader(): boolean {
    const p = this.foldControlStorage.position;
    return p === CYLMenuFoldControlPosition.headerTrailing || p === CYLMenuFoldControlPosition.headerLeading;
  }

  private get foldControlIsInFooter(): boolean {
    return this.foldControlStorage.position === CYLMenuFoldControlPosition.footer;
  }

  private get foldControlIsInline(): boolean {
    return this.foldControlStorage.position === CYLMenuFoldControlPosition.tail;
  }

  isInlineFoldCell(indexPath: CYLIndexPath): boolean {
    return this.showsInlineFoldCell(indexPath.section) &&
      indexPath.item === this.numberOfVisibleItems(indexPath.section);
  }

  inlineFoldSize(section: number, expanded: boolean): CYLSize {
    const control = this.displayedFoldControl;
    const size = CYLTagFoldMetrics.inlineSize(control, this.styleForSection(section), expanded, this.fontScale);
    // `maxItemHeight` cuts the row's height, so an icon-only control is cut in width too and stays round.
    if (size.height <= this.itemHeightLimit || control.titleWhenExpanded(expanded) !== undefined) {
      return size;
    }
    const custom = Number.isFinite(control.minimumWidth) ? control.minimumWidth : 0;
    return new CYLSize(Math.max(this.itemHeightLimit, custom), size.height);
  }

  foldSize(expanded: boolean): CYLSize {
    return CYLTagFoldMetrics.size(this.foldControlStorage, expanded, this.fontScale);
  }

  /**
   * The header's inner width at the list width `width` (default the list width): the width between the header edges
   * (the tag column: the width minus the leading and trailing header edges).
   */
  headerInnerWidth(width: number = this.layoutWidth): number {
    const edges = this.headerEdgeInsets(width);
    return Math.max(0, width - edges[0] - edges[1]);
  }

  /**
   * The fold control's size in a header. Its width is the same collapsed and expanded (so the title room never changes
   * when toggling): the wider of the two natural widths, at most `CYLHeaderFoldAloneMaxFraction` of the header's inner
   * width, or `CYLHeaderFoldSharedMaxFraction` when `section` also shows a More button, a clear button or an accessory.
   * The title keeps the rest and is the one that shrinks. `section` -1 (the default) means the fold control alone.
   */
  headerFoldSize(expanded: boolean, width: number = this.layoutWidth, section: number = -1): CYLSize {
    const height = this.foldSize(expanded).height;
    const natural = Math.max(this.foldSize(false).width, this.foldSize(true).width);
    const inner = this.headerInnerWidth(width);
    if (inner <= 0) {
      return new CYLSize(natural, height);
    }
    const shared = section >= 0 && this.headerSharesRowWithFold(section);
    const fraction = shared ? CYLHeaderFoldSharedMaxFraction : CYLHeaderFoldAloneMaxFraction;
    return new CYLSize(Math.min(natural, inner * fraction), height);
  }

  /** Whether `section`'s header row also shows a More button, a clear button or an accessory (the fold's smaller cap). */
  private headerSharesRowWithFold(section: number): boolean {
    return this.showsMoreButton(section) || this.showsClearButton(section) || this.showsHeaderAccessory(section);
  }

  /** Whether `section`'s header shows an accessory view (`menuAccessoryViewForSection`). */
  showsHeaderAccessory(section: number): boolean {
    return this.menuDataSource?.menuAccessoryViewForSection?.(section) !== undefined;
  }

  /**
   * The most width a header accessory takes: `CYLHeaderAccessoryMaxFraction` of the inner width, 0 when `section` has no
   * accessory. An accessory has no measured width on HarmonyOS (it is a builder), so this cap is what the room math
   * reserves for it and what the render constrains it to.
   */
  headerAccessoryMaxWidth(section: number, width: number = this.layoutWidth): number {
    return this.showsHeaderAccessory(section) ? this.headerInnerWidth(width) * CYLHeaderAccessoryMaxFraction : 0;
  }

  get footerHeight(): number {
    return Math.max(FOOTER_HEIGHT, this.foldSize(false).height);
  }

  /**
   * The header's height: `headerHeight`, a line of the title plus its padding, or the fold control, whichever is most.
   * With `headerMaxLines` above 1 and a `section`, a title that wraps at the width left of the header's other views makes
   * it taller (the wrapped lines, up to the limit, plus the padding). `section` -1 (the default) is the one-line height.
   * A fold control in the header counts only where it is shown: `foldable` says whether the section can fold at `width`
   * (default: `canFoldSection(section)`, and true for no section), so an unfoldable section reserves nothing for it.
   */
  headerHeight(section: number = -1, width: number = this.layoutWidth, foldable?: boolean): number {
    const foldShown = this.foldControlIsInHeader && (foldable ?? (section < 0 || this.canFoldSection(section)));
    const foldHeight = foldShown ? this.foldSize(false).height : 0;
    if (!this.showsSectionHeadersStorage) {
      return foldHeight;
    }
    const font = this.styleStorage.headerFontFor(this.fontScale);
    const sizedToText = this.headerIsSizedToText();
    const padding = sizedToText ? HEADER_BOARD_TITLE_PADDING : HEADER_VERTICAL_PADDING;
    const minimum = !sizedToText || this.styleStorage.isHeaderHeightSet ? this.styleStorage.headerHeight : 0;
    const oneLine = Math.max(minimum, Math.ceil(CYLTagButtonMetrics.lineHeight(font)) + padding, foldHeight);
    const maxLines = this.styleStorage.headerMaxLines;
    if (maxLines <= CYLHeaderTitleMaxLines.single || section < 0 || width <= 0) {
      return oneLine;
    }
    const title = this.menuDataSource?.menuTitleForSection?.(section) ?? '';
    if (title.length === 0) {
      return oneLine;
    }
    const text = CYLTagButtonMetrics.wrappedTextHeight(title, font, this.headerTitleRoom(section, width, foldShown), maxLines);
    return Math.max(oneLine, Math.ceil(text) + padding);
  }

  /**
   * Whether the header is sized to its text: under `insetGrouped` with no header divider (`headerSeparatorStyle` none) it
   * is the title lines plus `HEADER_BOARD_TITLE_PADDING` (never below the fold control), and the board follows it
   * closely; with the divider, or in the plain style, the fixed `headerHeight` band stays.
   */
  private headerIsSizedToText(): boolean {
    return this.styleStorage.isInsetGrouped && this.styleStorage.headerSeparatorStyle === CYLHeaderSeparatorStyle.none;
  }

  /**
   * The distance from the bottom of the header of `section` (`header` tall) to the board's top (the card):
   * `HEADER_BOARD_SPACING` below a header sized to its text, or when the first section shows none and the list's title
   * is its header (`titleIsBoardHeader`); else the section's top inset. The one place it comes from: the frames, the
   * section height and the content height all read it.
   */
  private headerToBoardOffset(header: number, section: number): number {
    return this.headerIsSizedToText() && (header > 0 || (section === 0 && this.titleIsBoardHeader(header))) ?
      HEADER_BOARD_SPACING : this.styleStorage.sectionInsets.top;
  }

  /**
   * The title's maximum width in `section`'s header at the list width `width`: the inner width less the fixed views of
   * the row (indicator bar, section icon, clear button, More button, accessory, fold control) and `HEADER_ITEM_SPACING`
   * for each of them, at least one em of the header font (and 1). With no other view it is the inner width. The title
   * wraps to `headerMaxLines` at exactly this width. The one function the header height and the render both use (the
   * frame's `headerTitleWidth`). `foldShown` says whether the fold control is in the header (default: the section's
   * header shows it).
   */
  headerTitleRoom(section: number, width: number = this.layoutWidth, foldShown?: boolean): number {
    const style = this.styleStorage;
    const font = style.headerFontFor(this.fontScale);
    const showsFold = foldShown ?? this.showsHeaderFoldControl(section);
    let room = this.headerInnerWidth(width);
    if (showsFold) {
      room -= this.headerFoldSize(false, width, section).width + HEADER_ITEM_SPACING;
    }
    if (style.headerIndicatorColor !== undefined) {
      room -= style.headerIndicatorSize.width + HEADER_ITEM_SPACING;
    }
    if (this.menuDataSource?.menuImageForSection?.(section) !== undefined) {
      room -= style.headerIndicatorSize.height + HEADER_ITEM_SPACING;
    }
    if (this.showsMoreButton(section)) {
      room -= HEADER_MORE_BUTTON_SIDE + HEADER_ITEM_SPACING;
    }
    if (this.showsClearButton(section)) {
      room -= Math.ceil(CYLTagButtonMetrics.lineHeight(font)) + HEADER_ITEM_SPACING;
    }
    if (this.showsHeaderAccessory(section)) {
      room -= this.headerAccessoryMaxWidth(section, width) + HEADER_ITEM_SPACING;
    }
    return Math.max(HEADER_TITLE_MIN_WIDTH_FLOOR, font.size, room);
  }

  /**
   * The section's column at the list width `width`: the list width minus `sectionInsets` (x and width; y and height are
   * 0). The card, the header band and the divider span it. The one place the column comes from.
   */
  private columnAt(width: number): CYLRect {
    const insets = this.physical(this.styleStorage.sectionInsets);
    return new CYLRect(insets.left, 0, Math.max(0, width - insets.left - insets.right), 0);
  }

  /**
   * The card's padding around the tags under `insetGrouped`, else none: `sectionContentInsets`. It never depends on
   * `sectionBoardInset`: the tag column (and the header's title and fold control, which share it) is the section column
   * minus these leading and trailing parts, whatever the board inset is.
   */
  private cardInsets(): CYLEdgeInsets {
    const style = this.styleStorage;
    if (!style.isInsetGrouped) {
      return CYLEdgeInsets.ZERO;
    }
    return this.physical(style.sectionContentInsets);
  }

  /**
   * The board's column (the card, the header band and the divider) at the layout width: the tag column extended outward by
   * one value on both sides. `sectionBoardInset` unset extends it by the card's leading and trailing padding, so the board
   * spans the section column (the default look); a set value, 0 included, replaces both. A value above the default can
   * push the board past the list's margin (accepted). Outside `insetGrouped` it is the section column. y and height are 0.
   */
  private boardColumnAt(width: number): CYLRect {
    const column = this.columnAt(width);
    const style = this.styleStorage;
    const boardInset = style.sectionBoardInset;
    if (!style.isInsetGrouped || boardInset === undefined) {
      return column;
    }
    const card = this.cardInsets();
    const tagWidth = Math.max(0, column.width - card.left - card.right);
    return new CYLRect(column.x + card.left - boardInset, 0, tagWidth + 2 * boardInset, 0);
  }

  /** The section's column at the current layout width (`sectionInsets` taken off the list width). */
  contentColumn(section: number): CYLRect {
    return this.columnAt(this.layoutWidth);
  }

  /**
   * The board (the card) of `insetGrouped`: the tag column widened by `sectionBoardInset` on each side, which is
   * `contentColumn(section)` when the inset is unset. The header band and the divider span it too. Plain:
   * `contentColumn(section)`.
   */
  boardColumn(section: number): CYLRect {
    return this.boardColumnAt(this.layoutWidth);
  }

  /**
   * The tag column: `contentColumn(section)`, narrowed by the card's padding under `insetGrouped` (never by `sectionBoardInset`). Every
   * tag width, row count, fold decision, height and frame takes its width and x from here.
   */
  tagColumn(section: number): CYLRect {
    const column = this.contentColumn(section);
    const card = this.cardInsets();
    return new CYLRect(column.x + card.left, 0, Math.max(0, column.width - card.left - card.right), 0);
  }

  private contentWidth(width: number): number {
    const column = this.columnAt(width);
    const card = this.cardInsets();
    return Math.max(0, column.width - card.left - card.right);
  }

  /**
   * The distances from the list's leading and trailing edges to a header's title and fold control: the tags' edges inside
   * the card (`insetGrouped`: the header and the tags share one content column), the band's edges plus
   * `headerContentInsets` (a plain header with a band), else `headerHorizontalInset`.
   */
  private headerEdgeInsets(width: number = this.layoutWidth): number[] {
    const style = this.styleStorage;
    const column = this.columnAt(width);
    const rest = Math.max(0, width - column.x - column.width);
    if (style.isInsetGrouped) {
      const card = this.cardInsets();
      return [column.x + card.left, rest + card.right];
    }
    if (style.headerBackgroundColor !== undefined) {
      const bandInsets = this.physical(style.headerContentInsets);
      return [column.x + bandInsets.left, rest + bandInsets.right];
    }
    return [style.headerHorizontalInset, style.headerHorizontalInset];
  }

  private widths(contentWidth: number): number[][] {
    return this.titles.map((items: string[], section: number): number[] => {
      const perRow = Math.trunc(this.styleForSection(section).numberOfItemsPerRow);
      // With the tail control no tag is narrower than it (unverified).
      const least = this.foldControlIsInline ? this.inlineFoldSize(section, false).width : 0;
      return items.map((title: string, item: number): number => {
        if (this.isEmptyItem(makePath(section, item))) {
          return CYLHiddenItemWidth;
        }
        if (perRow > 0) {
          return Math.min(this.gridItemWidth(contentWidth, perRow), contentWidth);
        }
        const p = makePath(section, item);
        const itemStyle = this.styleForItem(p);
        const iconSize = CYLTagButtonMetrics.iconSize(this.imageForItem(p), this.animationURLForItem(p) !== undefined,
          itemStyle);
        const deletable = this.isDeletable(p);
        const measured = this.badgeMetricsForItem(p);
        // An inline badge sits after the title: the icon and the title need no room for it.
        const inline = measured.inlineSpace(itemStyle, itemStyle.displayedTitle(title).length > 0, iconSize);
        const badge = measured.placed(inline);
        const width = CYLTagButtonMetrics.width(title, badge.slot(iconSize), deletable, itemStyle, this.fontScale,
          deletable && this.isRenamable(p)) + badge.widthAfterTitle(iconSize) + inline;
        const floored = Math.max(width, least);
        // Before the list knows its width (0), a tag keeps its own width: clamping to 0 drew every tag as a hairline.
        return contentWidth > 0 ? Math.min(floored, contentWidth) : floored;
      });
    });
  }

  /**
   * Each item's height; an item whose style wraps its title (`CYLMenuStyle.titleWraps`) is measured at its width in
   * `widths`, so a long title that wraps gets a taller cell (iOS `measureItemHeights(widths:contentWidth:)`). Each height
   * is limited to `maxItemHeight`, then every tag of a row (the rows `rowsFor` makes at `contentWidth`) gets the height
   * of the row's tallest tag.
   */
  private measureItemHeights(widths: number[][], contentWidth: number): number[][] {
    return this.alignedToRows(this.ownItemHeights(widths), this.rowsFor(widths, contentWidth));
  }

  /** Limits each height to `maxItemHeight` and stretches every tag of a row (`sectionRows`: items per row) to the row's tallest. */
  private alignedToRows(own: number[][], sectionRows: number[][]): number[][] {
    return own.map((heights: number[], section: number): number[] =>
    this.alignRows(heights.map((height: number): number => Math.min(height, this.itemHeightLimit)),
      sectionRows[section] ?? []));
  }

  /** Stretches every height of a row (`rows`: items per row) to the row's tallest. */
  private alignRows(heights: number[], rows: number[]): number[] {
    const aligned = heights.slice();
    let start = 0;
    rows.forEach((count: number) => {
      const end = Math.min(start + count, aligned.length);
      if (end > start) {
        const tallest = Math.max(...aligned.slice(start, end));
        for (let i = start; i < end; i++) {
          aligned[i] = tallest;
        }
      }
      start = end;
    });
    return aligned;
  }

  /**
   * The displayed rows of a section at `contentWidth`: its first `visible` items and the inline fold cell (`fold`), last.
   * The cell joins the last row only at its round width (`foldRoom`), else it is a row of its own at its base width and
   * height; the last shown tag may be narrowed to leave the cell its room. Each row's tags, the cell included, get the
   * height of the row's tallest (limited to `maxItemHeight`).
   */
  private displayedLayout(section: number, widths: number[], own: number[], visible: number, fold: CYLSize,
    contentWidth: number): CYLDisplayedRows {
    const shownWidths = widths.slice(0, visible);
    const heights = own.slice(0, visible).map((height: number): number => Math.min(height, this.itemHeightLimit));
    const room = this.foldRoom(section, widths, own, visible, fold, contentWidth);
    if (room.item >= 0) {
      shownWidths[room.item] = room.width;
      heights[room.item] = Math.min(room.height, this.itemHeightLimit);
    }
    shownWidths.push(room.foldWidth);
    heights.push(Math.min(fold.height, this.itemHeightLimit));
    const sectionRows = this.displayedRows(shownWidths, room.joinsLastRow, contentWidth);
    return new CYLDisplayedRows(this.alignRows(heights, sectionRows), sectionRows);
  }

  /**
   * The rows of a section's displayed items: `widths` are its tags (blank ones included) with the inline fold cell last.
   * The tags make their rows (`rowsFor`); the cell joins the last row when `joinsLastRow` (`foldRoom` checked that it
   * fits there at these widths), else it is a row of its own.
   */
  private displayedRows(widths: number[], joinsLastRow: boolean, contentWidth: number): number[] {
    const rows = this.rowsFor([widths.slice(0, widths.length - 1)], contentWidth)[0] ?? [];
    if (rows.length === 0) {
      // No tag is shown, so the cell is the only item (the blank tags take no height).
      return [widths.length];
    }
    if (joinsLastRow) {
      rows[rows.length - 1] += 1;
    } else {
      rows.push(1);
    }
    return rows;
  }

  /**
   * The inline fold cell's width on a row of tags of `rowHeights`: the row stretches its height to the tallest, so it
   * is at least that wide and an icon-only control stays round (iOS `inlineFoldWidth(_:rowHeights:)`).
   */
  private inlineFoldWidth(fold: CYLSize, rowHeights: number[]): number {
    const tallest = rowHeights.reduce((a: number, b: number): number => Math.max(a, b), 0);
    return Math.max(fold.width, Math.min(tallest, this.itemHeightLimit));
  }

  /**
   * The inline fold cell's room beside a collapsed section's last row (its first `visible` items, `widths` and own
   * heights `own`). The cell is as wide as the row's tallest (`inlineFoldWidth`) when that still fits beside the row's
   * tags: it joins the row (`joinsLastRow`). When it does not fit, the last shown tag (`foldNarrowableItem`) is
   * narrowed to leave the cell the room, re-measured, and the cell reserves its final width (at most
   * `FOLD_NARROW_PASSES` passes); the narrowed tag must still share the last row with the cell. Refused when the tag
   * would be narrower than the cell's own width (`controlWidth`), the passes do not settle or the narrowed tag leaves
   * the row: the tags keep their widths and the cell is a row of its own at its base width and height. An expanded
   * section shows every item, so nothing is narrowed.
   */
  private foldRoom(section: number, widths: number[], own: number[], visible: number, fold: CYLSize,
    contentWidth: number): CYLFoldNarrowedTag {
    const room = new CYLFoldNarrowedTag();
    const spacing = this.styleStorage.interitemSpacing;
    const rows = this.rowsFor([widths.slice(0, visible)], contentWidth)[0] ?? [];
    const rowStart = visible - (rows.length > 0 ? rows[rows.length - 1] : 0);
    let used = 0;
    widths.slice(rowStart, visible).forEach((width: number) => {
      used += width === CYLHiddenItemWidth ? 0 : width + spacing;
    });
    const rowHeights = own.slice(rowStart, visible);
    const stretched = this.inlineFoldWidth(fold, rowHeights);
    if (used + stretched <= contentWidth) {
      room.foldWidth = stretched;
      room.joinsLastRow = true;
      return room;
    }
    // Refused or not settled: the cell is a row of its own at its base width and height, never at its round width.
    room.foldWidth = fold.width;
    const item = this.foldNarrowableItem(section, widths, visible);
    if (item < rowStart) {
      return room;
    }
    let controlWidth = stretched;
    for (let pass = 0; pass < FOLD_NARROW_PASSES; pass++) {
      const width = Math.floor(contentWidth - spacing - controlWidth);
      // Narrowing only ever shortens the tag: one that already leaves the cell its room keeps its width (the room is not
      // floored for this test).
      if (width < controlWidth || widths[item] <= contentWidth - spacing - controlWidth) {
        return room;
      }
      const height = this.ownItemHeight(section, item, width);
      rowHeights[item - rowStart] = height;
      const next = this.inlineFoldWidth(fold, rowHeights);
      if (next <= controlWidth) {
        // The narrowed tag is shorter, so it may move up onto the row before: then the cell does not fit beside it.
        const narrowed = widths.slice(0, visible);
        narrowed[item] = width;
        if (this.fitsLastRow(narrowed, controlWidth, contentWidth)) {
          room.item = item;
          room.width = width;
          room.height = height;
          room.foldWidth = controlWidth;
          room.joinsLastRow = true;
        }
        return room;
      }
      controlWidth = next;
    }
    return room;
  }

  /**
   * Whether a cell `cellWidth` wide fits on the last row of `widths` (the section's tags, blank ones included) at
   * `contentWidth`, as `rowsFor` places it: that row's tags with their spacing, then the cell.
   */
  private fitsLastRow(widths: number[], cellWidth: number, contentWidth: number): boolean {
    const rows = this.rowsFor([widths], contentWidth)[0] ?? [];
    if (rows.length === 0) {
      return true;
    }
    const spacing = this.styleStorage.interitemSpacing;
    let used = 0;
    widths.slice(widths.length - rows[rows.length - 1]).forEach((width: number) => {
      used += width === CYLHiddenItemWidth ? 0 : width + spacing;
    });
    return used + cellWidth <= contentWidth;
  }

  /**
   * The last shown tag the inline fold cell narrows: the last shown tag that is not blank (a blank tag takes no room
   * and is not shown), when its title is not empty. -1: none, or the section is expanded (`visible` is all its items).
   */
  private foldNarrowableItem(section: number, widths: number[], visible: number): number {
    if (visible >= widths.length) {
      return -1;
    }
    for (let item = visible - 1; item >= 0; item--) {
      if (widths[item] !== CYLHiddenItemWidth) {
        return this.titles[section][item].length > 0 ? item : -1;
      }
    }
    return -1;
  }

  /** The height of displayed rows with the spacing between them. */
  private rowsHeight(layout: CYLDisplayedRows): number {
    let total = 0;
    let start = 0;
    layout.rows.forEach((count: number) => {
      total += layout.heights[start] ?? this.cappedItemHeight;
      start += count;
    });
    return total + Math.max(0, layout.rows.length - 1) * this.styleStorage.lineSpacing;
  }

  /** Each tag's own height, before `maxItemHeight` and the alignment of its row. */
  private ownItemHeights(widths: number[][]): number[][] {
    return this.titles.map((items: string[], section: number): number[] => items.map((_title: string,
      item: number): number => this.ownItemHeight(section, item, widths[section]?.[item] ?? 0)));
  }

  /**
   * One tag's own height at `width` (`CYLHiddenItemWidth`: a blank tag, 0 high). A title that wraps (`titleWraps`) is
   * measured at that width, so a tag narrowed beside the inline fold cell (`foldRoom`) is taller.
   */
  private ownItemHeight(section: number, item: number, width: number): number {
    if (width === CYLHiddenItemWidth) {
      return 0;
    }
    const listHeight = this.itemHeight;
    const title = this.titles[section][item];
    const p = makePath(section, item);
    const itemStyle = this.styleForItem(p);
    const measured = this.badgeMetricsForItem(p);
    const iconSize = CYLTagButtonMetrics.iconSize(this.imageForItem(p), this.animationURLForItem(p) !== undefined,
      itemStyle);
    const inline = measured.inlineSpace(itemStyle, itemStyle.displayedTitle(title).length > 0, iconSize);
    // An inline badge taller than the tag makes it taller; beside the title it adds no height otherwise.
    const inlineHeight = inline > 0 ? Math.ceil(measured.size.height) : 0;
    const badge = measured.placed(inline);
    const wraps = itemStyle.titleWraps && width > 0;
    if (!wraps && badge.isEmpty) {
      // A tag with a look of its own (an own-size image, a style from the data source): the icon beside the title
      // counts too, as `heightForTitle` does (PR #76 review).
      return Math.max(inlineHeight, itemStyle === this.styleStorage ? listHeight :
      Math.max(listHeight, CYLTagButtonMetrics.height(itemStyle, this.fontScale),
        CYLTagButtonMetrics.heightForTitle(title, iconSize, itemStyle, this.fontScale)));
    }
    const slot = badge.slot(iconSize);
    const deletable = this.isDeletable(p);
    const content = wraps ? CYLTagButtonMetrics.heightForTitleWidth(title, slot,
      width - badge.widthAfterTitle(iconSize) - inline, deletable, itemStyle, this.fontScale,
      deletable && this.isRenamable(p)) : CYLTagButtonMetrics.heightForTitle(title, slot, itemStyle, this.fontScale);
    return Math.max(listHeight, content, inlineHeight, badge.heightAroundTitle(iconSize, itemStyle, this.fontScale));
  }

  private heightOfRows(rowCount: number, rows: number[], heights: number[]): number {
    let total = 0;
    let item = 0;
    for (let row = 0; row < Math.max(0, rowCount); row++) {
      let rowHeight = this.cappedItemHeight;
      if (row < rows.length) {
        const count = rows[row];
        const end = Math.min(item + count, heights.length);
        for (let i = item; i < end; i++) {
          rowHeight = Math.max(rowHeight, heights[i]);
        }
        item += count;
      }
      total += rowHeight;
    }
    return total + (rowCount > 0 ? (rowCount - 1) * this.styleStorage.lineSpacing : 0);
  }

  private gridItemWidth(contentWidth: number, itemsPerRow: number): number {
    const spacing = this.styleStorage.interitemSpacing;
    return Math.max(1, Math.floor((contentWidth - spacing * (itemsPerRow - 1)) / itemsPerRow));
  }

  /** Items per row, computed in a single pass. */
  private rowsFor(widths: number[][], contentWidth: number): number[][] {
    const spacing = this.styleStorage.interitemSpacing;
    return widths.map((sectionWidths: number[]): number[] => {
      const sectionRows: number[] = [];
      let used = 0;
      let count = 0;
      let shown = 0;
      sectionWidths.forEach((width: number) => {
        // A hidden item is in a row's count but takes no room and no spacing; a section of them has no row.
        if (width !== CYLHiddenItemWidth) {
          if (shown > 0 && used + spacing + width > contentWidth) {
            sectionRows.push(count);
            used = 0;
            count = 0;
            shown = 0;
          }
          used += (shown > 0 ? spacing : 0) + width;
          shown += 1;
        }
        count += 1;
      });
      if (shown > 0) {
        sectionRows.push(count);
      }
      return sectionRows;
    });
  }

  private measureIfNeeded(): void {
    const width = this.layoutWidth;
    if (width === this.measuredWidth || (width <= 0 && this.measuredWithoutWidth)) {
      return;
    }
    // A pass without a known width is kept for that state only: the real width always measures again.
    this.measuredWidth = width > 0 ? width : -1;
    this.measuredWithoutWidth = width <= 0;
    const available = this.contentWidth(width);
    this.itemWidths = this.widths(available);
    this.ownHeights = this.ownItemHeights(this.itemWidths);
    this.itemHeights = this.measureItemHeights(this.itemWidths, available);
    this.rows = this.rowsFor(this.itemWidths, available);
  }

  /**
   * Drops the cached item sizes, so the next layout measures again (the view calls it once it has a UI context,
   * replacing sizes estimated before).
   */
  invalidateMeasurements(): void {
    CYLClearMeasuredTextWidths();
    this.measuredWidth = -1;
    this.measuredWithoutWidth = false;
    this.reloadLayout();
  }

  private reloadLayout(): void {
    this.measureIfNeeded();
    this.updateContentHeight();
    this.setNeedsDisplay();
  }

  private updateContentHeight(): void {
    let height: number;
    if (this.layoutWidth > 0) {
      const sections = this.layoutSections();
      const last = sections.length > 0 ? sections[sections.length - 1] : undefined;
      height = Math.ceil(last !== undefined ? last.y + last.height : 0) + this.titleHeight() + this.addItemViewHeight();
    } else {
      height = this.heightThatFitsWidth(0);
    }
    if (Math.abs(height - this.contentHeightStorage) < 0.5) {
      return;
    }
    this.contentHeightStorage = height;
    this.menuDelegate?.menuDidChangeContentHeight?.(this, height);
  }

  private canFold(rowCount: number): boolean {
    // Editing shows every item, so each one can be deleted or dragged.
    if (this.isEditingStorage) {
      return false;
    }
    const folds = this.foldStyleStorage === CYLMenuFoldStyle.truncate ||
      this.foldControlStorage.position !== CYLMenuFoldControlPosition.none;
    return folds && this.defaultVisibleRowsStorage > 0 && rowCount > this.defaultVisibleRowsStorage;
  }

  /**
   * The sections as laid out at the current width (`CYLCollectionViewLeftAlignedLayout`): a header, rows of the
   * visible items (and the inline fold control) aligned by `style.rowAlignment`, each row as tall as its tallest item
   * with its items centered in it, and a footer. Positions are below the title.
   */
  layoutSections(): CYLTagListSectionFrame[] {
    this.measureIfNeeded();
    const style = this.styleStorage;
    const insets = style.sectionInsets;
    const available = this.contentWidth(this.layoutWidth);
    const column = this.boardColumnAt(this.layoutWidth);
    const card = this.cardInsets();
    const originX = this.tagColumn(0).x;
    const headerEdges = this.headerEdgeInsets();
    const spacing = style.interitemSpacing;
    const rowAlignment = this.effectiveRowAlignment();
    const result: CYLTagListSectionFrame[] = [];
    let y = 0;
    for (let section = 0; section < this.titles.length; section++) {
      const frame = new CYLTagListSectionFrame();
      const header = this.headerHeight(section);
      frame.section = section;
      frame.y = y;
      frame.headerHeight = header;
      frame.foldable = this.canFoldSection(section);
      frame.expanded = this.isSectionExpanded(section);
      frame.headerInsetLeft = headerEdges[0];
      frame.headerInsetRight = headerEdges[1];
      frame.isRtl = this.isRtl;
      frame.headerTitleLeadingX = this.isRtl ? this.layoutWidth - headerEdges[1] : headerEdges[0];
      frame.headerTitleWidth = this.headerTitleRoom(section, this.layoutWidth);
      frame.headerAccessoryMaxWidth = this.headerAccessoryMaxWidth(section);
      if (this.showsHeaderFoldControl(section)) {
        // At the right end for `headerTrailing` in ltr and for `headerLeading` in rtl.
        const atRight = (this.foldControlStorage.position === CYLMenuFoldControlPosition.headerTrailing) !== this.isRtl;
        const foldWidth = this.headerFoldSize(frame.expanded, this.layoutWidth, section).width;
        frame.headerFoldX = atRight ? this.layoutWidth - headerEdges[1] - foldWidth : headerEdges[0];
      }
      const visible = this.numberOfVisibleItems(section);
      // The inline fold cell and the room it leaves its last shown tag (`foldRoom`): that tag may be narrowed.
      const inlineFold: CYLSize | undefined = this.showsInlineFoldCell(section) ?
        this.inlineFoldSize(section, frame.expanded) : undefined;
      const room: CYLFoldNarrowedTag = inlineFold !== undefined ? this.foldRoom(section,
        this.itemWidths[section] ?? [], this.ownHeights[section] ?? [], visible, inlineFold, available) :
        new CYLFoldNarrowedTag();
      const cells: CYLTagListItemFrame[] = [];
      for (let item = 0; item < visible; item++) {
        if (this.itemWidths[section]?.[item] === CYLHiddenItemWidth) {
          continue;
        }
        const cell = new CYLTagListItemFrame();
        cell.section = section;
        cell.item = item;
        cell.width = Math.max(1, this.itemWidths[section]?.[item] ?? 0);
        // The displayed rows (the visible items and the inline fold cell) align the own heights below.
        cell.height = Math.min(this.ownHeights[section]?.[item] ?? this.itemHeight, this.itemHeightLimit);
        if (item === room.item) {
          // The last shown tag, narrowed beside the inline fold cell: its width and its height at that width.
          cell.width = Math.max(1, room.width);
          cell.height = Math.min(room.height, this.itemHeightLimit);
        }
        cells.push(cell);
      }
      if (inlineFold !== undefined) {
        const cell = new CYLTagListItemFrame();
        cell.section = section;
        cell.item = visible;
        cell.width = room.foldWidth;
        cell.height = Math.min(inlineFold.height, this.itemHeightLimit);
        cell.isFoldCell = true;
        cells.push(cell);
      }
      const cellWidths: number[] = cells.map((c: CYLTagListItemFrame): number => c.width);
      // The inline fold cell (last) takes the row `displayedRows` gives it, as the section height does.
      const rows = inlineFold !== undefined ? this.displayedRows(cellWidths, room.joinsLastRow, available) :
        (this.rowsFor([cellWidths], available)[0] ?? []);
      const cardY = y + header + this.headerToBoardOffset(header, section);
      let rowY = cardY + card.top;
      let index = 0;
      rows.forEach((count: number, row: number) => {
        const rowCells = cells.slice(index, index + count);
        index += count;
        let rowWidth = 0;
        let rowHeight = 0;
        rowCells.forEach((c: CYLTagListItemFrame, i: number) => {
          rowWidth += (i > 0 ? spacing : 0) + c.width;
          rowHeight = Math.max(rowHeight, c.height);
        });
        // Every tag of a row, the inline fold cell included, is as tall as the row's tallest.
        rowCells.forEach((c: CYLTagListItemFrame) => {
          c.height = rowHeight;
        });
        let x = originX;
        if (rowAlignment === CYLTagRowAlignment.center) {
          x += Math.max(0, Math.floor((available - rowWidth) / 2));
        }
        // A centered row in right to left is the mirror image: the first tag of the row at its right end.
        const trailing = rowAlignment === CYLTagRowAlignment.trailing ||
          (this.isRtl && rowAlignment === CYLTagRowAlignment.center);
        rowCells.forEach((c: CYLTagListItemFrame) => {
          // Trailing (AndroidTagView's container_gravity="right", iOS since 58b2f335): the first tag at the trailing
          // edge, each next one before it.
          c.x = trailing ? originX + available - (x - originX) - c.width : x;
          c.y = rowY + Math.floor((rowHeight - c.height) / 2);
          x += c.width + spacing;
        });
        rowY += rowHeight + (row < rows.length - 1 ? style.lineSpacing : 0);
      });
      frame.items = cells;
      frame.footerHeight = this.showsFooterFoldControl(section) ? this.footerHeight : 0;
      frame.height = (rowY - y) + card.bottom + insets.bottom + frame.footerHeight;
      // A section without items (no tag and no inline fold cell) has no card, as iOS (CYLTagListLayout.cardAttributes); it keeps its space.
      if (style.isInsetGrouped && cells.length > 0) {
        frame.card = new CYLRect(column.x, cardY, column.width, rowY + card.bottom - cardY);
      }
      if (header > 0 && style.headerBackgroundColor !== undefined) {
        frame.headerBand = new CYLRect(column.x, y, column.width, header);
      }
      if (header > 0 && style.headerSeparatorStyle === CYLHeaderSeparatorStyle.line &&
        style.headerSeparatorThickness > 0) {
        const separatorInsets = style.headerSeparatorInsets !== undefined ? this.physical(style.headerSeparatorInsets) :
          undefined;
        const left = separatorInsets !== undefined ? column.x + separatorInsets.left : column.x;
        const right = separatorInsets !== undefined ? column.x + column.width - separatorInsets.right :
          column.x + column.width;
        const thickness = Math.min(style.headerSeparatorThickness, header);
        frame.headerSeparator = new CYLRect(left, y + header - thickness, Math.max(0, right - left), thickness);
      }
      result.push(frame);
      y += frame.height;
    }
    return result;
  }

  // MARK: Selection helpers

  /** Adds `indexPath` and removes the items that the selection mode excludes; returns the removed ones. */
  private applySelection(indexPath: CYLIndexPath): CYLIndexPath[] {
    const exclusive = this.isExclusive(indexPath);
    const removed: CYLIndexPath[] = [];
    this.selection.forEach((other: CYLIndexPath) => {
      if (other.section === indexPath.section && other.item !== indexPath.item &&
        (this.selectionModeStorage === CYLMenuSelectionMode.single || exclusive || this.isExclusive(other))) {
        removed.push(other);
      }
    });
    removed.forEach((p: CYLIndexPath) => this.selection.delete(key(p.section, p.item)));
    this.selection.set(key(indexPath.section, indexPath.item), makePath(indexPath.section, indexPath.item));
    return removed;
  }

  private selectedCount(section: number): number {
    let count = 0;
    this.selection.forEach((p: CYLIndexPath) => {
      if (p.section === section) {
        count++;
      }
    });
    return count;
  }

  private shiftSelection(section: number, fromItem: number, offset: number): void {
    const shifted = new Map<string, CYLIndexPath>();
    this.selection.forEach((p: CYLIndexPath) => {
      const item = p.section === section && p.item >= fromItem ? p.item + offset : p.item;
      shifted.set(key(p.section, item), makePath(p.section, item));
    });
    this.selection = shifted;
  }

  private removeSelection(indexPath: CYLIndexPath): void {
    this.selection.delete(key(indexPath.section, indexPath.item));
    this.shiftSelection(indexPath.section, indexPath.item + 1, -1);
  }

  // MARK: Configuration

  /** The data source built from `CYLTagListKey.sections`, or undefined. */
  get configurationDataSource(): CYLMenuDataSource | undefined {
    return this.configurationDataSourceStorage;
  }

  /** `init(configuration:)`: a tag list from one dictionary holding everything (`CYLTagListKey`). */
  static withConfiguration(configuration: CYLConfiguration): CYLTagListState {
    const state = new CYLTagListState();
    state.applyConfiguration(configuration);
    return state;
  }

  /** `init(configurationFile:)`: reads a configuration file and creates a tag list from it. */
  static withConfigurationFile(filePath: string, context?: Context): CYLTagListState {
    return CYLTagListState.withConfiguration(CYLTagListState.configurationContentsOfFile(filePath, context));
  }

  /**
   * Reads a JSON configuration file: an absolute path (a sandbox file), or the name of a rawfile of the app (with
   * `context`). Throws `CYLMenuConfigurationError`.
   */
  static configurationContentsOfFile(filePath: string, context?: Context): CYLConfiguration {
    const lower = filePath.toLowerCase();
    const dot = lower.lastIndexOf('.');
    const ext = dot > lower.lastIndexOf('/') && dot >= 0 ? lower.substring(dot + 1) : '';
    if (ext !== 'json' && ext !== '') {
      throw new CYLMenuConfigurationError(CYLMenuConfigurationErrorCode.unsupportedFormat,
        `Reading .${ext} files is not supported; use JSON.`);
    }
    let text: string | undefined = undefined;
    try {
      if (filePath.startsWith('/')) {
        if (fileIo.accessSync(filePath)) {
          text = fileIo.readTextSync(filePath);
        }
      } else if (context !== undefined) {
        const bytes = context.resourceManager.getRawFileContentSync(filePath);
        text = util.TextDecoder.create('utf-8').decodeToString(bytes);
      }
    } catch (e) {
      text = undefined;
    }
    if (text === undefined) {
      throw new CYLMenuConfigurationError(CYLMenuConfigurationErrorCode.fileNotFound,
        `No configuration file at ${filePath}`);
    }
    let contents: Object | undefined = undefined;
    try {
      contents = JSON.parse(text) as Object;
    } catch (e) {
      contents = undefined;
    }
    const dictionary = CYLConfigurationValue.dictionary(contents);
    if (dictionary === undefined) {
      throw new CYLMenuConfigurationError(CYLMenuConfigurationErrorCode.invalidContents,
        `${filePath} does not hold a dictionary`);
    }
    return dictionary;
  }

  /** Applies a configuration to an existing list; keys that are missing keep their values. */
  applyConfiguration(configuration: CYLConfiguration): void {
    const styleValue = configuration[CYLTagListKey.style];
    if (styleValue instanceof CYLMenuStyle) {
      this.style = styleValue as CYLMenuStyle;
    } else {
      const d = CYLConfigurationValue.dictionary(styleValue);
      if (d !== undefined) {
        const copy = this.styleStorage.copy();
        CYLMenuConfiguration.applyToStyle(copy, d);
        this.style = copy;
      }
    }
    const mode = CYLConfigurationValue.rawValue(configuration[CYLTagListKey.selectionMode], new Map<string, number>([
      ['none', CYLMenuSelectionMode.none], ['single', CYLMenuSelectionMode.single],
      ['multiple', CYLMenuSelectionMode.multiple]]));
    if (mode !== undefined && mode >= 0 && mode <= 2) {
      this.selectionMode = mode as CYLMenuSelectionMode;
    }
    const foldStyle = CYLConfigurationValue.rawValue(configuration[CYLTagListKey.foldStyle], new Map<string, number>([
      ['none', CYLMenuFoldStyle.none], ['headerbutton', CYLMenuFoldStyle.headerButton],
      ['footerchevron', CYLMenuFoldStyle.footerChevron], ['truncate', CYLMenuFoldStyle.truncate]]));
    if (foldStyle !== undefined && foldStyle >= 0 && foldStyle <= 3) {
      this.foldStyle = foldStyle as CYLMenuFoldStyle;
    }
    const foldValue = configuration[CYLTagListKey.foldControl];
    if (foldValue !== undefined && foldValue !== null) {
      const control = CYLMenuConfiguration.foldControl(foldValue);
      if (control !== undefined) {
        this.foldControl = control;
      }
    }
    const position = CYLConfigurationValue.rawValue(configuration[CYLTagListKey.titlePosition], new Map<string, number>([
      ['topleading', CYLMenuTitlePosition.topLeading], ['leading', CYLMenuTitlePosition.topLeading],
      ['left', CYLMenuTitlePosition.topLeading], ['topcenter', CYLMenuTitlePosition.topCenter],
      ['center', CYLMenuTitlePosition.topCenter]]));
    if (position === CYLMenuTitlePosition.topLeading || position === CYLMenuTitlePosition.topCenter) {
      this.titlePosition = position as CYLMenuTitlePosition;
    }
    const titleStyleValue = configuration[CYLTagListKey.titleStyle];
    if (titleStyleValue instanceof CYLMenuStyle) {
      this.titleStyle = titleStyleValue as CYLMenuStyle;
    } else {
      const d = CYLConfigurationValue.dictionary(titleStyleValue);
      if (d !== undefined) {
        const style = CYLTagListState.defaultTitleStyle();
        CYLMenuConfiguration.applyToStyle(style, d);
        this.titleStyle = style;
      }
    }
    const titleImage = CYLConfigurationValue.image(configuration[CYLTagListKey.titleImage]);
    if (titleImage !== undefined) {
      this.titleImage = titleImage;
    }
    const title = configuration[CYLTagListKey.title];
    if (typeof title === 'string') {
      this.title = title as string;
    }
    const allowsEmpty = CYLConfigurationValue.bool(configuration[CYLTagListKey.allowsEmptySelection]);
    if (allowsEmpty !== undefined) {
      this.allowsEmptySelection = allowsEmpty;
    }
    const longPress = CYLTagListState.longPressActionFromConfiguration(configuration[CYLTagListKey.longPressAction]);
    if (longPress !== undefined) {
      this.longPressAction = longPress;
    }
    const showsHeaders = CYLConfigurationValue.bool(configuration[CYLTagListKey.showsSectionHeaders]);
    if (showsHeaders !== undefined) {
      this.showsSectionHeaders = showsHeaders;
    }
    const maxItemHeight = CYLConfigurationValue.number(configuration[CYLTagListKey.maxItemHeight]);
    if (maxItemHeight !== undefined) {
      this.maxItemHeight = maxItemHeight;
    }
    const scrollEnabled = CYLConfigurationValue.bool(configuration[CYLTagListKey.scrollEnabled]);
    if (scrollEnabled !== undefined) {
      this.isScrollEnabled = scrollEnabled;
    }
    const rows = CYLConfigurationValue.number(configuration[CYLTagListKey.defaultVisibleRows]);
    if (rows !== undefined) {
      this.defaultVisibleRows = Math.max(0, Math.trunc(rows));
    }
    const sections = configuration[CYLTagListKey.sections];
    if (Array.isArray(sections)) {
      const list = (sections as Object[]).map((s: Object): CYLConfiguration => CYLConfigurationValue.dictionary(s) ?? {});
      const source = new CYLTagListConfigurationSource(list, this);
      this.configurationDataSourceStorage = source;
      this.menuDataSource = source;
      this.reloadMenuData();
    }
    const tags = configuration[CYLTagListKey.tags];
    if (Array.isArray(tags)) {
      const made = (tags as Object[]).map((item: Object): CYLTag => {
        const d = CYLConfigurationValue.dictionary(item);
        if (d !== undefined) {
          return CYLMenuConfiguration.tag(d);
        }
        return new CYLTag(0, CYLConfigurationValue.text(item) ?? '');
      });
      this.removeAllTags();
      this.addTags(made);
    }
    const selected = configuration[CYLTagListKey.selectedItems];
    if (Array.isArray(selected)) {
      const paths: CYLIndexPath[] = [];
      (selected as Object[]).forEach((item: Object) => {
        const d = CYLConfigurationValue.dictionary(item);
        if (d !== undefined) {
          const s = CYLConfigurationValue.number(d['section']);
          const i = CYLConfigurationValue.number(d['item']);
          if (s !== undefined && i !== undefined) {
            paths.push(makePath(Math.trunc(s), Math.trunc(i)));
          }
          return;
        }
        const pair = typeof item === 'string' ? CYLConfigurationValue.numbers((item as string).replace('-', ','), 2) : CYLConfigurationValue.numbers(item, 2);
        if (pair !== undefined) {
          paths.push(makePath(Math.trunc(pair[0]), Math.trunc(pair[1])));
        }
      });
      this.selectedIndexPaths = paths;
    }
  }
}

/** The data source of `CYLTagListKey.sections`. */
export class CYLTagListConfigurationSource implements CYLMenuDataSource {
  private storedSections: CYLConfiguration[];
  private owner: CYLTagListState;
  private sectionStyles: Map<number, CYLStyleCacheEntry> = new Map<number, CYLStyleCacheEntry>();
  private itemStyles: Map<string, CYLStyleCacheEntry> = new Map<string, CYLStyleCacheEntry>();

  constructor(sections: CYLConfiguration[], owner: CYLTagListState) {
    this.storedSections = sections;
    this.owner = owner;
  }

  get sections(): CYLConfiguration[] {
    return this.storedSections;
  }

  private items(section: number): Object[] {
    if (section < 0 || section >= this.storedSections.length) {
      return [];
    }
    const items = this.storedSections[section][CYLTagSectionKey.items];
    return Array.isArray(items) ? items as Object[] : [];
  }

  private item(indexPath: CYLIndexPath): CYLConfiguration {
    const items = this.items(indexPath.section);
    if (indexPath.item < 0 || indexPath.item >= items.length) {
      return {};
    }
    const value = items[indexPath.item];
    const d = CYLConfigurationValue.dictionary(value);
    if (d !== undefined) {
      return d;
    }
    const titled: CYLConfiguration = {};
    titled[CYLTagItemKey.title] = CYLConfigurationValue.text(value) ?? '';
    return titled;
  }

  numberOfSectionsInMenu(): number {
    return this.storedSections.length;
  }

  menuNumberOfItemsInSection(section: number): number {
    return this.items(section).length;
  }

  menuTitleForSection(section: number): string {
    if (section < 0 || section >= this.storedSections.length) {
      return '';
    }
    return CYLConfigurationValue.text(this.storedSections[section][CYLTagSectionKey.title]) ?? '';
  }

  menuTitleForItem(indexPath: CYLIndexPath): string {
    return CYLConfigurationValue.text(this.item(indexPath)[CYLTagItemKey.title]) ?? '';
  }

  menuSubtitleForItem = (indexPath: CYLIndexPath): string | undefined =>
  CYLConfigurationValue.text(this.item(indexPath)[CYLTagItemKey.subtitle]);

  menuImageForItem = (indexPath: CYLIndexPath): CYLImage | undefined =>
  CYLConfigurationValue.image(this.item(indexPath)[CYLTagItemKey.image]);
  menuBadgeValueForItem = (indexPath: CYLIndexPath): string | undefined =>
  CYLConfigurationValue.text(this.item(indexPath)[CYLTagItemKey.badgeValue]);
  menuBadgeAttributesForItem = (indexPath: CYLIndexPath): Record<string, Object> | undefined =>
  CYLConfigurationValue.badgeAttributes(this.item(indexPath)[CYLTagItemKey.badgeAttributes]);
  menuSelectedImageForItem = (indexPath: CYLIndexPath): CYLImage | undefined =>
  CYLConfigurationValue.image(this.item(indexPath)[CYLTagItemKey.selectedImage]);
  menuKeepsImageSizeForItem = (indexPath: CYLIndexPath): boolean =>
  CYLConfigurationValue.bool(this.item(indexPath)[CYLTagItemKey.keepsImageSize]) ?? false;
  menuAnimationURLForItem = (indexPath: CYLIndexPath): string | undefined => {
    const item = this.item(indexPath);
    const animation = CYLConfigurationValue.text(item[CYLTagItemKey.animation]);
    if (animation === undefined || animation.length === 0) {
      return undefined;
    }
    return cylAddingAnimationOptions(animation, CYLConfigurationValue.dictionary(item[CYLTagItemKey.animationOptions]) ??
      {});
  }
  menuImageForSection = (section: number): CYLImage | undefined => section >= 0 &&
    section < this.storedSections.length ?
  CYLConfigurationValue.image(this.storedSections[section][CYLTagSectionKey.image]) : undefined;
  menuAnimationRestingProgressForItem = (indexPath: CYLIndexPath): number | undefined =>
  CYLConfigurationValue.number(this.item(indexPath)[CYLTagItemKey.animationRestingProgress]);
  menuStyleForSection = (section: number): CYLMenuStyle | undefined => {
    const value = section >= 0 && section < this.storedSections.length ?
    this.storedSections[section][CYLTagSectionKey.style] : undefined;
    if (value instanceof CYLMenuStyle) {
      return value as CYLMenuStyle;
    }
    const configuration = CYLConfigurationValue.dictionary(value);
    if (configuration === undefined) {
      return undefined;
    }
    const base = this.owner.style;
    const cached = this.sectionStyles.get(section);
    if (cached !== undefined && cached.base === base) {
      return cached.style;
    }
    const style = base.copy();
    CYLMenuConfiguration.applyToStyle(style, configuration);
    this.sectionStyles.set(section, new CYLStyleCacheEntry(base, style));
    return style;
  }
  menuItemIsEnabled = (indexPath: CYLIndexPath): boolean =>
  CYLConfigurationValue.bool(this.item(indexPath)[CYLTagItemKey.enabled]) ?? true;
  menuItemIsExclusive = (indexPath: CYLIndexPath): boolean =>
  CYLConfigurationValue.bool(this.item(indexPath)[CYLTagItemKey.exclusive]) ?? false;
  menuItemIsDeletable = (indexPath: CYLIndexPath): boolean =>
  CYLConfigurationValue.bool(this.item(indexPath)[CYLTagItemKey.deletable]) ?? false;
  menuRemoveItem = (indexPath: CYLIndexPath): void => {
    const items = this.items(indexPath.section);
    if (indexPath.item < 0 || indexPath.item >= items.length) {
      return;
    }
    const remaining = items.slice();
    remaining.splice(indexPath.item, 1);
    this.storedSections[indexPath.section][CYLTagSectionKey.items] = remaining;
    this.itemStyles.clear();
  }
  /** Within a section, so the list can reorder once `allowsReordering` or editing is on. */
  menuMoveItem = (from: CYLIndexPath, to: CYLIndexPath): void => {
    const items = this.items(from.section);
    if (from.section !== to.section || from.item < 0 || from.item >= items.length || to.item < 0 ||
      to.item >= items.length) {
      return;
    }
    const moved = items.slice();
    moved.splice(to.item, 0, moved.splice(from.item, 1)[0]);
    this.storedSections[from.section][CYLTagSectionKey.items] = moved;
    this.itemStyles.clear();
  }
  menuStyleForItem = (indexPath: CYLIndexPath): CYLMenuStyle | undefined => {
    const value = this.item(indexPath)[CYLTagItemKey.style];
    if (value instanceof CYLMenuStyle) {
      return value as CYLMenuStyle;
    }
    const configuration = CYLConfigurationValue.dictionary(value);
    if (configuration === undefined) {
      return undefined;
    }
    const base = this.menuStyleForSection(indexPath.section) ?? this.owner.style;
    const k = key(indexPath.section, indexPath.item);
    const cached = this.itemStyles.get(k);
    if (cached !== undefined && cached.base === base) {
      return cached.style;
    }
    const style = base.copy();
    CYLMenuConfiguration.applyToStyle(style, configuration);
    this.itemStyles.set(k, new CYLStyleCacheEntry(base, style));
    return style;
  }
  menuItemType = (indexPath: CYLIndexPath): CYLMenuItemType => {
    const raw = CYLConfigurationValue.rawValue(this.item(indexPath)[CYLTagItemKey.type], new Map<string, number>([
      ['tag', CYLMenuItemType.tag], ['create', CYLMenuItemType.create], ['new', CYLMenuItemType.create]]));
    return raw === CYLMenuItemType.create ? CYLMenuItemType.create : CYLMenuItemType.tag;
  }
}
