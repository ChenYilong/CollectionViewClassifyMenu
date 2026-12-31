/**
 * The fold control of a `CYLTagListView` ("更多 ⌄"), as iOS `CYLMenuFoldControl.swift`: where it is (below the
 * section, in the section header, or as the last tag) and what it shows (icon and title, title only, icon only, or
 * title and icon always). Expanded, a control with an icon keeps only the icon, turned 180°; a title-only control shows
 * its collapse title; a title-and-icon-always control shows its collapse title and the turned icon.
 */
import { CYLMenuLocalizedString, CYLMenuResources } from './CYLMenuResources';
import { CYLFont, CYLImage } from './CYLTypes';

/**
 * The most the system font scale grows a fold / More control (its text and its size). At accessibility font sizes the
 * control would otherwise dwarf the header; tags and titles keep scaling normally.
 */
export const CYLFoldControlMaxFontScale: number = 1.3;

/**
 * The most the system font scale grows a fold / More control that is not size-capped (`CYLMenuFoldControl.isSizeCapped`):
 * iOS `CYLTagFoldButton.maximumUncappedContentSizeCategory` (`accessibilityMedium`, about 1.65 times the default size, the
 * value Android uses); at accessibility sizes the control stays a control, not a banner.
 */
export const CYLFoldControlMaxUncappedFontScale: number = 1.65;

/**
 * The widest a fold control in a section header gets when it is the only extra view of the header row, as a fraction of
 * the header's inner width (the width between the header edges); the title gives way.
 */
export const CYLHeaderFoldAloneMaxFraction: number = 0.4;

/**
 * The widest a fold control in a section header gets when a More button, a clear button or an accessory is also shown,
 * as a fraction of the header's inner width.
 */
export const CYLHeaderFoldSharedMaxFraction: number = 0.3;

/** The widest a header accessory view gets, as a fraction of the header's inner width. */
export const CYLHeaderAccessoryMaxFraction: number = 0.3;

/** The widest a fold control in a section header gets alone: `CYLHeaderFoldAloneMaxFraction` (the older name). */
export const CYLHeaderFoldMaxWidthFraction: number = CYLHeaderFoldAloneMaxFraction;

/** Where the fold control of a foldable section is. */
export enum CYLMenuFoldControlPosition {
  /** No fold control: every row is shown. */
  none = 0,
  /** Centered below the section's tags. */
  footer = 1,
  /** At the trailing edge of the section header. */
  headerTrailing = 2,
  /** At the leading edge of the section header. */
  headerLeading = 3,
  /** The last item of the tags. */
  tail = 4
}

/** What the fold control shows while the section is collapsed. */
export enum CYLMenuFoldControlContent {
  /** "更多 ⌄"; expanded, only the icon, turned. */
  iconAndTitle = 0,
  /** "更多"; expanded, the collapse title ("收起"). */
  title = 1,
  /** "⌄"; expanded, the same icon, turned. */
  icon = 2,
  /**
   * "更多 ⌄" collapsed and "收起 ⌃" expanded ("More ⌄" / "Less ⌃"): the title and the icon in both states, the icon
   * turned 180° when expanded. In a configuration: "titleAndIconAlways" ("titleAndIcon" is an older alias of
   * `iconAndTitle`).
   */
  titleAndIcon = 3
}

export class CYLMenuFoldControl {
  position: CYLMenuFoldControlPosition;
  content: CYLMenuFoldControlContent;
  /** Title and icon color; undefined uses `CYLMenuStyle.foldControlColor`. */
  color?: string;
  /** Undefined: the footnote size (13 fp). */
  font?: CYLFont;
  /** The icon turns 180° when expanded. */
  rotatesImageWhenExpanded: boolean = true;
  /**
   * The least width of the inline (tail) control, vp. The control is as wide as its row is high (round) or this value
   * when larger, so 0 means round; a titled control is also at least its content; no tag is narrower. Unverified.
   */
  minimumWidth: number = 0;
  private customTitle?: string;
  private customCollapseTitle?: string;
  private customImage?: CYLImage;

  constructor(position: CYLMenuFoldControlPosition = CYLMenuFoldControlPosition.none,
    content: CYLMenuFoldControlContent = CYLMenuFoldControlContent.icon) {
    this.position = position;
    this.content = content;
  }

  /** Shown while collapsed; default the localized "更多" (`CYLMenuExpand`). */
  get title(): string {
    return this.customTitle ?? CYLMenuLocalizedString('CYLMenuExpand');
  }

  set title(value: string) {
    this.customTitle = value;
  }

  /** Shown while expanded by a control that keeps its title; default the localized "收起" (`CYLMenuCollapse`). */
  get collapseTitle(): string {
    return this.customCollapseTitle ?? CYLMenuLocalizedString('CYLMenuCollapse');
  }

  set collapseTitle(value: string) {
    this.customCollapseTitle = value;
  }

  /** The icon, pointing down while collapsed; default the core's chevron (`cyl_fold_chevron`). */
  get image(): CYLImage {
    return this.customImage ?? (CYLMenuResources.image('cyl_fold_chevron') as Resource);
  }

  set image(value: CYLImage) {
    this.customImage = value;
  }

  /** True while `image` is the default chevron. */
  get usesDefaultImage(): boolean {
    return this.customImage === undefined;
  }

  /**
   * Whether the control is size-capped (its font stops at `CYLFoldControlMaxFontScale`, its width at
   * `CYLHeaderFoldAloneMaxFraction` of the header): the header controls and `titleAndIcon`.
   */
  get isSizeCapped(): boolean {
    return this.position === CYLMenuFoldControlPosition.headerTrailing ||
      this.position === CYLMenuFoldControlPosition.headerLeading ||
      this.content === CYLMenuFoldControlContent.titleAndIcon;
  }

  showsImage(expanded: boolean): boolean {
    return this.content !== CYLMenuFoldControlContent.title;
  }

  showsTitle(expanded: boolean): boolean {
    switch (this.content) {
      case CYLMenuFoldControlContent.iconAndTitle:
        return !expanded;
      case CYLMenuFoldControlContent.title:
      case CYLMenuFoldControlContent.titleAndIcon:
        return true;
      default:
        return false;
    }
  }

  /** The title shown in that state, or undefined. */
  titleWhenExpanded(expanded: boolean): string | undefined {
    if (!this.showsTitle(expanded)) {
      return undefined;
    }
    return expanded ? this.collapseTitle : this.title;
  }

  /** NSCopying (the image and colors are shared). */
  copy(): CYLMenuFoldControl {
    const c = new CYLMenuFoldControl(this.position, this.content);
    c.customTitle = this.customTitle;
    c.customCollapseTitle = this.customCollapseTitle;
    c.customImage = this.customImage;
    c.color = this.color;
    c.font = this.font;
    c.rotatesImageWhenExpanded = this.rotatesImageWhenExpanded;
    c.minimumWidth = this.minimumWidth;
    return c;
  }
}
