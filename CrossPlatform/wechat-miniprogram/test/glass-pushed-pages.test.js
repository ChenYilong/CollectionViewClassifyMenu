// The pages pushed over the tabs take the switch's look for their tag lists, as the iOS example's
// CYLExampleAppearance restyles every pushed page. Each page is loaded with a stand-in for Page and wx.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('fs');
const path = require('path');
const glass = require('../miniprogram/utils/glass-style.js');

function load(name, query = {}) {
  let definition;
  const noop = () => undefined;
  const wx = new Proxy({
    getAppBaseInfo: () => ({ theme: 'light', language: 'zh_CN' }),
    getWindowInfo: () => ({ pixelRatio: 2, windowWidth: 375, windowHeight: 700, statusBarHeight: 20, safeArea: { bottom: 700 }, screenHeight: 700 }),
    getSystemInfoSync: () => ({ pixelRatio: 2, windowWidth: 375, windowHeight: 700, statusBarHeight: 20, language: 'zh_CN' }),
    getMenuButtonBoundingClientRect: () => ({ top: 24, bottom: 56, left: 280, right: 367, width: 87, height: 32 }),
    getStorageSync: () => '',
    // The configuration page reads its file from the project.
    getFileSystemManager: () => ({
      readFileSync: (file) => fs.readFileSync(path.join(__dirname, '..', 'miniprogram', file.replace(/^\//, '')), 'utf8'),
    }),
  }, { get: (target, key) => target[key] || noop });
  global.wx = wx;
  global.Page = (value) => { definition = value; };
  global.getApp = () => ({ globalData: {} });
  global.getCurrentPages = () => [];
  const file = require.resolve(`../miniprogram/pages/${name}/${name}.js`);
  delete require.cache[file];
  require(file);
  const page = { ...definition, data: JSON.parse(JSON.stringify(definition.data || {})) };
  page.setData = function setData(values, done) { Object.assign(this.data, values); if (done) done(); };
  page.selectComponent = () => null;
  page.createSelectorQuery = () => ({ select: () => ({ boundingClientRect: () => ({ exec: noop }) }) });
  page.onLoad(query);
  return page.data;
}

// Page, then what to read from its data: the style objects its tag lists are bound to.
const PAGES = {
  reviews: (data) => [data.configuration.style],
  configuration: (data) => [data.fileConfiguration.style, data.mapConfiguration.style],
  'search-category': (data) => data.pages.flatMap((page) => page.sections).concat(data.jobSection)
    .map((section) => section.configuration.style),
  'tag-cloud': (data) => [data.codeStyle, data.mapStyle],
  'sample-tag-cloud': (data) => [data.style],
  'sample-tag-cloud-list': (data) => [data.style],
  'sample-tag-cloud-recycler': (data) => [data.style],
  'sample-tag-cloud-hot-search': (data) => [data.style],
  'sample-tag-container': (data) => data.containers.map((container) => container.style),
  'sample-word-picker': (data) => [data.pickerStyle],
};

for (const [name, styles] of Object.entries(PAGES)) {
  test(`${name}: its tag lists take the switch's look`, () => {
    for (const on of [true, false]) {
      glass.setGlass(on);
      const look = on ? 'liquidGlass' : 'flat';
      const found = styles(load(name));
      assert.ok(found.length > 0);
      for (const style of found) {
        assert.equal(style.backgroundStyle, look);
        assert.equal(style.sectionBackgroundStyle, look);
      }
    }
    glass.setGlass(true);
  });
}

test('search-category: its own tab bar takes the look too', () => {
  for (const on of [true, false]) {
    glass.setGlass(on);
    assert.equal(load('search-category').tabBarConfiguration.CYLTabBarControllerStyleType, on ? 'liquidGlass' : 'flatDesign');
  }
  glass.setGlass(true);
});
