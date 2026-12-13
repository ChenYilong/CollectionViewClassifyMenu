'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');

// Item keys: type create, deletable, keepsImageSize, badge and the item's own style (CYLTagItemKey).

const section = (item, style) => model.normalize({ style, sections: [{ title: 'S', items: [item] }] }).sections[0].items[0];

test('type create is the new-tag item, any other value a tag', () => {
  assert.equal(section({ title: '+', type: 'create' }).type, 'create');
  assert.equal(section({ title: '+', type: 'CREATE' }).type, 'create');
  assert.equal(section({ title: 'A' }).type, 'tag');
  assert.equal(section({ title: 'A', type: 'other' }).type, 'tag');
});

test('deletable and keepsImageSize are false unless true', () => {
  assert.equal(section({ title: 'A' }).deletable, false);
  assert.equal(section({ title: 'A', deletable: true }).deletable, true);
  assert.equal(section({ title: 'A' }).keepsImageSize, false);
  assert.equal(section({ title: 'A', keepsImageSize: true }).keepsImageSize, true);
});

test('an item style is merged over the section style, null follows the section', () => {
  assert.equal(section({ title: 'A' }).style, null);
  const own = section({ title: 'A', style: { itemHeight: 52 } }, { itemHeight: 40 });
  assert.equal(own.style.itemHeight, 52);
});

test('badgeValue makes a badge, none makes none', () => {
  assert.equal(section({ title: 'A', badgeValue: '3' }).badge.showsBadge, true);
  assert.equal(section({ title: 'A' }).badge.showsBadge, false);
});
