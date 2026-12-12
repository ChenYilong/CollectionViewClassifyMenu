import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import {
  CYLFont, CYLHeaderSeparatorStyle, CYLHeaderTitleMaxLines, CYLIndexPath, CYLMenuDataSource, CYLMenuDelegate,
  CYLMenuStyle, CYLMenuStyleKey, CYLRect, CYLSectionStyle, CYLSectionStyleMetrics, CYLTag, CYLTagAppearance,
  CYLTagButtonMetrics, CYLTagListCell, CYLTagListKey, CYLTagListSectionFrame, CYLTagListState, CYLTextMeasurer
} from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string, font: CYLFont): number => Array.from(text).length * 10;
const LIST_WIDTH: number = 320;
/** The default section insets, left and right, and the card's padding. */
const SIDE_INSET: number = 16;
const CARD_PADDING: number = 12;
const WIDE_BOARD_INSET: number = 20;
const DEFAULT_SECTION_TOP: number = 10;
const DEFAULT_HEADER_HEIGHT: number = 36;
const ANIMATION: string = 'asset:tab_home_animate.json';

function path(item: number): CYLIndexPath {
  return { section: 0, item: item };
}

/** Three tags, the second with an animated icon. */
class CYLThreeTagsSource implements CYLMenuDataSource {
  numberOfSectionsInMenu = (): number => 1;
  menuNumberOfItemsInSection = (section: number): number => 3;
  menuTitleForSection = (section: number): string => 'Section';
  menuTitleForItem = (indexPath: CYLIndexPath): string => `Tag ${indexPath.item}`;
  menuAnimationURLForItem = (indexPath: CYLIndexPath): string | undefined =>
    indexPath.item === 1 ? ANIMATION : undefined;
}

function styleOf(sectionStyle: CYLSectionStyle): CYLMenuStyle {
  const style = new CYLMenuStyle();
  style.sectionStyle = sectionStyle;
  return style;
}

function listOf(style: CYLMenuStyle): CYLTagListState {
  const list = new CYLTagListState();
  list.style = style;
  list.menuDataSource = new CYLThreeTagsSource();
  list.setLayoutWidth(LIST_WIDTH);
  list.reloadMenuData();
  return list;
}

function firstSection(list: CYLTagListState): CYLTagListSectionFrame {
  return list.layoutSections()[0];
}

/** Records the long presses the delegate is told about. */
class CYLLongPressRecorder implements CYLMenuDelegate {
  items: number[] = [];
  menuDidLongPressItem = (menu: Object, indexPath: CYLIndexPath): void => {
    this.items.push(indexPath.item);
  };
}

/**
 * The remaining API of the iOS core that the port already had under another shape or needed a small addition: the
 * default glass tint forwards, the header-to-board metrics, the configuration keys, `CYLTagAppearance` equality,
 * `boardColumn`, `reportLongPress`, `playsAnimationsOnDisplay` and the tag cell's badge host members.
 */
export default function tagListParityRowsTest() {
  describe('CYLTagListParityRows', () => {
    let saved: CYLTextMeasurer = FIXED;

    beforeEach(() => {
      saved = CYLTagButtonMetrics.textMeasurer;
      CYLTagButtonMetrics.textMeasurer = FIXED;
    });

    afterEach(() => {
      CYLTagButtonMetrics.textMeasurer = saved;
    });

    it('theDefaultGlassTintForwardsToTheSharedComponent', 0, () => {
      expect(CYLMenuStyle.defaultGlassTintAlphaLight).assertEqual(0.10);
      expect(CYLMenuStyle.defaultGlassTintAlphaDark).assertEqual(0.04);
      const tint = CYLMenuStyle.defaultGlassTint();
      expect(tint === '#1AE1DEDC' || tint === '#0AFFFFFF').assertTrue();
    });

    it('aHeaderSizedToItsTextHasTheBoardTitlePaddingAndTheBoardSpacing', 0, () => {
      expect(CYLSectionStyleMetrics.headerBoardTitlePadding).assertEqual(8);
      expect(CYLSectionStyleMetrics.headerBoardSpacing).assertEqual(4);
      const style = styleOf(CYLSectionStyle.insetGrouped);
      const list = listOf(style);
      const line = Math.ceil(CYLTagButtonMetrics.lineHeight(style.headerFontFor(1)));
      const frame = firstSection(list);
      expect(frame.headerHeight).assertEqual(line + CYLSectionStyleMetrics.headerBoardTitlePadding);
      const card = frame.card as CYLRect;
      expect(card.y).assertEqual(frame.y + frame.headerHeight + CYLSectionStyleMetrics.headerBoardSpacing);
      // With a header divider the fixed header band and the section's top inset stay.
      const lined = styleOf(CYLSectionStyle.insetGrouped);
      lined.headerSeparatorStyle = CYLHeaderSeparatorStyle.line;
      const linedFrame = firstSection(listOf(lined));
      expect(linedFrame.headerHeight).assertEqual(DEFAULT_HEADER_HEIGHT);
      const linedCard = linedFrame.card as CYLRect;
      expect(linedCard.y).assertEqual(linedFrame.y + linedFrame.headerHeight + DEFAULT_SECTION_TOP);
    });

    it('theConfigurationKeysSetTheHeaderLinesTheBoardInsetAndTheMaxItemHeight', 0, () => {
      expect(CYLMenuStyleKey.headerMaxLines).assertEqual('headerMaxLines');
      expect(CYLMenuStyleKey.sectionBoardInset).assertEqual('sectionBoardInset');
      expect(CYLTagListKey.maxItemHeight).assertEqual('maxItemHeight');
      const list = CYLTagListState.withConfiguration(JSON.parse(
        `{"maxItemHeight":44,"style":{"headerMaxLines":3,"sectionBoardInset":${WIDE_BOARD_INSET}},` +
          '"sections":[{"items":["a"]}]}') as Record<string, Object>);
      expect(list.maxItemHeight).assertEqual(44);
      expect(list.style.headerMaxLines).assertEqual(3);
      expect(list.style.sectionBoardInset).assertEqual(WIDE_BOARD_INSET);
      const unlimited = CYLTagListState.withConfiguration(JSON.parse(
        '{"style":{"headerMaxLines":"unlimited"},"sections":[{"items":["a"]}]}') as Record<string, Object>);
      expect(unlimited.style.headerMaxLines).assertEqual(CYLHeaderTitleMaxLines.unlimited);
      const absent = CYLTagListState.withConfiguration(JSON.parse(
        '{"sections":[{"items":["a"]}]}') as Record<string, Object>);
      expect(absent.maxItemHeight).assertEqual(Number.MAX_VALUE);
      expect(absent.style.headerMaxLines).assertEqual(CYLHeaderTitleMaxLines.unlimited);
    });

    it('twoAppearancesAreEqualWhenEveryPropertyIsEqualAndAnUnsetColorIsNotASetOne', 0, () => {
      const a = new CYLTagAppearance();
      const b = new CYLTagAppearance();
      expect(a.equals(b)).assertTrue();
      expect(a.copy().equals(a)).assertTrue();
      // A color set to the value of the built-in is explicit: not equal to the unset one.
      a.textColor = b.textColor;
      expect(a.equals(b)).assertFalse();
      b.textColor = b.textColor;
      expect(a.equals(b)).assertTrue();
      a.backgroundColor = '#FF112233';
      expect(a.equals(b)).assertFalse();
      b.backgroundColor = '#FF112233';
      expect(a.equals(b)).assertTrue();
      a.cornerRadius = 4;
      expect(a.equals(b)).assertFalse();
      b.cornerRadius = 4;
      // A width set to the default 0 is explicit too.
      a.borderWidth = 0;
      expect(a.equals(b)).assertFalse();
      b.borderWidth = 0;
      expect(a.equals(b)).assertTrue();
      a.iconColor = '#FF000000';
      expect(a.equals(b)).assertFalse();
      b.iconColor = '#FF000000';
      a.font = CYLFont.systemFont(20);
      expect(a.equals(b)).assertFalse();
    });

    it('theBoardColumnIsTheTagColumnWidenedByTheBoardInsetAndThePlainColumnOtherwise', 0, () => {
      const unset = listOf(styleOf(CYLSectionStyle.insetGrouped));
      const section = unset.contentColumn(0);
      expect(unset.boardColumn(0).x).assertEqual(section.x);
      expect(unset.boardColumn(0).width).assertEqual(section.width);
      const hugging = styleOf(CYLSectionStyle.insetGrouped);
      hugging.sectionBoardInset = 0;
      const tags = listOf(hugging);
      expect(tags.boardColumn(0).x).assertEqual(SIDE_INSET + CARD_PADDING);
      expect(tags.boardColumn(0).width).assertEqual(LIST_WIDTH - 2 * (SIDE_INSET + CARD_PADDING));
      expect(tags.boardColumn(0).x).assertEqual(tags.tagColumn(0).x);
      const wide = styleOf(CYLSectionStyle.insetGrouped);
      wide.sectionBoardInset = WIDE_BOARD_INSET;
      const widened = listOf(wide);
      expect(widened.boardColumn(0).x).assertEqual(widened.tagColumn(0).x - WIDE_BOARD_INSET);
      expect(widened.boardColumn(0).width).assertEqual(widened.tagColumn(0).width + 2 * WIDE_BOARD_INSET);
      // The plain style has no board: the section column, whatever the inset.
      const plain = styleOf(CYLSectionStyle.plain);
      plain.sectionBoardInset = WIDE_BOARD_INSET;
      const flat = listOf(plain);
      expect(flat.boardColumn(0).x).assertEqual(flat.contentColumn(0).x);
      expect(flat.boardColumn(0).width).assertEqual(flat.contentColumn(0).width);
    });

    it('reportLongPressTellsTheDelegateAndTheTagHandler', 0, () => {
      const list = new CYLTagListState();
      list.setTagsWithTitles(['a', 'b', 'c']);
      const recorder = new CYLLongPressRecorder();
      list.menuDelegate = recorder;
      const tagged: string[] = [];
      list.tagLongPressHandler = (index: number, tag: CYLTag) => {
        tagged.push(`${index}:${tag.title}`);
      };
      list.reportLongPress(path(1));
      expect(recorder.items.join(',')).assertEqual('1');
      expect(tagged.join(',')).assertEqual('1:b');
      // An item of a data source has no tag: only the delegate hears of it.
      const sourced = listOf(new CYLMenuStyle());
      const sourcedRecorder = new CYLLongPressRecorder();
      sourced.menuDelegate = sourcedRecorder;
      let handlerCalls = 0;
      sourced.tagLongPressHandler = () => {
        handlerCalls++;
      };
      sourced.reportLongPress(path(2));
      expect(sourcedRecorder.items.join(',')).assertEqual('2');
      expect(handlerCalls).assertEqual(0);
    });

    it('playsAnimationsOnDisplayStartsAnItemsIconOnceAndTurningItOnPlaysAllShownIcons', 0, () => {
      const list = listOf(new CYLMenuStyle());
      expect(list.playsAnimationsOnDisplay).assertFalse();
      expect(list.startsAnimationOnDisplay(path(1), false)).assertFalse();
      const token = list.playToken;
      list.playsAnimationsOnDisplay = true;
      expect(list.playsAnimationsOnDisplay).assertTrue();
      // Turned on: the icons on screen play at once (iOS `forEachVisibleTagButton { $0.playAnimation() }`).
      expect(list.playToken).assertEqual(token + 1);
      list.playsAnimationsOnDisplay = true;
      expect(list.playToken).assertEqual(token + 1);
      // Only an item with an animation, and only until its cell has started it.
      expect(list.startsAnimationOnDisplay(path(1), false)).assertTrue();
      expect(list.startsAnimationOnDisplay(path(1), true)).assertFalse();
      expect(list.startsAnimationOnDisplay(path(0), false)).assertFalse();
      list.playsAnimationsOnDisplay = false;
      expect(list.startsAnimationOnDisplay(path(1), false)).assertFalse();
    });

    it('playAllAnimationsIsRememberedSoATagLoadedLaterPlaysToo', 0, () => {
      const list = listOf(new CYLMenuStyle());
      expect(list.startsAnimationOnDisplay(path(1), false)).assertFalse();
      list.playAllAnimations();
      // A tag bound after the request (not loaded when it was made) starts its icon once; a started cell does not again.
      expect(list.startsAnimationOnDisplay(path(1), false)).assertTrue();
      expect(list.startsAnimationOnDisplay(path(1), true)).assertFalse();
      expect(list.startsAnimationOnDisplay(path(0), false)).assertFalse();
      // The loop setting is the list's, so the later tag gets it as it is then.
      list.animationLoops = true;
      expect(list.animationLoops).assertTrue();
      expect(list.startsAnimationOnDisplay(path(1), false)).assertTrue();
      list.playsAnimationsOnDisplay = false;
      expect(list.startsAnimationOnDisplay(path(1), false)).assertFalse();
    });

    it('anIconThatLoadsAfterPlayAllAndTheLoopSwitchGetsBothWhenItLoads', 0, () => {
      const list = listOf(new CYLMenuStyle());
      const button = list.dequeueCell(path(1)).button;
      // The tag exists, its icon is not loaded; then the actions are made.
      list.animationLoops = true;
      list.playAllAnimations();
      expect(button.animationLoops).assertFalse();
      expect(button.playToken).assertEqual(0);
      // The icon loads: the lifecycle event applies what the list remembers.
      button.lifecycle.postLifecycleEvent('cyl.tagButton.animationDidLoad');
      expect(button.animationLoops).assertTrue();
      expect(button.playToken).assertEqual(1);
    });

    it('headerHeightIsSetOnceAssignedEvenToTheDefaultAndACopyKeepsIt', 0, () => {
      const style = new CYLMenuStyle();
      expect(style.isHeaderHeightSet).assertFalse();
      expect(style.copy().isHeaderHeightSet).assertFalse();
      style.headerHeight = CYLSectionStyleMetrics.defaultHeaderHeight;
      expect(style.isHeaderHeightSet).assertTrue();
      expect(style.copy().isHeaderHeightSet).assertTrue();
    });

    it('theHeaderFontSizeIs17AndIsTheDefaultHeaderFontsSize', 0, () => {
      expect(CYLSectionStyleMetrics.headerFontSize).assertEqual(17);
      expect(new CYLMenuStyle().headerFont.size).assertEqual(CYLSectionStyleMetrics.headerFontSize);
    });

    it('theCellNamesTheBadgeAnchorAndDescribesItsBadge', 0, () => {
      const cell = new CYLTagListCell();
      cell.configure('Inbox', undefined, undefined, undefined, new CYLMenuStyle(), false, true);
      expect(cell.cylBadgeHostDescribesBadge).assertFalse();
      cell.configureBadge('NEW', undefined, undefined);
      expect(cell.cylBadgeHostDescribesBadge).assertTrue();
      const size = cell.button.intrinsicSize();
      cell.button.setBounds(size.width, size.height);
      const anchor = cell.cylBadgeAnchorFrame;
      expect(anchor.width > 0).assertTrue();
      expect(anchor.x).assertEqual(cell.button.badgeAnchorFrame.x);
      expect(anchor.width).assertEqual(cell.button.badgeAnchorFrame.width);
      // The cell reads the badge as part of its own label, so the badge needs no description of its own.
      expect(cell.accessibilityLabel).assertEqual(`Inbox, ${cell.button.accessibilityValue}`);
      cell.configureBadge(undefined, undefined, undefined);
      expect(cell.cylBadgeHostDescribesBadge).assertFalse();
    });
  });
}
