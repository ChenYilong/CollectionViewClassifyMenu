import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import {
  CYLFont, CYLImageOwnSize, CYLImageSizeReader, CYLIndexPath, CYLMenuStyle, CYLSize, CYLTag, CYLTagButtonMetrics,
  CYLTagDataSource, CYLTagListConfigurationSource, CYLTagListState, CYLTextMeasurer
} from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string, font: CYLFont): number => Array.from(text).length * 10;
const LIST_WIDTH: number = 600;
const BIG: string = 'big.png';
const MISSING: string = 'missing.png';

/** The sizes the tests "decode": BIG is 40 x 30 vp, any other image has no readable size. */
const KNOWN: CYLImageSizeReader = (source) => source === BIG ? new CYLSize(40, 30) : undefined;

function tag(id: number, title: string, image: string, keeps: boolean): CYLTag {
  const t = new CYLTag(id, title);
  t.image = image;
  t.keepsImageSize = keeps;
  return t;
}

function listOf(tags: CYLTag[]): CYLTagListState {
  const list = new CYLTagListState();
  list.menuDataSource = new CYLTagDataSource(tags);
  list.showsSectionHeaders = false;
  list.setLayoutWidth(LIST_WIDTH);
  list.reloadMenuData();
  return list;
}

function path(item: number): CYLIndexPath {
  return { section: 0, item: item };
}

/** `menuKeepsImageSizeForItem`, `CYLTag.keepsImageSize` and the style an item gets (iOS `style(forItemAt:)`). */
export default function tagKeepsImageSizeTest() {
  describe('CYLTagKeepsImageSize', () => {
    let savedMeasurer: CYLTextMeasurer = FIXED;
    let savedReader: CYLImageSizeReader = KNOWN;

    beforeEach(() => {
      savedMeasurer = CYLTagButtonMetrics.textMeasurer;
      savedReader = CYLImageOwnSize.reader;
      CYLTagButtonMetrics.textMeasurer = FIXED;
      CYLImageOwnSize.reader = KNOWN;
      CYLImageOwnSize.clearCache();
    });

    afterEach(() => {
      CYLTagButtonMetrics.textMeasurer = savedMeasurer;
      CYLImageOwnSize.reader = savedReader;
      CYLImageOwnSize.clearCache();
    });

    it('keepsImageSizeDefaultsToFalseAndSurvivesACopy', 0, () => {
      const t = new CYLTag(1, 'a');
      expect(t.keepsImageSize).assertFalse();
      t.keepsImageSize = true;
      expect(t.copy().keepsImageSize).assertTrue();
    });

    it('theTagDataSourceAnswersPerItem', 0, () => {
      const source = new CYLTagDataSource([tag(1, 'a', BIG, true), tag(2, 'b', BIG, false)]);
      expect(source.menuKeepsImageSizeForItem(path(0))).assertTrue();
      expect(source.menuKeepsImageSizeForItem(path(1))).assertFalse();
      expect(source.menuKeepsImageSizeForItem(path(9))).assertFalse();
    });

    it('theConfigurationDataSourceReadsTheItemKey', 0, () => {
      const list = new CYLTagListState();
      const sections = JSON.parse('[{"items":[{"title":"a","keepsImageSize":true},{"title":"b"}]}]') as Record<string, Object>[];
      const source = new CYLTagListConfigurationSource(sections, list);
      expect(source.menuKeepsImageSizeForItem(path(0))).assertTrue();
      expect(source.menuKeepsImageSizeForItem(path(1))).assertFalse();
    });

    it('anItemThatKeepsItsImageSizeGetsTheImagesOwnSizeAndOthersTheStyles', 0, () => {
      const list = listOf([tag(1, 'Same', BIG, true), tag(2, 'Same', BIG, false), tag(3, 'Same', MISSING, true)]);
      const base = list.styleForItem(path(1));
      expect(base.imageSize.width).assertEqual(new CYLMenuStyle().imageSize.width);
      const own = list.styleForItem(path(0));
      expect(own.imageSize.width).assertEqual(40);
      expect(own.imageSize.height).assertEqual(30);
      // The same look; the base style itself is not changed.
      expect(own.itemHeight).assertEqual(base.itemHeight);
      expect(base.imageSize.width).assertEqual(new CYLMenuStyle().imageSize.width);
      // Made once per base style and size.
      expect(list.styleForItem(path(0)) === own).assertTrue();
      // An image whose size cannot be read falls back to the style's size, never 0.
      expect(list.styleForItem(path(2)).imageSize.width).assertEqual(base.imageSize.width);
      expect(list.styleForItem(path(2)).imageSize.height).assertEqual(base.imageSize.height);
    });

    it('anAnimatedIconKeepsItsSize', 0, () => {
      const animated = tag(1, 'Same', BIG, true);
      animated.animationURL = 'asset:icons/a.json';
      const list = listOf([animated, tag(2, 'Same', BIG, false)]);
      const style = list.styleForItem(path(0));
      const resolved = list.styleForItem(path(1)).resolvedAnimationSize;
      expect(style.resolvedAnimationSize.width).assertEqual(resolved.width);
      expect(style.resolvedAnimationSize.height).assertEqual(resolved.height);
    });

    it('theMeasuredWidthUsesTheImagesOwnSize', 0, () => {
      const list = listOf([tag(1, 'Same', BIG, true), tag(2, 'Same', BIG, false), tag(3, 'Same', MISSING, true)]);
      const widths = list.layoutSections()[0].items.map((cell) => cell.width);
      const base = new CYLMenuStyle().imageSize.width;
      expect(widths[0] - widths[1]).assertEqual(40 - base);
      // The unreadable image measures as the style's size: the drawn icon and the width agree.
      expect(widths[2]).assertEqual(widths[1]);
    });

    it('theSizeIsReadOncePerImage', 0, () => {
      let reads = 0;
      CYLImageOwnSize.reader = (source) => {
        reads++;
        return KNOWN(source);
      };
      const list = listOf([tag(1, 'a', BIG, true), tag(2, 'b', BIG, true)]);
      list.styleForItem(path(0));
      list.styleForItem(path(1));
      list.styleForItem(path(0));
      expect(reads).assertEqual(1);
    });

    it('anImageThatCannotBeReadIsReadOnce', 0, () => {
      let reads = 0;
      CYLImageOwnSize.reader = (source) => {
        reads++;
        return KNOWN(source);
      };
      const list = listOf([tag(1, 'a', MISSING, true), tag(2, 'b', MISSING, true)]);
      for (let round = 0; round < 3; round++) {
        list.styleForItem(path(0));
        list.styleForItem(path(1));
      }
      expect(reads).assertEqual(1);
    });

    it('aTallImageOfItsOwnSizeMakesTheTagTallEnoughForIt', 0, () => {
      CYLImageOwnSize.reader = (source) => source === 'tall.png' ? new CYLSize(40, 90) : KNOWN(source);
      const list = listOf([tag(1, 'Same', 'tall.png', true), tag(2, 'Same', BIG, false)]);
      const cells = list.layoutSections()[0].items;
      // Beside the title, the icon is taller than `itemHeight`: the cell is as tall as the icon (PR #76 review).
      expect(cells[0].height >= 90).assertTrue();
    });
  });
}
