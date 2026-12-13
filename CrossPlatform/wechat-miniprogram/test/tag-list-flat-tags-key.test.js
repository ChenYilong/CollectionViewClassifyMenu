'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');

// `tags`: a flat list of tags (strings or CYLTagItemKey dictionaries) when there are no sections.

test('tags is kept as given, null when it is not an array', () => {
  assert.deepEqual(model.normalize({ tags: ['A', { title: 'B' }] }).tags, ['A', { title: 'B' }]);
  assert.equal(model.normalize({}).tags, null);
  assert.equal(model.normalize({ tags: 'A' }).tags, null);
});
