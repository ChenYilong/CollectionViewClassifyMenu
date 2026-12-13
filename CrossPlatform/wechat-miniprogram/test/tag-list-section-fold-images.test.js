'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');

// Section and fold control icons: the section's image and the fold control's image, color, font and rotation.

test('a section keeps its image', () => {
  const sections = model.normalize({ sections: [{ title: 'A', image: 'system:star', items: [] }, { title: 'B', items: [] }] }).sections;
  assert.equal(sections[0].image, 'system:star');
  assert.equal(sections[1].image, '');
});

test('the fold control keeps image, color and font and rotates by default', () => {
  const control = model.foldControlValue({ position: 'tail', image: 'system:plus', color: '#FF0000', font: { size: 13 } });
  assert.equal(control.image, 'system:plus');
  assert.ok(control.color);
  assert.equal(control.font.size, 13);
  assert.notEqual(control.rotatesImage, false);
  assert.equal(model.foldControlValue({ position: 'tail', rotatesImageWhenExpanded: false }).rotatesImage, false);
});
