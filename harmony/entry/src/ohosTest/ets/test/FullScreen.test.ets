import { Component, Driver, ON, Rect } from '@kit.TestKit';
import { describe, it, expect } from '@ohos/hypium';
import { CYLExampleLocalizedString } from '../../../main/ets/data/CYLExampleLocalization';
import { cylLaunchExample, cylTapAccessible } from './TestSupport';

/** The rounding two layout rectangles may differ by, px. */
const TOLERANCE: number = 3;

async function bounds(driver: Driver, id: string): Promise<Rect> {
  const component: Component | null = await driver.findComponent(ON.id(id));
  if (component === null) {
    throw new Error(`No component with id ${id}`);
  }
  return await component.getBounds();
}

async function scrollToEnd(driver: Driver, id: string): Promise<void> {
  const scroll: Component = await driver.findComponent(ON.id(id));
  await scroll.scrollToBottom(4000);
  await driver.delayMs(1000);
}

/**
 * A page under CYLTabBar is full screen (docs/instructions/examples.md): the scrolling view reaches the screen's bottom,
 * and its end can be scrolled above the floating Liquid Glass bar.
 */
export default function fullScreenTest() {
  describe('FullScreenTest', () => {
    it('queryPageReachesTheBottomAndItsLastRowClearsTheBar', 0, async () => {
      const driver = await cylLaunchExample();
      await cylTapAccessible(driver, CYLExampleLocalizedString('查询筛选'), 'cyl-plus-button', 1500);
      const screen = await driver.getDisplaySize();
      expect(Math.abs((await bounds(driver, 'queryScroll')).bottom - screen.y) <= TOLERANCE).assertTrue();
      await scrollToEnd(driver, 'queryScroll');
      expect((await bounds(driver, 'table-selections')).bottom <= (await bounds(driver, 'cyl-tab-bar')).top).assertTrue();
    })

    it('theOtherScrollingTabPagesReachTheBottom', 0, async () => {
      const driver = await cylLaunchExample();
      // The app may still be on the page an earlier test left: choose the first tab.
      await cylTapAccessible(driver, CYLExampleLocalizedString('场景一：评价筛选'), 'cyl-tab-场景一：评价筛选', 1200);
      const screen = await driver.getDisplaySize();
      expect(Math.abs((await bounds(driver, 'productScroll')).bottom - screen.y) <= TOLERANCE).assertTrue();
      await cylTapAccessible(driver, CYLExampleLocalizedString('样式'), 'cyl-tab-样式', 1200);
      expect(Math.abs((await bounds(driver, 'styleScroll')).bottom - screen.y) <= TOLERANCE).assertTrue();
      await cylTapAccessible(driver, CYLExampleLocalizedString('动效'), 'cyl-tab-动效', 1500);
      expect(Math.abs((await bounds(driver, 'animationTagList')).bottom - screen.y) <= TOLERANCE).assertTrue();
    })
  })
}
