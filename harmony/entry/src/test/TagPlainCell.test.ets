import { describe, it, expect } from '@ohos/hypium';
import { CYLTagListCell, CYLTagListState } from 'cyl-collection-view-classify-menu';

/**
 * Issue #9: a tag that draws only its title on a flat background is drawn by the tag list's plain cell
 * (`CYLTagButton.drawsTitleOnly`); anything else it shows needs the full cell. A tag bound during a scroll defers its
 * animation (`CYLTagButton.animationDeferred`) without moving its icon.
 */
export default function tagPlainCellTest() {
  describe('TagPlainCell', () => {
    it('aTitleOnlyFlatTagDrawsTitleOnly', 0, () => {
      const cell = new CYLTagListCell();
      const list = new CYLTagListState();
      cell.configure('Inbox', undefined, undefined, undefined, list.style, false, true);
      cell.configureBadge(undefined, undefined, undefined);
      expect(cell.button.drawsTitleOnly).assertTrue();
      // Selected or disabled, it is still only a title.
      cell.configure('Inbox', undefined, undefined, undefined, list.style, true, false);
      expect(cell.button.drawsTitleOnly).assertTrue();
    });

    it('aBadgeAnImageOrAnAnimationNeedsTheFullCell', 0, () => {
      const list = new CYLTagListState();
      const badged = new CYLTagListCell();
      badged.configure('Inbox', undefined, undefined, undefined, list.style, false, true);
      badged.configureBadge('9', undefined, undefined);
      expect(badged.button.drawsTitleOnly).assertFalse();
      const imaged = new CYLTagListCell();
      imaged.configure('Inbox', 'cyl_tag_sample', undefined, undefined, list.style, false, true);
      expect(imaged.button.drawsTitleOnly).assertFalse();
      const animated = new CYLTagListCell();
      animated.configure('Inbox', undefined, undefined, 'tab_home_animate.json', list.style, false, true);
      expect(animated.button.drawsTitleOnly).assertFalse();
      // A reused cell that loses its badge is plain again.
      badged.configure('Inbox', undefined, undefined, undefined, list.style, false, true);
      badged.configureBadge(undefined, undefined, undefined);
      expect(badged.button.drawsTitleOnly).assertTrue();
    });

    // Issue #9: a tag bound while the user scrolls keeps its icon slot (its still) until the scroll stops.
    it('aDeferredAnimationKeepsItsIconSlotAndRedraws', 0, () => {
      const list = new CYLTagListState();
      const cell = new CYLTagListCell();
      cell.configure('Inbox', undefined, undefined, 'tab_home_animate.json', list.style, false, true);
      cell.button.setBounds(120, 36);
      const frame = cell.button.animationFrame;
      const revision = cell.button.revision;
      cell.button.animationDeferred = true;
      expect(cell.button.revision > revision).assertTrue();
      expect(cell.button.animationURL).assertEqual('tab_home_animate.json');
      expect(cell.button.animationFrame.width).assertEqual(frame.width);
      expect(cell.button.animationFrame.x).assertEqual(frame.x);
      expect(cell.button.drawsTitleOnly).assertFalse();
      const deferred = cell.button.revision;
      cell.button.animationDeferred = true;
      expect(cell.button.revision).assertEqual(deferred);
      cell.button.animationDeferred = false;
      expect(cell.button.revision > deferred).assertTrue();
    });
  });
}
