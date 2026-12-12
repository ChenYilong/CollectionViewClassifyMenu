'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');

// The list's own title above the sections: title, titlePosition, titleImage and titleStyle (CYLTagListView.titleView).

test('no title and no title image: no list title', () => {
  assert.equal(model.normalize({ sections: [] }).listTitle, null);
});

test('title, titleImage and titlePosition are kept; the position defaults to the leading top', () => {
  const title = model.normalize({ title: 'Filters', titleImage: 'system:star' }).listTitle;
  assert.equal(title.text, 'Filters');
  assert.equal(title.image, 'system:star');
  assert.equal(title.position, 'topLeading');
  assert.equal(model.normalize({ title: 'A', titlePosition: 'topCenter' }).listTitle.position, 'topCenter');
  assert.equal(model.normalize({ title: 'A', titlePosition: 'Center' }).listTitle.position, 'topCenter');
  assert.equal(model.normalize({ title: 'A', titlePosition: 'bogus' }).listTitle.position, 'topLeading');
});

test('titleStyle is merged over the bold headline default', () => {
  const plain = model.normalize({ title: 'A' }).listTitle.style;
  assert.equal(plain.normal.font.weight, 'bold');
  const styled = model.normalize({ title: 'A', titleStyle: { normal: { textColor: '#FF0000' } } }).listTitle.style;
  assert.notEqual(styled.normal.textColor, plain.normal.textColor);
});

test('the view centers a topCenter title and draws the text', () => {
  const view = model.listTitleView(model.normalize({ title: 'Hello', titlePosition: 'topCenter' }).listTitle);
  assert.equal(view.text, 'Hello');
  assert.match(view.rootStyle, /justify-content: center/);
});
