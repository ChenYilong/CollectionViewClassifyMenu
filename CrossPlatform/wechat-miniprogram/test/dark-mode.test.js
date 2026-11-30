// The example in dark mode (docs/instructions/examples.md, "Light mode has a light backdrop, dark mode a dark one"):
// the app follows the system, the iOS system colours have dark values, and the pages that the iOS example draws in
// fixed light colours (the Android samples) stay light. Source checks: nothing here renders a page.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..', 'miniprogram');
const read = (file) => fs.readFileSync(path.join(root, file), 'utf8');
const json = (file) => JSON.parse(read(file));
const app = json('app.json');
const pageName = (page) => page.split('/')[1];

// CYLTagCloudSample and CYLTagContainerSample of the iOS example set fixed light colours.
const FIXED_LIGHT = ['sample-tag-cloud', 'sample-tag-cloud-hot-search', 'sample-tag-cloud-list',
  'sample-tag-cloud-recycler', 'sample-tag-cloud-sub', 'sample-tag-container'];
const COLOR_KEYS = ['navigationBarBackgroundColor', 'navigationBarTextStyle', 'backgroundColor'];

test('the app follows the system theme through theme.json', () => {
  assert.equal(app.darkmode, true);
  assert.equal(app.themeLocation, 'theme.json');
  for (const key of COLOR_KEYS) assert.match(app.window[key], /^@/, key);
});

test('theme.json defines every referenced variable in both modes', () => {
  const theme = json('theme.json');
  assert.deepEqual(Object.keys(theme.dark).sort(), Object.keys(theme.light).sort());
  const files = [app.window, app.tabBar, ...app.pages.map((page) => json(page + '.json'))];
  for (const value of files.flatMap((object) => Object.values(object))) {
    if (typeof value === 'string' && value.startsWith('@')) assert.ok(value.slice(1) in theme.light, value);
  }
  assert.notDeepEqual(theme.dark, theme.light);
});

test('page colours: theme variables, or all three pinned on a fixed light page', () => {
  for (const page of app.pages) {
    const config = json(page + '.json');
    for (const key of COLOR_KEYS) {
      if (FIXED_LIGHT.includes(pageName(page))) {
        // An inherited "@" value would turn this page's bar dark, or its title white on a light bar.
        assert.ok(config[key] && !config[key].startsWith('@'), `${page} ${key} must be pinned`);
      } else if (config[key] !== undefined) {
        assert.match(config[key], /^@/, `${page} ${key}`);
      }
    }
  }
});

const strip = (css) => css.replace(/\/\*[\s\S]*?\*\//g, '');
const darkBlocks = /@media\s*\(prefers-color-scheme:\s*dark\)\s*\{(?:[^{}]*\{[^{}]*\})*\s*\}/g;
const variables = (css) => new Map([...css.matchAll(/(--ios-[a-z0-9-]+)\s*:\s*([^;}]+)/g)].map((m) => [m[1], m[2].trim()]));

test('every --ios colour has a dark value, and every one used is defined', () => {
  const css = strip(read('app.wxss'));
  const dark = variables((css.match(darkBlocks) || []).join('\n'));
  const light = variables(css.replace(darkBlocks, ''));
  assert.ok(light.size >= 16);
  for (const [name, value] of light) {
    assert.ok(dark.has(name), name);
    assert.notEqual(dark.get(name), value, name);
  }
  for (const page of app.pages) {
    for (const match of strip(read(page + '.wxss')).matchAll(/var\((--ios-[a-z0-9-]+)/g)) assert.ok(light.has(match[1]), `${page} ${match[1]}`);
  }
});

// A literal that is a light system colour. Text or fills on a colour that is the same in both modes are listed.
const SYSTEM_LITERAL = /#(?:fff|ffffff|000|000000|f2f2f7|e5e5ea|d1d1d6)\b|rgba\(\s*60,\s*60,\s*67|rgba\(\s*118,\s*118,\s*128|rgba\(\s*249,\s*249,\s*249/i;
const ON_FIXED_COLOUR = {
  animations: ['.play-all'],
  // The legacy filter: its mint cells and light panel keep their colours, so do the texts on them.
  classify: ['.cell-selected, .cell-highlighted', '.dim', '.panel-cell-selected', '.panel-button'],
  'sample-word-picker': ['.fill'],
  'sample-image-tag-edit': [],
};

test('no light system colour is written out on a page that follows the system', () => {
  const found = [];
  for (const page of app.pages.filter((p) => !FIXED_LIGHT.includes(pageName(p)))) {
    const css = strip(read(page + '.wxss')).replace(darkBlocks, '').replace(/var\([^()]*(?:\([^()]*\))?[^()]*\)/g, 'var()');
    for (const rule of css.matchAll(/([^{}@;]+)\{([^{}]*)\}/g)) {
      const selector = rule[1].trim().replace(/\s+/g, ' ');
      if ((ON_FIXED_COLOUR[pageName(page)] || []).includes(selector)) continue;
      for (const declaration of rule[2].split(';')) {
        if (/shadow/.test(declaration)) continue;
        if (SYSTEM_LITERAL.test(declaration)) found.push(`${pageName(page)} ${selector} { ${declaration.trim()} }`);
      }
    }
  }
  assert.deepEqual(found, []);
});

test('a fixed light page keeps its inherited text dark', () => {
  for (const page of app.pages.filter((p) => FIXED_LIGHT.includes(pageName(p)))) {
    assert.match(strip(read(page + '.wxss')), /(^|\})\s*(@import[^;]*;\s*)*page\s*\{[^}]*color:\s*#000000/, page);
  }
});

test('the tag lists of a fixed light page are forced light', () => {
  let lists = 0;
  for (const page of app.pages.filter((p) => FIXED_LIGHT.includes(pageName(p)))) {
    for (const tag of read(page + '.wxml').match(/<cyl-tag-list\s[^>]*>/g) || []) {
      lists += 1;
      assert.match(tag, /user-interface-style="light"/, page);
    }
  }
  assert.ok(lists >= 10);
});

test('both tab bars have a dark skin', () => {
  const root = require('../miniprogram/custom-tab-bar/configuration.js').configuration();
  const category = require('../miniprogram/pages/search-category/search-category-model.js').tabBarConfiguration();
  for (const configuration of [root, category]) {
    assert.equal(configuration.CYLTabBarControllerDarkThemeIdentifier, 'dark');
    const themes = configuration.CYLTabBarControllerThemes;
    assert.notDeepEqual(themes.dark, themes.light);
  }
});

test('the waves ask to stand still under reduced motion', () => {
  const css = strip(read('components/cyl-backdrop/cyl-backdrop.wxss'));
  assert.match(css, /@media\s*\(prefers-reduced-motion:\s*reduce\)\s*\{[^}]*animation:\s*none/);
});
