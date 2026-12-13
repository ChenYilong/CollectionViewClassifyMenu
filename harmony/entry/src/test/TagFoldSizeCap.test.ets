import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import {
  CYLFont, CYLFoldControlMaxFontScale, CYLFoldControlMaxUncappedFontScale, CYLHeaderFoldAloneMaxFraction,
  CYLMenuFoldControl, CYLMenuFoldControlContent, CYLMenuFoldControlPosition, CYLTagButtonMetrics, CYLTagFoldButton,
  CYLTagFoldMetrics, CYLTextMeasurer
} from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string, font: CYLFont): number => Array.from(text).length * 10;
const ACCESSIBILITY_SCALE: number = 2.0;
const IN_BETWEEN_SCALE: number = 1.5;
const FOOTNOTE_SIZE: number = 13;
const OWN_FONT_SIZE: number = 20;
const SIZE_TOLERANCE: number = 0.000001;
const HEADER_WIDTH_FRACTION: number = 0.4;
const UNCAPPED_SCALE: number = 1.65;

function control(position: CYLMenuFoldControlPosition, content: CYLMenuFoldControlContent): CYLMenuFoldControl {
  return new CYLMenuFoldControl(position, content);
}

/**
 * Which fold controls are size-capped (iOS `CYLMenuFoldControl.isSizeCapped`: the header controls and `titleAndIcon`), and
 * what the cap does to the control's font and size (`CYLTagFoldButton.font(for:traitCollection:)`,
 * `maximumUncappedContentSizeCategory`, `maximumHeaderWidthFraction`). The text measurer is fixed (10 vp per character).
 */
export default function tagFoldSizeCapTest() {
  describe('CYLTagFoldSizeCap', () => {
    let saved: CYLTextMeasurer = FIXED;

    beforeEach(() => {
      saved = CYLTagButtonMetrics.textMeasurer;
      CYLTagButtonMetrics.textMeasurer = FIXED;
    });

    afterEach(() => {
      CYLTagButtonMetrics.textMeasurer = saved;
    });

    it('theHeaderControlsAndTitleAndIconAreSizeCapped', 0, () => {
      expect(control(CYLMenuFoldControlPosition.headerTrailing, CYLMenuFoldControlContent.icon).isSizeCapped).assertTrue();
      expect(control(CYLMenuFoldControlPosition.headerLeading, CYLMenuFoldControlContent.title).isSizeCapped).assertTrue();
      expect(control(CYLMenuFoldControlPosition.footer, CYLMenuFoldControlContent.titleAndIcon).isSizeCapped).assertTrue();
      expect(control(CYLMenuFoldControlPosition.tail, CYLMenuFoldControlContent.titleAndIcon).isSizeCapped).assertTrue();
      expect(control(CYLMenuFoldControlPosition.footer, CYLMenuFoldControlContent.iconAndTitle).isSizeCapped).assertFalse();
      expect(control(CYLMenuFoldControlPosition.footer, CYLMenuFoldControlContent.icon).isSizeCapped).assertFalse();
      expect(control(CYLMenuFoldControlPosition.tail, CYLMenuFoldControlContent.title).isSizeCapped).assertFalse();
    });

    it('theCapsAre1Point3AndTheHeaderWidthFractionIsFortyPercent', 0, () => {
      expect(CYLFoldControlMaxFontScale).assertEqual(1.3);
      expect(CYLFoldControlMaxUncappedFontScale).assertEqual(UNCAPPED_SCALE);
      expect(CYLHeaderFoldAloneMaxFraction).assertEqual(HEADER_WIDTH_FRACTION);
    });

    it('aSizeCappedControlStopsAtTheLowerCapAnUncappedOneAtTheHigher', 0, () => {
      const header = control(CYLMenuFoldControlPosition.headerTrailing, CYLMenuFoldControlContent.iconAndTitle);
      const footer = control(CYLMenuFoldControlPosition.footer, CYLMenuFoldControlContent.iconAndTitle);
      expect(CYLTagFoldMetrics.cappedFontScale(ACCESSIBILITY_SCALE, header)).assertEqual(CYLFoldControlMaxFontScale);
      expect(CYLTagFoldMetrics.cappedFontScale(ACCESSIBILITY_SCALE, footer)).assertEqual(CYLFoldControlMaxUncappedFontScale);
      expect(CYLTagFoldMetrics.cappedFontScale(IN_BETWEEN_SCALE, footer)).assertEqual(IN_BETWEEN_SCALE);
      expect(CYLTagFoldMetrics.cappedFontScale(IN_BETWEEN_SCALE, header)).assertEqual(CYLFoldControlMaxFontScale);
      // Without a control the capped scale is the one of a size-capped control.
      expect(CYLTagFoldMetrics.cappedFontScale(ACCESSIBILITY_SCALE)).assertEqual(CYLFoldControlMaxFontScale);
    });

    it('anUncappedControlGrowsPastTheCapOfASizeCappedOne', 0, () => {
      const header = control(CYLMenuFoldControlPosition.headerTrailing, CYLMenuFoldControlContent.iconAndTitle);
      const footer = control(CYLMenuFoldControlPosition.footer, CYLMenuFoldControlContent.iconAndTitle);
      const headerSize = CYLTagFoldMetrics.size(header, false, ACCESSIBILITY_SCALE);
      const footerSize = CYLTagFoldMetrics.size(footer, false, ACCESSIBILITY_SCALE);
      expect(footerSize.height > headerSize.height).assertTrue();
      // At the accessibility scale the footer is as tall as at its own cap, and taller than at the other control's cap.
      expect(footerSize.height).assertEqual(CYLTagFoldMetrics.size(footer, false, CYLFoldControlMaxUncappedFontScale).height);
      expect(footerSize.height > CYLTagFoldMetrics.size(footer, false, CYLFoldControlMaxFontScale).height).assertTrue();
      // The header control keeps its old size.
      expect(headerSize.height).assertEqual(CYLTagFoldMetrics.size(header, false, CYLFoldControlMaxFontScale).height);
    });

    it('fontForGivesAnOwnFontUnchangedElseTheScaledFootnoteWithTheCap', 0, () => {
      const own = control(CYLMenuFoldControlPosition.headerTrailing, CYLMenuFoldControlContent.icon);
      own.font = CYLFont.systemFont(OWN_FONT_SIZE);
      expect(CYLTagFoldButton.fontFor(own, ACCESSIBILITY_SCALE).size).assertEqual(OWN_FONT_SIZE);
      const header = control(CYLMenuFoldControlPosition.headerTrailing, CYLMenuFoldControlContent.icon);
      const footer = control(CYLMenuFoldControlPosition.footer, CYLMenuFoldControlContent.icon);
      expect(CYLTagFoldButton.fontFor(header, 1).size).assertEqual(FOOTNOTE_SIZE);
      expect(Math.abs(CYLTagFoldButton.fontFor(header, ACCESSIBILITY_SCALE).size -
        FOOTNOTE_SIZE * CYLFoldControlMaxFontScale) < SIZE_TOLERANCE).assertTrue();
      expect(Math.abs(CYLTagFoldButton.fontFor(footer, ACCESSIBILITY_SCALE).size -
        FOOTNOTE_SIZE * CYLFoldControlMaxUncappedFontScale) < SIZE_TOLERANCE).assertTrue();
      expect(Math.abs(CYLTagFoldButton.fontFor(footer, IN_BETWEEN_SCALE).size - FOOTNOTE_SIZE * IN_BETWEEN_SCALE) <
      SIZE_TOLERANCE).assertTrue();
    });
  });
}
