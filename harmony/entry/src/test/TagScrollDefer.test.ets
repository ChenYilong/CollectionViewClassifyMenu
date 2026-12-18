import { describe, it, expect } from '@ohos/hypium';
import { CYLTagListState } from 'cyl-collection-view-classify-menu';

/**
 * Issue #9: a tag bound while the user scrolls loads its animation when the scroll stops, only when BOTH the list's
 * `pausesAnimationsWhileScrolling` (on `CYLTagListState`) and the tag's own switch are on (an AND, as on iOS and Android;
 * the Android counterpart is CYLTagScrollLoadTest.kt). The condition is `CYLTagListState.defersAnimation`.
 */
export default function tagScrollDeferTest() {
  describe('TagScrollDefer', () => {
    it('theListSwitchIsOnTheStateAndOnByDefault', 0, () => {
      const state = new CYLTagListState();
      expect(state.pausesAnimationsWhileScrolling).assertEqual(true);
      state.pausesAnimationsWhileScrolling = false;
      expect(state.pausesAnimationsWhileScrolling).assertEqual(false);
    });

    it('defersOnlyWhenBothSwitchesAreOn', 0, () => {
      // The 2 x 2 combinations of the list switch and the tag switch, while scrolling, for a tag just bound.
      expect(CYLTagListState.defersAnimation(true, true, true, true, true, false)).assertEqual(true);
      expect(CYLTagListState.defersAnimation(true, true, true, false, true, false)).assertEqual(false);
      expect(CYLTagListState.defersAnimation(true, true, false, true, true, false)).assertEqual(false);
      expect(CYLTagListState.defersAnimation(true, true, false, false, true, false)).assertEqual(false);
    });

    it('doesNotDeferWithoutAnimationOrWithoutScrolling', 0, () => {
      expect(CYLTagListState.defersAnimation(false, true, true, true, true, false)).assertEqual(false);
      expect(CYLTagListState.defersAnimation(true, false, true, true, true, false)).assertEqual(false);
    });

    it('keepsWaitingUntilTheScrollStopsAndKeepsPlayingTagsPlaying', 0, () => {
      // Already waiting (not fresh): still deferred. Neither fresh nor waiting: its player stays.
      expect(CYLTagListState.defersAnimation(true, true, true, true, false, true)).assertEqual(true);
      expect(CYLTagListState.defersAnimation(true, true, true, true, false, false)).assertEqual(false);
    });

    it('theSwitchTurnedOffMidScrollStopsDeferringLaterTags', 0, () => {
      // Read at bind time (Android's rule): a tag bound after the switch went off loads at once; one already waiting
      // (alreadyDeferred) is released when the scroll ends, because `scrolling` turns false then.
      const state = new CYLTagListState();
      expect(CYLTagListState.defersAnimation(true, true, state.pausesAnimationsWhileScrolling, true, true, false)).assertEqual(true);
      state.pausesAnimationsWhileScrolling = false;
      expect(CYLTagListState.defersAnimation(true, true, state.pausesAnimationsWhileScrolling, true, true, false)).assertEqual(false);
      expect(CYLTagListState.defersAnimation(true, false, state.pausesAnimationsWhileScrolling, true, false, true)).assertEqual(false);
    });
  });
}
