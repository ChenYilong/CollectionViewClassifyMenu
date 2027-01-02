import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import {
  CYLColorKey, CYLConfiguration, CYLControlState, CYLFont, CYLImage, CYLImageOwnSize, CYLImageSizeReader, CYLIndexPath,
  CYLMenuConfiguration, CYLMenuDataSource, CYLMenuStyle, CYLSize, CYLTagBackgroundStyle, CYLTagButton,
  CYLTagButtonMetrics, CYLTagCreateItem, CYLTagFoldMetrics, CYLTagListCell, CYLTagListItemFrame,
  CYLTagListSectionFrame, CYLTagListState, CYLTextMeasurer
} from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string, font: CYLFont): number => Array.from(text).length * 10;
const ACCESSORY: CYLImageSizeReader = (source: CYLImage): CYLSize | undefined => new CYLSize(8, 12);
const LIST_WIDTH: number = 320;
const TAG_WIDTH: number = 200;
const TAG_HEIGHT: number = 80;

/** Three tags, each with a subtitle or none. */
class CYLSubtitleSource implements CYLMenuDataSource {
  subtitle?: string;

  constructor(subtitle?: string) {
    this.subtitle = subtitle;
  }

  numberOfSectionsInMenu = (): number => 1;
  menuNumberOfItemsInSection = (section: number): number => 3;
  menuTitleForSection = (section: number): string => 'Section';
  menuTitleForItem = (indexPath: CYLIndexPath): string => `Tag ${indexPath.item}`;
  menuSubtitleForItem = (indexPath: CYLIndexPath): string | undefined => this.subtitle;
}

function makeList(style: CYLMenuStyle, subtitle?: string): CYLTagListState {
  const list = new CYLTagListState();
  list.style = style;
  list.menuDataSource = new CYLSubtitleSource(subtitle);
  list.setLayoutWidth(LIST_WIDTH);
  list.reloadMenuData();
  return list;
}

function frames(list: CYLTagListState): string {
  const parts: string[] = [`content ${list.contentHeight}`];
  list.layoutSections().forEach((s: CYLTagListSectionFrame) => {
    s.items.forEach((f: CYLTagListItemFrame) => parts.push(`${f.x},${f.y},${f.width},${f.height}`));
  });
  return parts.join(';');
}

function flatStyle(): CYLMenuStyle {
  const style = new CYLMenuStyle();
  style.backgroundStyle = CYLTagBackgroundStyle.flat;
  return style;
}

function accessoryStyle(): CYLMenuStyle {
  const style = flatStyle();
  style.trailingAccessoryImage = 'chevron.png';
  return style;
}

function makeButton(style: CYLMenuStyle, subtitle?: string): CYLTagButton {
  const button = new CYLTagButton('Title');
  button.style = style;
  button.subtitle = subtitle;
  button.setBounds(TAG_WIDTH, TAG_HEIGHT);
  return button;
}

export default function tagSubtitleAccessoryTest() {
  describe('CYLTagSubtitleAccessory', () => {
    let savedMeasurer: CYLTextMeasurer = CYLTagButtonMetrics.textMeasurer;
    let savedReader: CYLImageSizeReader = CYLImageOwnSize.reader;

    beforeEach(() => {
      savedMeasurer = CYLTagButtonMetrics.textMeasurer;
      savedReader = CYLImageOwnSize.reader;
      CYLTagButtonMetrics.textMeasurer = FIXED;
      CYLImageOwnSize.reader = ACCESSORY;
      CYLImageOwnSize.clearCache();
    });

    afterEach(() => {
      CYLTagButtonMetrics.textMeasurer = savedMeasurer;
      CYLImageOwnSize.reader = savedReader;
      CYLImageOwnSize.clearCache();
    });

    it('theDefaultsShowNeitherAndKeepTheLayout', 0, () => {
      const style = new CYLMenuStyle();
      expect(style.showsSubtitle).assertFalse();
      expect(style.subtitleFont.size).assertEqual(13);
      expect(style.subtitleTextColor).assertUndefined();
      expect(style.trailingAccessoryImage).assertUndefined();
      expect(style.trailingAccessoryColor).assertUndefined();
      expect(frames(makeList(style, 'A subtitle'))).assertEqual(frames(makeList(style)));
    });

    it('copyAndConfigurationKeepTheValues', 0, () => {
      const style = accessoryStyle();
      style.showsSubtitle = true;
      style.subtitleFont = CYLFont.systemFont(11);
      style.subtitleTextColor = '#FF112233';
      style.trailingAccessoryColor = '#FF445566';
      const copy = style.copy();
      expect(copy.showsSubtitle).assertTrue();
      expect(copy.subtitleFont.size).assertEqual(11);
      expect(copy.subtitleTextColor).assertEqual('#FF112233');
      expect(copy.trailingAccessoryImage).assertEqual('chevron.png');
      expect(copy.trailingAccessoryColor).assertEqual('#FF445566');
      CYLMenuConfiguration.applyToStyle(copy, JSON.parse(
        '{"showsSubtitle":false,"subtitleFont":12,"trailingAccessoryImage":null,"subtitleTextColor":null}') as CYLConfiguration);
      expect(copy.showsSubtitle).assertFalse();
      expect(copy.subtitleFont.size).assertEqual(12);
      expect(copy.trailingAccessoryImage).assertUndefined();
      expect(copy.subtitleTextColor).assertUndefined();
    });

    it('aShownSubtitleMakesTheTagTallerWithinMaxItemHeight', 0, () => {
      const style = new CYLMenuStyle();
      style.showsSubtitle = true;
      const plain = makeList(style).layoutSections()[0].items[0];
      const list = makeList(style, 'A subtitle');
      expect(list.shownSubtitleForItem({ section: 0, item: 0 })).assertEqual('A subtitle');
      expect(list.layoutSections()[0].items[0].height > plain.height).assertTrue();
      list.maxItemHeight = plain.height;
      list.reloadMenuData();
      expect(list.layoutSections()[0].items[0].height).assertEqual(plain.height);
    });

    it('theSubtitleSitsUnderTheTitleAndIsDroppedWhenItDoesNotFit', 0, () => {
      const button = makeButton(flatStyle(), 'Sub');
      expect(button.subtitleLabel.isHidden).assertFalse();
      expect(button.subtitleLabel.frame.y >= button.titleLabel.frame.maxY).assertTrue();
      expect(button.accessibilityLabel).assertEqual('Title, Sub');
      expect(button.drawsTitleAndBadgeOnly).assertFalse();
      button.setBounds(TAG_WIDTH, 30);
      expect(button.subtitleLabel.isHidden).assertTrue();
    });

    it('theAccessoryIsAtTheTrailingEdgeAndAddsItsRoom', 0, () => {
      const style = accessoryStyle();
      const button = makeButton(style);
      const inset = style.appearance(CYLControlState.NORMAL).contentInsets.right;
      expect(button.trailingAccessoryView.isHidden).assertFalse();
      expect(button.trailingAccessoryView.frame.width).assertEqual(8);
      expect(button.trailingAccessoryView.frame.maxX).assertEqual(TAG_WIDTH - inset);
      expect(button.drawsTitleAndBadgeOnly).assertFalse();
      const icon = new CYLSize(0, 0);
      const without = CYLTagButtonMetrics.width('A long tag title', icon, false, flatStyle());
      expect(CYLTagButtonMetrics.width('A long tag title', icon, false, style))
        .assertEqual(without + 8 + style.imageTitleSpacing);
    });

    it('theAccessoryHidesWithTheDeleteIndicatorAndMovesLeftRightToLeft', 0, () => {
      const style = accessoryStyle();
      const button = makeButton(style);
      button.isRightToLeft = true;
      expect(button.trailingAccessoryView.frame.x).assertEqual(style.appearance(CYLControlState.NORMAL).contentInsets.right);
      expect(button.titleLabel.frame.x > button.trailingAccessoryView.frame.maxX).assertTrue();
      button.showsDeleteIndicator = true;
      expect(button.trailingAccessoryView.isHidden).assertTrue();
    });

    it('theColorsFollowTheState', 0, () => {
      const style = accessoryStyle();
      style.selectedAppearance.backgroundColor = '#FF0000FF';
      const button = makeButton(style, 'Sub');
      expect(CYLColorKey(button.resolvedSubtitleColor())).assertEqual(CYLColorKey($r('sys.color.font_secondary')));
      expect(CYLColorKey(button.resolvedTrailingAccessoryColor())).assertEqual(CYLColorKey($r('sys.color.font_tertiary')));
      button.isSelected = true;
      expect(CYLColorKey(button.resolvedSubtitleColor())).assertEqual(CYLColorKey(button.resolvedTitleColor()));
      button.isSelected = false;
      style.subtitleTextColor = '#FF112233';
      button.style = style;
      expect(CYLColorKey(button.resolvedSubtitleColor())).assertEqual(CYLColorKey('#FF112233'));
      button.isEnabled = false;
      expect(CYLColorKey(button.resolvedSubtitleColor())).assertEqual(CYLColorKey(button.resolvedTitleColor()));
      expect(CYLColorKey(button.resolvedTrailingAccessoryColor())).assertEqual(CYLColorKey(button.resolvedTitleColor()));
    });

    it('theNewTagItemAndTheFoldControlHaveNoAccessory', 0, () => {
      const style = accessoryStyle();
      expect(CYLTagCreateItem.outlinedStyle(style).trailingAccessoryImage).assertUndefined();
      const control = new CYLTagListState().displayedFoldControl;
      expect(CYLTagFoldMetrics.inlineStyle(control, style).trailingAccessoryImage).assertUndefined();
    });

    it('theCellReadsBothLinesAndAReusedCellKeepsNone', 0, () => {
      const cell = new CYLTagListCell();
      cell.configure('Title', undefined, undefined, undefined, flatStyle(), false, true, 'Sub');
      expect(cell.accessibilityLabel).assertEqual('Title, Sub');
      cell.prepareForReuse();
      expect(cell.button.subtitle).assertUndefined();
    });
  });
}
