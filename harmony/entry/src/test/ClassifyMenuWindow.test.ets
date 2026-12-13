import { describe, it, expect } from '@ohos/hypium';
import {
  CYLClassifyMenuViewController, CYLClassifyMenuWindowMarginFraction, cylClassifyMenuWindowRange, cylFramesInWindow,
  CYLIndexPath, CYLMenuDataSource, CYLRect
} from 'cyl-collection-view-classify-menu';

class Titles implements CYLMenuDataSource {
  private readonly counts: number[];

  constructor(counts: number[]) {
    this.counts = counts;
  }

  numberOfSectionsInMenu(): number {
    return this.counts.length;
  }

  menuNumberOfItemsInSection(section: number): number {
    return this.counts[section];
  }

  menuTitleForSection(section: number): string {
    return `S${section}`;
  }

  menuTitleForItem(indexPath: CYLIndexPath): string {
    return `Tag ${indexPath.section}-${indexPath.item}`;
  }
}

/** `CYLClassifyMenuViewController.scrollViewDidScroll`: only the headers and cells near the screen have views. */
export default function classifyMenuWindowTest() {
  describe('CYLClassifyMenuWindow', () => {
    it('theWindowAtTheTopReachesHalfAScreenBelowTheScreen', 0, () => {
      const range = cylClassifyMenuWindowRange(0, 800, 0, 10000);
      expect(range.top).assertEqual(0);
      expect(range.bottom).assertEqual(800 + 800 * CYLClassifyMenuWindowMarginFraction);
    });

    it('theWindowInTheMiddleReachesHalfAScreenOnBothSides', 0, () => {
      const range = cylClassifyMenuWindowRange(5000, 800, 100, 10000);
      expect(range.top).assertEqual(5000 - 100 - 400);
      expect(range.bottom).assertEqual(5000 + 800 - 100 + 400);
    });

    it('theWindowAtTheBottomStopsAtTheContentsEnd', 0, () => {
      const range = cylClassifyMenuWindowRange(9500, 800, 0, 10000);
      expect(range.bottom).assertEqual(10000);
      expect(range.top).assertEqual(9500 - 400);
    });

    it('aSpringPastTheTopOrBottomStaysInsideTheContent', 0, () => {
      expect(cylClassifyMenuWindowRange(-60, 800, 0, 10000).top).assertEqual(0);
      const far = cylClassifyMenuWindowRange(20000, 800, 0, 10000);
      expect(far.top).assertEqual(10000);
      expect(far.bottom).assertEqual(10000);
    });

    it('anEmptyMenuAndAShortMenuHaveTheWholeContentInTheWindow', 0, () => {
      const empty = cylClassifyMenuWindowRange(0, 800, 0, 0);
      expect(empty.top).assertEqual(0);
      expect(empty.bottom).assertEqual(0);
      const short = cylClassifyMenuWindowRange(0, 800, 0, 300);
      expect(short.top).assertEqual(0);
      expect(short.bottom).assertEqual(300);
    });

    it('withoutAViewportEverythingIsInTheWindow', 0, () => {
      const range = cylClassifyMenuWindowRange(0, 0, 0, 5000);
      expect(range.bottom).assertEqual(5000);
    });

    it('framesThatTouchTheWindowAreChosenWithTheInset', 0, () => {
      const frames: CYLRect[] = [new CYLRect(0, 0, 50, 30), new CYLRect(0, 100, 50, 30), new CYLRect(0, 400, 50, 30)];
      const range = cylClassifyMenuWindowRange(0, 200, 0, 1000);
      // The window reaches 300; the third frame starts at 400 (415 with the inset).
      expect(cylFramesInWindow(frames, 15, range).join(',')).assertEqual('0,1');
      expect(cylFramesInWindow(frames, 0, cylClassifyMenuWindowRange(300, 200, 0, 1000)).join(',')).assertEqual('2');
      expect(cylFramesInWindow([], 0, range).length).assertEqual(0);
    });

    it('theMenuBuildsOnlyTheCellsNearTheScreenAndKeepsTheHeight', 0, () => {
      const menu = new CYLClassifyMenuViewController();
      menu.menuDataSource = new Titles([200, 200]);
      menu.defaultVisibleRows = 1000;
      menu.setCollectionWidth(320);
      const layout = menu.layout();
      const all = layout.cells.length;
      expect(all > 100).assertTrue();
      const top = menu.scrollViewDidScroll(0, 800, 0, layout);
      expect(top !== undefined).assertTrue();
      expect((top?.cells.length ?? all) < all).assertTrue();
      expect(top?.collectionHeight).assertEqual(layout.collectionHeight);
      // The same window builds nothing again; scrolling a long way moves it.
      expect(menu.scrollViewDidScroll(0, 800, 0, layout) === undefined).assertTrue();
      const lower = menu.scrollViewDidScroll(layout.collectionHeight / 2, 800, 0, layout);
      expect(lower !== undefined).assertTrue();
      expect(lower?.cells[0].key !== top?.cells[0].key).assertTrue();
    });

    it('anEmptyMenuHasNoWindowedCells', 0, () => {
      const menu = new CYLClassifyMenuViewController();
      menu.menuDataSource = new Titles([]);
      menu.setCollectionWidth(320);
      const windowed = menu.windowed(menu.layout());
      expect(windowed.cells.length).assertEqual(0);
      expect(windowed.headers.length).assertEqual(0);
    });
  });
}
