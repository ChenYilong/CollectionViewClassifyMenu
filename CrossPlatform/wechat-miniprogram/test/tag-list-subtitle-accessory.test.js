'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');
const tagModel = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/tag-model.js');
const { mount, PACKAGE } = require('./support/mount-tag-list.js');

// The subtitle under a tag's title and the trailing accessory image (CYLMenuStyle.showsSubtitle, trailingAccessoryImage).

const ACCESSORY = 'system:chevron.forward';
const BOTH = { showsSubtitle: true, trailingAccessoryImage: ACCESSORY };

const configuration = (style, item = {}) => ({
  style,
  sections: [{ title: 'S', items: [{ title: 'a', subtitle: 'about a', ...item }, 'b', { title: 'New', subtitle: 'x', type: 'create' }] }],
});
const items = (style, item) => mount({ configuration: configuration(style, item) }).data.sections[0].items;
const flatTag = (style, tag = {}, context = {}) => tagModel.renderTag(
  tagModel.makeTag('a', { subtitle: 'about a', ...tag }), 0, { listStyle: { ...tagModel.defaultStyle(), ...style }, ...context },
);

test('the defaults show neither, and leave the tag as it was', () => {
  const style = model.normalize({}).style;
  assert.equal(style.showsSubtitle, false);
  assert.equal(style.subtitleFont.size, 13);
  assert.equal(style.trailingAccessoryImage, null);
  const [first] = items({});
  assert.equal(first.subtitle, undefined);
  assert.equal(first.accessoryImage, undefined);
  assert.doesNotMatch(first.cellStyle, /min-height|position: relative/);
  const flat = flatTag({});
  assert.equal(flat.subtitle, undefined);
  assert.equal(flat.accessoryImage, undefined);
  assert.equal(flat.accessibilityLabel, 'a');
});

test('a section item shows its subtitle and the accessory; the "new tag" item shows neither', () => {
  const [first, second, create] = items(BOTH);
  assert.equal(first.subtitle, 'about a');
  assert.match(first.subtitleStyle, /font-size: 13px/);
  assert.match(first.cellStyle, /height: auto; min-height: \d+px/);
  assert.match(first.accessoryImage, /^data:image\/svg\+xml/);
  assert.match(first.accessoryStyle, /right: /);
  assert.equal(second.subtitle, undefined);
  assert.match(second.cellStyle, /min-height/);
  assert.equal(create.subtitle, undefined);
  assert.equal(create.accessoryImage, undefined);
});

test('the accessory is hidden beside the delete indicator, and an item style of null removes it', () => {
  assert.equal(items(BOTH, { deletable: true })[0].accessoryImage, undefined);
  assert.equal(items(BOTH, { style: { trailingAccessoryImage: null } })[0].accessoryImage, undefined);
});

test('right to left the accessory is on the left and a forward chevron is mirrored', () => {
  const [first] = items({ ...BOTH, direction: 'rtl' });
  assert.match(first.accessoryStyle, /left: /);
  assert.match(first.accessoryStyle, /scaleX\(-1\)/);
  assert.match(first.cellStyle, /padding-left: /);
});

test('a selected filled tag and a disabled tag draw the subtitle in the title color', () => {
  const style = { ...BOTH, subtitleTextColor: '#FF0000' };
  assert.match(items(style)[0].subtitleStyle, /color: #FF0000/);
  assert.doesNotMatch(items(style, { enabled: false })[0].subtitleStyle, /#FF0000/);
  const selected = flatTag(BOTH, {}, { selection: [0] });
  assert.match(selected.subtitleStyle, /color: #FFFFFF/);
});

test('maxItemHeight leaves out a subtitle that has no line of room', () => {
  const list = mount({ configuration: { ...configuration(BOTH), maxItemHeight: 30 } });
  assert.equal(list.data.sections[0].items[0].subtitle, undefined);
});

test('flat tags: the subtitle is read after the title, and the accessory is hidden while editing', () => {
  const tag = flatTag(BOTH);
  assert.equal(tag.subtitle, 'about a');
  assert.equal(tag.accessibilityLabel, 'a, about a');
  assert.match(tag.style, /padding-right: /);
  assert.match(tag.accessoryImage, /^data:image\/svg\+xml/);
  assert.equal(flatTag(BOTH, {}, { editing: true }).accessoryImage, undefined);
});

test('the style dictionary of flat tags takes the five keys', () => {
  const style = tagModel.styleFromConfiguration({
    showsSubtitle: true, subtitleFont: 11, subtitleTextColor: '#FF0000', trailingAccessoryImage: '/a.png', trailingAccessoryColor: '#00FF00',
  });
  assert.equal(style.showsSubtitle, true);
  assert.equal(style.subtitleFontSize, 11);
  assert.equal(style.subtitleTextColor, 'rgb(255, 0, 0)');
  assert.equal(style.trailingAccessoryImage, '/a.png');
  assert.equal(style.trailingAccessoryColor, 'rgb(0, 255, 0)');
});

test('cyl-tag-button draws the accessory and no subtitle', () => {
  const view = model.tagButtonView({ title: 'a', tagStyle: BOTH }, '');
  assert.match(view.accessoryImage, /^data:image\/svg\+xml/);
  assert.equal(view.subtitle, undefined);
});

test('the templates hide the accessory from screen readers', () => {
  for (const file of ['cyl-tag-list/cyl-tag-list.wxml', 'cyl-tag-button/cyl-tag-button.wxml']) {
    const wxml = fs.readFileSync(path.join(PACKAGE, file), 'utf8');
    const accessories = wxml.match(/<(image|text) wx:(if|elif)="\{\{(item|view)\.accessory[^>]*>/g);
    assert.ok(accessories.length >= 2);
    accessories.forEach((element) => assert.match(element, /aria-hidden="true"/));
  }
});
