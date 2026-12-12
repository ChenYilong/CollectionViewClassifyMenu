/**
 * Issue #9 (标签太多的时候卡顿): the tag list with many tags, for measuring in WeChat DevTools. The same data as the other
 * examples' many-tags screens (iOS CYLManyTagsPerformanceViewController, Android CYLManyTagsScreen, HarmonyOS
 * CYLManyTagsPage, Flutter many_tags_page.dart, React Native ManyTagsPage.tsx): sections of 1,000 tags, titles in five
 * shapes (Chinese, English, emoji, long, mixed), a badge on every seventh.
 *
 * Open `pages/many-tags/many-tags?tags=10000`. When the list reports its content height a `CYLPerf` line is logged with
 * the load time and the number of drawn tags; `report()` logs the drawn tags again (after scrolling).
 * `?repeat=100` shows the 动效 tab's animated sections 100 times instead (the many-animations screen).
 * `&rows=2` folds every section to that many rows (`defaultVisibleRows`) and shows the fold control at the rows' end
 * (`foldControl.position: 'tail'`; `&fold=footer` and the like choose another place), to check folding in a list of many
 * tags.
 * The page passes its scrolling to the list (`onScroll()`), so the animated icons pause while it scrolls; `&pause=0` does not,
 * to compare.
 * A frame meter (a hidden 2d canvas's `requestAnimationFrame`) logs `CYLPerf frames` every 2 s while the page is shown.
 */
const { t } = require('../../utils/i18n.js');

const { configuration, animationsConfiguration, frameStats } = require('./data.js');
const demo = require('../animations/demo.js');

/** How often the frame meter logs (ms). */
const METER_INTERVAL = 2000;

Page({
  data: { configuration: null },

  onLoad(query) {
    wx.setNavigationBarTitle({ title: t('大量标签：滚动帧率（issue #9）') });
    this.repeat = Number(query?.repeat) > 0 ? Number(query.repeat) : 0;
    this.tags = Number(query?.tags) > 0 ? Number(query.tags) : 10000;
    this.reported = false;
    this.started = Date.now();
    const shown = this.repeat > 0 ? animationsConfiguration(demo.configuration(t).sections, this.repeat) : configuration(this.tags);
    this.pauseOff = query?.pause === '0';
    const rows = Number(query?.rows) > 0 ? Number(query.rows) : 0;
    const foldControl = { position: query?.fold || 'tail', content: 'title' };
    const folded = { ...shown, defaultVisibleRows: rows, foldControl };
    this.setData({ configuration: rows > 0 ? folded : shown });
  },

  onReady() {
    this.createSelectorQuery().select('#frameMeter').fields({ node: true }).exec((result) => {
      const canvas = result?.[0]?.node;
      if (canvas?.requestAnimationFrame) this.startMeter(canvas);
    });
  },

  onUnload() {
    this.meterStopped = true;
  },

  /** The list pauses its animated icons while the page scrolls (`pausesAnimationsWhileScrolling`); `&pause=0` leaves them playing. */
  onPageScroll() {
    if (this.pauseOff) return;
    if (!this.list) this.list = this.selectComponent('#manyTagsList');
    if (this.list) this.list.onScroll();
  },

  /** Counts the frames the page draws and logs them every `METER_INTERVAL` ms. */
  startMeter(canvas) {
    let start = Date.now();
    let times = [];
    const tick = () => {
      if (this.meterStopped) return;
      const now = Date.now();
      times.push(now);
      if (now - start >= METER_INTERVAL) {
        const stats = frameStats(times, start, now);
        console.log(`CYLPerf frames fps=${stats.fps} longest=${stats.longest}ms drawnTags=${this.report(null, true)}`);
        start = now;
        times = [now];
      }
      canvas.requestAnimationFrame(tick);
    };
    canvas.requestAnimationFrame(tick);
  },

  onHeight(event) {
    const { height } = event.detail;
    if (this.reported || !Number.isFinite(height) || height <= 0) return;
    this.reported = true;
    this.report(`load=${Date.now() - this.started}ms contentHeight=${Math.round(height)}`);
  },

  /** Logs the drawn tags (unless `quiet`) and returns them. */
  report(extra, quiet) {
    const list = this.selectComponent('#manyTagsList');
    const drawn = typeof list?.drawnTagCount === 'function' ? list.drawnTagCount() : -1;
    const tags = this.repeat > 0 ? `animations×${this.repeat}` : this.tags;
    const suffix = extra ? ` ${extra}` : '';
    if (!quiet) console.log(`CYLPerf platform=miniprogram tags=${tags} drawnTags=${drawn}${suffix}`);
    return drawn;
  },
});

