import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import {
  CYLClassifyMenuViewController, CYLConfiguration, CYLIndexPath, CYLMenuDataSource, CYLTag, CYLTagButton,
  CYLTagButtonMetrics, CYLTagDataSource, CYLTagListCell, CYLTagListState, CYLTextMeasurer
} from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string): number => Array.from(text).length * 10;
/** CYLBadge's default dot is 8 vp wide (radius 4). */
const DOT_WIDTH: number = 8;
const CORNER_GAP: number = 2;

/** Three items of one title: 0 has `badge`, 1 and 2 have none. */
class BadgedSource implements CYLMenuDataSource {
  badge?: string = 'NEW';
  spoken?: string;
  image?: string;

  numberOfSectionsInMenu(): number {
    return 1;
  }

  menuNumberOfItemsInSection(section: number): number {
    return 3;
  }

  menuTitleForSection(section: number): string {
    return '';
  }

  menuTitleForItem(indexPath: CYLIndexPath): string {
    return 'Inbox';
  }

  menuImageForItem = (indexPath: CYLIndexPath): string | undefined => this.image;
  menuBadgeValueForItem = (indexPath: CYLIndexPath): string | undefined => indexPath.item === 0 ? this.badge : undefined;
  menuBadgeAttributesForItem = (indexPath: CYLIndexPath): Record<string, Object> | undefined => {
    const attributes: Record<string, Object> = { 'color': '#FF0000FF' };
    return indexPath.item === 0 ? attributes : undefined;
  }
  menuBadgeAccessibilityLabelForItem = (indexPath: CYLIndexPath): string | undefined =>
  indexPath.item === 0 ? this.spoken : undefined;
}

function path(item: number): CYLIndexPath {
  return { section: 0, item: item };
}

function itemWidths(list: CYLTagListState): number[] {
  return list.layoutSections()[0].items.map((item) => item.width);
}

function itemHeights(list: CYLTagListState): number[] {
  return list.layoutSections()[0].items.map((item) => item.height);
}

/** Per-item badges of the tag list and the classify menu (iOS e27090ac and 2bae64e3; Android d2250cde and ab17fab5). */
export default function tagListBadgeTest() {
  let saved: CYLTextMeasurer = FIXED;

  describe('CYLTagListBadge', () => {
    beforeEach(() => {
      saved = CYLTagButtonMetrics.textMeasurer;
      CYLTagButtonMetrics.textMeasurer = FIXED;
    });

    afterEach(() => {
      CYLTagButtonMetrics.textMeasurer = saved;
    });

    it('takesBadgeTextAsAShorthandForTheBadgeAndDrawsNoImage', 0, () => {
      const hot = new CYLTag(1, 'Song');
      hot.badgeText = '热';
      hot.textColor = '#FF112233';
      hot.badgeAccessibilityLabel = 'trending';
      const dot = new CYLTag(2, 'Dot');
      dot.badgeText = '';
      const own = new CYLTag(3, 'Own');
      own.badgeText = '9';
      own.badgeColor = '#FF445566';
      own.badgeValue = '10';
      const attributes: Record<string, Object> = { 'color': '#FF000000' };
      own.badgeAttributes = attributes;
      const plain = new CYLTag(4, 'Plain');
      const source = new CYLTagDataSource([hot, dot, own, plain]);
      expect(source.menuImageForItem(path(0)) === undefined).assertTrue();
      expect(source.menuBadgeValueForItem(path(0))).assertEqual('热');
      expect(source.menuBadgeAttributesForItem(path(0))?.['color'] as string).assertEqual('#FF112233');
      expect(source.menuBadgeAccessibilityLabelForItem(path(0))).assertEqual('trending');
      expect(source.menuBadgeValueForItem(path(1))).assertEqual('');
      expect(source.menuBadgeAttributesForItem(path(1))?.['color'] as string).assertEqual('#FFFF3B30');
      expect(source.menuBadgeAccessibilityLabelForItem(path(1)) === undefined).assertTrue();
      expect(source.menuBadgeValueForItem(path(2))).assertEqual('10');
      expect(source.menuBadgeAttributesForItem(path(2))?.['color'] as string).assertEqual('#FF000000');
      expect(source.menuBadgeValueForItem(path(3)) === undefined).assertTrue();
      expect(source.menuBadgeAttributesForItem(path(3)) === undefined).assertTrue();
      expect(own.copy().badgeValue).assertEqual('10');
    });

    it('readsBadgeKeysOfAConfigurationAndConvertsItsColors', 0, () => {
      const attributes: CYLConfiguration = {};
      attributes['color'] = '#00FF0080';
      attributes['textColor'] = '#000000';
      attributes['radius'] = 5;
      const badged: CYLConfiguration = {};
      badged['title'] = 'Inbox';
      badged['badgeValue'] = 8;
      badged['badgeAttributes'] = attributes;
      const items: Object[] = [badged, 'Plain'];
      const section: CYLConfiguration = {};
      section['items'] = items;
      const sections: Object[] = [section];
      const configuration: CYLConfiguration = {};
      configuration['sections'] = sections;
      const list = new CYLTagListState();
      list.applyConfiguration(configuration);
      expect(list.badgeValueForItem(path(0))).assertEqual('8');
      expect(list.badgeAttributesForItem(path(0))?.['color'] as string).assertEqual('#8000FF00');
      expect(list.badgeAttributesForItem(path(0))?.['textColor'] as string).assertEqual('#FF000000');
      expect(list.badgeAttributesForItem(path(0))?.['radius'] as number).assertEqual(5);
      expect(list.badgeValueForItem(path(1)) === undefined).assertTrue();
    });

    it('makesRoomForAnItemBadgeBesideAnIconAndAfterATitle', 0, () => {
      const images: string[] = ['', 'icon.png'];
      images.forEach((image: string) => {
        const source = new BadgedSource();
        source.image = image.length > 0 ? image : undefined;
        const list = new CYLTagListState();
        list.menuDataSource = source;
        list.setLayoutWidth(600);
        list.reloadMenuData();
        const widths = itemWidths(list);
        expect(widths[0] > widths[1]).assertTrue();
        expect(widths[2]).assertEqual(widths[1]);
        // One height for the row, so the badged tag does not stick out of it.
        const heights = itemHeights(list);
        expect(heights[0]).assertEqual(heights[1]);
      });
    });

    it('showsTheItemBadgeOnTheCellReadsItAndClearsItOnReuse', 0, () => {
      const cell = new CYLTagListCell();
      const list = new CYLTagListState();
      const source = new BadgedSource();
      list.menuDataSource = source;
      cell.configure('Inbox', undefined, undefined, undefined, list.style, false, true);
      const attributes: Record<string, Object> = { 'color': '#FF0000FF' };
      cell.configureBadge(list.badgeValueForItem(path(0)), attributes, undefined);
      expect(cell.button.badgeValue).assertEqual('NEW');
      expect(cell.button.badge?.backgroundColor).assertEqual('#FF0000FF');
      expect(cell.accessibilityLabel).assertEqual(`Inbox, ${cell.button.accessibilityValue}`);
      const shown = cell.button.badge;
      cell.configureBadge('NEW', attributes, undefined);
      expect(cell.button.badge === shown).assertTrue();
      cell.configure('Inbox', undefined, undefined, undefined, list.style, false, true);
      cell.configureBadge('9', undefined, 'nine unread');
      expect(cell.accessibilityLabel).assertEqual('Inbox, nine unread');
      // A reused cell must keep neither the badge nor the earlier style.
      cell.configure('Inbox', undefined, undefined, undefined, list.style, false, true);
      cell.configureBadge(undefined, undefined, undefined);
      expect(cell.button.badge === undefined).assertTrue();
      expect(cell.accessibilityLabel).assertEqual('Inbox');
    });

    it('putsTheWholeBadgeAfterATitleWithoutAnIcon', 0, () => {
      const button = new CYLTagButton('Messages');
      button.badgeValue = '';
      const size = button.intrinsicSize();
      button.setBounds(size.width, size.height);
      const anchor = button.badgeAnchorFrame;
      // CYLBadgeView centers the badge CORNER_GAP right of the anchor's corner: its left edge is the title's end.
      expect(anchor.maxX + CORNER_GAP - DOT_WIDTH / 2).assertEqual(button.titleLabel.frame.maxX);
      expect(anchor.maxX + CORNER_GAP + DOT_WIDTH / 2 <= size.width).assertTrue();
    });

    it('showsItemBadgesInTheClassifyMenuWithRoomForThem', 0, () => {
      const source = new BadgedSource();
      source.spoken = 'new mail';
      const menu = new CYLClassifyMenuViewController();
      menu.menuDataSource = source;
      menu.setCollectionWidth(360);
      const badged = menu.cellForItemAt(path(0)).button;
      expect(badged.badge?.value).assertEqual('NEW');
      expect(badged.badge?.backgroundColor).assertEqual('#FF0000FF');
      expect(badged.accessibilityTitle).assertEqual('Inbox, new mail');
      expect(menu.cellForItemAt(path(1)).button.badge === undefined).assertTrue();
      expect(menu.sizeForItemAt(path(0)).width > menu.sizeForItemAt(path(1)).width).assertTrue();
      expect(menu.sizeForItemAt(path(0)).height).assertEqual(menu.sizeForItemAt(path(1)).height);
    });
  });
}
