'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');

// `foldStyle` (CYLMenuFoldStyle) sets a fold control that `foldControl` then replaces (CYLTagListView.applyConfiguration).

test('headerButton and footerChevron set the fold control, in any case or as the raw value', () => {
  assert.deepEqual(model.normalize({ foldStyle: 'headerButton' }).foldControl.position, 'headerTrailing');
  assert.equal(model.normalize({ foldStyle: 'FOOTERCHEVRON' }).foldControl.position, 'footer');
  assert.equal(model.normalize({ foldStyle: 2 }).foldStyle, 'footerchevron');
});

test('truncate, none and unknown names set no fold control', () => {
  assert.equal(model.normalize({ foldStyle: 'truncate' }).foldControl.position, 'none');
  assert.equal(model.normalize({ foldStyle: 'none' }).foldStyle, 'none');
  assert.equal(model.normalize({ foldStyle: 'nonsense' }).foldControl.position, 'none');
});

test('an explicit foldControl replaces the one foldStyle sets', () => {
  const configuration = model.normalize({ foldStyle: 'headerButton', foldControl: { position: 'tail', content: 'icon' } });
  assert.equal(configuration.foldControl.position, 'tail');
});
