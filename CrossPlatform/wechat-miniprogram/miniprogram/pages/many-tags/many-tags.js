/**
 * Issue #9 (标签太多的时候卡顿): the tag list with many tags, for measuring in WeChat DevTools. The same data as the other
 * examples' many-tags screens (iOS CYLManyTagsPerformanceViewController, Android CYLManyTagsScreen, HarmonyOS
 * CYLManyTagsPage, Flutter many_tags_page.dart, React Native ManyTagsPage.tsx): sections of 1,000 tags, titles in five
 * shapes (Chinese, English, emoji, long, mixed), a badge on every seventh.
 *
 * Open `pages/many-tags/many-tags?tags=10000`. When the list reports its content height a `CYLPerf` line is logged with
 * the load time and the number of drawn tags; `report()` logs the drawn tags again (after scrolling).
 */
const { t } = require('../../utils/i18n.js');

const { configuration } = require('./data.js');

Page({
  data: { configuration: null },

  onLoad(query) {
    wx.setNavigationBarTitle({ title: t('大量标签：滚动帧率（issue #9）') });
    this.tags = Number(query?.tags) > 0 ? Number(query.tags) : 10000;
    this.reported = false;
    this.started = Date.now();
    this.setData({ configuration: configuration(this.tags) });
  },

  onHeight(event) {
    const { height } = event.detail;
    if (this.reported || !Number.isFinite(height) || height <= 0) return;
    this.reported = true;
    this.report(`load=${Date.now() - this.started}ms contentHeight=${Math.round(height)}`);
  },

  /** Logs the drawn tags and the nodes in the page. */
  report(extra) {
    const list = this.selectComponent('#manyTagsList');
    const drawn = list ? list.drawnTagCount() : -1;
    const suffix = extra ? ` ${extra}` : '';
    console.log(`CYLPerf platform=miniprogram tags=${this.tags} drawnTags=${drawn}${suffix}`);
    return drawn;
  },
});

