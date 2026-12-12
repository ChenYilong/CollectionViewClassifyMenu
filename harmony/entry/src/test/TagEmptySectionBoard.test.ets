import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import { CYLLiquidGlass } from 'cyl-animated-item';
import {
  CYLFont, CYLIndexPath, CYLMenuDataSource, CYLMenuStyle, CYLRect, CYLTag, CYLTagBackgroundStyle, CYLTagButtonMetrics,
  CYLTagListSectionFrame, CYLTagListState, CYLTextMeasurer
} from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string, font: CYLFont): number => Array.from(text).length * 10;
const LIST_WIDTH: number = 320;
const THREE_TAGS: number = 3;
const TWO_TAGS: number = 2;

class CYLEmptySectionSource implements CYLMenuDataSource {
  private counts: number[];

  constructor(counts: number[]) {
    this.counts = counts;
  }

  numberOfSectionsInMenu = (): number => this.counts.length;
  menuNumberOfItemsInSection = (section: number): number => this.counts[section];
  menuTitleForSection = (section: number): string => `Section ${section}`;
  menuTitleForItem = (indexPath: CYLIndexPath): string => `Tag ${indexPath.item}`;
}

function sourceList(counts: number[], headers: boolean): CYLTagListState {
  const list = new CYLTagListState();
  list.style = CYLMenuStyle.defaultStyle();
  list.showsSectionHeaders = headers;
  list.menuDataSource = new CYLEmptySectionSource(counts);
  list.setLayoutWidth(LIST_WIDTH);
  list.reloadMenuData();
  return list;
}

/** The consumer's list before its data arrives: the default style, the two Liquid Glass backgrounds and no tags. */
function glassTagsList(): CYLTagListState {
  const style = CYLMenuStyle.defaultStyle();
  style.backgroundStyle = CYLTagBackgroundStyle.liquidGlass;
  style.sectionBackgroundStyle = CYLTagBackgroundStyle.liquidGlass;
  const list = new CYLTagListState();
  list.style = style;
  list.setLayoutWidth(LIST_WIDTH);
  list.replaceTags([]);
  return list;
}

function tags(count: number): CYLTag[] {
  const result: CYLTag[] = [];
  for (let i = 0; i < count; i++) {
    result.push(new CYLTag(0, `Tag ${i}`));
  }
  return result;
}

/** The height of a section without a header and without items: the insets and the card's padding, as before. */
function emptySectionHeight(style: CYLMenuStyle): number {
  return style.sectionInsets.top + style.sectionContentInsets.top + style.sectionContentInsets.bottom +
  style.sectionInsets.bottom;
}

/**
 * A section without items draws no board (docs/tag-section-style.md, "Round 4"), as the iOS core
 * (`CYLTagListLayout.cardAttributes(forSection:)`: the card spans the items' frames, so a section with none has no card). It
 * is a drawing rule only: the section keeps its header, its insets and the card's padding in the heights. The Android
 * counterpart is `CYLTagEmptySectionBoardTest`.
 */
export default function tagEmptySectionBoardTest() {
  let savedMeasurer: CYLTextMeasurer = FIXED;
  let savedOverride: boolean | undefined = undefined;

  describe('CYLTagEmptySectionBoard', () => {
    beforeEach(() => {
      savedMeasurer = CYLTagButtonMetrics.textMeasurer;
      CYLTagButtonMetrics.textMeasurer = FIXED;
      savedOverride = CYLLiquidGlass.activeOverride;
      CYLLiquidGlass.activeOverride = true;
    });

    afterEach(() => {
      CYLTagButtonMetrics.textMeasurer = savedMeasurer;
      CYLLiquidGlass.activeOverride = savedOverride;
    });

    it('aSectionWithoutItemsHasNoCardAndKeepsItsHeight', 0, () => {
      const list = sourceList([0], false);
      const frame: CYLTagListSectionFrame = list.layoutSections()[0];
      expect(frame.card === undefined).assertTrue();
      expect(frame.height).assertEqual(emptySectionHeight(list.style));
      expect(list.heightThatFitsWidth(LIST_WIDTH)).assertEqual(list.titleHeight() + emptySectionHeight(list.style));
      expect(sourceList([THREE_TAGS], false).layoutSections()[0].card === undefined).assertFalse();
    });

    it('onlyTheEmptySectionLosesItsCardAndTheNextSectionStaysWhereItWas', 0, () => {
      const list = sourceList([THREE_TAGS, 0, TWO_TAGS], true);
      const frames = list.layoutSections();
      expect(frames[0].card === undefined).assertFalse();
      expect(frames[1].card === undefined).assertTrue();
      expect(frames[2].card === undefined).assertFalse();
      const style = list.style;
      const last = frames[2];
      const boardOffset = (last.card as CYLRect).y - last.y - last.headerHeight;
      expect(frames[1].height).assertEqual(frames[1].headerHeight + boardOffset + style.sectionContentInsets.top +
      style.sectionContentInsets.bottom + style.sectionInsets.bottom);
      expect(last.y).assertEqual(frames[1].y + frames[1].height);
    });

    it('aGlassListOfNoTagsHasNoBoard', 0, () => {
      const list = glassTagsList();
      const frames = list.layoutSections();
      expect(frames.length).assertEqual(1);
      expect(frames[0].card === undefined).assertTrue();
      expect(frames[0].height).assertEqual(emptySectionHeight(list.style));
    });

    it('theBoardFollowsTheTagsWhenTheyArriveAndLeave', 0, () => {
      const list = glassTagsList();
      list.replaceTags(tags(THREE_TAGS));
      expect(list.layoutSections()[0].card === undefined).assertFalse();
      list.replaceTags([]);
      expect(list.layoutSections()[0].card === undefined).assertTrue();
      list.replaceTags(tags(TWO_TAGS));
      list.removeAllTags();
      expect(list.layoutSections()[0].card === undefined).assertTrue();
    });
  });
}
