import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import { CYLIndexPath, CYLTagButtonMetrics, CYLTagListState, CYLTextMeasurer, CYLFont } from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string, font: CYLFont): number => Array.from(text).length * 10;
const VIEWPORT: number = 100;
const INSET: number = 80;

/** A list taller than its viewport, with the scroll offsets it asks its view for. */
function tallList(offsets: number[]): CYLTagListState {
  const list = new CYLTagListState();
  const titles: string[] = [];
  for (let i = 0; i < 60; i++) {
    titles.push(`tag ${i}`);
  }
  list.addTagsWithTitles(titles);
  list.setLayoutWidth(200);
  list.setViewportHeight(VIEWPORT);
  list.attach(() => {}, (offset: number, animated: boolean) => offsets.push(offset));
  return list;
}

function last(list: CYLTagListState): CYLIndexPath {
  return { section: 0, item: list.tags.length - 1 };
}

/**
 * CYLTagListState.bottomOverlayInset: what the host draws over the list's bottom edge (a tab bar the list does not know
 * about). As the Android CYLTagListView's: the list can scroll that much further, only while it scrolls itself.
 */
export default function tagListBottomOverlayInsetTest() {
  let saved: CYLTextMeasurer = FIXED;

  describe('CYLTagListBottomOverlayInset', () => {
    beforeEach(() => {
      saved = CYLTagButtonMetrics.textMeasurer;
      CYLTagButtonMetrics.textMeasurer = FIXED;
    });

    afterEach(() => {
      CYLTagButtonMetrics.textMeasurer = saved;
    });

    it('isZeroByDefault', 0, () => {
      const list = new CYLTagListState();
      expect(list.bottomOverlayInset).assertEqual(0);
      expect(list.appliedBottomOverlayInset).assertEqual(0);
    });

    it('leavesTheContentHeightAlone', 0, () => {
      const list = tallList([]);
      const height = list.contentHeight;
      expect(height > VIEWPORT).assertTrue();
      list.bottomOverlayInset = INSET;
      expect(list.contentHeight).assertEqual(height);
      expect(list.appliedBottomOverlayInset).assertEqual(INSET);
    });

    it('letsTheLastRowScrollAboveTheOverlay', 0, () => {
      const offsets: number[] = [];
      const list = tallList(offsets);
      list.scrollToItem(last(list), false);
      const without = offsets[offsets.length - 1];
      list.bottomOverlayInset = INSET;
      list.scrollToItem(last(list), false);
      expect(without).assertEqual(list.contentHeight - VIEWPORT);
      expect(offsets[offsets.length - 1] > without).assertTrue();
      expect(offsets[offsets.length - 1] <= list.contentHeight + INSET - VIEWPORT).assertTrue();
    });

    it('addsNothingWhileTheListDoesNotScroll', 0, () => {
      const list = tallList([]);
      list.bottomOverlayInset = INSET;
      list.isScrollEnabled = false;
      expect(list.appliedBottomOverlayInset).assertEqual(0);
      list.isScrollEnabled = true;
      expect(list.appliedBottomOverlayInset).assertEqual(INSET);
    });

    it('ignoresANegativeValue', 0, () => {
      const list = new CYLTagListState();
      list.bottomOverlayInset = -5;
      expect(list.appliedBottomOverlayInset).assertEqual(0);
    });
  });
}
