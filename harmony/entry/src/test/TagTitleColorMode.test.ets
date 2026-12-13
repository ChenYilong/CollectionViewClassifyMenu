import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import {
  CYLColor, CYLColorKey, CYLControlState, CYLFont, CYLMenuStyle, CYLSectionStyleColors, CYLTagBackgroundStyle, CYLTagButton,
  CYLTagButtonMetrics, CYLTagListState, CYLTextMeasurer
} from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string, font: CYLFont): number => Array.from(text).length * 10;
const LIST_WIDTH: number = 320;
const TITLE_WIDTH: number = 120;
const TITLE_HEIGHT: number = 24;
const COLOR_MODE_KEY: string = 'cyl_colorMode';
const MODE_DARK: string = 'dark';
const MODE_LIGHT: string = 'light';
const STATES: number[] = [CYLControlState.NORMAL, CYLControlState.SELECTED, CYLControlState.DISABLED];
const ORANGE: string = '#FFFF9500';

function setMode(mode: string): void {
  AppStorage.setOrCreate<string>(COLOR_MODE_KEY, mode);
}

/** The consumer's list: the default style, the two Liquid Glass backgrounds, a title and tags from `replaceTags`. */
function glassListWithTitle(): CYLTagListState {
  const style = CYLMenuStyle.defaultStyle();
  style.backgroundStyle = CYLTagBackgroundStyle.liquidGlass;
  style.sectionBackgroundStyle = CYLTagBackgroundStyle.liquidGlass;
  const list = new CYLTagListState();
  list.style = style;
  list.title = 'Title';
  list.setLayoutWidth(LIST_WIDTH);
  list.replaceTags([]);
  return list;
}

/** The title as the list's view draws it: a tag button of the title style. */
function titleButton(style: CYLMenuStyle): CYLTagButton {
  const button = new CYLTagButton('Title');
  button.style = style;
  button.setBounds(TITLE_WIDTH, TITLE_HEIGHT);
  return button;
}

/**
 * The default list title is drawn in the label color of the mode (iOS `UIColor.label`): the system's primary font color,
 * a resource that follows light and dark mode, as the section header's default. It was a fixed black, which could not be
 * seen on a dark list: the title's box is clear and flat, and the contrast rule leaves such a colour as it is.
 */
export default function tagTitleColorModeTest() {
  let savedMeasurer: CYLTextMeasurer = FIXED;
  let savedMode: string | undefined = undefined;
  const label: string = CYLColorKey(CYLSectionStyleColors.systemTint);

  describe('CYLTagTitleColorMode', () => {
    beforeEach(() => {
      savedMeasurer = CYLTagButtonMetrics.textMeasurer;
      CYLTagButtonMetrics.textMeasurer = FIXED;
      savedMode = AppStorage.get<string>(COLOR_MODE_KEY);
    });

    afterEach(() => {
      CYLTagButtonMetrics.textMeasurer = savedMeasurer;
      setMode(savedMode ?? '');
    });

    it('theDefaultTitleColorsFollowTheColorMode', 0, () => {
      const style = CYLTagListState.defaultTitleStyle();
      STATES.forEach((state: number) => {
        expect(CYLColorKey(style.appearance(state).textColor)).assertEqual(label);
        expect(CYLColorKey(style.iconColor(state))).assertEqual(label);
        expect(CYLColorKey(style.appearance(state).textColor) === CYLColor.BLACK).assertFalse();
      });
    });

    it('aListKeepsThemAndACopyDoesToo', 0, () => {
      const list = glassListWithTitle();
      expect(CYLColorKey(list.titleStyle.appearance(CYLControlState.NORMAL).textColor)).assertEqual(label);
      const copy = CYLTagListState.defaultTitleStyle();
      copy.imageTitleSpacing = 8;
      list.titleStyle = copy;
      expect(CYLColorKey(list.titleStyle.appearance(CYLControlState.NORMAL).textColor)).assertEqual(label);
      expect(CYLColorKey(list.titleStyle.iconColor(CYLControlState.NORMAL))).assertEqual(label);
    });

    it('theTitleIsDrawnInThatColorInLightAndInDarkMode', 0, () => {
      const button = titleButton(glassListWithTitle().titleStyle);
      [MODE_LIGHT, MODE_DARK].forEach((mode: string) => {
        setMode(mode);
        // The resource itself: the system gives it the mode's value when it draws, so nothing is rebuilt on a switch.
        expect(CYLColorKey(button.resolvedTitleColor())).assertEqual(label);
        expect(CYLColorKey(button.resolvedIconColor())).assertEqual(label);
      });
    });

    it('aBitmapTitleIconIsFilteredInTheLabelColorOfTheMode', 0, () => {
      const button = titleButton(CYLTagListState.defaultTitleStyle());
      setMode(MODE_LIGHT);
      expect(CYLColorKey(button.resolvedIconFilterColor())).assertEqual(CYLColor.BLACK);
      setMode(MODE_DARK);
      expect(CYLColorKey(button.resolvedIconFilterColor())).assertEqual(CYLColor.WHITE);
    });

    it('aColorTheAppSetsIsKeptInBothModes', 0, () => {
      const style = CYLTagListState.defaultTitleStyle();
      style.appearance(CYLControlState.NORMAL).textColor = ORANGE;
      style.setIconColor(ORANGE, CYLControlState.NORMAL);
      const button = titleButton(style);
      [MODE_LIGHT, MODE_DARK].forEach((mode: string) => {
        setMode(mode);
        expect(CYLColorKey(button.resolvedTitleColor())).assertEqual(ORANGE);
        expect(CYLColorKey(button.resolvedIconFilterColor())).assertEqual(ORANGE);
      });
    });
  });
}
