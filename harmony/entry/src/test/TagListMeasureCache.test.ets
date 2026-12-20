import { describe, it, expect } from '@ohos/hypium';
import {
  CYLConfiguration, CYLFont, CYLMenuStyle, CYLTagButtonMetrics, CYLTagColorTheme, CYLTagListState, CYLTagTitleMaxLines,
  CYLTextMeasurer
} from 'cyl-collection-view-classify-menu';

/** Counts every measured text; one character is 10 vp wide. */
let measured: number = 0;
/** Counts every measured text size (wrapped text height). */
let measuredHeights: number = 0;
const COUNTING: CYLTextMeasurer = (text: string): number => {
  measured++;
  return Array.from(text).length * 10;
};
/** The height depends on the title, so a stale height shows. */
const COUNTING_HEIGHT = (text: string, font: CYLFont, width: number, maxLines?: number): number => {
  measuredHeights++;
  return 20 + Array.from(text).length;
};

/** A list whose titles wrap (`titleMaxLines` above 1), so tag heights go through `wrappedTextHeight` too. */
function listWithTags(sections: number, itemsPerSection: number): CYLTagListState {
  const sectionConfigurations: Object[] = [];
  for (let s = 0; s < sections; s++) {
    const items: Object[] = [];
    for (let i = 0; i < itemsPerSection; i++) {
      items.push(`Tag ${s}-${i}`);
    }
    const section: CYLConfiguration = {};
    section['title'] = `Section ${s}`;
    section['items'] = items;
    sectionConfigurations.push(section);
  }
  const configuration: CYLConfiguration = {};
  configuration['sections'] = sectionConfigurations;
  const list = new CYLTagListState();
  const style = new CYLMenuStyle();
  style.titleMaxLines = CYLTagTitleMaxLines.unlimited;
  list.style = style;
  list.applyConfiguration(configuration);
  return list;
}

/** Every cell frame of the list's layout as text, to compare two lists. */
function frames(list: CYLTagListState): string {
  const parts: string[] = [];
  list.layoutSections().forEach((section) => {
    section.items.forEach((cell) => {
      parts.push(`${cell.section}.${cell.item}:${cell.x},${cell.y},${cell.width}x${cell.height}`);
    });
  });
  return parts.join(' ');
}

/** Runs `body` with counting measurers installed and puts the real ones back, also when `body` fails (hypium skips `afterEach` then). */
function withCounting(body: () => void): void {
  const savedMeasurer = CYLTagButtonMetrics.textMeasurer;
  const savedHeight = CYLTagButtonMetrics.wrappedTextHeight;
  CYLTagButtonMetrics.textMeasurer = COUNTING;
  CYLTagButtonMetrics.wrappedTextHeight = COUNTING_HEIGHT;
  measured = 0;
  measuredHeights = 0;
  try {
    body();
  } finally {
    CYLTagButtonMetrics.textMeasurer = savedMeasurer;
    CYLTagButtonMetrics.wrappedTextHeight = savedHeight;
  }
}

/** Reads the list's layout five more times through every reader that measures. */
function readAgain(list: CYLTagListState): void {
  for (let pass = 0; pass < 5; pass++) {
    list.layoutSections();
    for (let section = 0; section < 4; section++) {
      list.numberOfVisibleItems(section);
      list.numberOfRows(section);
      list.canFoldSection(section);
    }
  }
}

/**
 * A pass measured while the list's width is not known yet (before the view's first `onAreaChange`) is kept until an
 * input changes or a width arrives. The counters count calls before any cache, not time.
 */
export default function tagListMeasureCacheTest() {
  describe('CYLTagListMeasureCache', () => {
    it('measuresTheTextWidthsOnceWhileTheWidthIsNotKnown', 0, () => {
      withCounting(() => {
        const list = listWithTags(4, 6);
        list.layoutSections();
        const afterFirstLayout = measured;
        expect(afterFirstLayout > 0).assertTrue();
        readAgain(list);
        expect(measured).assertEqual(afterFirstLayout);
      });
    });

    it('measuresTheTextHeightsOnceWhileTheWidthIsNotKnown', 0, () => {
      withCounting(() => {
        const list = listWithTags(4, 6);
        list.layoutSections();
        const afterFirstLayout = measuredHeights;
        expect(afterFirstLayout > 0).assertTrue();
        readAgain(list);
        expect(measuredHeights).assertEqual(afterFirstLayout);
      });
    });

    it('dropsTheKeptPassWhenTheDataChangesWhileTheWidthIsNotKnown', 0, () => {
      withCounting(() => {
        const list = listWithTags(2, 4);
        list.layoutSections();
        const before = measured;
        list.addTagsWithTitles(['A tag added later', 'Another one']);
        const added = frames(list);
        // A kept pass would give the added tags no measured width: a cell is then 1 vp wide.
        expect(added.indexOf(',1x') >= 0).assertFalse();
        expect(measured > before).assertTrue();
        const fresh = listWithTags(2, 4);
        fresh.addTagsWithTitles(['A tag added later', 'Another one']);
        expect(added).assertEqual(frames(fresh));
      });
    });

    it('measuresAgainWhenTheWidthBecomesKnownAndWhenInvalidated', 0, () => {
      withCounting(() => {
        const list = listWithTags(2, 4);
        list.layoutSections();
        const unknownWidth = measured;
        list.setLayoutWidth(320);
        list.layoutSections();
        expect(measured > unknownWidth).assertTrue();
        const known = measured;
        list.invalidateMeasurements();
        list.layoutSections();
        expect(measured > known).assertTrue();
      });
    });

    it('measuresAgainWhenTheWidthGoesBackToZero', 0, () => {
      withCounting(() => {
        const list = listWithTags(2, 12);
        list.layoutSections();
        list.setLayoutWidth(320);
        list.layoutSections();
        const atKnownWidth = measured;
        list.setLayoutWidth(0);
        const atZero = frames(list);
        expect(measured > atKnownWidth).assertTrue();
        const fresh = listWithTags(2, 12);
        expect(atZero).assertEqual(frames(fresh));
        const afterReturn = measured;
        readAgain(list);
        expect(measured).assertEqual(afterReturn);
      });
    });

    it('aSetterWhileTheWidthIsNotKnownMeasuresNothingAgain', 0, () => {
      withCounting(() => {
        const list = listWithTags(4, 6);
        list.layoutSections();
        const afterFirstLayout = measured;
        for (let call = 0; call < 5; call++) {
          list.showsSectionHeaders = !list.showsSectionHeaders;
        }
        expect(measured).assertEqual(afterFirstLayout);
      });
    });

    it('aChangeOfFontScaleMaxItemHeightOrColorThemeMeasuresAgainWhileTheWidthIsNotKnown', 0, () => {
      withCounting(() => {
        const list = listWithTags(2, 4);
        list.layoutSections();
        let before = measured;
        list.fontScale = 2;
        expect(measured > before).assertTrue();
        before = measured;
        list.maxItemHeight = 44;
        expect(measured > before).assertTrue();
        before = measured;
        list.colorTheme = CYLTagColorTheme.pureCyan;
        expect(measured > before).assertTrue();
      });
    });

    it('theKeptPassGivesTheContentHeightOfTheLayoutWhileTheWidthIsNotKnown', 0, () => {
      withCounting(() => {
        const list = listWithTags(4, 6);
        list.layoutSections();
        const sections = list.layoutSections();
        const last = sections[sections.length - 1];
        const fromFrames = Math.ceil(last.y + last.height) + list.titleHeight();
        const first = list.contentHeight;
        list.showsSectionHeaders = !list.showsSectionHeaders;
        list.showsSectionHeaders = !list.showsSectionHeaders;
        expect(list.contentHeight).assertEqual(first);
        expect(list.heightThatFitsWidth(0)).assertEqual(first);
        expect(first).assertEqual(fromFrames);
        const smaller = listWithTags(4, 3);
        expect(smaller.contentHeight < first).assertTrue();
      });
    });
  });
}
