/**
 * A tag's badge and the room it takes (iOS `CYLTagButton.badgeRoom` and `titleBadgeSpace`; Android
 * `CYLTagBadgeMetrics`). The badge is CYLBadge's; these are only the sizes the tag, the tag list and the classify menu
 * keep for it, since a tag clips its content.
 */
import { CYLBadge, CYLBadgeAppearance, cylApplyBadgeAttributes, cylBadgeAnimationType } from 'cyl-badge';
import { CYLTagButtonMetrics } from '../components/CYLTagListState';
import { CYLMenuStyle, CYLTagBadgePlacement } from '../core/CYLMenuStyle';
import { CYLControlState, CYLFont, CYLSize } from '../core/CYLTypes';

/** CYLBadgeView centers the badge this far right of its anchor's trailing top corner, vp. */
const BADGE_CORNER_GAP: number = 2;

/** The CYLBadge of `value` and `attributes`; undefined without one (no value, or a number of 0 or below). */
export function cylMakeTagBadge(value: string | undefined,
  attributes: Record<string, Object> | undefined): CYLBadge | undefined {
  if (value === undefined) {
    return undefined;
  }
  const badge = new CYLBadge();
  cylApplyBadgeAttributes(badge, attributes);
  badge.showBadgeValue(value, cylBadgeAnimationType(attributes));
  return badge.value === null ? undefined : badge;
}

export class CYLTagBadgeMetrics {
  static readonly ZERO: CYLTagBadgeMetrics = new CYLTagBadgeMetrics(CYLSize.ZERO, CYLSize.ZERO, CYLSize.ZERO);

  /**
   * `room`: beside an icon, `width` after it and `height` above it. `titleSpace`: on a title without an icon, `width`
   * after it (the whole badge, so it covers no character) and `height` as extra tag height (what sticks out above the
   * title, on both sides, so that the title stays centred).
   */
  readonly room: CYLSize;
  readonly titleSpace: CYLSize;
  /** The whole badge. */
  readonly size: CYLSize;

  constructor(room: CYLSize, titleSpace: CYLSize, size: CYLSize) {
    this.room = room;
    this.titleSpace = titleSpace;
    this.size = size;
  }

  get isEmpty(): boolean {
    return this.titleSpace.width <= 0;
  }

  static of(value: string | undefined, attributes: Record<string, Object> | undefined): CYLTagBadgeMetrics {
    return CYLTagBadgeMetrics.ofBadge(cylMakeTagBadge(value, attributes));
  }

  /** The sizes are the ones CYLBadgeView draws. */
  static ofBadge(badge: CYLBadge | undefined): CYLTagBadgeMetrics {
    if (badge === undefined) {
      return CYLTagBadgeMetrics.ZERO;
    }
    const appearance = CYLBadgeAppearance.globalAppearance;
    const text = badge.displayText();
    let width = (badge.radius ?? appearance.radius) * 2;
    let height = width;
    if (text !== null) {
      const fontSize = badge.fontSize ?? appearance.fontSize;
      const margin = badge.margin ?? appearance.margin;
      const border = badge.borderWidth ?? appearance.borderWidth;
      height = fontSize * 1.2 + margin;
      width = Math.max(height,
        Math.ceil(CYLTagButtonMetrics.textMeasurer(text, new CYLFont(fontSize, FontWeight.Bold))) + margin + border * 2);
    }
    const offset = badge.centerOffset ?? appearance.centerOffset;
    const room = new CYLSize(Math.ceil(Math.max(0, width / 2 + BADGE_CORNER_GAP + offset.horizontal)),
      Math.ceil(Math.max(0, height / 2 - offset.vertical)));
    return new CYLTagBadgeMetrics(room, new CYLSize(Math.ceil(width), 2 * room.height), new CYLSize(width, height));
  }

  /**
   * `inlineBadgeSpace`: the width an inline badge (`CYLMenuStyle.badgePlacement`) adds to a tag of `style` that has a
   * title (`hasTitle`) and an icon of `icon` (`CYLSize.ZERO` for none): `imageTitleSpacing` and the badge. Zero for the
   * default placement, without a title, without a badge, or with an image that fills the tag's height (which keeps the
   * badge on its corner).
   */
  inlineSpace(style: CYLMenuStyle, hasTitle: boolean, icon: CYLSize): number {
    if (style.badgePlacement !== CYLTagBadgePlacement.inline || !hasTitle || this.isEmpty || style.fillsTagHeight(icon)) {
      return 0;
    }
    return style.imageTitleSpacing + Math.ceil(this.size.width);
  }

  /** The metrics a tag lays out with: none while the badge is inline (it needs no room beside the icon or above the title). */
  placed(inlineSpace: number): CYLTagBadgeMetrics {
    return inlineSpace > 0 ? CYLTagBadgeMetrics.ZERO : this;
  }

  /** The icon slot with the badge's room: after it, and above and below it so that the icon stays centred. */
  slot(icon: CYLSize): CYLSize {
    return icon.width > 0 && !this.isEmpty ?
    new CYLSize(icon.width + this.room.width, icon.height + 2 * this.room.height) : icon;
  }

  /** The width a tag without an icon adds after its title. */
  widthAfterTitle(icon: CYLSize): number {
    return icon.width > 0 ? 0 : this.titleSpace.width;
  }

  /** The least height of a tag without an icon: a line of the title and what sticks out of it; 0 with an icon. */
  heightAroundTitle(icon: CYLSize, style: CYLMenuStyle, fontScale: number): number {
    if (icon.width > 0 || this.isEmpty) {
      return 0;
    }
    const line = CYLTagButtonMetrics.lineHeight(style.titleFont(CYLControlState.NORMAL, fontScale));
    return Math.ceil(line) + this.titleSpace.height;
  }
}
