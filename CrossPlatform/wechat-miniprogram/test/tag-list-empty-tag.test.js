'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');
const tagModel = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/tag-model.js');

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
