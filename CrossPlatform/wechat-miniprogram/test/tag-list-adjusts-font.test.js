'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');

// `adjustsFontForContentSizeCategory` (CYLMenuStyle): unset or true scales the fonts by the user's font size setting
// (`options.fontScale`), false keeps the set sizes; the scale stays within the core's `maximumFontScale` (2).
const configuration = (style) => ({ style: { normal: { font: { size: 10 } }, headerFont: { size: 20 }, ...style }, sections: [{ title: 'S', items: ['A'] }] });

test('no font scale keeps every size', () => {
  const result = model.normalize(configuration({}));
  assert.equal(result.style.normal.font.size, 10);
  assert.equal(result.style.headerFont.size, 20);
});

test('a font scale scales the state fonts and the header font by default', () => {
  const result = model.normalize(configuration({}), { fontScale: 1.5 });
  assert.equal(result.style.normal.font.size, 15);
  assert.equal(result.style.selected.font.size, 21);
  assert.equal(result.style.headerFont.size, 30);
  assert.equal(result.style.fontSize, 15);
});

test('false keeps the set sizes at any font scale', () => {
  const result = model.normalize(configuration({ adjustsFontForContentSizeCategory: false }), { fontScale: 1.5 });
  assert.equal(result.style.normal.font.size, 10);
  assert.equal(result.style.headerFont.size, 20);
});

test('the scale is limited to twice the set size', () => {
  assert.equal(model.normalize(configuration({}), { fontScale: 4 }).style.normal.font.size, 20);
});

test('a section style that sets false keeps its own sizes while the list scales', () => {
  const result = model.normalize({
    style: { normal: { font: { size: 10 } } },
    sections: [{ title: 'S', style: { adjustsFontForContentSizeCategory: false }, items: ['A'] }, { title: 'T', items: ['B'] }],
  }, { fontScale: 2 });
  assert.equal(result.sections[0].style.normal.font.size, 10);
  assert.equal(result.sections[1].style.normal.font.size, 20);
});
