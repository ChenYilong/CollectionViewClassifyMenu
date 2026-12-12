'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');

// The list's title over flat tags (docs/tag-section-style.md, "Round 3"): the configuration's `title` was drawn only over
// sections; a list of flat tags (the `tags` property or the configuration's `tags`) reserved nothing and drew nothing. The
// native cores draw it (Android `CYLTagListView.title` with `replaceTags`). Flat tags draw no board, so the title keeps its
// own box (it is never a board's header).

const PACKAGE = path.join(__dirname, '..', 'packages', 'cyl-tag-list-miniprogram', 'miniprogram_dist');
const TITLE = 'Self-check: 7 of 7 passed';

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

function mount(properties) {
  let definition;
  global.Component = (def) => { definition = def; };
  const file = path.join(PACKAGE, 'cyl-tag-list', 'cyl-tag-list.js');
  delete require.cache[require.resolve(file)];
  require(file);
  delete global.Component;
  const data = { ...(definition.data || {}) };
  for (const [key, spec] of Object.entries(definition.properties || {})) data[key] = spec.value;
  Object.assign(data, properties);
  const query = { in() { return query; }, select() { return query; }, selectAll() { return query; }, boundingClientRect() { return query; }, exec() {} };
  const instance = {
    data,
    setData(patch, callback) {
      for (const [key, value] of Object.entries(patch)) setPath(this.data, key, value);
      if (callback) callback();
    },
    triggerEvent() {},
    createSelectorQuery() { return query; },
    createIntersectionObserver() { return { relativeToViewport() { return this; }, observe() {}, disconnect() {} }; },
    ...definition.methods,
  };
  definition.lifetimes.created.call(instance);
  definition.lifetimes.attached.call(instance);
  return instance;
}

test('the configuration title is drawn over the configuration flat tags', () => {
  const list = mount({ configuration: { title: TITLE, tags: ['globals', 'syncCall'] } });
  assert.equal(list.data.flat, true);
  assert.ok(list.data.listTitle, 'the title has view data');
  assert.equal(list.data.listTitle.text, TITLE);
  const expected = model.listTitleView(model.normalize({ title: TITLE }, { pixelRatio: 2 }).listTitle);
  assert.equal(list.data.listTitle.textStyle, expected.textStyle);
  // No board below flat tags: the title box has no board-header margin.
  assert.doesNotMatch(list.data.listTitle.rootStyle, /margin-bottom/);
});

test('the title is drawn over the tags property too, and stays through a tap render', () => {
  const list = mount({ configuration: { title: TITLE }, tags: [{ title: 'a' }, { title: 'b' }] });
  assert.equal(list.data.flat, true);
  assert.equal(list.data.listTitle.text, TITLE);
  list._render(false);
  assert.equal(list.data.listTitle.text, TITLE);
});

test('flat tags without a title draw none', () => {
  const list = mount({ configuration: { tags: ['a'] } });
  assert.equal(list.data.flat, true);
  assert.equal(list.data.listTitle, null);
});

test('a changed or removed title follows the configuration', () => {
  const list = mount({ configuration: { title: TITLE, tags: ['a'] } });
  list.data.configuration = { title: 'Other', tags: ['a'] };
  list.rebuild();
  assert.equal(list.data.listTitle.text, 'Other');
  list.data.configuration = { tags: ['a'] };
  list.rebuild();
  assert.equal(list.data.listTitle, null);
});

test('the title of a list of sections is unchanged, and a list left empty drops a stale title', () => {
  const list = mount({ configuration: { title: TITLE, sections: [{ title: 'S', items: ['a'] }] } });
  assert.equal(list.data.flat, false);
  assert.equal(list.data.listTitle.text, TITLE);
  list.data.configuration = {};
  list.rebuild();
  assert.equal(list.data.listTitle, null);
  assert.equal(list.data.sections.length, 0);
});
