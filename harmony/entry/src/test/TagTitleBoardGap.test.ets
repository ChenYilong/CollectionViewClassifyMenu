import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import {
  CYLControlState, CYLFont, CYLHeaderSeparatorStyle, CYLIndexPath, CYLLayoutDirection, CYLMenuDataSource,
  CYLMenuFoldControl, CYLMenuFoldControlContent, CYLMenuFoldControlPosition, CYLMenuStyle, CYLMenuTitlePosition,
  CYLSectionStyle, CYLSectionStyleMetrics, CYLTagBackgroundStyle, CYLTagButtonMetrics, CYLTagImagePlacement,
  CYLTagListItemFrame, CYLTagListSectionFrame, CYLTagListState, CYLTextMeasurer
} from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string, font: CYLFont): number => Array.from(text).length * 10;
const LIST_WIDTH: number = 320;
const TITLE: string = 'Sites';
const TITLE_IMAGE: string = 'common/star.png';
/** The space above the title's box, and below it when the title is not the header of the first board. */
const TITLE_INSET: number = 10;
/** The default section insets: left and top. */
const SIDE_INSET: number = 16;
const SECTION_TOP_INSET: number = 10;
const SIX_TAGS: number = 6;
const MANY_TAGS: number = 24;
const TALL_TITLE_BOX: number = 60;
const BOARD_SPACING: number = CYLSectionStyleMetrics.headerBoardSpacing;
const HALF_TITLE_PADDING: number = CYLSectionStyleMetrics.headerBoardTitlePadding / 2;

class CYLTitleGapSource implements CYLMenuDataSource {
  private counts: number[];

  constructor(counts: number[]) {
    this.counts = counts;
  }

  numberOfSectionsInMenu = (): number => this.counts.length;
  menuNumberOfItemsInSection = (section: number): number => this.counts[section];
  menuTitleForSection = (section: number): string => `Section ${section}`;
  menuTitleForItem = (indexPath: CYLIndexPath): string => `Tag ${indexPath.item < 10 ? '0' : ''}${indexPath.item}`;
}

/** What a test changes on a list before it is laid out. */
type CYLTitleGapSetup = (list: CYLTagListState) => void;

const NO_SETUP: CYLTitleGapSetup = (list: CYLTagListState): void => {
};

function makeList(style: CYLMenuStyle, title: string | undefined, headers: boolean, counts: number[] = [SIX_TAGS],
  setup: CYLTitleGapSetup = NO_SETUP): CYLTagListState {
  const list = new CYLTagListState();
  list.style = style;
  list.showsSectionHeaders = headers;
  list.menuDataSource = new CYLTitleGapSource(counts);
  list.title = title;
  setup(list);
  list.setLayoutWidth(LIST_WIDTH);
  list.reloadMenuData();
  return list;
}

function dividerStyle(): CYLMenuStyle {
  const style = new CYLMenuStyle();
  style.headerSeparatorStyle = CYLHeaderSeparatorStyle.line;
  return style;
}

function plainStyle(): CYLMenuStyle {
  const style = new CYLMenuStyle();
  style.sectionStyle = CYLSectionStyle.plain;
  return style;
}

/** The default style with the two Liquid Glass backgrounds: all an app sets for the glass look. */
function glassStyle(): CYLMenuStyle {
  const style = new CYLMenuStyle();
  style.backgroundStyle = CYLTagBackgroundStyle.liquidGlass;
  style.sectionBackgroundStyle = CYLTagBackgroundStyle.liquidGlass;
  return style;
}

function firstSection(list: CYLTagListState): CYLTagListSectionFrame {
  return list.layoutSections()[0];
}

/** The first section's header height, card and tag frames (below the title area), as one comparable string. */
function sectionKey(list: CYLTagListState): string {
  const frame = firstSection(list);
  const card = frame.card;
  const parts: string[] = [`h${frame.headerHeight} H${frame.height}`, `c${card?.x},${card?.y},${card?.width},${card?.height}`];
  frame.items.forEach((c: CYLTagListItemFrame) => {
    parts.push(`${c.x},${c.y},${c.width},${c.height}`);
  });
  return parts.join('|');
}

function titleLine(list: CYLTagListState): number {
  return Math.ceil(CYLTagButtonMetrics.lineHeight(list.titleStyle.titleFont(CYLControlState.NORMAL, list.fontScale)));
}

function titleBox(list: CYLTagListState): number {
  return Math.ceil(CYLTagButtonMetrics.height(list.titleStyle, list.fontScale));
}

/** The bottom of the title's text: the text is centered in the title's box. */
function titleTextBottom(list: CYLTagListState): number {
  const frame = list.titleFrame();
  return frame.y + frame.height / 2 + titleLine(list) / 2;
}

/** The top of the first board in the list's coordinates (the sections start below the title area). */
function boardTop(list: CYLTagListState): number {
  return list.titleHeight() + (firstSection(list).card?.y ?? 0);
}

/** The distance from the bottom of the first section header's text (centered in the header) to its board. */
function headerTextToBoard(list: CYLTagListState): number {
  const frame = firstSection(list);
  const line = Math.ceil(CYLTagButtonMetrics.lineHeight(list.style.headerFontFor(list.fontScale)));
  return (frame.card?.y ?? 0) - (frame.y + frame.headerHeight / 2 + line / 2);
}

/** The old title area: the box and `TITLE_INSET` above and below it. */
function oldTitleHeight(list: CYLTagListState): number {
  return titleBox(list) + 2 * TITLE_INSET;
}

/** What the rule removes: the rest of the old space below the title's text, and the section's top inset down to the header spacing. */
function removedSpace(list: CYLTagListState): number {
  const slack = (titleBox(list) - titleLine(list)) / 2;
  return TITLE_INSET + slack - HALF_TITLE_PADDING + SECTION_TOP_INSET - BOARD_SPACING;
}

function expectMeasuredAsLaidOut(list: CYLTagListState): void {
  expect(list.heightThatFitsWidth(LIST_WIDTH)).assertEqual(list.contentHeight);
}

/** The unchanged geometry: the title's box 10 below the top, the list 10 below the box, the first section as without a title. */
function expectOldGeometry(list: CYLTagListState, untitled: CYLTagListState): void {
  expect(list.titleFrame().y).assertEqual(TITLE_INSET);
  expect(list.titleFrame().height).assertEqual(titleBox(list));
  expect(list.titleHeight()).assertEqual(oldTitleHeight(list));
  expect(list.contentHeight - untitled.contentHeight).assertEqual(oldTitleHeight(list));
  if (list.layoutSections().length > 0) {
    expect(sectionKey(list)).assertEqual(sectionKey(untitled));
  }
  expectMeasuredAsLaidOut(list);
}

/** The new geometry: the board follows the title's text as it follows a header's text; the title's box is where it was. */
function expectTitleIsBoardHeader(list: CYLTagListState): void {
  expect(boardTop(list) - titleTextBottom(list)).assertEqual(HALF_TITLE_PADDING + BOARD_SPACING);
  expect(firstSection(list).card?.y).assertEqual(BOARD_SPACING);
  expect(list.titleFrame().y).assertEqual(TITLE_INSET);
  expect(list.titleFrame().height).assertEqual(titleBox(list));
  expectMeasuredAsLaidOut(list);
}

/**
 * The list title is the header of the board below it (docs/tag-section-style.md): with a title, a first section that
 * shows no header and the default look (`insetGrouped`, no header divider), the board follows the title's text as
 * closely as it follows a section header's text. Every other case keeps the title area (a tag-high box with 10 above and
 * 10 below) and the section's top inset. The Android counterpart is `CYLTagTitleBoardGapTest`.
 */
export default function tagTitleBoardGapTest() {
  let saved: CYLTextMeasurer = FIXED;

  describe('CYLTagTitleBoardGap', () => {
    beforeEach(() => {
      saved = CYLTagButtonMetrics.textMeasurer;
      CYLTagButtonMetrics.textMeasurer = FIXED;
    });

    afterEach(() => {
      CYLTagButtonMetrics.textMeasurer = saved;
    });

    it('theTitleIsAsCloseToTheBoardAsASectionHeader', 0, () => {
      const list = makeList(new CYLMenuStyle(), TITLE, false);
      const headed = makeList(new CYLMenuStyle(), undefined, true);
      expect(headerTextToBoard(headed)).assertEqual(HALF_TITLE_PADDING + BOARD_SPACING);
      expect(boardTop(list) - titleTextBottom(list)).assertEqual(headerTextToBoard(headed));
      expectTitleIsBoardHeader(list);
      // The tags follow the board: one card padding below its top.
      expect(firstSection(list).items[0].y).assertEqual(BOARD_SPACING + CYLSectionStyleMetrics.cardPadding);
    });

    it('theGlassStyleAndFlatTagsGetTheSameDistance', 0, () => {
      const glass = makeList(glassStyle(), TITLE, false);
      expectTitleIsBoardHeader(glass);
      // `setTagsWithTitles`: one section of tags with no header, the reported case.
      const tags = new CYLTagListState();
      tags.style = glassStyle();
      tags.title = TITLE;
      tags.setLayoutWidth(LIST_WIDTH);
      tags.setTagsWithTitles(['One', 'Two', 'Three']);
      expectTitleIsBoardHeader(tags);
    });

    it('aTallerTitleBoxLetsTheListStartInsideItsEmptyLowerPart', 0, () => {
      const list = makeList(new CYLMenuStyle(), TITLE, false, [SIX_TAGS], (l: CYLTagListState): void => {
        const style = CYLTagListState.defaultTitleStyle();
        style.itemHeight = TALL_TITLE_BOX;
        l.titleStyle = style;
      });
      expect(titleBox(list)).assertEqual(TALL_TITLE_BOX);
      // The title area ends above the box's bottom edge.
      expect(list.titleHeight() < TITLE_INSET + TALL_TITLE_BOX).assertTrue();
      expectTitleIsBoardHeader(list);
    });

    it('theContentHeightShrinksByExactlyTheRemovedSpace', 0, () => {
      const list = makeList(new CYLMenuStyle(), TITLE, false);
      const old = makeList(dividerStyle(), TITLE, false);
      expect(old.contentHeight - list.contentHeight).assertEqual(removedSpace(list));
      expect(list.titleHeight()).assertEqual(oldTitleHeight(list) - (removedSpace(list) - (SECTION_TOP_INSET - BOARD_SPACING)));
    });

    it('aHeaderDividerKeepsTheOldTitleArea', 0, () => {
      expectOldGeometry(makeList(dividerStyle(), TITLE, false), makeList(dividerStyle(), undefined, false));
    });

    it('thePlainStyleKeepsTheOldTitleArea', 0, () => {
      expectOldGeometry(makeList(plainStyle(), TITLE, false), makeList(plainStyle(), undefined, false));
    });

    it('aFirstSectionWithItsOwnHeaderKeepsTheOldTitleArea', 0, () => {
      const list = makeList(new CYLMenuStyle(), TITLE, true);
      expectOldGeometry(list, makeList(new CYLMenuStyle(), undefined, true));
      // Its own header keeps the short gap to its board.
      expect(headerTextToBoard(list)).assertEqual(HALF_TITLE_PADDING + BOARD_SPACING);
    });

    it('aHeaderFoldControlOnAFoldableSectionKeepsTheOldTitleArea', 0, () => {
      const fold: CYLTitleGapSetup = (l: CYLTagListState): void => {
        l.defaultVisibleRows = 1;
        l.foldControl = new CYLMenuFoldControl(CYLMenuFoldControlPosition.headerTrailing, CYLMenuFoldControlContent.title);
      };
      const list = makeList(new CYLMenuStyle(), TITLE, false, [MANY_TAGS], fold);
      expect(firstSection(list).headerHeight > 0).assertTrue();
      expectOldGeometry(list, makeList(new CYLMenuStyle(), undefined, false, [MANY_TAGS], fold));
      // A section too short to fold shows no header: the title is its header.
      const short = makeList(new CYLMenuStyle(), TITLE, false, [1], fold);
      expect(firstSection(short).headerHeight).assertEqual(0);
      expectTitleIsBoardHeader(short);
    });

    it('aTitleThatIsOnlyAnImageKeepsTheOldTitleArea', 0, () => {
      const image: CYLTitleGapSetup = (l: CYLTagListState): void => {
        l.titleImage = TITLE_IMAGE;
      };
      expectOldGeometry(makeList(new CYLMenuStyle(), undefined, false, [SIX_TAGS], image),
        makeList(new CYLMenuStyle(), undefined, false));
      // An image next to the text: the rule is about the text line.
      expectTitleIsBoardHeader(makeList(new CYLMenuStyle(), TITLE, false, [SIX_TAGS], image));
    });

    it('aStackedTitleStyleKeepsTheOldTitleArea', 0, () => {
      const stacked: CYLTitleGapSetup = (l: CYLTagListState): void => {
        const style = CYLTagListState.defaultTitleStyle();
        style.imagePlacement = CYLTagImagePlacement.top;
        l.titleStyle = style;
        l.titleImage = TITLE_IMAGE;
      };
      expectOldGeometry(makeList(new CYLMenuStyle(), TITLE, false, [SIX_TAGS], stacked),
        makeList(new CYLMenuStyle(), undefined, false));
    });

    it('aListWithoutSectionsKeepsTheOldTitleArea', 0, () => {
      expectOldGeometry(makeList(new CYLMenuStyle(), TITLE, false, []), makeList(new CYLMenuStyle(), undefined, false, []));
    });

    it('onlyTheFirstSectionFollowsTheTitle', 0, () => {
      const list = makeList(new CYLMenuStyle(), TITLE, false, [SIX_TAGS, SIX_TAGS]);
      const untitled = makeList(new CYLMenuStyle(), undefined, false, [SIX_TAGS, SIX_TAGS]);
      expectTitleIsBoardHeader(list);
      const second = list.layoutSections()[1];
      const untitledSecond = untitled.layoutSections()[1];
      // The second section keeps its top inset; it only moves up with the first.
      expect((second.card?.y ?? 0) - second.y).assertEqual(SECTION_TOP_INSET);
      expect(untitledSecond.y - second.y).assertEqual(SECTION_TOP_INSET - BOARD_SPACING);
    });

    it('theTitlePositionAndRightToLeftOnlyMoveTheTitleSideways', 0, () => {
      const leading = makeList(new CYLMenuStyle(), TITLE, false);
      const centered = makeList(new CYLMenuStyle(), TITLE, false, [SIX_TAGS], (l: CYLTagListState): void => {
        l.titlePosition = CYLMenuTitlePosition.topCenter;
      });
      const rtl = makeList(new CYLMenuStyle(), TITLE, false, [SIX_TAGS], (l: CYLTagListState): void => {
        l.layoutDirection = CYLLayoutDirection.rtl;
      });
      const width = leading.titleFrame().width;
      expect(leading.titleFrame().x).assertEqual(SIDE_INSET);
      expect(centered.titleFrame().x).assertEqual(Math.floor((LIST_WIDTH - width) / 2));
      expect(rtl.titleFrame().x).assertEqual(LIST_WIDTH - SIDE_INSET - width);
      expectTitleIsBoardHeader(centered);
      expectTitleIsBoardHeader(rtl);
      expect(centered.contentHeight).assertEqual(leading.contentHeight);
      expect(rtl.contentHeight).assertEqual(leading.contentHeight);
    });

    it('settingAndClearingTheTitleAfterLayoutMovesTheBoard', 0, () => {
      const list = makeList(new CYLMenuStyle(), undefined, false);
      const untitled = list.contentHeight;
      expect(firstSection(list).card?.y).assertEqual(SECTION_TOP_INSET);
      list.title = TITLE;
      expectTitleIsBoardHeader(list);
      expect(list.contentHeight).assertEqual(untitled + oldTitleHeight(list) - removedSpace(list));
      list.title = undefined;
      expect(firstSection(list).card?.y).assertEqual(SECTION_TOP_INSET);
      expect(list.titleHeight()).assertEqual(0);
      expect(list.contentHeight).assertEqual(untitled);
      list.title = TITLE;
      expectTitleIsBoardHeader(list);
      // Showing the section's own header afterwards gives the title its old area back.
      list.showsSectionHeaders = true;
      expect(list.titleHeight()).assertEqual(oldTitleHeight(list));
      expectMeasuredAsLaidOut(list);
    });
  });
}
