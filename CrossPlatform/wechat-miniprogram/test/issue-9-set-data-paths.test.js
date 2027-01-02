// Issue #9 (many tags stutter): a tap sends only the changed paths through setData ("sections[0].items[1].selected"),
// not every section and tag again, in the classify menu, the multiple filter and cyl-tag-list; the view data ends as a
// whole send would leave it (node --test, with stand-ins for Page, Component, setData and the selector queries).
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { listPatch } = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/data-patch.js');
const state = require('../miniprogram/pages/classify/menu-linkage.js');

const PACKAGE = path.join(__dirname, '..', 'packages', 'cyl-tag-list-miniprogram', 'miniprogram_dist');

/** Sets `path` ("a.b[2].c") in `target`, as setData does. */
function setPath(target, keyPath, value) {
  const parts = keyPath.replace(/\[(\d+)\]/g, '.$1').split('.');
  let node = target;
  for (let i = 0; i < parts.length - 1; i += 1) {
    if (node[parts[i]] == null) node[parts[i]] = /^\d+$/.test(parts[i + 1]) ? [] : {};
    node = node[parts[i]];
  }
  node[parts[parts.length - 1]] = value;
}

/** A selector query whose `selectAll` rects come from `rects(selector)`; `exec(done)` answers in call order. */
function query(rects) {
  const calls = [];
  const api = {
    select(selector) { return { boundingClientRect() { calls.push(selector); return api; } }; },
    selectAll(selector) { return { boundingClientRect() { calls.push(selector); return api; } }; },
    exec(done) { if (done) done(calls.splice(0).map((selector) => rects(selector))); },
  };
  return api;
}

const json = (value) => JSON.parse(JSON.stringify(value));

test('listPatch sends changed paths, whole arrays when the length changes, whole objects when keys change', () => {
  const before = [{ index: 0, items: [{ key: 'a', selected: false }, { key: 'b', selected: true }] }];
  const after = [{ index: 0, items: [{ key: 'a', selected: true }, { key: 'b', selected: false }] }];
  assert.deepEqual(listPatch('sections', before, after),
    { 'sections[0].items[0].selected': true, 'sections[0].items[1].selected': false });
  assert.deepEqual(listPatch('sections', before, json(before)), {});
  assert.deepEqual(listPatch('sections', [], after), { sections: after });
  assert.deepEqual(listPatch('sections', undefined, after), { sections: after });
  const shorter = [{ index: 0, items: [{ key: 'a', selected: false }] }];
  assert.deepEqual(listPatch('sections', before, shorter), { 'sections[0].items': shorter[0].items });
  // A new key, or a field that became undefined (ignored by setData at a path): the whole object.
  const added = [{ index: 0, items: [{ key: 'a', selected: false, hidden: true }, before[0].items[1]] }];
  assert.deepEqual(listPatch('sections', before, added), { 'sections[0].items[0]': added[0].items[0] });
  const cleared = [{ index: 0, items: [{ key: 'a', selected: undefined }, before[0].items[1]] }];
  assert.deepEqual(listPatch('sections', before, cleared), { 'sections[0].items[0]': cleared[0].items[0] });
});

/** The classify page with stand-ins; every section's tags lay out two to a row, so each section folds. */
function loadClassify() {
  let definition;
  const noop = () => undefined;
  global.wx = new Proxy({
    getAppBaseInfo: () => ({ theme: 'light', language: 'zh_CN' }),
    getWindowInfo: () => ({ pixelRatio: 2, windowWidth: 375, windowHeight: 700, statusBarHeight: 20 }),
    getSystemInfoSync: () => ({ pixelRatio: 2, windowWidth: 375, windowHeight: 700, statusBarHeight: 20, language: 'zh_CN' }),
    getMenuButtonBoundingClientRect: () => ({ top: 24, bottom: 56, left: 280, right: 367, width: 87, height: 32 }),
    getStorageSync: () => '',
  }, { get: (target, key) => target[key] || noop });
  global.Page = (value) => { definition = value; };
  const file = require.resolve('../miniprogram/pages/classify/classify.js');
  delete require.cache[file];
  require(file);
  const patches = [];
  const page = { ...definition, data: json(definition.data) };
  page.setData = function setData(patch, done) {
    patches.push(patch);
    for (const [key, value] of Object.entries(patch)) setPath(this.data, key, value);
    if (done) done();
  };
  page.createSelectorQuery = () => query((selector) => {
    const section = Number(selector.replace('.cell-s', ''));
    return state.CLASSIFY[section].items.map((item, i) => ({ top: Math.floor(i / 2) * 40 }));
  });
  page.onLoad({});
  patches.length = 0;
  return { page, patches };
}

const tapEvent = (dataset) => ({ currentTarget: { dataset } });

test('classify menu: a tag tap and 更多 send only the changed paths, and the menu ends as a whole render', () => {
  const { page, patches } = loadClassify();
  assert.ok(page.data.sections.some((section) => section.canFold), 'the stand-in layout folds a section');

  page.onCellTap(tapEvent({ key: '0-1' }));
  const menu = (patch) => Object.keys(patch).filter((key) => key.startsWith('sections'));
  assert.deepEqual(patches.flatMap(menu), ['sections[0].items[1].selected']);
  assert.deepEqual(page.data.sections, json(page.menuSections(false)));

  patches.length = 0;
  page.onCellTap(tapEvent({ key: '1-0' }));
  assert.deepEqual(patches.flatMap(menu).sort(), ['sections[0].items[1].selected', 'sections[1].items[0].selected']);
  assert.deepEqual(page.data.sections, json(page.menuSections(false)));

  patches.length = 0;
  const folding = page.data.sections.findIndex((section) => section.canFold);
  page.onMoreTap(tapEvent({ section: folding }));
  const keys = patches.flatMap(Object.keys);
  assert.ok(keys.length > 0);
  assert.ok(!keys.includes('sections'), 'no whole sections array');
  assert.ok(keys.every((key) => key.startsWith(`sections[${folding}].`)), keys.join(', '));
  assert.ok(keys.includes(`sections[${folding}].expanded`));
  assert.deepEqual(page.data.sections, json(page.menuSections(false)));
});

test('multiple filter: a tap sends only the changed selected flags of panelSections', () => {
  const { page, patches } = loadClassify();
  page.showFilter();
  patches.length = 0;
  page.onPanelTap(tapEvent({ section: 0, item: 2 }));
  const keys = patches.flatMap(Object.keys);
  assert.ok(keys.length > 0);
  assert.ok(!keys.includes('panelSections'), 'no whole panelSections array');
  assert.ok(keys.every((key) => /^panelSections\[\d+\]\.items\[\d+\]\.selected$/.test(key)), keys.join(', '));
  assert.ok(keys.includes('panelSections[0].items[2].selected'));
  assert.deepEqual(page.data.panelSections, json(page.filterSections()));
});

/** cyl-tag-list with sections, with stand-ins for Component and its runtime. */
function mountList(properties) {
  let definition;
  global.Component = (def) => { definition = def; };
  global.wx = { getWindowInfo: () => ({ pixelRatio: 2 }), nextTick: (fn) => fn() };
  const file = path.join(PACKAGE, 'cyl-tag-list', 'cyl-tag-list.js');
  delete require.cache[require.resolve(file)];
  require(file);
  delete global.Component;
  const data = { ...(definition.data || {}) };
  for (const [key, spec] of Object.entries(definition.properties || {})) data[key] = spec.value;
  // The properties as the page binds them, before the list attaches.
  Object.assign(data, properties);
  const patches = [];
  const instance = {
    data,
    patches,
    setData(patch, callback) {
      patches.push(patch);
      const changed = Object.keys(patch);
      for (const [key, value] of Object.entries(patch)) setPath(this.data, key, value);
      for (const [names, observer] of Object.entries(definition.observers || {})) {
        const keys = names.split(',').map((name) => name.trim());
        if (keys.some((key) => changed.includes(key) && key in definition.properties)) {
          observer.apply(this, keys.map((key) => this.data[key]));
        }
      }
      if (callback) callback();
    },
    triggerEvent() {},
    selectComponent() { return null; },
    createSelectorQuery() { return query(() => []); },
    ...definition.methods,
  };
  definition.lifetimes.created.call(instance);
  definition.lifetimes.attached.call(instance);
  return instance;
}

/** The sections a whole render would send (render(true) without its measurement). */
function wholeSections(list) {
  let sections;
  const setData = list.setData;
  list.setData = (patch) => { sections = patch.sections; };
  list.render(true);
  list.setData = setData;
  return json(sections);
}

test('cyl-tag-list: a tag tap and setSelectedItems send only the changed paths of sections', () => {
  const titles = Array.from({ length: 40 }, (_, i) => `Tag ${i}`);
  const list = mountList({
    configuration: { selectionMode: 'single', sections: [{ title: 'A', items: titles }, { title: 'B', items: titles }] },
  });
  assert.equal(list.data.sections.length, 2);

  list.patches.length = 0;
  list.onItemTap(tapEvent({ key: '1-5' }));
  let keys = list.patches.flatMap(Object.keys).filter((key) => key.startsWith('sections'));
  assert.ok(keys.length > 0);
  assert.ok(!keys.includes('sections'), 'no whole sections array');
  assert.ok(keys.every((key) => key.startsWith('sections[1].items[5]')), keys.join(', '));
  assert.equal(list.data.sections[1].items[5].selected, true);
  assert.deepEqual(json(list.data.sections), wholeSections(list));

  list.patches.length = 0;
  list.setSelectedItems(['0-3']);
  keys = list.patches.flatMap(Object.keys).filter((key) => key.startsWith('sections'));
  assert.ok(!keys.includes('sections'), 'no whole sections array');
  assert.ok(keys.every((key) => key.startsWith('sections[1].items[5]') || key.startsWith('sections[0].items[3]')),
    keys.join(', '));
  assert.deepEqual(json(list.data.sections), wholeSections(list));
});

// Issue #9: a list of many tags in sections draws only the sections near the screen; the others are boxes of their height.
test('cyl-tag-list: 10,000 tags draw only the sections near the screen, and a section that comes near is drawn', () => {
  const { configuration } = require('../miniprogram/pages/many-tags/data.js');
  const observed = [];
  const list = mountList({ configuration: configuration(10000) });
  // Recreated with an observer stand-in: the first render ran before it existed.
  list.createIntersectionObserver = () => ({
    relativeToViewport() { return this; },
    observe(selector, callback) { observed.push(callback); },
    disconnect() {},
  });
  list.createSelectorQuery = () => query(() => list.data.sections
    .filter((section) => !section.placeholder)
    .map((section) => ({ height: 4000, dataset: { section: section.index } })));
  // WeChat serializes each setData when it is called (and refuses one over 1 MB): sizes are taken then.
  const sizes = [];
  const setData = list.setData;
  list.setData = function sized(patch, callback) {
    sizes.push(JSON.stringify(patch).length);
    setData.call(this, patch, callback);
  };
  list.rebuild();
  list.setData = setData;
  const sections = list.data.sections;
  assert.equal(sections.length, 10);
  // The drawn section of 1,000 compact tags goes in one part, well under WeChat's 1 MB (each setData costs in
  // proportion to the tags already drawn, so fewer parts are faster).
  assert.ok(sizes.length === 1 && Math.max(...sizes) < 512 * 1024, `setData sizes ${sizes.join(', ')}`);
  assert.equal(list.drawnTagCount(), 1000, 'only the first section is drawn');
  assert.ok(sections.slice(1).every((section) => section.placeholder && section.items.length === 0));
  assert.equal(observed.length, 1);
  // The measured section gives the boxes their height: 4,000 px per 1,000 tags.
  assert.equal(list._sectionHeight(list.model.sections[5]), 4000);
  // Section 1 comes within a screen: it is drawn; section 0 leaves: a box of its measured height again.
  const timers = [];
  const setTimeoutBefore = global.setTimeout;
  global.setTimeout = (fn) => { timers.push(fn); return timers.length; };
  try {
    observed[0]({ intersectionRatio: 0.2, dataset: { section: 1 } });
    observed[0]({ intersectionRatio: 0, dataset: { section: 0 } });
  } finally {
    global.setTimeout = setTimeoutBefore;
  }
  timers.forEach((fn) => fn());
  assert.equal(list.data.sections[0].placeholder, true);
  assert.equal(list.data.sections[0].placeholderStyle, 'height: 4000px;');
  assert.equal(list.data.sections[1].placeholder, false);
  assert.equal(list.drawnTagCount(), 1000);
  // A tap on a drawn tag still sends only its paths.
  list.patches.length = 0;
  list.onItemTap({ currentTarget: { dataset: { key: list.data.sections[1].items[3].key } } });
  assert.ok(list.patches.every((patch) => Object.keys(patch).every((key) => !key.startsWith('sections') || key.startsWith('sections[1]'))));
});

test('cyl-tag-list: a section of a windowed list that is drawn later is measured and folds (PR #74 review, item 9)', () => {
  const { configuration } = require('../miniprogram/pages/many-tags/data.js');
  const observed = [];
  const list = mountList({ configuration: { ...configuration(10000), defaultVisibleRows: 2 } });
  list.createIntersectionObserver = () => ({
    relativeToViewport() { return this; },
    observe(selector, callback) { observed.push(callback); },
    disconnect() {},
  });
  // Four tags to a row, 40 px a row, for the tags that are drawn; a box has no tags to measure.
  list.createSelectorQuery = () => query((selector) => {
    if (selector === '.cyl-section-content') {
      return list.data.sections.filter((section) => !section.placeholder)
        .map((section) => ({ height: 4000, dataset: { section: section.index } }));
    }
    const match = /^\.cyl-item-s(\d+)$/.exec(selector);
    if (!match) return [];
    const section = list.data.sections[Number(match[1])];
    return section.items.map((item, i) => ({ top: Math.floor(i / 4) * 40 }));
  });
  const events = [];
  list.triggerEvent = (name, detail) => { events.push({ name, detail }); };
  list.rebuild();
  assert.equal(list.data.sections[0].canFold, true, 'the first section, drawn at once, folds');
  assert.equal(list.data.sections[1].placeholder, true);
  const timers = [];
  const setTimeoutBefore = global.setTimeout;
  global.setTimeout = (fn) => { timers.push(fn); return timers.length; };
  try {
    observed[0]({ intersectionRatio: 0.2, dataset: { section: 1 } });
  } finally {
    global.setTimeout = setTimeoutBefore;
  }
  events.length = 0;
  timers.forEach((fn) => fn());
  const second = list.data.sections[1];
  assert.equal(second.placeholder, false);
  assert.equal(second.canFold, true, 'the section drawn later has a fold control');
  assert.ok(second.items.some((item) => item.hidden), 'and shows only its first rows');
  const report = events.filter((event) => event.name === 'foldchange').pop();
  assert.equal(report.detail.sections[1].canFold, true, 'foldchange reports it');
  assert.equal(report.detail.sections[5].canFold, false, 'a section that was never drawn is not known to fold yet');
});

test('cyl-tag-list: a section drawn while the first measurement is unanswered still folds (PR #74 review)', () => {
  const { configuration } = require('../miniprogram/pages/many-tags/data.js');
  const observed = [];
  const list = mountList({ configuration: { ...configuration(10000), defaultVisibleRows: 2 } });
  list.createIntersectionObserver = () => ({
    relativeToViewport() { return this; },
    observe(selector, callback) { observed.push(callback); },
    disconnect() {},
  });
  const rects = (selector) => {
    if (selector === '.cyl-section-content') {
      return list.data.sections.filter((section) => !section.placeholder)
        .map((section) => ({ height: 4000, dataset: { section: section.index } }));
    }
    const match = /^\.cyl-item-s(\d+)$/.exec(selector);
    if (!match) return [];
    const section = list.data.sections[Number(match[1])];
    return section.items.map((item, i) => ({ top: Math.floor(i / 4) * 40 }));
  };
  // The first measurement (the query that also asks for the titles) is answered late, with what was drawn when it was
  // sent, as WeChat does; every other query answers at once.
  let late = null;
  list.createSelectorQuery = () => {
    const calls = [];
    const api = {
      select(selector) { return { boundingClientRect() { calls.push(selector); return api; } }; },
      selectAll(selector) { return { boundingClientRect() { calls.push(selector); return api; } }; },
      exec(done) {
        const results = calls.splice(0).map((selector) => (selector === '.cyl-title' ? [] : rects(selector)));
        if (!late && calls.length === 0 && results.length > 2) {
          late = () => done(results);
          return;
        }
        if (done) done(results);
      },
    };
    return api;
  };
  list.triggerEvent = () => {};
  list.rebuild();
  assert.ok(late, 'the first measurement is waiting for its answer');
  assert.equal(list.data.sections[1].placeholder, true);
  // The second section comes near the screen and is drawn before the answer.
  const timers = [];
  const setTimeoutBefore = global.setTimeout;
  global.setTimeout = (fn) => { timers.push(fn); return timers.length; };
  try {
    observed[0]({ intersectionRatio: 0.2, dataset: { section: 1 } });
  } finally {
    global.setTimeout = setTimeoutBefore;
  }
  timers.forEach((fn) => fn());
  assert.equal(list.data.sections[1].placeholder, false, 'the second section is drawn');
  // The late answer has no tags for it: it must not count as measured.
  late();
  const second = list.data.sections[1];
  assert.equal(list.data.sections[0].canFold, true, 'the first section folds');
  assert.equal(second.canFold, true, 'the section drawn before the answer is measured afterwards and folds');
  assert.ok(second.items.some((item) => item.hidden), 'and shows only its first rows');
});

test('cyl-tag-list: a list of a few hundred tags draws every section, as before', () => {
  const { configuration } = require('../miniprogram/pages/many-tags/data.js');
  const list = mountList({ configuration: configuration(1500) });
  assert.equal(list.drawnTagCount(), 1500);
  assert.ok(list.data.sections.every((section) => section.placeholder === false));
  // Full tags (about 1.1 KB each) still go in parts under WeChat's 1 MB.
  const sizes = [];
  const setData = list.setData;
  list.setData = function sized(patch, callback) {
    sizes.push(JSON.stringify(patch).length);
    setData.call(this, patch, callback);
  };
  list.rebuild();
  list.setData = setData;
  assert.ok(sizes.length > 1 && Math.max(...sizes) < 512 * 1024, `setData sizes ${sizes.join(', ')}`);
  assert.equal(list.drawnTagCount(), 1500);
});

// Issue #9: in DevTools each setData cost grew with the component's data (76 ms for a 1 KB patch with 1,000 drawn tags
// of 1.1 KB each), so a windowed list sends compact tags: no icon fields on a tag without an icon, no empty optional
// fields, and the cell style as an index into `cellStyles`. A smaller list sends the full tag, as before.
test('cyl-tag-list: a windowed list sends compact tags whose cell style is an index into cellStyles', () => {
  const { configuration, animationsConfiguration } = require('../miniprogram/pages/many-tags/data.js');
  const list = mountList({ configuration: configuration(10000) });
  const tags = list.data.sections[0].items;
  assert.equal(tags.length, 1000);
  const plain = tags[1];
  assert.equal(plain.cellStyle, undefined);
  assert.equal(typeof list.data.cellStyles[plain.cs], 'string');
  assert.match(list.data.cellStyles[plain.cs], /border-radius/);
  assert.equal(plain.animationUrl, undefined, 'a tag without an icon sends no icon fields');
  assert.equal(plain.iconKind, 'none');
  assert.ok(list.data.cellStyles.length < 10, `few distinct cell styles: ${list.data.cellStyles.length}`);
  const average = JSON.stringify(tags).length / tags.length;
  assert.ok(average < 500, `about a third of the full tag (1.1 KB): ${Math.round(average)} bytes`);
  // The same tag in a list of 1,500 tags (no window) is the full view, with its cell style.
  const small = mountList({ configuration: configuration(1500) });
  const full = small.data.sections[0].items[1];
  assert.equal(full.cs, undefined);
  assert.equal(full.cellStyle, list.data.cellStyles[plain.cs], 'the same cell style');
  // A tag with an animated icon keeps its icon fields in a windowed list.
  const demo = require('../miniprogram/pages/animations/demo.js');
  const animated = mountList({ configuration: animationsConfiguration(demo.configuration().sections, 200) });
  const drawn = animated.data.sections.flatMap((section) => section.items || []);
  const withIcon = drawn.find((item) => item.iconKind !== 'none');
  assert.ok(withIcon, 'the animations screen draws tags with icons');
  // An animated tag counts as WINDOW_ANIMATED_TAG_COST plain ones in the first window: about 30 players, not 300.
  assert.ok(drawn.length <= 45, `first window of the animations screen: ${drawn.length} tags`);
  assert.ok('iconStyle' in withIcon && 'iconSize' in withIcon && withIcon.cellStyle === undefined);
});

// PR #74 review: the later parts of a chunked send go out from each setData callback. A list that renders again before
// the chain ends (a new configuration, a tap) must not get the old chain's parts written into its new data, and a
// detached list sends nothing more.
test('cyl-tag-list: a chunked send stops when a newer one starts or the list is detached', () => {
  const list = mountList({ configuration: require('../miniprogram/pages/many-tags/data.js').configuration(200) });
  const sent = [];
  const callbacks = [];
  list.setData = (patch, callback) => { sent.push(Object.keys(patch)); callbacks.push(callback); };
  const item = { key: 'x', title: 'a title long enough to make the list larger than one part'.repeat(40) };
  const long = Array.from({ length: 400 }, (_, index) => ({ ...item, key: `x${index}` }));
  let oldDone = 0;
  list._setDataInChunks({ sections: [{ index: 0, items: long }] }, () => { oldDone += 1; });
  assert.equal(sent.length, 1, 'the first part went out, the rest wait for its callback');
  // The list renders again before the callback: a new, short send.
  let newDone = 0;
  list._setDataInChunks({ sections: [{ index: 0, items: long.slice(0, 2) }] }, () => { newDone += 1; });
  assert.equal(sent.length, 2);
  callbacks[0]();
  assert.equal(sent.length, 2, 'the old chain sends no later part');
  assert.equal(oldDone, 0, 'and does not report done');
  callbacks[1]();
  assert.equal(newDone, 1, 'the new send finishes');
  // A whole render's end work (the first measurement) is kept: it runs once, at the end of the last send that overtook
  // it, however many did, and in place of their own end work.
  let wholeDone = 0;
  let laterDone = 0;
  const from = callbacks.length;
  list._setDataInChunks({ sections: [{ index: 0, items: long }] }, () => { wholeDone += 1; }, true);
  list._setDataInChunks({ sections: [{ index: 0, items: long.slice(0, 2) }] }, () => { laterDone += 1; });
  list._setDataInChunks({ sections: [{ index: 0, items: long.slice(0, 3) }] }, () => { laterDone += 1; });
  callbacks.slice(from).forEach((callback) => callback());
  assert.equal(wholeDone, 1, 'the whole render’s end work runs once');
  assert.equal(laterDone, 0);
  list._setDataInChunks({ sections: [{ index: 0, items: long.slice(0, 2) }] }, () => { laterDone += 1; });
  callbacks[callbacks.length - 1]();
  assert.equal(laterDone, 1, 'nothing is carried after it ran');
  // A detached list: the chain stops at the next callback.
  list._setDataInChunks({ sections: [{ index: 0, items: long }] }, () => { oldDone += 1; });
  const before = sent.length;
  list._detached = true;
  callbacks[callbacks.length - 1]();
  assert.equal(sent.length, before);
  assert.equal(oldDone, 0);
});

// PR #74 review (second round): the first render measures the rows at its end. A render that starts before that end
// (a tap, a fold from code) ended the first chain; the measurement must still run, or no section ever folds.
test('cyl-tag-list: a render that overtakes the first one does not lose the first measurement', () => {
  const titles = Array.from({ length: 40 }, (_, i) => `Tag ${i}`);
  const list = mountList({ configuration: { defaultVisibleRows: 2, sections: [{ title: 'A', items: titles }] } });
  list.createSelectorQuery = () => query((selector) => (selector === '.cyl-item-s0'
    ? titles.map((title, i) => ({ top: Math.floor(i / 4) * 40 })) : []));
  // setData answers later, as in WeChat: the callbacks are held.
  const setData = list.setData;
  const held = [];
  list.setData = function later(patch, callback) { setData.call(this, patch); held.push(callback); };
  list.rebuild();
  list.render(false);
  list.setData = setData;
  held.forEach((callback) => callback && callback());
  assert.ok(list.rows, 'the rows were measured');
  assert.equal(list.data.sections[0].canFold, true);
});

// PR #74 review (third round): a windowed render sends one key per section. The first part's bytes are shared among the
// item lists of ALL the keys; worked out per key, three sections of about 350 KB went out in one part over WeChat's 1 MB.
test('cyl-tag-list: the keys of one patch share the first part, so no part passes the limit', () => {
  const list = mountList({ configuration: require('../miniprogram/pages/many-tags/data.js').configuration(200) });
  const sent = [];
  list.setData = (patch, callback) => { sent.push(JSON.stringify(patch).length); if (callback) callback(); };
  const title = 'a title long enough to make a section of a few hundred tags heavy'.repeat(5);
  const section = (name) => Array.from({ length: 1000 }, (_, index) => ({ key: `${name}${index}`, title }));
  let done = 0;
  list._setDataInChunks({
    'sections[3].items': section('a'), 'sections[4].items': section('b'), 'sections[5].items': section('c'),
  }, () => { done += 1; });
  assert.equal(done, 1);
  assert.ok(sent.length > 1, 'the tags go out in several parts');
  assert.ok(Math.max(...sent) < 512 * 1024, `the largest part is ${Math.max(...sent)} bytes`);
});

// PR #74, WeChat DevTools run of 2026-12-11: with 10,000 tags and `defaultVisibleRows`, a section was drawn in full
// (1,000 tags) to find its rows, so the page showed the whole section for seconds before it folded, and a folded
// section kept sending every hidden tag. A long section now draws its first tags only until it is expanded.
function foldingList(rowOf) {
  const { configuration } = require('../miniprogram/pages/many-tags/data.js');
  const list = mountList({ configuration: { ...configuration(10000), defaultVisibleRows: 2 } });
  list.createIntersectionObserver = () => ({ relativeToViewport() { return this; }, observe() {}, disconnect() {} });
  list.createSelectorQuery = () => query((selector) => {
    if (selector === '.cyl-section-content') {
      return list.data.sections.filter((section) => !section.placeholder)
        .map((section) => ({ height: 200, dataset: { section: section.index } }));
    }
    const match = /^\.cyl-item-s(\d+)$/.exec(selector);
    if (!match) return [];
    return list.data.sections[Number(match[1])].items.map((item, i) => ({ top: rowOf(i) * 40 }));
  });
  list.triggerEvent = () => {};
  return list;
}

test('cyl-tag-list: a long section of a windowed list that folds draws its first tags only, all of them when expanded', () => {
  const list = foldingList((i) => Math.floor(i / 4));
  const sent = [];
  const setData = list.setData;
  list.setData = function counted(patch, callback) {
    for (const [key, value] of Object.entries(patch)) {
      if (key === 'sections') value.forEach((section) => sent.push(section.items.length));
      else if (/^sections\[\d+\]\.items$/.test(key)) sent.push(value.length);
      else if (/^sections\[\d+\]$/.test(key) && value.items) sent.push(value.items.length);
    }
    return setData.call(this, patch, callback);
  };
  list.rebuild();
  const first = list.data.sections[0];
  assert.equal(first.placeholder, false);
  assert.equal(first.canFold, true);
  assert.equal(first.items.length, 40, 'the first tags only');
  assert.equal(first.items.filter((item) => !item.hidden).length, 8, 'two rows of four show');
  assert.ok(Math.max(...sent) <= 40, `no setData carried a whole section: the largest had ${Math.max(...sent)} tags`);
  // Expanded: every tag, none hidden. Folded again: the first tags only.
  list.setExpanded(0, true);
  assert.equal(list.data.sections[0].items.length, 1000);
  assert.equal(list.data.sections[0].items.some((item) => item.hidden), false);
  list.setExpanded(0, false);
  assert.equal(list.data.sections[0].items.length, 40);
  assert.equal(list.data.sections[0].items.filter((item) => !item.hidden).length, 8);
});

test('cyl-tag-list: a section whose first tags all fit in the visible rows is drawn in full and measured again', () => {
  // Thirty tags to a row: the first 40 make two rows, which is not more than `defaultVisibleRows`.
  const list = foldingList((i) => Math.floor(i / 30));
  list.rebuild();
  const first = list.data.sections[0];
  assert.equal(first.items.length, 1000, 'drawn in full');
  assert.equal(first.canFold, true, 'and folded by the rows of all its tags');
  assert.equal(first.items.filter((item) => !item.hidden).length, 60, 'two rows of thirty show');
});

/** A stand-in for a cyl-animated-item: `pauseAnimation()` is true only for a playing icon, as the component's. */
function fakeIcon(playing) {
  const icon = {
    playing,
    paused: false,
    resumed: 0,
    pauseAnimation() {
      if (!icon.playing || icon.paused) return false;
      icon.paused = true;
      return true;
    },
    resumeAnimation() {
      if (!icon.paused) return false;
      icon.paused = false;
      icon.resumed += 1;
      return true;
    },
  };
  return icon;
}

test('cyl-tag-list: onScroll pauses the playing animated icons and the end of the scroll resumes those it paused', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const list = mountList({ sections: [{ title: 'A', tags: ['a', 'b', 'c'] }] });
  const playing = fakeIcon(true);
  const resting = fakeIcon(false);
  const pausedByApp = fakeIcon(true);
  pausedByApp.paused = true;
  let icons = [playing, resting, pausedByApp];
  list.selectAllComponents = (selector) => (selector === '.cyl-animated-icon' ? icons : []);

  list.onScroll();
  assert.equal(list.isScrolling(), true);
  assert.equal(playing.paused, true, 'a playing icon pauses');
  assert.equal(resting.paused, false);

  // More scroll events keep the scroll alive; an icon drawn during it pauses when its tags were sent.
  t.mock.timers.tick(100);
  list.onScroll();
  t.mock.timers.tick(100);
  assert.equal(list.isScrolling(), true, 'the quiet period starts again with every scroll event');
  const drawnLater = fakeIcon(true);
  icons = [...icons, drawnLater];
  list._setDataInChunks({ callout: null });
  assert.equal(drawnLater.paused, true, 'an icon drawn during the scroll pauses');

  t.mock.timers.tick(150);
  assert.equal(list.isScrolling(), false);
  assert.equal(playing.paused, false);
  assert.equal(playing.resumed, 1);
  assert.equal(drawnLater.resumed, 1);
  assert.equal(resting.resumed, 0);
  assert.equal(pausedByApp.paused, true, 'an icon the list did not pause stays paused');
});

test('cyl-tag-list: with pausesAnimationsWhileScrolling off a scroll leaves the icons playing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const list = mountList({ sections: [{ title: 'A', tags: ['a'] }], pausesAnimationsWhileScrolling: false });
  const playing = fakeIcon(true);
  list.selectAllComponents = () => [playing];
  list.onScroll();
  assert.equal(list.isScrolling(), false);
  assert.equal(playing.paused, false);
});

test('cyl-tag-list: tags drawn during a scroll get their animation after it, a few per update; an icon that has one keeps it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const animated = (count, from) => Array.from({ length: count }, (_, i) => ({ title: `Tag ${from + i}`, animation: `/gif/${from + i}.gif` }));
  const configuration = (count) => ({ sections: [{ title: 'A', items: animated(count, 0) }] });
  const urls = (list) => list.data.sections[0].items.map((item) => item.animationUrl);
  const list = mountList({ configuration: configuration(2) });
  assert.deepEqual(urls(list), ['/gif/0.gif', '/gif/1.gif'], 'no scroll: every tag has its animation at once');

  // 30 more tags arrive while the list scrolls.
  list.onScroll();
  list.setData({ configuration: configuration(32) });
  list.rebuild();
  assert.deepEqual(urls(list).slice(0, 2), ['/gif/0.gif', '/gif/1.gif'], 'the two that play keep their animation');
  assert.ok(urls(list).slice(2).every((url) => url === ''), 'the new ones show their still');
  const { CYL_ANIMATED_ITEM_PLACEHOLDER } = require('../packages/cyl-tag-list-miniprogram/miniprogram_dist/cyl-animated-item/cyl_animated_item_model.js');
  assert.ok(list.data.sections[0].items.slice(2).every((item) => item.iconSrc === CYL_ANIMATED_ITEM_PLACEHOLDER), 'the loading image, not an empty slot');
  assert.equal(list.data.sections[0].items[2].iconKind, 'animation', 'the icon slot is kept');
  assert.equal(list.deferredAnimationCount(), 30);

  // The scroll ends: two per update.
  t.mock.timers.tick(150);
  assert.equal(list.isScrolling(), false);
  assert.equal(list.deferredAnimationCount(), 30, 'nothing in the turn the scroll ends');
  list.patches.length = 0;
  t.mock.timers.tick(60);
  assert.equal(list.deferredAnimationCount(), 28);
  assert.equal(urls(list).filter((url) => url !== '').length, 4);
  const keys = list.patches.flatMap(Object.keys);
  assert.ok(!keys.includes('sections') && !keys.includes('sections[0].items'), `only the changed tags are sent: ${keys.slice(0, 4).join(', ')}`);
  t.mock.timers.tick(60);
  assert.equal(list.deferredAnimationCount(), 26);

  // A new scroll stops the hand-out; it goes on after it.
  list.onScroll();
  t.mock.timers.tick(100);
  assert.equal(list.deferredAnimationCount(), 26);
  t.mock.timers.tick(50);
  for (let step = 0; step < 13; step += 1) t.mock.timers.tick(60);
  assert.equal(list.deferredAnimationCount(), 0);
  assert.ok(urls(list).every((url, i) => url === `/gif/${i}.gif`));
  assert.ok(list.data.sections[0].items.every((item) => item.iconSrc === ''), 'the loading image goes with the deferral');
});

/** A stand-in for a cyl-animated-item with a Lottie engine: `frame` is what it shows of 101 frames. */
function heldIcon(url) {
  const icon = {
    data: { animationUrl: url, selected: false, loop: true },
    cylIsPlaying: true,
    frame: 0,
    stopped: null,
    played: null,
    cylStopAtProgress(progress) {
      icon.stopped = progress;
      icon.cylIsPlaying = false;
    },
    pauseAnimation: () => false,
    selectComponent: () => ({
      cylLottieAnimation: () => ({ currentFrame: icon.frame, totalFrames: 101 }),
      cylGoToAndPlay: (frame) => { icon.played = frame; },
    }),
  };
  return icon;
}

test('cyl-tag-list: an icon made again shows the frame saved when the scroll paused it, and plays on from it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const list = mountList({ configuration: { sections: [{ title: 'A', items: [{ title: 'Tag', animation: '/lottie/a.json' }] }] } });
  const [key] = [...list._animatedKeys];
  const url = list.data.sections[0].items[0].animationUrl;
  const first = heldIcon(url);
  first.frame = 40;
  let shown = first;
  list.selectComponent = (selector) => (selector === `#anim-${key}` ? shown : null);
  list.selectAllComponents = () => [];

  list.onScroll();
  assert.equal(list._heldFrames.get(key).progress, 0.4, 'saved at the pause');
  // The component is made again during the scroll (its section left the window and came back).
  shown = heldIcon(url);
  list.onIconReady({ currentTarget: { dataset: { key } } });
  t.mock.timers.tick(1);
  assert.equal(shown.stopped, 0.4, 'it shows the saved frame');
  assert.equal(shown.played, null, 'and holds it while the list scrolls');
  t.mock.timers.tick(200);
  assert.equal(shown.played, 40, 'then plays on from it');

  list.playAll();
  assert.equal(list._heldFrames.size, 0, 'Play all starts from the first frame');
});

test('cyl-tag-list: a tag with a saved frame waits for the budget, without the loading image', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const list = mountList({ configuration: { sections: [{ title: 'A', items: [{ title: 'Tag', animation: '/lottie/a.json' }] }] } });
  const [key] = [...list._animatedKeys];
  list._heldFrames = new Map([[key, { url: list.data.sections[0].items[0].animationUrl, progress: 0.4, playing: false }]]);
  list.selectAllComponents = () => [];
  list._animatedKeys = new Set();
  list.selectComponent = () => null;
  list._scrolling = true;
  list.render(false);
  const [item] = list.data.sections[0].items;
  assert.equal(item.animationUrl, '', 'no player is made during the scroll');
  assert.equal(list.deferredAnimationCount(), 1);
  assert.ok(item.iconSrc.startsWith('data:image/png'), 'over nothing, not over the loading image');
});

test('cyl-tag-list: a selected tag drops its saved frame', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const list = mountList({ configuration: { sections: [{ title: 'A', items: [{ title: 'Tag', animation: '/lottie/a.json' }] }] } });
  const [key] = [...list._animatedKeys];
  list._heldFrames = new Map([[key, { url: list.data.sections[0].items[0].animationUrl, progress: 0.4, playing: false }]]);
  list.selectAllComponents = () => [];
  list.selectComponent = () => null;
  list.selection = [key];
  list.render(false);
  assert.equal(list._heldFrames.has(key), false);
});

test('cyl-tag-list: a tag selected and deselected with no component does not get its saved frame back', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const list = mountList({ configuration: { sections: [{ title: 'A', items: [{ title: 'Tag', animation: '/lottie/a.json' }] }] } });
  const [key] = [...list._animatedKeys];
  list._heldFrames = new Map([[key, { url: '/lottie/a.json', progress: 0.4, playing: false }]]);
  list.liveSections = new Set(); // its section is off the screen: only a box
  list.setSelectedItems([key]);
  list.setSelectedItems([]);
  assert.equal(list._heldFrames.has(key), false);
});
