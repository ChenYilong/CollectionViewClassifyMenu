import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import { CYLAnimatedItemBackgroundStyle, CYLLiquidGlass } from 'cyl-animated-item';
import {
  CYLColor, CYLFont, CYLIndexPath, CYLMenuDataSource, CYLMenuStyle, CYLTag, CYLTagBackgroundStyle, CYLTagButton,
  CYLTagButtonMetrics, CYLTagListGlassModifier, CYLTagListSectionFrame, CYLTagListState, CYLTextMeasurer
} from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string, font: CYLFont): number => Array.from(text).length * 10;
const LIST_WIDTH: number = 320;
const TITLE: string = 'Self-check: 7 of 7 passed';
const NAMES: string[] = ['globals', 'syncCall', 'ajaxHookOff', 'promptCancelled', 'call', 'failure', 'event'];
const WHITE: string = '#FFFFFFFF';

/** One section whose title is empty: what an app's own data source gives for "no section title". */
class CYLUntitledSectionSource implements CYLMenuDataSource {
  numberOfSectionsInMenu = (): number => 1;
  menuNumberOfItemsInSection = (section: number): number => NAMES.length;
  menuTitleForSection = (section: number): string => '';
  menuTitleForItem = (indexPath: CYLIndexPath): string => NAMES[indexPath.item];
}

/** The default style with the two Liquid Glass backgrounds: all the consumer sets of the look. */
function defaultGlassStyle(): CYLMenuStyle {
  const style = CYLMenuStyle.defaultStyle();
  style.backgroundStyle = CYLTagBackgroundStyle.liquidGlass;
  style.sectionBackgroundStyle = CYLTagBackgroundStyle.liquidGlass;
  return style;
}

/** The consumer's list as its Android example builds it: a title and `replaceTags`. */
function tagsList(): CYLTagListState {
  const list = new CYLTagListState();
  list.style = defaultGlassStyle();
  list.title = TITLE;
  list.setLayoutWidth(LIST_WIDTH);
  list.replaceTags(NAMES.map((name: string): CYLTag => new CYLTag(0, name)));
  return list;
}

/** The same content from an app's own data source whose one section has no title. */
function dataSourceList(headers: boolean | undefined): CYLTagListState {
  const list = new CYLTagListState();
  list.style = defaultGlassStyle();
  if (headers !== undefined) {
    list.showsSectionHeaders = headers;
  }
  list.menuDataSource = new CYLUntitledSectionSource();
  list.title = TITLE;
  list.setLayoutWidth(LIST_WIDTH);
  list.reloadMenuData();
  return list;
}

function firstSection(list: CYLTagListState): CYLTagListSectionFrame {
  return list.layoutSections()[0];
}

/**
 * The defaults an app gets with `CYLMenuStyle.defaultStyle()` plus the two Liquid Glass backgrounds and nothing else
 * (docs/tag-section-style.md, "Round 3"), each as the Android core has it: (1) a list of tags (`replaceTags`) shows no
 * section header, so its title is the header of the board, with no `showsSectionHeaders` call; a data source's section
 * keeps its header also when its title is empty (Android `headerHeight` does not read the title). (2) While the app never
 * set the list's `backgroundColor`, the glass of the list's tags, title and boards does not blur or brighten the list's
 * own flat background (Android: glass in a list without a `backdropSource`): the tint, the sheen and the rim only.
 */
export default function tagDefaultGlassTest() {
  let savedMeasurer: CYLTextMeasurer = FIXED;
  let savedOverride: boolean | undefined = undefined;

  describe('CYLTagDefaultGlass', () => {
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

    it('aListOfTagsShowsNoSectionHeaderWithoutAnySetting', 0, () => {
      const list = tagsList();
      expect(list.showsSectionHeaders).assertFalse();
      expect(firstSection(list).headerHeight).assertEqual(0);
    });

    it('aListOfTagsEqualsADataSourceListWithTheHeadersOff', 0, () => {
      const tags = firstSection(tagsList());
      const source = firstSection(dataSourceList(false));
      expect(tags.headerHeight).assertEqual(source.headerHeight);
      expect(tags.card?.y).assertEqual(source.card?.y);
      expect(tags.height).assertEqual(source.height);
      expect(tagsList().contentHeight).assertEqual(dataSourceList(false).contentHeight);
    });

    it('aDataSourceSectionWithAnEmptyTitleKeepsItsHeaderAsOnAndroid', 0, () => {
      const list = dataSourceList(undefined);
      expect(list.showsSectionHeaders).assertTrue();
      expect(firstSection(list).headerHeight > 0).assertTrue();
      expect(list.contentHeight > dataSourceList(false).contentHeight).assertTrue();
    });

    it('theDefaultListBackgroundIsNotSampledByTheGlass', 0, () => {
      const list = tagsList();
      expect(list.style.isBackgroundColorSet).assertFalse();
      expect(list.samplesGlassBackdrop).assertFalse();
    });

    it('aBackgroundTheAppSetIsSampledAsBefore', 0, () => {
      const clear = new CYLTagListState();
      const clearStyle = defaultGlassStyle();
      clearStyle.backgroundColor = CYLColor.CLEAR;
      clear.style = clearStyle;
      expect(clear.samplesGlassBackdrop).assertTrue();
      const white = new CYLTagListState();
      const whiteStyle = defaultGlassStyle();
      whiteStyle.backgroundColor = WHITE;
      white.style = whiteStyle;
      expect(white.samplesGlassBackdrop).assertTrue();
    });

    it('theBackdropEffectIsDrawnOnlyForASampledDrawnGlass', 0, () => {
      const glass = CYLAnimatedItemBackgroundStyle.liquidGlass;
      const flat = CYLAnimatedItemBackgroundStyle.flat;
      expect(CYLTagListGlassModifier.drawsBackdropEffect(true, glass)).assertTrue();
      expect(CYLTagListGlassModifier.drawsBackdropEffect(false, glass)).assertFalse();
      expect(CYLTagListGlassModifier.drawsBackdropEffect(true, flat)).assertFalse();
      CYLLiquidGlass.activeOverride = false;
      expect(CYLTagListGlassModifier.drawsBackdropEffect(true, glass)).assertFalse();
    });

    it('theModifierKeepsTheGlassParametersOfTheItem', 0, () => {
      const modifier = new CYLTagListGlassModifier(false, CYLAnimatedItemBackgroundStyle.liquidGlass, CYLColor.CLEAR, 10);
      expect(modifier.samplesBackdrop).assertFalse();
      expect(modifier.style).assertEqual(CYLAnimatedItemBackgroundStyle.liquidGlass);
      expect(modifier.cornerRadius).assertEqual(10);
      expect(modifier.borderWidth).assertEqual(0);
    });

    it('aTagOnItsOwnSamplesAndAChangeRedrawsIt', 0, () => {
      const button = new CYLTagButton('Tag');
      expect(button.samplesGlassBackdrop).assertTrue();
      const before = button.revision;
      button.samplesGlassBackdrop = true;
      expect(button.revision).assertEqual(before);
      button.samplesGlassBackdrop = false;
      expect(button.samplesGlassBackdrop).assertFalse();
      expect(button.revision > before).assertTrue();
    });
  });
}
