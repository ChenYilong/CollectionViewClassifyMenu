import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import {
  CYLFont, CYLIndexPath, CYLMenuDataSource, CYLMenuStyle, CYLSize, CYLTagBadgePlacement, CYLTagButton,
  CYLTagButtonMetrics, CYLTagListState, CYLTextMeasurer
} from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string, font: CYLFont): number => Array.from(text).length * 10;
const LIST_WIDTH: number = 600;
const BADGE: string = 'NEW';
const ANCHOR_WIDTH: number = 12;
const CORNER_GAP: number = 2;
const ICON: string = 'icon.png';

function inlineStyle(): CYLMenuStyle {
  const style = new CYLMenuStyle();
  style.badgePlacement = CYLTagBadgePlacement.inline;
  return style;
}

/** A tag of `title` and `image` with a badge, laid out at its own size. */
function laidOut(style: CYLMenuStyle, title: string, image: string | undefined, badge: string | undefined): CYLTagButton {
  const button = new CYLTagButton(title, image);
  button.style = style;
  button.badgeValue = badge;
  const size = button.intrinsicSize();
  button.setBounds(size.width, size.height);
  return button;
}

/** Item 0 "Inbox" with a badge, item 1 "Plain" without, item 2 an empty title with a badge. */
class CYLBadgedSource implements CYLMenuDataSource {
  numberOfSectionsInMenu = (): number => 1;
  menuNumberOfItemsInSection = (section: number): number => 3;
  menuTitleForSection = (section: number): string => 'Section';
  menuTitleForItem = (indexPath: CYLIndexPath): string => ['Inbox', 'Plain', ''][indexPath.item];
  menuBadgeValueForItem = (indexPath: CYLIndexPath): string | undefined => indexPath.item === 1 ? undefined : BADGE;
}

function itemWidths(style: CYLMenuStyle): number[] {
  const list = new CYLTagListState();
  list.style = style;
  list.menuDataSource = new CYLBadgedSource();
  list.showsSectionHeaders = false;
  list.setLayoutWidth(LIST_WIDTH);
  list.reloadMenuData();
  return list.layoutSections()[0].items.map((cell) => cell.width);
}

function itemHeights(style: CYLMenuStyle): number[] {
  const list = new CYLTagListState();
  list.style = style;
  list.menuDataSource = new CYLBadgedSource();
  list.showsSectionHeaders = false;
  list.setLayoutWidth(LIST_WIDTH);
  list.reloadMenuData();
  return list.layoutSections()[0].items.map((cell) => cell.height);
}

/** `CYLMenuStyle.badgePlacement`: an inline badge sits after the title, the tag wider and no taller (iOS, Android CYLTagInlineBadgeTest). */
export default function tagInlineBadgeTest() {
  describe('CYLTagInlineBadge', () => {
    let saved: CYLTextMeasurer = FIXED;

    beforeEach(() => {
      saved = CYLTagButtonMetrics.textMeasurer;
      CYLTagButtonMetrics.textMeasurer = FIXED;
    });

    afterEach(() => {
      CYLTagButtonMetrics.textMeasurer = saved;
    });

    it('theDefaultIsTopTrailingAndACopyKeepsTheValue', 0, () => {
      expect(CYLTagBadgePlacement.topTrailing as number).assertEqual(0);
      expect(CYLTagBadgePlacement.inline as number).assertEqual(1);
      const style = new CYLMenuStyle();
      expect(style.badgePlacement).assertEqual(CYLTagBadgePlacement.topTrailing);
      expect(style.copy().badgePlacement).assertEqual(CYLTagBadgePlacement.topTrailing);
      style.badgePlacement = CYLTagBadgePlacement.inline;
      expect(style.copy().badgePlacement).assertEqual(CYLTagBadgePlacement.inline);
    });

    it('anInlineBadgeMakesTheTagWiderByTheSpacingPlusItsOwnWidthAndNoTaller', 0, () => {
      const none = new CYLTagButton('Inbox').intrinsicSize();
      const corner = laidOut(new CYLMenuStyle(), 'Inbox', undefined, BADGE).bounds;
      const inline = laidOut(inlineStyle(), 'Inbox', undefined, BADGE).bounds;
      const badgeWidth = corner.width - none.width;
      expect(badgeWidth > 0).assertTrue();
      expect(inline.width).assertEqual(none.width + inlineStyle().imageTitleSpacing + badgeWidth);
      expect(inline.height).assertEqual(none.height);
    });

    it('theBadgeSitsAfterTheTitleCentredOnItAndTheTitleIsNotCut', 0, () => {
      const button = laidOut(inlineStyle(), 'Inbox', undefined, BADGE);
      const title = button.titleLabel.frame;
      const anchor = button.badgeAnchorFrame;
      expect(anchor.width).assertEqual(ANCHOR_WIDTH);
      expect(anchor.height).assertEqual(1);
      expect(anchor.y).assertEqual(title.y + title.height / 2);
      // The badge's centre is the anchor's trailing corner plus the gap: after the title and the spacing.
      const centre = anchor.x + anchor.width + CORNER_GAP;
      const spacing = inlineStyle().imageTitleSpacing;
      expect(centre > title.maxX + spacing).assertTrue();
      expect(centre < button.bounds.width).assertTrue();
      // The title is as wide as its text (10 vp per character).
      expect(title.width).assertEqual(50);
    });

    it('aTagWithoutATitleKeepsTheCornerPlacement', 0, () => {
      const corner = laidOut(new CYLMenuStyle(), '', ICON, BADGE);
      const inline = laidOut(inlineStyle(), '', ICON, BADGE);
      expect(inline.bounds.width).assertEqual(corner.bounds.width);
      expect(inline.bounds.height).assertEqual(corner.bounds.height);
      expect(inline.badgeAnchorFrame.x).assertEqual(corner.badgeAnchorFrame.x);
      expect(inline.badgeAnchorFrame.width).assertEqual(corner.badgeAnchorFrame.width);
    });

    it('anIconNeedsNoRoomForAnInlineBadge', 0, () => {
      const none = new CYLTagButton('Inbox', ICON).intrinsicSize();
      const inline = laidOut(inlineStyle(), 'Inbox', ICON, BADGE).bounds;
      const corner = laidOut(new CYLMenuStyle(), 'Inbox', ICON, BADGE).bounds;
      expect(inline.height).assertEqual(none.height);
      expect(inline.width > none.width).assertTrue();
      // The corner badge makes the tag taller or wider beside the icon; the inline one is only after the title.
      expect(corner.height >= inline.height).assertTrue();
    });

    it('theListMeasuresAnInlineBadgedTagLikeTheTagDoes', 0, () => {
      const corner = itemWidths(new CYLMenuStyle());
      const inline = itemWidths(inlineStyle());
      const spacing = inlineStyle().imageTitleSpacing;
      // A titled tag is wider by the spacing (the corner badge already kept the badge's width after the title).
      expect(inline[0]).assertEqual(corner[0] + spacing);
      // No badge: unchanged. No title: the corner placement.
      expect(inline[1]).assertEqual(corner[1]);
      expect(inline[2]).assertEqual(corner[2]);
      const button = laidOut(inlineStyle(), 'Inbox', undefined, BADGE);
      expect(inline[0]).assertEqual(button.bounds.width);
      const heights = itemHeights(inlineStyle());
      expect(heights[0]).assertEqual(itemHeights(new CYLMenuStyle())[0]);
    });
  });
}
