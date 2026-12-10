import { describe, it, expect } from '@ohos/hypium';
import { CYLTagListCell, CYLTagListState } from 'cyl-collection-view-classify-menu';

/**
 * Issue #9: a tag that draws only its title on a flat background is drawn by the tag list's plain cell
 * (`CYLTagButton.drawsTitleOnly`), also with a badge (`drawsTitleAndBadgeOnly`); anything else it shows needs the full
 * cell. A tag bound during a scroll defers its animation (`CYLTagButton.animationDeferred`) without moving its icon.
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

    it('aBadgeKeepsThePlainCellAnImageOrAnAnimationNeedsTheFullCell', 0, () => {
      const list = new CYLTagListState();
      const badged = new CYLTagListCell();
      badged.configure('Inbox', undefined, undefined, undefined, list.style, false, true);
      badged.configureBadge('9', undefined, undefined);
      expect(badged.button.drawsTitleOnly).assertFalse();
      // The plain cell draws a badge too; an image or an animation still needs the full cell.
      expect(badged.button.drawsTitleAndBadgeOnly).assertTrue();
      // The plain cell reads the cell's label, which carries the badge for the screen reader.
      expect(badged.accessibilityLabel.startsWith('Inbox, ')).assertTrue();
      const imaged = new CYLTagListCell();
      imaged.configure('Inbox', 'cyl_tag_sample', undefined, undefined, list.style, false, true);
      expect(imaged.button.drawsTitleOnly).assertFalse();
      const animated = new CYLTagListCell();
      animated.configure('Inbox', undefined, undefined, 'tab_home_animate.json', list.style, false, true);
      expect(animated.button.drawsTitleOnly).assertFalse();
      expect(imaged.button.drawsTitleAndBadgeOnly).assertFalse();
      expect(animated.button.drawsTitleAndBadgeOnly).assertFalse();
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

    // PR #74 second review: a reused cell component gets another tag; the icon view of the tag before must not be kept.
    it('twoTagsNeverShareAnAnimatedIconViewKey', 0, () => {
      const list = new CYLTagListState();
      const first = new CYLTagListCell();
      const second = new CYLTagListCell();
      first.configure('Inbox', undefined, undefined, 'tab_home_animate.json', list.style, false, true);
      second.configure('Inbox', undefined, undefined, 'tab_home_animate.json', list.style, false, true);
      expect(first.button.animationViewToken).assertEqual(second.button.animationViewToken);
      expect(first.button.animationViewKey === second.button.animationViewKey).assertFalse();
      // The same tag with another file: another view too.
      const before = first.button.animationViewKey;
      first.configure('Inbox', undefined, undefined, 'tab_message_animate.json', list.style, false, true);
      expect(first.button.animationViewKey === before).assertFalse();
    });
  });
}
