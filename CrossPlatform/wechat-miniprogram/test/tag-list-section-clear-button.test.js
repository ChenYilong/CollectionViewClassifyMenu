'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');

// A section's clear button in a list built from sections (docs/tag-section-style.md, "Round 3"). The flat tags have
// `shows-clear-button` and `clearbuttontap` {section: 0}; a section gets the same from its configuration: the section key
// `showsClearButton`, the style keys `clearButtonImage` / `clearButtonColor`, the event `clearbuttontap`
// {section, sectionTitle}. The native cores: `menuShowsClearButton(forSection:)`, `menu(_:didTapClearButtonInSection:)`
// and `clearButtonHandler` (Android `CYLTagListView.HeaderView`: a square as tall as a title line at the trailing edge,
// HEADER_ITEM_SPACING from the view before it, in a 44 dp touch area).

const PACKAGE = path.join(__dirname, '..', 'packages', 'cyl-tag-list-miniprogram', 'miniprogram_dist');
const HEADER_FONT_SIZE = 17;
const HEADER_ITEM_SPACING = 8;
const TAP_SIZE = 44;
const RED = '#FF0000';
const OWN_IMAGE = '/images/broom.png';
const RECENT = { title: 'Recent', showsClearButton: true, items: ['a.example', 'b.example'] };
const POPULAR = { title: 'Popular', items: ['c.example'] };
/** The core's localized "Clear" (CYLMenuClearSection) in the language the tests run in. */
const CLEAR = require(path.join(PACKAGE, 'locale.js')).tc('CYLMenuClearSection');

function normalized(configuration) {
  return model.normalize(configuration, { pixelRatio: 2 });
}

/** Sets `path` ("a.b[2].c") in `target`, as setData does. */
function setPath(target, keyPath, value) {
  const parts = keyPath.replace(/\[(\d+)\]/g, '.$1').split('.');
  let node = target;
  for (let i = 0; i < parts.length - 1; i += 1) {
    if (node[parts[i]] == null) node[parts[i]] = /^\d+$/.test(parts[i + 1]) ? [] : {};
    node = node[parts[i]];
  }
  node[parts[parts.length - 1]] = value;
}

/** The component with stand-ins for Component, setData and the selector query (nothing is measured: no section folds). */
function mount(properties) {
  let definition;
  global.Component = (def) => { definition = def; };
  const file = path.join(PACKAGE, 'cyl-tag-list', 'cyl-tag-list.js');
  delete require.cache[require.resolve(file)];
  require(file);
  delete global.Component;
  const data = { ...(definition.data || {}) };
  for (const [key, spec] of Object.entries(definition.properties || {})) data[key] = spec.value;
  Object.assign(data, properties);
  const events = [];
  const query = { in() { return query; }, select() { return query; }, selectAll() { return query; }, boundingClientRect() { return query; }, exec() {} };
  const instance = {
    data,
    events,
    setData(patch, callback) {
      for (const [key, value] of Object.entries(patch)) setPath(this.data, key, value);
      if (callback) callback();
    },
    triggerEvent(name, detail) { events.push({ name, detail }); },
    createSelectorQuery() { return query; },
    createIntersectionObserver() { return { relativeToViewport() { return this; }, observe() {}, disconnect() {} }; },
    ...definition.methods,
  };
  definition.lifetimes.created.call(instance);
  definition.lifetimes.attached.call(instance);
  return instance;
}

test('a section asks for the clear button with showsClearButton; the default is none', () => {
  const m = normalized({ sections: [RECENT, POPULAR, { title: 'Text', showsClearButton: 'yes', items: [] }] });
  assert.equal(m.sections[0].showsClearButton, true);
  assert.equal(m.sections[1].showsClearButton, false);
  assert.equal(m.sections[2].showsClearButton, true, 'the configuration booleans (true, 1, "yes") as everywhere');
  assert.equal(normalized({ sections: [{ title: 'Off', showsClearButton: false, items: [] }] }).sections[0].showsClearButton, false);
});

test('the button is a square of the header line at the trailing edge, in a 44 px tap area', () => {
  const style = normalized({ sections: [RECENT] }).sections[0].style;
  const view = model.sectionClearButtonView(style);
  const side = Math.ceil(model.lineHeight(HEADER_FONT_SIZE));
  assert.equal(view.side, side);
  assert.equal(view.imageStyle, `width: ${side}px; height: ${side}px`);
  const padding = Math.ceil((TAP_SIZE - side) / 2);
  assert.ok(side + 2 * padding >= TAP_SIZE);
  assert.equal(model.HEADER_CLEAR_TAP_SIZE, TAP_SIZE);
  // The padding is taken back by the margin, so the button takes its own side and sits HEADER_ITEM_SPACING after the view before it.
  assert.equal(view.boxStyle, `padding: ${padding}px; margin: -${padding}px; margin-left: ${HEADER_ITEM_SPACING - padding}px`);
});

test('right to left the spacing is on the other side', () => {
  const style = normalized({ style: { direction: 'rtl' }, sections: [RECENT] }).sections[0].style;
  assert.match(model.sectionClearButtonView(style).boxStyle, /; margin-right: -?\d+px$/);
});

test('a tap area is never smaller than a large header font needs', () => {
  const style = normalized({ style: { headerFont: { size: 40 } }, sections: [RECENT] }).sections[0].style;
  const view = model.sectionClearButtonView(style);
  assert.ok(view.side >= TAP_SIZE);
  assert.equal(view.boxStyle, `padding: 0px; margin: -0px; margin-left: ${HEADER_ITEM_SPACING}px`);
});

test('the color is clearButtonColor, else the header title color; the image is clearButtonImage, else the trash', () => {
  const plain = normalized({ sections: [RECENT] }).sections[0].style;
  assert.equal(plain.clearButtonColor, null);
  assert.equal(plain.clearButtonImage, null);
  assert.equal(model.resolvedClearButtonColor(plain), model.resolvedHeaderTextColor(plain));
  const header = normalized({ style: { headerTextColor: RED }, sections: [RECENT] }).sections[0].style;
  assert.equal(model.sectionClearButtonView(header).color, model.color(RED));
  const own = normalized({ style: { clearButtonColor: RED, clearButtonImage: OWN_IMAGE }, sections: [RECENT] }).sections[0].style;
  assert.equal(model.resolvedClearButtonColor(own), model.color(RED));
  assert.equal(own.clearButtonImage, OWN_IMAGE);
  // A section's own style dictionary inherits the list's keys.
  const inherited = normalized({ style: { clearButtonColor: RED }, sections: [{ ...RECENT, style: { interitemSpacing: 4 } }] });
  assert.equal(model.resolvedClearButtonColor(inherited.sections[0].style), model.color(RED));
});

test('a section with a clear button shows a header also without a title; not when the list hides its headers', () => {
  const untitled = { showsClearButton: true, items: ['a'] };
  const m = normalized({ sections: [untitled, { items: ['b'] }] });
  assert.equal(model.sectionShowsHeader(m, m.sections[0]), true);
  assert.equal(model.sectionShowsHeader(m, m.sections[1]), false, 'an untitled section without one keeps no header');
  const hidden = normalized({ showsSectionHeaders: false, sections: [RECENT] });
  assert.equal(model.sectionShowsHeader(hidden, hidden.sections[0]), false);
});

test('the component draws the button in the section header and reports the tap with the section', () => {
  const list = mount({ configuration: { sections: [RECENT, POPULAR] } });
  const [recent, popular] = list.data.sections;
  assert.equal(recent.showsHeader, true);
  assert.ok(recent.clear, 'the section with showsClearButton has the button');
  assert.equal(popular.clear, null);
  assert.equal(recent.clear.label, `${CLEAR} Recent`);
  assert.match(recent.clear.maskStyle, /mask: url\(/);
  assert.match(recent.clear.maskStyle, new RegExp(`background-color: ${model.resolvedHeaderTextColor(list.model.sections[0].style).replace(/[()]/g, '\\$&')}$`));
  assert.equal(recent.clear.imageStyle, model.sectionClearButtonView(list.model.sections[0].style).imageStyle);
  // Beside the button a header fold control has the shared width cap (30 %), without it the usual one (the list's, 40 %).
  assert.match(recent.foldHeaderStyle, /max-width: 30%/);
  assert.equal(popular.foldHeaderStyle, '');
  list.onSectionClearTap({ currentTarget: { dataset: { section: 0 } } });
  assert.deepEqual(list.events.filter((e) => e.name === 'clearbuttontap'), [{ name: 'clearbuttontap', detail: { section: 0, sectionTitle: 'Recent' } }]);
});

test('the component: an own image is shown as it is; an untitled section gets a header for its button; hidden headers show none', () => {
  const own = mount({ configuration: { style: { clearButtonImage: OWN_IMAGE }, sections: [RECENT] } });
  assert.equal(own.data.sections[0].clear.image, OWN_IMAGE);
  assert.equal(own.data.sections[0].clear.maskStyle, '');
  const untitled = mount({ configuration: { sections: [{ showsClearButton: true, items: ['a'] }] } });
  assert.equal(untitled.data.sections[0].showsHeader, true);
  assert.equal(untitled.data.sections[0].clear.label, CLEAR);
  const hidden = mount({ configuration: { showsSectionHeaders: false, sections: [RECENT] } });
  assert.equal(hidden.data.sections[0].showsHeader, false);
  assert.equal(hidden.data.sections[0].clear, null);
});

test('a list title is not the header of a first board whose section shows a clear button', () => {
  const m = normalized({ title: 'Sites', sections: [{ showsClearButton: true, items: ['a'] }] });
  assert.equal(model.titleIsBoardHeader(m, model.sectionShowsHeader(m, m.sections[0])), false);
  const bare = normalized({ title: 'Sites', sections: [{ items: ['a'] }] });
  assert.equal(model.titleIsBoardHeader(bare, model.sectionShowsHeader(bare, bare.sections[0])), true);
});
