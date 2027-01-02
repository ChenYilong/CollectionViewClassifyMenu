import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import {
  CYLFont, CYLIndexPath, CYLMenuDataSource, CYLMenuFoldControl, CYLMenuFoldControlContent, CYLMenuFoldControlPosition,
  CYLMenuStyle, CYLSectionStyle, CYLTagButtonMetrics, CYLTagListItemFrame, CYLTagListState, CYLTagTitleMaxLines,
  CYLTextMeasurer
} from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string, font: CYLFont): number => Array.from(text).length * 10;

/** Same-length titles ("Tag 00"), so every tag has the same width and the row count follows from the tag count. */
class CYLTailFoldSource implements CYLMenuDataSource {
  titles: string[] = [];

  constructor(count: number) {
    for (let i = 0; i < count; i++) {
      this.titles.push(`Tag ${i < 10 ? '0' : ''}${i}`);
    }
  }

  numberOfSectionsInMenu = (): number => 1;
  menuNumberOfItemsInSection = (section: number): number => this.titles.length;
  menuTitleForSection = (section: number): string => 'Section';
  menuTitleForItem = (indexPath: CYLIndexPath): string => this.titles[indexPath.item];
}

/**
 * The row counts below are those of a flat list (the card's padding would narrow the column and move them), so these
 * tests opt out of the default section card.
 */
function plainTailStyle(): CYLMenuStyle {
  const style = new CYLMenuStyle();
  style.sectionStyle = CYLSectionStyle.plain;
  return style;
}

function makeTailList(count: number): CYLTagListState {
  const list = new CYLTagListState();
  list.style = plainTailStyle();
  list.menuDataSource = new CYLTailFoldSource(count);
  list.setLayoutWidth(320);
  list.showsSectionHeaders = false;
  list.defaultVisibleRows = 2;
  list.foldControl = new CYLMenuFoldControl(CYLMenuFoldControlPosition.tail, CYLMenuFoldControlContent.icon);
  list.reloadMenuData();
  return list;
}

function isFoldCell(list: CYLTagListState, item: number): boolean {
  return list.isInlineFoldCell({ section: 0, item: item });
}

/**
 * The tail fold control only appears when the tags need more than defaultVisibleRows rows (iOS CYLTagListFoldingTests,
 * Android CYLTagListTailFoldTest).
 */
export default function tagListTailFoldTest() {
  let saved: CYLTextMeasurer = FIXED;

  describe('CYLTagListTailFold', () => {
    beforeEach(() => {
      saved = CYLTagButtonMetrics.textMeasurer;
      CYLTagButtonMetrics.textMeasurer = FIXED;
    });

    afterEach(() => {
      CYLTagButtonMetrics.textMeasurer = saved;
    });

    it('hasNoFoldCellWhenTheTagsFitInFewerRowsThanDefaultVisibleRows', 0, () => {
      const list = makeTailList(TAGS_IN_ONE_ROW);
      expect(list.numberOfRows(0)).assertEqual(1);
      expect(list.canFoldSection(0)).assertFalse();
      expect(list.showsInlineFoldCell(0)).assertFalse();
      expect(list.numberOfDisplayedItems(0)).assertEqual(TAGS_IN_ONE_ROW);
      expect(isFoldCell(list, TAGS_IN_ONE_ROW)).assertFalse();
    });

    it('hasNoFoldCellWhenTheTagsFitExactlyDefaultVisibleRows', 0, () => {
      const list = makeTailList(TAGS_IN_TWO_ROWS);
      expect(list.numberOfRows(0)).assertEqual(2);
      expect(list.canFoldSection(0)).assertFalse();
      expect(list.showsInlineFoldCell(0)).assertFalse();
      expect(list.numberOfVisibleItems(0)).assertEqual(TAGS_IN_TWO_ROWS);
      expect(list.numberOfDisplayedItems(0)).assertEqual(TAGS_IN_TWO_ROWS);
      expect(isFoldCell(list, TAGS_IN_TWO_ROWS)).assertFalse();
    });

    it('endsWithTheFoldCellWhenTheTagsNeedOneRowMoreThanDefaultVisibleRows', 0, () => {
      const list = makeTailList(TAGS_IN_THREE_ROWS);
      expect(list.numberOfRows(0)).assertEqual(3);
      expect(list.canFoldSection(0)).assertTrue();
      expect(list.isSectionExpanded(0)).assertFalse();
      const visible = list.numberOfVisibleItems(0);
      expect(visible < TAGS_IN_THREE_ROWS).assertTrue();
      expect(list.numberOfDisplayedItems(0)).assertEqual(visible + 1);
      expect(isFoldCell(list, visible)).assertTrue();
      expect(isFoldCell(list, visible - 1)).assertFalse();
      list.setExpanded(true, 0);
      expect(list.isSectionExpanded(0)).assertTrue();
      expect(list.numberOfVisibleItems(0)).assertEqual(TAGS_IN_THREE_ROWS);
      expect(list.numberOfDisplayedItems(0)).assertEqual(TAGS_IN_THREE_ROWS + 1);
      expect(isFoldCell(list, TAGS_IN_THREE_ROWS)).assertTrue();
      expect(isFoldCell(list, TAGS_IN_THREE_ROWS - 1)).assertFalse();
      list.toggleSection(0);
      expect(list.isSectionExpanded(0)).assertFalse();
      expect(list.numberOfDisplayedItems(0)).assertEqual(visible + 1);
      expect(isFoldCell(list, visible)).assertTrue();
    });

    it('keepsTheOnlyShownTagBesideTheFoldCellAfterALeadingEmptyTag', 0, () => {
      // A title wider than the list: the first shown tag cannot share its row with the fold cell.
      const source = new CYLTailFoldSource(0);
      source.titles = ['', 'x'.repeat(40), 'Tag 00'];
      const list = new CYLTagListState();
      list.style = plainTailStyle();
      list.menuDataSource = source;
      list.setLayoutWidth(320);
      list.showsSectionHeaders = false;
      list.defaultVisibleRows = 1;
      list.foldControl = new CYLMenuFoldControl(CYLMenuFoldControlPosition.tail, CYLMenuFoldControlContent.icon);
      list.reloadMenuData();
      expect(list.canFoldSection(0)).assertTrue();
      expect(list.numberOfVisibleItems(0)).assertEqual(2);
      expect(isFoldCell(list, 2)).assertTrue();
    });

    it('showsNoHeaderFoldControlWhenTheTagsFitDefaultVisibleRowsAndNoWidthIsKnownYet', 0, () => {
      const list = new CYLTagListState();
      list.style = plainTailStyle();
      list.menuDataSource = new CYLTailFoldSource(TAGS_IN_TWO_ROWS);
      list.defaultVisibleRows = 2;
      list.foldControl = new CYLMenuFoldControl(CYLMenuFoldControlPosition.headerTrailing, CYLMenuFoldControlContent.icon);
      list.reloadMenuData();
      // No width yet: the layout is unknown, so no section can need a fold.
      expect(list.showsHeaderFoldControl(0)).assertFalse();
      list.setLayoutWidth(320);
      expect(list.numberOfRows(0)).assertEqual(2);
      expect(list.showsHeaderFoldControl(0)).assertFalse();
      list.setLayoutWidth(0);
      expect(list.showsHeaderFoldControl(0)).assertFalse();
    });

    it('showsTheHeaderFoldControlOnlyWhenTheRowsExceedDefaultVisibleRows', 0, () => {
      const list = new CYLTagListState();
      list.style = plainTailStyle();
      list.menuDataSource = new CYLTailFoldSource(TAGS_IN_THREE_ROWS);
      list.defaultVisibleRows = 2;
      list.foldControl = new CYLMenuFoldControl(CYLMenuFoldControlPosition.headerTrailing, CYLMenuFoldControlContent.icon);
      list.setLayoutWidth(320);
      list.reloadMenuData();
      expect(list.showsHeaderFoldControl(0)).assertTrue();
      list.setLayoutWidth(640);
      expect(list.numberOfRows(0)).assertEqual(2);
      expect(list.showsHeaderFoldControl(0)).assertFalse();
    });

    it('narrowsTheLastWideTagBesideTheTailControlAndKeepsThreeRows', 0, () => {
      [false, true].forEach((wraps: boolean) => {
        const source = new CYLTailTitlesSource(WIDE_TITLES.concat(HIDDEN_TITLES));
        const control = tailIconControl();
        const probe = tailTitleList(source, WIDE_LAYOUT_WIDTH, wraps, control);
        const widest = Math.max(tagWidth(probe, 0), tagWidth(probe, 1), tagWidth(probe, 2));
        const list = tailTitleList(source, fittedWidth(widest, probe), wraps, control);
        expect(list.numberOfVisibleItems(0)).assertEqual(WIDE_ROWS);
        const frames = list.layoutSections()[0].items;
        expect(frames.length).assertEqual(WIDE_ROWS + 1);
        expect(frames[WIDE_ROWS].isFoldCell).assertTrue();
        expect(new Set(frames.map((f: CYLTagListItemFrame): number => f.y)).size).assertEqual(WIDE_ROWS);
        expect(frames[WIDE_ROWS].y).assertEqual(frames[WIDE_ROWS - 1].y);
        expect(frames[WIDE_ROWS - 1].width < widest).assertTrue();
        // An icon-only control is as wide as its row is high.
        expect(frames[WIDE_ROWS].width >= frames[WIDE_ROWS].height).assertTrue();
        // Expanded, the last tag has its full width again.
        list.setExpanded(true, 0);
        expect(Math.abs(tagWidth(list, WIDE_ROWS - 1) - widest) < ROUNDING_TOLERANCE).assertTrue();
      });
    });

    it('theTailControlIsAsWideAsATallLastTagIsHigh', 0, () => {
      const source = new CYLTailTitlesSource(WIDE_TITLES.concat(HIDDEN_TITLES), WIDE_ROWS - 1);
      const control = tailIconControl();
      const probe = tailTitleList(source, WIDE_LAYOUT_WIDTH, false, control);
      const widest = Math.max(tagWidth(probe, 0), tagWidth(probe, 1), tagWidth(probe, 2));
      const list = tailTitleList(source, fittedWidth(widest, probe), false, control);
      const frames = list.layoutSections()[0].items;
      expect(frames[WIDE_ROWS - 1].height).assertEqual(TALL_TAG_HEIGHT);
      expect(frames[WIDE_ROWS].height).assertEqual(TALL_TAG_HEIGHT);
      expect(frames[WIDE_ROWS].width).assertEqual(TALL_TAG_HEIGHT);
      expect(frames[WIDE_ROWS - 1].width < widest).assertTrue();
    });

    it('theTailControlIsAtLeastItsMinimumWidth', 0, () => {
      const source = new CYLTailTitlesSource(WIDE_TITLES.concat(HIDDEN_TITLES));
      const control = tailIconControl();
      control.minimumWidth = MINIMUM_CONTROL_WIDTH;
      const probe = tailTitleList(source, WIDE_LAYOUT_WIDTH, false, control);
      const widest = Math.max(tagWidth(probe, 0), tagWidth(probe, 1), tagWidth(probe, 2));
      const list = tailTitleList(source, fittedWidth(widest, probe), false, control);
      const frames = list.layoutSections()[0].items;
      expect(frames[WIDE_ROWS].width >= MINIMUM_CONTROL_WIDTH - ROUNDING_TOLERANCE).assertTrue();
      expect(frames[WIDE_ROWS].width >= frames[WIDE_ROWS].height).assertTrue();
      expect(frames[WIDE_ROWS].y).assertEqual(frames[WIDE_ROWS - 1].y);
      expect(frames[WIDE_ROWS - 1].width < widest).assertTrue();
    });

    it('aBlankTagInTheLastRowTakesNoRoomBesideTheTailControl', 0, () => {
      // The blank tag is the last item of the third row: it is counted there, but it is not shown.
      const source = new CYLTailTitlesSource(WIDE_TITLES.concat([''], HIDDEN_TITLES));
      const control = tailIconControl();
      const probe = tailTitleList(source, WIDE_LAYOUT_WIDTH, false, control);
      const widest = Math.max(tagWidth(probe, 0), tagWidth(probe, 1), tagWidth(probe, 2));
      const list = tailTitleList(source, fittedWidth(widest, probe), false, control);
      expect(list.numberOfVisibleItems(0)).assertEqual(WIDE_ROWS + 1);
      const frames = list.layoutSections()[0].items;
      expect(frames.length).assertEqual(WIDE_ROWS + 1);
      expect(frames[WIDE_ROWS].isFoldCell).assertTrue();
      expect(frames[WIDE_ROWS].item).assertEqual(WIDE_ROWS + 1);
      expect(frames[WIDE_ROWS].y).assertEqual(frames[WIDE_ROWS - 1].y);
      expect(frames[WIDE_ROWS - 1].width < widest).assertTrue();
      expect(new Set(frames.map((f: CYLTagListItemFrame): number => f.y)).size).assertEqual(WIDE_ROWS);
    });

    it('expandedTailControlIsAloneOnARowAtBaseWidthWhenItsRoundWidthDoesNotFitBesideTheLastTag', 0, () => {
      // Expanded, so nothing is narrowed: four tags, one per row, the last one taller than the base control. The round
      // control is as tall as that tag, so it is wider than the base one. The list is as wide as the last tag, the spacing
      // and the base control with a little to spare: the base control fits beside the tag, the round one does not.
      const last = WIDE_ROWS;
      const source = new CYLTailTitlesSource(WIDE_TITLES.concat([WIDE_TITLES[WIDE_ROWS - 1]]), last);
      const control = tailIconControl();
      const probe = tailTitleList(source, WIDE_LAYOUT_WIDTH, false, control);
      probe.setExpanded(true, 0);
      const lastWidth = tagWidth(probe, last);
      const base = probe.inlineFoldSize(0, true);
      const slack = Math.floor((TALL_TAG_HEIGHT - base.width) / 2);
      const content = lastWidth + probe.interitemSpacing + base.width + slack;
      expect(lastWidth + probe.interitemSpacing + TALL_TAG_HEIGHT > content).assertTrue();
      const insets = probe.style.sectionInsets;
      const list = tailTitleList(source, Math.ceil(content + insets.left + insets.right), false, control);
      list.setExpanded(true, 0);
      expect(list.canFoldSection(0)).assertTrue();
      const frames = list.layoutSections()[0].items;
      expect(frames.length).assertEqual(last + 2);
      const cell = frames[last + 1];
      expect(cell.isFoldCell).assertTrue();
      // Alone on its own row below the last tag's row, at the base width and height.
      expect(cell.y > frames[last].y).assertTrue();
      expect(frames.filter((f: CYLTagListItemFrame): boolean => f.y === cell.y).length).assertEqual(1);
      expect(cell.width).assertEqual(base.width);
      expect(cell.height).assertEqual(base.height);
      // The last tag keeps its width and its own height.
      expect(Math.abs(tagWidth(list, last) - lastWidth) < ROUNDING_TOLERANCE).assertTrue();
      expect(frames[last].height).assertEqual(TALL_TAG_HEIGHT);
    });

    it('keepsTheLastTagWidthWhenTheNarrowedTagWouldFitOnTheRowBefore', 0, () => {
      // Two rows while collapsed: a first tag as wide as the control, then a title wider than the list, alone on the
      // second row. Narrowed to leave the control its room, the title would fit on the first row beside that tag, but the
      // control would not fit there too: the title keeps its width and the control is a row of its own.
      const source = new CYLTailTitlesSource(['Tag 00', 'x'.repeat(30), 'Tag 02', 'Tag 03']);
      const control = tailIconControl();
      const probe = tailTitleList(source, WIDE_LAYOUT_WIDTH, false, control, 2);
      // The control is as wide as the first tag, so that tag fits beside it.
      const first = tagWidth(probe, 0);
      control.minimumWidth = first;
      // Content 300: a tag is at most the content wide. Narrowed to leave the control its room, the title would be 290 less
      // the control wide, which is less than its own width.
      const content: number = 300;
      const full = Math.min(tagWidth(probe, 1), content);
      const insets = probe.style.sectionInsets;
      const list = tailTitleList(source, content + insets.left + insets.right, false, control, 2);
      const base = list.inlineFoldSize(0, false).width;
      expect(first <= base).assertTrue();
      expect(full > content - list.interitemSpacing - base).assertTrue();
      expect(list.numberOfVisibleItems(0)).assertEqual(2);
      const frames = list.layoutSections()[0].items;
      expect(frames.length).assertEqual(3);
      expect(frames[2].isFoldCell).assertTrue();
      expect(Math.abs(tagWidth(list, 1) - full) < ROUNDING_TOLERANCE).assertTrue();
      expect(frames[2].y > frames[1].y).assertTrue();
      expect(frames[2].width).assertEqual(base);
    });

    it('keepsTheLastTagWidthWhenTheNarrowedTagWouldBeNarrowerThanTheControl', 0, () => {
      // Three rows while collapsed, one tag each. The last shown tag is 52 high, so the control is 52 wide, wider than its
      // 30 base width. Narrowed to leave the control its room, that tag would be 40 wide: narrower than the control, so the
      // narrowing is refused. The tag keeps its width and the control wraps onto a row of its own.
      const source = new CYLTailTitlesSource(['Tag 00', 'Tag 01', 'Tag 02', 'Tag 03', 'Tag 04'], WIDE_ROWS - 1);
      source.tall.itemHeight = 52;
      source.tall.titleMaxLines = CYLTagTitleMaxLines.single;
      const control = tailIconControl();
      const probe = tailTitleList(source, WIDE_LAYOUT_WIDTH, false, control);
      const full = tagWidth(probe, WIDE_ROWS - 1);
      const base = probe.inlineFoldSize(0, false);
      // The room the control leaves its last tag: at least the base width, and less than the 52 wide control.
      const room: number = 40;
      expect(room >= base.width).assertTrue();
      // Content 102 = the 52 wide control + the spacing + the room. A tag is at most the content wide.
      const insets = probe.style.sectionInsets;
      const content: number = 52 + probe.interitemSpacing + room;
      const kept = Math.min(full, content);
      expect(kept > room).assertTrue();
      const list = tailTitleList(source, content + insets.left + insets.right, false, control);
      expect(list.numberOfVisibleItems(0)).assertEqual(WIDE_ROWS);
      const frames = list.layoutSections()[0].items;
      expect(frames.length).assertEqual(WIDE_ROWS + 1);
      const cell = frames[WIDE_ROWS];
      expect(cell.isFoldCell).assertTrue();
      expect(Math.abs(tagWidth(list, WIDE_ROWS - 1) - kept) < ROUNDING_TOLERANCE).assertTrue();
      expect(frames[WIDE_ROWS - 1].height).assertEqual(52);
      expect(cell.y > frames[WIDE_ROWS - 1].y).assertTrue();
      expect(cell.width).assertEqual(base.width);
      expect(cell.height).assertEqual(base.height);
    });
  });
}

const TAGS_IN_ONE_ROW: number = 2;
const TAGS_IN_TWO_ROWS: number = 6;
const TAGS_IN_THREE_ROWS: number = 7;

const WIDE_TITLES: string[] = ['Compare with the system UITabBar', 'Push to a system UITabBarController',
  'Push to another CYLFlatDesignTabBarController'];
const HIDDEN_TITLES: string[] = ['Hidden one', 'Hidden two'];
/** The rows shown while collapsed (`defaultVisibleRows`): one wide tag each. */
const WIDE_ROWS: number = 3;
const WIDE_LAYOUT_WIDTH: number = 2000;
/** The list is this many vp wider than the widest tag, which leaves no room for the control beside it. */
const LIST_SLACK: number = 8;
const TALL_TAG_HEIGHT: number = 80;
const MINIMUM_CONTROL_WIDTH: number = 60;
const ROUNDING_TOLERANCE: number = 0.5;

/** Tags with the given titles; the tag at `tallItem` (if any) has its own, taller style. */
class CYLTailTitlesSource implements CYLMenuDataSource {
  titles: string[];
  tallItem: number;
  tall: CYLMenuStyle = new CYLMenuStyle();

  constructor(titles: string[], tallItem: number = -1) {
    this.titles = titles;
    this.tallItem = tallItem;
    this.tall.itemHeight = TALL_TAG_HEIGHT;
  }

  numberOfSectionsInMenu = (): number => 1;
  menuNumberOfItemsInSection = (section: number): number => this.titles.length;
  menuTitleForSection = (section: number): string => 'Section';
  menuTitleForItem = (indexPath: CYLIndexPath): string => this.titles[indexPath.item];
  menuStyleForItem = (indexPath: CYLIndexPath): CYLMenuStyle | undefined =>
    indexPath.item === this.tallItem ? this.tall : undefined;
}

function tailIconControl(): CYLMenuFoldControl {
  return new CYLMenuFoldControl(CYLMenuFoldControlPosition.tail, CYLMenuFoldControlContent.icon);
}

/**
 * A plain list of `source` with the tail control `control`, laid out at `width`: `visibleRows` (`WIDE_ROWS` by default)
 * rows while collapsed.
 */
function tailTitleList(source: CYLTailTitlesSource, width: number, wraps: boolean,
  control: CYLMenuFoldControl, visibleRows: number = WIDE_ROWS): CYLTagListState {
  const style = plainTailStyle();
  style.titleMaxLines = wraps ? CYLTagTitleMaxLines.unlimited : CYLTagTitleMaxLines.single;
  const list = new CYLTagListState();
  list.style = style;
  list.menuDataSource = source;
  list.setLayoutWidth(width);
  list.showsSectionHeaders = false;
  list.defaultVisibleRows = visibleRows;
  list.foldControl = control;
  list.reloadMenuData();
  return list;
}

/** The width of the displayed tag at `item` (the fold cell excluded), -1 when it is not displayed. */
function tagWidth(list: CYLTagListState, item: number): number {
  const frame = list.layoutSections()[0].items.find((f: CYLTagListItemFrame): boolean =>
    !f.isFoldCell && f.item === item);
  return frame === undefined ? -1 : frame.width;
}

/** The list width that fits the widest tag, with a few vp to spare (`probe` gives the section insets). */
function fittedWidth(widest: number, probe: CYLTagListState): number {
  return Math.ceil(widest + probe.style.sectionInsets.left + probe.style.sectionInsets.right + LIST_SLACK);
}
