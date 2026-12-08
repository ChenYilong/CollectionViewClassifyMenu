import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import {
  CYLAnimatedItemBackgroundModifier, CYLAnimatedItemBackgroundStyle, CYLAnimatedItemContrastKindIcon,
  CYLAnimatedItemContrastKindText, CYLLiquidGlass
} from 'cyl-animated-item';
import {
  CYLColor, CYLColorKey, CYLFont, CYLMenuFoldControl, CYLMenuFoldControlContent, CYLMenuFoldControlPosition, CYLMenuStyle,
  CYLTagAppearance, CYLTagBackgroundStyle, CYLTagButton, CYLTagButtonMetrics, CYLTagFoldButton, CYLTagFoldMetrics,
  CYLTagListState, CYLTextMeasurer, CYLSectionStyleColors, CYLControlState, CYLPoint, CYLTagListCell, CYLTagRipple
} from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string, font: CYLFont): number => Array.from(text).length * 10;
const RED: string = '#FFFF0000';
const BLUE: string = '#FF0000FF';
const BUTTON_HEIGHT: number = 44;
const BUTTON_WIDTH: number = 120;
const TITLE: string = 'Tag';

function glassStyle(): CYLMenuStyle {
  const style = new CYLMenuStyle();
  style.backgroundStyle = CYLTagBackgroundStyle.liquidGlass;
  return style;
}

function buttonWith(style: CYLMenuStyle): CYLTagButton {
  const button = new CYLTagButton(TITLE);
  button.style = style;
  button.setBounds(BUTTON_WIDTH, BUTTON_HEIGHT);
  return button;
}

function configured(styleJson: string): CYLMenuStyle {
  return CYLTagListState.withConfiguration(
    JSON.parse(`{"style":${styleJson},"sections":[{"items":["a"]}]}`) as Record<string, Object>).style;
}

/**
 * Under Liquid Glass an unset tag background is ignored (owner rule, as iOS `CYLTagButton`): only an explicit color tints the
 * glass, otherwise the glass keeps its frosted default tint. Flat tags and glass where the system draws none are unchanged.
 */
export default function tagGlassBackgroundTest() {
  let savedMeasurer: CYLTextMeasurer = FIXED;
  let savedOverride: boolean | undefined = undefined;

  describe('CYLTagGlassBackground', () => {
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

    it('anAppearanceTellsAnExplicitBackgroundFromTheBuiltInDefault', 0, () => {
      const appearance = new CYLTagAppearance();
      expect(appearance.explicitBackgroundColor === undefined).assertTrue();
      expect(appearance.isBackgroundColorSet).assertFalse();
      // The effective color still reads the built-in default.
      expect(appearance.backgroundColor).assertEqual(CYLTagAppearance.defaultBackgroundColor);
      appearance.backgroundColor = RED;
      expect(appearance.explicitBackgroundColor).assertEqual(RED);
      expect(appearance.isBackgroundColorSet).assertTrue();
      expect(appearance.copy().explicitBackgroundColor).assertEqual(RED);
      appearance.resetBackgroundColor();
      expect(appearance.explicitBackgroundColor === undefined).assertTrue();
      appearance.backgroundColor = RED;
      appearance.reset();
      expect(appearance.isBackgroundColorSet).assertFalse();
      // A copy of an untouched appearance stays untouched.
      expect(new CYLTagAppearance().copy().isBackgroundColorSet).assertFalse();
    });

    it('theStyleAndTheConfigurationNeverStoreTheDefaultAsAnExplicitColor', 0, () => {
      const style = new CYLMenuStyle();
      expect(style.normalAppearance.isBackgroundColorSet).assertFalse();
      expect(style.disabledAppearance.isBackgroundColorSet).assertFalse();
      // The selected tag's tint is a color the style sets: explicit.
      expect(style.selectedAppearance.explicitBackgroundColor).assertEqual(CYLColor.APP_TINT);
      expect(style.copy().normalAppearance.isBackgroundColorSet).assertFalse();
      // A configuration without a background key leaves it unset; a key that is not a color resets it; a color sets it.
      expect(configured('{}').normalAppearance.isBackgroundColorSet).assertFalse();
      expect(configured('{"normal":{"textColor":"#112233"}}').normalAppearance.isBackgroundColorSet).assertFalse();
      expect(configured('{"normal":{"backgroundColor":5}}').normalAppearance.isBackgroundColorSet).assertFalse();
      expect(configured('{"normal":{"backgroundColor":"#112233"}}').normalAppearance.explicitBackgroundColor)
        .assertEqual('#FF112233');
      const reset = new CYLMenuStyle();
      reset.normalAppearance.backgroundColor = RED;
      expect(reset.normalAppearance.isBackgroundColorSet).assertTrue();
    });

    it('glassWithAnUnsetNormalBackgroundHandsNoColor', 0, () => {
      const button = buttonWith(glassStyle());
      expect(button.itemBackgroundStyle).assertEqual(CYLAnimatedItemBackgroundStyle.liquidGlass);
      expect(button.backgroundColor).assertEqual(CYLTagButton.GLASS_DEFAULT_TINT);
      // "No color" is the modifier's frosted default, whatever the mode.
      expect(CYLAnimatedItemBackgroundModifier.glassTint(button.backgroundColor))
        .assertEqual(CYLAnimatedItemBackgroundModifier.DEFAULT_GLASS_TINT);
      // The disabled state has no background either.
      button.isEnabled = false;
      expect(button.backgroundColor).assertEqual(CYLTagButton.GLASS_DEFAULT_TINT);
    });

    it('glassWithAnExplicitBackgroundHandsItAndTheAlphaRuleIsTheModifiers', 0, () => {
      const style = glassStyle();
      style.normalAppearance.backgroundColor = RED;
      const button = buttonWith(style);
      expect(button.itemBackgroundStyle).assertEqual(CYLAnimatedItemBackgroundStyle.liquidGlass);
      expect(button.backgroundColor).assertEqual(RED);
      // Unchanged: the modifier turns the explicit color translucent (alpha x 0.75), it is not the frosted default.
      const tint = CYLAnimatedItemBackgroundModifier.glassTint(button.backgroundColor);
      expect(tint === RED).assertFalse();
      expect(tint === CYLAnimatedItemBackgroundModifier.DEFAULT_GLASS_TINT).assertFalse();
    });

    it('aClearedBackgroundMeansUnsetUnderGlass', 0, () => {
      const style = glassStyle();
      style.normalAppearance.backgroundColor = CYLColor.CLEAR;
      expect(buttonWith(style).backgroundColor).assertEqual(CYLTagButton.GLASS_DEFAULT_TINT);
      expect(CYLTagButton.glassTintColor(undefined)).assertEqual(CYLTagButton.GLASS_DEFAULT_TINT);
      expect(CYLTagButton.glassTintColor(RED)).assertEqual(RED);
    });

    it('theSelectedTagKeepsItsExplicitTintAtFullAlpha', 0, () => {
      const button = buttonWith(glassStyle());
      button.isSelected = true;
      expect(button.backgroundColor).assertEqual(CYLColor.APP_TINT);
      expect(button.glassTintAlpha).assertEqual(1);
      button.isSelected = false;
      expect(button.backgroundColor).assertEqual(CYLTagButton.GLASS_DEFAULT_TINT);
      // A selected state whose color the app reset has no color to hand either.
      const reset = glassStyle();
      reset.selectedAppearance.resetBackgroundColor();
      const resetButton = buttonWith(reset);
      resetButton.isSelected = true;
      expect(resetButton.backgroundColor).assertEqual(CYLTagButton.GLASS_DEFAULT_TINT);
    });

    it('thePressedColorIsExplicitUnderGlass', 0, () => {
      const style = glassStyle();
      style.highlightedBackgroundColor = BLUE;
      const button = buttonWith(style);
      expect(button.backgroundColor).assertEqual(CYLTagButton.GLASS_DEFAULT_TINT);
      button.isHighlighted = true;
      expect(button.backgroundColor).assertEqual(BLUE);
      button.isHighlighted = false;
      expect(button.backgroundColor).assertEqual(CYLTagButton.GLASS_DEFAULT_TINT);
    });

    it('flatTagsKeepTheEffectiveBackground', 0, () => {
      const button = buttonWith(new CYLMenuStyle());
      expect(button.itemBackgroundStyle).assertEqual(CYLAnimatedItemBackgroundStyle.flat);
      expect(CYLColorKey(button.backgroundColor)).assertEqual(CYLColorKey(CYLTagAppearance.defaultBackgroundColor));
      button.isSelected = true;
      expect(button.backgroundColor).assertEqual(CYLColor.APP_TINT);
      const explicit = new CYLMenuStyle();
      explicit.normalAppearance.backgroundColor = RED;
      expect(buttonWith(explicit).backgroundColor).assertEqual(RED);
    });

    it('glassWhereTheSystemDrawsNoneIsUnchanged', 0, () => {
      CYLLiquidGlass.activeOverride = false;
      const button = buttonWith(glassStyle());
      expect(button.itemBackgroundStyle).assertEqual(CYLAnimatedItemBackgroundStyle.flat);
      expect(CYLColorKey(button.backgroundColor)).assertEqual(CYLColorKey(CYLTagAppearance.defaultBackgroundColor));
      expect(button.itemBackgroundStyle === CYLAnimatedItemBackgroundStyle.liquidGlass).assertFalse();
    });

    it('theTailCellInAGlassListHasTheTagsGlassWithNoTintWhenUnset', 0, () => {
      const style = glassStyle();
      expectTailLooksLikeATag(style);
      const cell = tailCell(style);
      expect(cell.itemBackgroundStyle).assertEqual(CYLAnimatedItemBackgroundStyle.liquidGlass);
      expect(cell.backgroundColor).assertEqual(CYLTagButton.GLASS_DEFAULT_TINT);
      // foldControlColor tints the icon only, never the background.
      expect(cell.backgroundColor === BLUE).assertFalse();
    });

    it('theTailCellInAGlassListHandsTheExplicitBackgroundBorderAndRadius', 0, () => {
      const style = glassStyle();
      style.normalAppearance.backgroundColor = RED;
      style.normalAppearance.borderColor = BLUE;
      style.normalAppearance.borderWidth = 2;
      style.normalAppearance.cornerRadius = 9;
      expectTailLooksLikeATag(style);
      const cell = tailCell(style);
      expect(cell.backgroundColor).assertEqual(RED);
      expect(cell.borderWidth).assertEqual(2);
      expect(cell.appearanceCornerRadius).assertEqual(9);
    });

    it('theTailCellInAFlatListKeepsTheEffectiveBackgroundLikeATag', 0, () => {
      const style = new CYLMenuStyle();
      expectTailLooksLikeATag(style);
      expect(tailCell(style).itemBackgroundStyle).assertEqual(CYLAnimatedItemBackgroundStyle.flat);
      const explicit = new CYLMenuStyle();
      explicit.normalAppearance.backgroundColor = RED;
      expectTailLooksLikeATag(explicit);
      expect(tailCell(explicit).backgroundColor).assertEqual(RED);
    });

    it('theTailCellWhereTheSystemDrawsNoGlassIsFlatLikeATag', 0, () => {
      CYLLiquidGlass.activeOverride = false;
      expectTailLooksLikeATag(glassStyle());
      expect(tailCell(glassStyle()).itemBackgroundStyle).assertEqual(CYLAnimatedItemBackgroundStyle.flat);
    });

    it('theTailCellPressedColorRuleEqualsAPressedTagInGlassAndFlat', 0, () => {
      const control = new CYLMenuFoldControl(CYLMenuFoldControlPosition.tail, CYLMenuFoldControlContent.icon);
      // A color, and a cleared one: under glass the latter hands over no tint, as a tag does.
      [RED, CYLColor.CLEAR].forEach((highlighted: string) => {
        [glassStyle(), new CYLMenuStyle()].forEach((style: CYLMenuStyle) => {
          style.highlightedBackgroundColor = highlighted;
          const tag = buttonWith(style);
          tag.isHighlighted = true;
          // The rule CYLTagListView.foldCell uses for its pressed color.
          const inline = CYLTagFoldMetrics.inlineStyle(control, style);
          expect(inline.highlightedBackgroundColor).assertEqual(highlighted);
          expect(CYLColorKey(CYLTagButton.itemBackgroundColor(inline, inline.normalAppearance, true)))
            .assertEqual(CYLColorKey(tag.backgroundColor));
        });
      });
    });

    it('theTailCellPressedColorsOnDarkGlassEqualAPressedTags', 0, () => {
      const savedMode = AppStorage.get<string>('cyl_colorMode');
      AppStorage.setOrCreate<string>('cyl_colorMode', 'dark');
      const dark = '#FF3C3C43';
      const teal = '#FF004D4D';
      const style = glassStyle();
      style.normalAppearance.textColor = dark;
      style.setIconColor(teal, CYLControlState.NORMAL);
      // Bright: a tint darker than the rendered-glass floor changes no color.
      style.highlightedBackgroundColor = '#FFFFFFFF';
      const control = new CYLMenuFoldControl(CYLMenuFoldControlPosition.tail, CYLMenuFoldControlContent.icon);
      control.color = teal;
      const inline = CYLTagFoldMetrics.inlineStyle(control, style);
      const drawn: string[] = [];
      [false, true].forEach((pressed: boolean) => {
        const tag = buttonWith(style);
        tag.isHighlighted = pressed;
        // What CYLTagListView.foldCell stores for each state and its content draws with.
        const tint = CYLTagButton.itemGlassTint(inline, inline.normalAppearance, pressed);
        const glass = CYLTagButton.itemBackgroundStyleOf(inline);
        const title = CYLTagButton.adaptedOnGlassOf(inline.normalAppearance.textColor, CYLAnimatedItemContrastKindText,
          glass, tint, undefined);
        const icon = CYLTagButton.adaptedOnGlassOf(inline.iconColor(CYLControlState.NORMAL),
          CYLAnimatedItemContrastKindIcon, glass, tint, undefined);
        expect(CYLColorKey(tint)).assertEqual(CYLColorKey(tag.glassTint));
        expect(CYLColorKey(title)).assertEqual(CYLColorKey(tag.resolvedTitleColor()));
        expect(CYLColorKey(icon)).assertEqual(CYLColorKey(tag.resolvedIconColor()));
        drawn.push(`${CYLColorKey(title)} ${CYLColorKey(icon)}`);
      });
      AppStorage.setOrCreate<string>('cyl_colorMode', savedMode ?? '');
      // The highlight really changes what is drawn.
      expect(drawn[0] === drawn[1]).assertFalse();
    });

    it('theTailCellBackgroundImageAndShadowFollowATags', 0, () => {
      const picture = 'rawfile/tag.png';
      [glassStyle(), new CYLMenuStyle()].forEach((style: CYLMenuStyle) => {
        style.normalAppearance.backgroundImage = picture;
        style.elevation = 4;
        const control = new CYLMenuFoldControl(CYLMenuFoldControlPosition.tail, CYLMenuFoldControlContent.icon);
        // Without a highlighted color the image stays while pressed; with one it gives way to the color.
        [undefined, RED].forEach((highlighted: string | undefined) => {
          style.highlightedBackgroundColor = highlighted;
          const inline = CYLTagFoldMetrics.inlineStyle(control, style);
          [false, true].forEach((pressed: boolean) => {
            const tag = buttonWith(style);
            tag.isHighlighted = pressed;
            const image = CYLTagButton.itemBackgroundImage(inline, inline.normalAppearance, pressed);
            expect(image === tag.backgroundImage).assertTrue();
            expect(image === undefined).assertEqual(pressed && highlighted !== undefined);
          });
          expect(inline.elevation).assertEqual(buttonWith(style).elevation);
        });
      });
      expect(CYLTagButton.itemShadow(4).radius).assertEqual(2);
      expect(CYLTagButton.itemShadow(4).offsetY).assertEqual(2);
      expect(CYLTagButton.itemShadow(0).radius).assertEqual(0);
    });

    it('theTailCellRippleEqualsATagCellsRipple', 0, () => {
      const style = new CYLMenuStyle();
      const control = new CYLMenuFoldControl(CYLMenuFoldControlPosition.tail, CYLMenuFoldControlContent.icon);
      const point = new CYLPoint(10, 30);
      expect(CYLTagRipple.of(CYLTagFoldMetrics.inlineStyle(control, style), BUTTON_WIDTH, BUTTON_HEIGHT, point) ===
        undefined).assertTrue();
      style.rippleColor = RED;
      style.rippleAlpha = 0.5;
      style.rippleDuration = 2;
      const cell = new CYLTagListCell();
      cell.button.style = style;
      cell.button.setBounds(BUTTON_WIDTH, BUTTON_HEIGHT);
      const played: CYLTagRipple[] = [];
      cell.rippleListener = (ripple: CYLTagRipple) => {
        played.push(ripple);
      };
      cell.showRipple(point);
      const fold = CYLTagRipple.of(CYLTagFoldMetrics.inlineStyle(control, style), BUTTON_WIDTH, BUTTON_HEIGHT, point);
      expect(played.length).assertEqual(1);
      expect(JSON.stringify(fold)).assertEqual(JSON.stringify(played[0]));
      expect(played[0].alpha).assertEqual(0.5);
      expect(played[0].duration).assertEqual(2);
    });

    it('anAppearanceTellsAnExplicitBorderFromTheBuiltInDefault', 0, () => {
      const appearance = new CYLTagAppearance();
      expect(appearance.isBorderColorSet).assertFalse();
      expect(appearance.isBorderWidthSet).assertFalse();
      appearance.setDefaultBorder(RED, 0.5);
      // The effective border reads the default; neither part is explicit.
      expect(appearance.borderColor).assertEqual(RED);
      expect(appearance.borderWidth).assertEqual(0.5);
      expect(appearance.explicitBorderColor === undefined).assertTrue();
      expect(appearance.isBorderColorSet).assertFalse();
      expect(appearance.isBorderWidthSet).assertFalse();
      // copy() keeps the default and the (absent) flag.
      const untouched = appearance.copy();
      expect(untouched.borderColor).assertEqual(RED);
      expect(untouched.isBorderColorSet).assertFalse();
      appearance.borderColor = BLUE;
      appearance.borderWidth = 2;
      expect(appearance.explicitBorderColor).assertEqual(BLUE);
      expect(appearance.isBorderColorSet).assertTrue();
      expect(appearance.isBorderWidthSet).assertTrue();
      // copy() keeps the flag and the values.
      const copy = appearance.copy();
      expect(copy.explicitBorderColor).assertEqual(BLUE);
      expect(copy.isBorderWidthSet).assertTrue();
      expect(copy.borderWidth).assertEqual(2);
      // reset() clears the border and the flag.
      appearance.reset();
      expect(appearance.isBorderColorSet).assertFalse();
      expect(appearance.isBorderWidthSet).assertFalse();
      expect(appearance.borderColor === undefined).assertTrue();
      expect(appearance.borderWidth).assertEqual(0);
    });

    it('theGlassBorderGettersFollowTheExplicitColourOnly', 0, () => {
      const appearance = new CYLTagAppearance();
      expect(appearance.glassBorderColor === undefined).assertTrue();
      expect(appearance.glassBorderWidth).assertEqual(0);
      // The built-in default draws no glass border.
      appearance.setDefaultBorder(RED, 0.5);
      expect(appearance.glassBorderColor === undefined).assertTrue();
      expect(appearance.glassBorderWidth).assertEqual(0);
      // A width set without a colour draws none either.
      appearance.borderWidth = 2;
      expect(appearance.glassBorderColor === undefined).assertTrue();
      expect(appearance.glassBorderWidth).assertEqual(0);
      // An explicit colour draws the effective width.
      appearance.borderColor = BLUE;
      expect(appearance.glassBorderColor).assertEqual(BLUE);
      expect(appearance.glassBorderWidth).assertEqual(2);
      // The button hands exactly these.
      const style = glassStyle();
      style.normalAppearance.borderColor = BLUE;
      style.normalAppearance.borderWidth = 3;
      expect(CYLTagButton.itemBorderWidth(style, style.normalAppearance)).assertEqual(3);
      expect(CYLColorKey(CYLTagButton.itemBorderColor(style, style.normalAppearance))).assertEqual(CYLColorKey(BLUE));
    });

    it('theColourFlagsTellASetTextAndIconColourFromTheDefault', 0, () => {
      const appearance = new CYLTagAppearance();
      expect(appearance.isTextColorSet).assertFalse();
      expect(appearance.isIconColorSet).assertFalse();
      expect(appearance.explicitIconColor === undefined).assertTrue();
      appearance.setDefaultTextColor(RED);
      expect(appearance.isTextColorSet).assertFalse();
      appearance.textColor = BLUE;
      appearance.iconColor = RED;
      expect(appearance.isTextColorSet).assertTrue();
      expect(appearance.isIconColorSet).assertTrue();
      expect(appearance.explicitIconColor).assertEqual(RED);
      appearance.resetTextColor();
      appearance.iconColor = undefined;
      expect(appearance.isTextColorSet).assertFalse();
      expect(appearance.isIconColorSet).assertFalse();
    });

    it('theBoardSharesTheTagGlassTint', 0, () => {
      // Both hand "no colour" (transparent) so the glass keeps its frosted default tint.
      expect(CYLColorKey(CYLSectionStyleColors.glassTint)).assertEqual(CYLColorKey(CYLTagButton.glassTintColor(undefined)));
    });

    it('theStyleAndTheConfigurationTellTheDefaultBorderFromAnExplicitOne', 0, () => {
      const style = new CYLMenuStyle();
      [style.normalAppearance, style.selectedAppearance, style.disabledAppearance].forEach((appearance: CYLTagAppearance) => {
        expect(appearance.isBorderColorSet).assertFalse();
        expect(appearance.isBorderWidthSet).assertFalse();
        // Still readable as the effective border.
        expect(appearance.borderColor === undefined).assertFalse();
        expect(appearance.borderWidth > 0).assertTrue();
      });
      expect(style.copy().normalAppearance.isBorderColorSet).assertFalse();
      expect(configured('{}').normalAppearance.isBorderColorSet).assertFalse();
      const explicit = configured('{"normal":{"borderColor":"#112233","borderWidth":3}}').normalAppearance;
      expect(explicit.explicitBorderColor).assertEqual('#FF112233');
      expect(explicit.isBorderWidthSet).assertTrue();
      expect(explicit.borderWidth).assertEqual(3);
    });

    it('glassWithAnUnsetBorderHandsNoBorderInEveryState', 0, () => {
      const button = buttonWith(glassStyle());
      expect(button.itemBackgroundStyle).assertEqual(CYLAnimatedItemBackgroundStyle.liquidGlass);
      expect(button.borderWidth).assertEqual(0);
      button.isSelected = true;
      expect(button.borderWidth).assertEqual(0);
      button.isSelected = false;
      button.isEnabled = false;
      expect(button.borderWidth).assertEqual(0);
    });

    it('glassWithAnExplicitBorderKeepsItsColorAndWidth', 0, () => {
      const style = glassStyle();
      style.normalAppearance.borderColor = BLUE;
      style.normalAppearance.borderWidth = 2;
      const button = buttonWith(style);
      expect(button.borderWidth).assertEqual(2);
      expect(button.borderColor).assertEqual(BLUE);
      // An explicit color with the built-in width keeps that width; a width without a color draws none.
      const colorOnly = glassStyle();
      colorOnly.normalAppearance.borderColor = BLUE;
      expect(buttonWith(colorOnly).borderWidth).assertEqual(colorOnly.normalAppearance.borderWidth);
      expect(buttonWith(colorOnly).borderWidth > 0).assertTrue();
      const widthOnly = glassStyle();
      widthOnly.normalAppearance.borderWidth = 2;
      expect(buttonWith(widthOnly).borderWidth).assertEqual(0);
    });

    it('flatTagsKeepTheDefaultBorder', 0, () => {
      const button = buttonWith(new CYLMenuStyle());
      expect(button.itemBackgroundStyle).assertEqual(CYLAnimatedItemBackgroundStyle.flat);
      expect(button.borderWidth).assertEqual(new CYLMenuStyle().normalAppearance.borderWidth);
      expect(button.borderWidth > 0).assertTrue();
      button.isSelected = true;
      expect(button.borderWidth > 0).assertTrue();
      // Glass where the system draws none is flat: the default border stays.
      CYLLiquidGlass.activeOverride = false;
      expect(buttonWith(glassStyle()).borderWidth > 0).assertTrue();
    });

    it('theTailCellEqualsAPlainTagForTheBorderInGlassAndFlat', 0, () => {
      const unset = glassStyle();
      expectTailLooksLikeATag(unset);
      expect(tailCell(unset).borderWidth).assertEqual(0);
      const explicit = glassStyle();
      explicit.normalAppearance.borderColor = BLUE;
      explicit.normalAppearance.borderWidth = 2;
      expectTailLooksLikeATag(explicit);
      expect(tailCell(explicit).borderWidth).assertEqual(2);
      const flat = new CYLMenuStyle();
      expectTailLooksLikeATag(flat);
      expect(tailCell(flat).borderWidth > 0).assertTrue();
      // The list's render item takes the same border from the style the tail cell uses.
      const control = new CYLMenuFoldControl(CYLMenuFoldControlPosition.tail, CYLMenuFoldControlContent.icon);
      const inline = CYLTagFoldMetrics.inlineStyle(control, unset);
      expect(CYLTagButton.itemBorderWidth(inline, inline.normalAppearance)).assertEqual(0);
      expect(CYLTagButton.hasItemBorder(inline, inline.selectedAppearance)).assertFalse();
      const inlineExplicit = CYLTagFoldMetrics.inlineStyle(control, explicit);
      expect(CYLTagButton.itemBorderWidth(inlineExplicit, inlineExplicit.selectedAppearance)).assertEqual(2);
    });
  });
}

/** The inline (tail) fold control of `style`, applied like the list does; its icon color is BLUE. */
function tailCell(style: CYLMenuStyle): CYLTagFoldButton {
  const control = new CYLMenuFoldControl(CYLMenuFoldControlPosition.tail, CYLMenuFoldControlContent.icon);
  control.color = BLUE;
  const cell = new CYLTagFoldButton();
  cell.applyInlineFoldControl(control, style, false, false);
  cell.setBounds(BUTTON_HEIGHT, BUTTON_HEIGHT);
  return cell;
}

function expectTailLooksLikeATag(style: CYLMenuStyle): void {
  const tag = buttonWith(style);
  const cell = tailCell(style);
  expect(cell.itemBackgroundStyle).assertEqual(tag.itemBackgroundStyle);
  expect(cell.backgroundColor).assertEqual(tag.backgroundColor);
  expect(cell.appearanceCornerRadius).assertEqual(tag.appearanceCornerRadius);
  expect(cell.borderWidth).assertEqual(tag.borderWidth);
  expect(CYLColorKey(cell.borderColor)).assertEqual(CYLColorKey(tag.borderColor));
  expect(cell.glassTintAlpha).assertEqual(tag.glassTintAlpha);
  // The list's render item takes the same values from the style the tail cell uses (CYLTagListView.foldCell).
  const control = new CYLMenuFoldControl(CYLMenuFoldControlPosition.tail, CYLMenuFoldControlContent.icon);
  const inline = CYLTagFoldMetrics.inlineStyle(control, style);
  expect(CYLTagButton.itemBackgroundStyleOf(inline)).assertEqual(tag.itemBackgroundStyle);
  expect(CYLTagButton.itemBackgroundColor(inline, inline.normalAppearance)).assertEqual(tag.backgroundColor);
  expect(inline.normalAppearance.cornerRadius).assertEqual(style.normalAppearance.cornerRadius);
}
