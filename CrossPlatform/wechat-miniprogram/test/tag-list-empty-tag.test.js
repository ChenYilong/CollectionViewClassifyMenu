'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');
const tagModel = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/tag-model.js');
const { mount } = require('./support/mount-tag-list.js');

// A tag with no title and nothing else to show is not displayed.

const items = [{ title: '' }, 'First', {}, { title: '', image: 'icon.png' }, ' ', { title: '', badgeValue: '' }, 'Last'];

test('empty items leave the section and the others keep their index and key', () => {
  const normalized = model.normalize({ sections: [{ items }] });
  const [section] = normalized.sections;
  assert.deepEqual(section.items.map((item) => item.item), [1, 3, 4, 5, 6]);
  assert.equal(model.itemAt(normalized, model.key(0, 6)).title, 'Last');
  assert.equal(model.itemAt(normalized, model.key(0, 0)), null);
  assert.deepEqual(model.sanitizeSelection([model.key(0, 6), model.key(0, 2)], normalized.sections), [model.key(0, 6)]);
});

test('a flat tag is empty only without a title and any content', () => {
  assert.equal(tagModel.isEmptyTag(tagModel.makeTag('')), true);
  assert.equal(tagModel.isEmptyTag(tagModel.makeTag(' ')), false);
  assert.equal(tagModel.isEmptyTag(tagModel.makeTag('', { image: 'icon.png' })), false);
});

test('a deletable blank tag is not displayed, in a section or as a flat tag', () => {
  const normalized = model.normalize({ sections: [{ items: [{ title: '', deletable: true }, { title: 'Kept', deletable: true }] }] });
  assert.deepEqual(normalized.sections[0].items.map((item) => item.item), [1]);
  assert.equal(tagModel.isEmptyTag(tagModel.makeTag('', { isDeletable: true })), true);
});

test('a tag that is not displayed, measured as zeros, takes no row when folding', () => {
  const rect = (left, top) => ({ left, top, right: left + 100 });
  const hidden = { left: 0, top: 0, right: 0 };
  const state = tagModel.foldVisibility({
    rects: [rect(10, 100), hidden, rect(10, 140), rect(10, 180)], containerRight: 300, limit: 2,
  });
  assert.deepEqual(state, { canFold: true, visible: [true, false, true, false] });
});

// A blank item marked deletable, with the fields that must not bring it back outside editing.
const blank = { title: '', deletable: true, subtitle: 'sub', style: { trailingAccessoryImage: 'a.png' } };
const sectionItems = (list) => list.data.sections[0].items;
const shownTitles = (list) => sectionItems(list).map((item) => item.title);
const sectionList = (items, properties) => mount({ configuration: { sections: [{ items }] }, ...properties });

test('editing shows a deletable blank section item with its delete indicator, and leaving editing hides it', () => {
  const list = sectionList([blank, 'Kept']);
  assert.deepEqual(shownTitles(list), ['Kept']);
  list.setEditing(true);
  assert.deepEqual(shownTitles(list), ['', 'Kept']);
  assert.ok(sectionItems(list)[0].deleteText);
  list.setEditing(false);
  assert.deepEqual(shownTitles(list), ['Kept']);
});

test('a section list that starts in editing shows the deletable blank item, and its delete removes it', () => {
  const list = sectionList([blank, 'Kept']);
  list.setEditing(true);
  list.rebuild();
  assert.deepEqual(shownTitles(list), ['', 'Kept']);
  list.onItemDelete({ currentTarget: { dataset: { key: sectionItems(list)[0].key } } });
  assert.deepEqual(list.events.find((event) => event.name === 'tagdelete').detail, { section: 0, item: 0, title: '' });
  assert.deepEqual(list.data.configuration.sections[0].items, ['Kept']);
});

test('editing shows no blank section item that is not deletable or not enabled', () => {
  const list = sectionList([{ title: '', subtitle: 'sub' }, { title: '', deletable: true, enabled: false }, 'Kept']);
  list.setEditing(true);
  assert.deepEqual(shownTitles(list), ['Kept']);
});

test('entering and leaving editing keeps the selection', (t) => {
  global.wx = { nextTick() {} };
  t.after(() => delete global.wx);
  const list = mount({ configuration: { selectionMode: 'multiple', sections: [{ items: [blank, 'Kept'] }] } });
  list.onItemTap({ currentTarget: { dataset: { key: sectionItems(list)[0].key } } });
  list.setEditing(true);
  list.setEditing(false);
  assert.equal(sectionItems(list)[0].selected, true);
});

// Taps: a multiple selection list, the blank item first.
const tapList = (t) => {
  global.wx = { nextTick() {} };
  t.after(() => delete global.wx);
  return mount({ configuration: { selectionMode: 'multiple', sections: [{ items: [blank, 'Kept'] }] } });
};
const tap = (list, key) => list.onItemTap({ currentTarget: { dataset: { key } } });
const names = (list) => list.events.map((event) => event.name).filter((name) => name === 'tagtap' || name === 'selectionchange');

test('a tap on a blank section item while editing reports it and selects nothing', (t) => {
  const list = tapList(t);
  list.setEditing(true);
  tap(list, sectionItems(list)[0].key);
  assert.deepEqual(list.selection, []);
  assert.equal(sectionItems(list)[0].selected, false);
  assert.deepEqual(names(list), ['tagtap']);
});

test('a tap on a titled section item while editing selects it', (t) => {
  const list = tapList(t);
  list.setEditing(true);
  const { key } = sectionItems(list)[1];
  tap(list, key);
  assert.deepEqual(list.selection, [key]);
  assert.deepEqual(names(list), ['tagtap', 'selectionchange']);
});

test('outside editing a blank section item takes no tap', (t) => {
  const list = tapList(t);
  tap(list, model.key(0, 0));
  assert.deepEqual(list.selection, []);
  assert.deepEqual(names(list), []);
});
