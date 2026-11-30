// The example rule "Liquid Glass first, and an animated gradient behind the tab bar" (docs/instructions/examples.md).
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('fs');
const path = require('path');

const MINIPROGRAM = path.join(__dirname, '..', 'miniprogram');
const glass = require('../miniprogram/utils/glass-style.js');
const model = require('../packages/cyl-tag-list-miniprogram/miniprogram_dist/cyl-tag-list/model.js');
const tabBar = require('../miniprogram/custom-tab-bar/configuration.js');

const read = (file) => fs.readFileSync(path.join(MINIPROGRAM, file), 'utf8');
const TAB_PAGES = ['product', 'search-home', 'scenarios', 'styles', 'animations'];

test('the example starts on Liquid Glass, and one switch changes the tag lists and CYLTabBar', () => {
  assert.equal(glass.isGlass(), true);
  assert.equal(tabBar.configuration().CYLTabBarControllerStyleType, 'liquidGlass');
  glass.setGlass(false);
  try {
    assert.equal(tabBar.configuration().CYLTabBarControllerStyleType, 'flatDesign');
    assert.equal(glass.styled({ style: {} }).style.backgroundStyle, 'flat');
  } finally {
    glass.setGlass(true);
  }
});

test('the look changes only the glass keys and clears the list, and the library accepts it', () => {
  const base = { selectionMode: 'single', style: { itemHeight: 44, headerTextColor: '#FF0000' }, sections: [] };
  const styled = glass.styled(base);
  assert.deepEqual(styled.style, {
    itemHeight: 44, headerTextColor: '#FF0000',
    backgroundStyle: 'liquidGlass', sectionBackgroundStyle: 'liquidGlass', backgroundColor: '#00000000',
  });
  assert.deepEqual(base.style, { itemHeight: 44, headerTextColor: '#FF0000' }, 'the input is not changed');
  const normalized = model.normalize(styled, { pixelRatio: 2 });
  assert.equal(normalized.style.backgroundStyle, 'liquidGlass');
  assert.equal(normalized.style.sectionBackgroundStyle, 'liquidGlass');
  assert.equal(normalized.style.backgroundColor, 'rgba(0, 0, 0, 0)');
});

test('the backdrop has the rule colours and two waves travelling in opposite directions', () => {
  const wxss = read('components/cyl-backdrop/cyl-backdrop.wxss');
  for (const colour of ['#A6FFE7', '#B8B9CA', '#00033F', '#005B6B']) assert.ok(wxss.includes(colour), colour);
  assert.match(wxss, /animation: cyl-wave-left 8s linear infinite/);
  assert.match(wxss, /animation: cyl-wave-right 12s linear infinite/);
  for (const opacity of ['0.25', '0.4', '0.12', '0.2']) assert.ok(wxss.includes(`opacity: ${opacity};`), opacity);
  // Only transforms move, so the page is not laid out again.
  for (const frames of wxss.match(/@keyframes[^{]+\{(?:[^{}]*\{[^}]*\})+\s*\}/g)) {
    assert.doesNotMatch(frames, /\b(left|top|width|margin)\s*:/);
  }
  assert.match(wxss, /\.cyl-backdrop-still \.cyl-wave \{ animation: none; \}/);
  assert.match(wxss, /\.cyl-backdrop-paused \.cyl-wave \{ animation-play-state: paused; \}/);
});

test('every tab page has the backdrop and the switch', () => {
  for (const page of TAB_PAGES) {
    const json = JSON.parse(read(`pages/${page}/${page}.json`));
    const wxml = read(`pages/${page}/${page}.wxml`);
    for (const name of ['cyl-backdrop', 'cyl-glass-switch']) {
      assert.ok(json.usingComponents[name], `${page}.json: ${name}`);
      assert.ok(wxml.includes(`<${name}`), `${page}.wxml: ${name}`);
    }
    assert.match(wxml, /bind:glasschange="onGlassChange"/, page);
    assert.match(read(`pages/${page}/${page}.js`), /onGlassChange\(\)/, page);
    assert.match(read(`pages/${page}/${page}.wxss`), /^page \{ background: transparent; \}/m, page);
  }
});

test('?still=1 holds the waves still, for screenshots and automated runs', () => {
  assert.equal(glass.isStill(), false);
  glass.launch({ query: { still: '1' } });
  assert.equal(glass.isStill(), true);
  glass.launch({ query: {} });
  assert.equal(glass.isStill(), false);
});
