'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');
const { mount } = require('./support/mount-tag-list.js');

// The list's title over flat tags (docs/tag-section-style.md, "Round 3"): the configuration's `title` was drawn only over
// sections; a list of flat tags (the `tags` property or the configuration's `tags`) reserved nothing and drew nothing. The
// native cores draw it (Android `CYLTagListView.title` with `replaceTags`). Flat tags draw no board, so the title keeps its
// own box (it is never a board's header).

const TITLE = 'Self-check: 7 of 7 passed';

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
