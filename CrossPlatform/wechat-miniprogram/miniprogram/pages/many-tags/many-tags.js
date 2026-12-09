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

const PER_SECTION = 1000;

// NOLOCALIZE-BEGIN: sample data, the same as the native examples.
function title(n) {
  switch (n % 5) {
    case 0: return `标签${n}`;
    case 1: return `Tag ${n}`;
    case 2: return `🍜 美食 ${n}`;
    case 3: return `一个相当长的标签标题，用来测试宽度上限 ${n}`;
    default: return `上海 Shanghai ${n}`;
  }
}

/** `tags` tags in sections of 1,000 (the configuration of cyl-tag-list). */
function configuration(tags) {
  const sections = [];
  for (let section = 0; section * PER_SECTION < tags; section += 1) {
    const items = [];
    for (let item = 0; item < PER_SECTION && section * PER_SECTION + item < tags; item += 1) {
      const n = section * PER_SECTION + item;
      items.push(n % 7 === 0 ? { title: title(n), badgeValue: `${item % 100}` } : { title: title(n) });
    }
    sections.push({ title: `分组 ${section}`, items });
  }
  return { sections };
}
// NOLOCALIZE-END

Page({
  data: { configuration: null },

  onLoad(query) {
    wx.setNavigationBarTitle({ title: t('大量标签：滚动帧率（issue #9）') });
    this.tags = Number(query && query.tags) > 0 ? Number(query.tags) : 10000;
    this.reported = false;
    this.started = Date.now();
    this.setData({ configuration: configuration(this.tags) });
  },

  onHeight(event) {
    if (this.reported || !(event.detail.height > 0)) return;
    this.reported = true;
    this.report(`load=${Date.now() - this.started}ms contentHeight=${Math.round(event.detail.height)}`);
  },

  /** Logs the drawn tags and the nodes in the page. */
  report(extra) {
    const list = this.selectComponent('#manyTagsList');
    const drawn = list ? list.drawnTagCount() : -1;
    console.log(`CYLPerf platform=miniprogram tags=${this.tags} drawnTags=${drawn}${extra ? ` ${extra}` : ''}`);
    return drawn;
  },
});

module.exports = { configuration };
