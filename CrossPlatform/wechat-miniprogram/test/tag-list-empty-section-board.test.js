'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');
const { mount } = require('./support/mount-tag-list.js');

// A section without items draws no board (docs/tag-section-style.md, "Round 4"), as the iOS core
// (CYLTagListLayout.cardAttributes(forSection:): a section without items has no card). It is a drawing rule only: the
// card keeps its padding, so the section is as high as before. The Android counterpart is CYLTagEmptySectionBoardTest, the
// HarmonyOS one TagEmptySectionBoard.test.ets.

const GLASS = { backgroundStyle: 'liquidGlass', sectionBackgroundStyle: 'liquidGlass' };
const CARD_PADDING = 'padding: 12px 12px 12px 12px';
const DRAWN = /background|border-radius|backdrop-filter|box-shadow/;

function styleOf(style = {}) {
  return model.normalize({ style, sections: [{ title: 'S', items: [] }] }, { pixelRatio: 2 }).sections[0].style;
}

test('the card of a section without items keeps its padding and draws nothing', () => {
  for (const style of [styleOf(), styleOf(GLASS)]) {
    const filled = model.sectionLayout(style);
    const empty = model.sectionLayout(style, { hasItems: false });
    assert.match(filled.cardStyle, DRAWN);
    assert.equal(empty.cardStyle, CARD_PADDING);
    assert.ok(filled.cardStyle.startsWith(`${CARD_PADDING}; `), 'the same padding with items');
    // Nothing else of the section changes: its insets, header and background are the same strings.
    assert.deepEqual({ ...empty, cardStyle: '' }, { ...filled, cardStyle: '' });
    assert.equal(model.sectionLayout(style, { hasItems: true }).cardStyle, filled.cardStyle);
  }
});

test('a board moved by sectionBoardInset keeps its margin without items, and a plain section has no card either way', () => {
  const moved = model.sectionLayout(styleOf({ sectionBoardInset: 0 }), { hasItems: false });
  assert.match(moved.cardStyle, /^margin: [^;]+; padding: [^;]+$/);
  const plain = styleOf({ sectionStyle: 'plain' });
  assert.equal(model.sectionLayout(plain, { hasItems: false }).cardStyle, undefined);
  assert.deepEqual(model.sectionLayout(plain, { hasItems: false }), model.sectionLayout(plain));
});

test('the mounted list draws the board of the filled sections only', () => {
  const list = mount({ configuration: { style: GLASS, sections: [{ title: 'A', items: ['a', 'b'] }, { title: 'B', items: [] }, { title: 'C', items: ['c'] }] } });
  const cards = list.data.sections.map((section) => section.cardStyle);
  assert.match(cards[0], DRAWN);
  assert.doesNotMatch(cards[1], DRAWN);
  assert.match(cards[1], /padding: 12px/);
  assert.match(cards[2], DRAWN);
});

test('the board follows the items when they arrive and leave', () => {
  const list = mount({ configuration: { showsSectionHeaders: false, sections: [{ items: [] }] } });
  assert.doesNotMatch(list.data.sections[0].cardStyle, DRAWN);
  list.data.configuration = { showsSectionHeaders: false, sections: [{ items: ['a'] }] };
  list.rebuild();
  assert.match(list.data.sections[0].cardStyle, DRAWN);
  list.data.configuration = { showsSectionHeaders: false, sections: [{ items: [] }] };
  list.rebuild();
  assert.doesNotMatch(list.data.sections[0].cardStyle, DRAWN);
});
