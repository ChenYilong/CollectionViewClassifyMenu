'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');

// The delete indicator of a deletable tag: deleteIndicatorTitle, Color and Font (CYLMenuStyle).

test('the default indicator is the multiplication sign in the tag text color', () => {
  const style = model.normalize({}).style;
  const view = model.deleteIndicatorView(style, 'normal');
  assert.equal(view.deleteText, '\u00D7');
  assert.match(view.deleteStyle, new RegExp('color: ' + style.normal.textColor.replace(/[()]/g, '\\$&')));
});

test('title, color and font keys change the indicator', () => {
  const style = model.normalize({ style: { deleteIndicatorTitle: 'x', deleteIndicatorColor: '#FF0000', deleteIndicatorFont: { size: 20, weight: 'bold' } } }).style;
  const view = model.deleteIndicatorView(style, 'normal');
  assert.equal(view.deleteText, 'x');
  assert.match(view.deleteStyle, /font-size: 20px/);
  assert.notEqual(style.deleteIndicatorColor, null);
});
