import { abilityDelegatorRegistry, Component, Driver, ON } from '@kit.TestKit';
import { Want } from '@kit.AbilityKit';
import { describe, it, expect } from '@ohos/hypium';
import { BUNDLE, cylBack, cylLaunchExample, cylText } from './TestSupport';

const ROUTE = 'CYLParityCheckViewController';
/** The rounding two layout rectangles may differ by, px. */
const TOLERANCE: number = 3;
const SETTLE_MS: number = 1500;
const SCROLL_SPEED: number = 4000;

/** Opens the verification page (`CYLParityCheckPage`) with `part` through the launch options, as `hdc shell aa start`. */
async function openParityPage(part: string): Promise<Driver> {
  const driver = await cylLaunchExample();
  const want: Want = {
    bundleName: BUNDLE, abilityName: 'EntryAbility',
    parameters: { 'cylStill': '1', 'cylScreen': ROUTE, 'cylScreenParam': `{"part":"${part}"}` }
  };
  await abilityDelegatorRegistry.getAbilityDelegator().startAbility(want);
  await driver.delayMs(SETTLE_MS);
  await driver.assertComponentExist(ON.id(ROUTE));
  return driver;
}

async function width(driver: Driver, id: string): Promise<number> {
  const component: Component | null = await driver.findComponent(ON.id(id));
  if (component === null) {
    throw new Error(`No component with id ${id}`);
  }
  const rect = await component.getBounds();
  return rect.right - rect.left;
}

/** The numbers of the counter: built cells, all cells, built headers, all headers. */
async function counter(driver: Driver): Promise<number[]> {
  const text = await cylText(driver, 'parityWindowCounter');
  const match = /built (\d+) of (\d+) cells, (\d+) of (\d+) headers/.exec(text);
  if (match === null) {
    throw new Error(`Unexpected counter: ${text}`);
  }
  return [Number(match[1]), Number(match[2]), Number(match[3]), Number(match[4])];
}

async function menuScroller(driver: Driver): Promise<Component> {
  const scroller: Component | null = await driver.findComponent(ON.scrollable(true));
  if (scroller === null) {
    throw new Error('The menu has no scroller');
  }
  return scroller;
}

/**
 * The API parity rows checked on a device: `keepsImageSize`, `badgePlacement` and the classify menu's window of built
 * cells (`CYLParityCheckPage`).
 */
export default function parityCheckTest() {
  describe('CYLParityCheck', () => {
    it('aTagThatKeepsItsImageSizeIsWiderThanOneAtTheStylesSize', 0, async () => {
      const driver = await openParityPage('tags');
      const normal = await width(driver, 'CYLTagListItem-0-0');
      const keeps = await width(driver, 'CYLTagListItem-0-1');
      expect(keeps > normal).assertTrue();
      await cylBack(driver);
    })

    it('anInlineBadgeMakesTheTagWiderAndATagWithoutATitleKeepsTheCorner', 0, async () => {
      const driver = await openParityPage('tags');
      const corner = await width(driver, 'CYLTagListItem-1-0');
      const inline = await width(driver, 'CYLTagListItem-1-1');
      // The same title and icon: the inline badge takes its own width and the spacing after the title.
      expect(inline > corner).assertTrue();
      // Without a title the inline style falls back to the corner placement: the width of the plain corner tag.
      const inlineNoTitle = await width(driver, 'CYLTagListItem-1-3');
      const cornerNoTitle = await width(driver, 'CYLTagListItem-1-4');
      expect(Math.abs(inlineNoTitle - cornerNoTitle) <= TOLERANCE).assertTrue();
      await cylBack(driver);
    })

    it('theMenuBuildsOnlyTheCellsNearTheScreenAndFollowsTheScroll', 0, async () => {
      const driver = await openParityPage('menu');
      const top = await counter(driver);
      expect(top[0] > 0 && top[0] < top[1]).assertTrue();
      expect(top[2] <= top[3]).assertTrue();
      expect(top[1]).assertEqual(480);
      await driver.assertComponentExist(ON.text('Tag 0-0'));
      const scroller = await menuScroller(driver);
      await scroller.scrollToBottom(SCROLL_SPEED);
      await driver.delayMs(SETTLE_MS);
      const bottom = await counter(driver);
      expect(bottom[0] < bottom[1]).assertTrue();
      expect(bottom.join(',') !== top.join(',')).assertTrue();
      await driver.assertComponentExist(ON.text('Tag 11-39'));
      await (await menuScroller(driver)).scrollToTop(SCROLL_SPEED);
      await driver.delayMs(SETTLE_MS);
      await driver.assertComponentExist(ON.text('Tag 0-0'));
      await cylBack(driver);
    })
  })
}
