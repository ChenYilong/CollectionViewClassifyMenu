'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');

// `CYLMenuStyleKey.animationContentMode`: parsed as iOS does, unset by default.

const mode = (value) => model.mergeStyle(value === undefined ? {} : { animationContentMode: value }).animationContentMode;

test('the three names are read in any case', () => {
  assert.equal(mode('aspectFit'), 'aspectFit');
  assert.equal(mode('ASPECTFILL'), 'aspectFill');
  assert.equal(mode('scaletofill'), 'scaleToFill');
});

test('unset and unknown values keep the base style', () => {
  assert.equal(mode(undefined), '');
  assert.equal(mode('center'), '');
  assert.equal(mode(2), '');
  const base = model.mergeStyle({ animationContentMode: 'aspectFill' });
  assert.equal(model.mergeStyle({ animationContentMode: 'center' }, base).animationContentMode, 'aspectFill');
});
