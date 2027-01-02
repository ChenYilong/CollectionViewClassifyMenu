import { describe, it, expect } from '@ohos/hypium';
import { CYLAnimationPlayer, CYLAnimationSource, CYLIndexPath, CYLTagButton, CYLTagListState,
  cylAnimationEngine } from 'cyl-collection-view-classify-menu';

/** A player that keeps the progress it was last stopped at. */
class HeldPlayer extends CYLAnimationPlayer {
  shown: number = 0;
  paused: boolean = false;
  playing: boolean = false;

  constructor(url: string) {
    super(cylAnimationEngine(url), CYLAnimationSource.parse(url));
  }

  get progress(): number | undefined {
    return this.shown;
  }

  get isPlaying(): boolean {
    return this.playing && !this.paused;
  }

  setPaused(paused: boolean): void {
    this.paused = paused;
  }

  play(): void {
    this.playing = true;
    this.shown = 0;
  }

  stopAtProgress(progress: number): void {
    this.playing = false;
    this.shown = progress;
  }
}

function animatedButton(): CYLTagButton {
  const button = new CYLTagButton('Home', undefined);
  button.animationURL = 'asset:held.json';
  return button;
}

/**
 * Issue #9: a tag bound while the user scrolls loads its animation when the scroll stops, only when BOTH the list's
 * `pausesAnimationsWhileScrolling` (on `CYLTagListState`) and the tag's own switch are on (an AND, as on iOS and Android;
 * the Android counterpart is CYLTagScrollLoadTest.kt). The condition is `CYLTagListState.defersAnimation`.
 */
export default function tagScrollDeferTest() {
  describe('TagScrollDefer', () => {
    it('anIconLoadedAgainShowsTheFrameItsViewWentAwayWith', 0, () => {
      const button = animatedButton();
      const first = new HeldPlayer('asset:held.json');
      button.setAnimationPlayer(first);
      first.shown = 0.4;
      button.setAnimationPlayer(undefined);
      expect(button.heldProgress).assertEqual(0.4);
      const second = new HeldPlayer('asset:held.json');
      button.setAnimationPlayer(second);
      expect(second.shown).assertEqual(0.4);
    });

    it('aScrollPausesThePlayingIconAndItGoesOnFromItsFrame', 0, () => {
      const button = animatedButton();
      const player = new HeldPlayer('asset:held.json');
      button.setAnimationPlayer(player);
      button.playAnimation();
      player.shown = 0.6;
      button.pauseForScroll();
      expect(player.paused).assertEqual(true);
      expect(button.heldProgress).assertEqual(0.6);
      button.resumeAfterScroll();
      expect(player.paused).assertEqual(false);
      expect(player.shown).assertEqual(0.6);
      expect(button.heldProgress).assertUndefined();
    });

    it('anIconRebuiltDuringAScrollShowsTheSavedFrameNotTheRestingOne', 0, () => {
      const button = animatedButton();
      const first = new HeldPlayer('asset:held.json');
      button.setAnimationPlayer(first);
      first.shown = 0.7;
      button.pauseForScroll();
      button.setAnimationPlayer(undefined);
      const second = new HeldPlayer('asset:held.json');
      button.setAnimationPlayer(second);
      expect(second.shown).assertEqual(0.7);
      expect(second.paused).assertEqual(true);
      button.resumeAfterScroll();
      expect(second.shown).assertEqual(0.7);
    });

    it('anotherFileOrASelectionDropsTheSavedFrame', 0, () => {
      const button = animatedButton();
      const player = new HeldPlayer('asset:held.json');
      button.setAnimationPlayer(player);
      player.shown = 0.4;
      button.setAnimationPlayer(undefined);
      button.animationURL = 'asset:other.json';
      expect(button.heldProgress).assertUndefined();
      const other = new HeldPlayer('asset:other.json');
      button.setAnimationPlayer(other);
      other.shown = 0.5;
      button.setAnimationPlayer(undefined);
      button.isSelected = true;
      expect(button.heldProgress).assertUndefined();
    });

    it('aDroppedCellLeavesItsFrameToTheNextOneOfTheSameItem', 0, () => {
      const state = new CYLTagListState();
      const cell = state.dequeueCell({ section: 0, item: 0 });
      cell.button.animationURL = 'asset:icon.json';
      const player = new HeldPlayer('asset:icon.json');
      cell.button.setAnimationPlayer(player);
      cell.frameKey = '0|Tag|asset:icon.json';
      player.shown = 0.4;
      state.setShownViews([], [], []);
      const next = state.dequeueCell({ section: 0, item: 0 });
      next.button.animationURL = 'asset:icon.json';
      next.button.restoreFrame(state.takeHeldFrame('0|Tag|asset:icon.json'));
      expect(next.button.heldProgress).assertEqual(0.4);
      const rebuilt = new HeldPlayer('asset:icon.json');
      next.button.setAnimationPlayer(rebuilt);
      expect(rebuilt.shown).assertEqual(0.4);
      expect(state.takeHeldFrame('0|Tag|asset:icon.json')).assertUndefined();
    });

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
