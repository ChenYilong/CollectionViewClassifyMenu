'use strict';

// The tail control measures what it shows and settles (review items A, B, C, I and L): the visible tags come from heights
// measured while every tag is shown, a narrowing that would fit on the row before is refused, a refused section stops
// measuring, a resize measures the control again, and a blank flat tag takes no room. Drawn with ./support/tail-fold-layout.js.
const test = require('node:test');
const assert = require('node:assert/strict');
const tagModel = require('../packages/cyl-tag-list-miniprogram/miniprogram_dist/cyl-tag-list/tag-model.js');
const support = require('./support/tail-fold-layout.js');

const { TAIL_TITLES, NEVER_SETTLES, pxOf, sectionLayout, flatLayout, sectionTailList, flatTagList, sectionShownTitles,
  flatShownTitles, sectionContentWidth, flatState, definitionOf } = support;

// A plain section's content column is 300 px at this width (16 px insets on each side), so its rows are as wide as a flat list of 300.
const SECTION_WIDTH = 332;
const FLAT_WIDTH = 300;

// Item A (the blocker): one visible row, content 300, spacing 10, control 30. A, B and C (40 wide, 50 high) fit at 30 high
// (260 + 10 + 30 = 300), so the row measures 50; at 50, C leaves the row and the row measures 30. Every tag wraps (flex-wrap).
const BLOCKER = ['A', 'B', { title: 'C', style: { itemHeight: 50 } }, 'D'];

test('sections: the tail control settles on the blocker input with single-line titles', () => {
  const view = { width: SECTION_WIDTH };
  const list = sectionTailList(BLOCKER, view, { defaultVisibleRows: 1 });
  assert.equal(sectionContentWidth(list, SECTION_WIDTH), 300, 'the content is 300 px');
  assert.ok(list.setDataCalls < 30, `the measuring settles (${list.setDataCalls} setData calls)`);
  assert.deepEqual(sectionShownTitles(list), ['A', 'B'], 'C leaves the row: the control is 30 high');
  const { shown, control } = sectionLayout(list, SECTION_WIDTH)[0];
  assert.equal(control.width, 30, 'the control is at its base size');
  assert.equal(control.top, shown[1].top, 'the control joins the row of A and B');
});

test('sections: the tail control settles on the blocker input with the titles wrapping (titleMaxLines 2)', () => {
  const view = { width: SECTION_WIDTH };
  const list = sectionTailList(BLOCKER, view, { defaultVisibleRows: 1, style: { sectionStyle: 'plain', titleMaxLines: 2 } });
  assert.match(list.data.sections[0].items[0].cellStyle, /min-height: 30px/, 'a wrapping title makes its tag a minimum height');
  assert.ok(list.setDataCalls < 30, `the measuring settles (${list.setDataCalls} setData calls)`);
  assert.deepEqual(sectionShownTitles(list), ['A', 'B'], 'C leaves the row: the control is 30 high');
  const { shown, control } = sectionLayout(list, SECTION_WIDTH)[0];
  assert.equal(control.width, 30, 'the control is at its base size');
  assert.equal(control.top, shown[1].top, 'the control joins the row of A and B');
});

test('sections: a refused narrowing stops measuring, so a later measure draws nothing', () => {
  const list = sectionTailList(TAIL_TITLES, { width: 232 }, { growth: NEVER_SETTLES, defaultVisibleRows: 3 });
  assert.equal(list.tailRefused[0], true, 'the narrowing of Wide three does not settle, so it is refused');
  // A height still held for the section (as the passes leave it) must not be measured again while the section is folded.
  list.tailRowHeights = { 0: 99 };
  const before = list.setDataCalls;
  list._measureTailRows();
  assert.equal(list.setDataCalls, before, 'a measure of a refused folded section draws nothing');
});

test('sections: a refused section that is expanded draws its control at base size beside the last row', () => {
  const list = sectionTailList(TAIL_TITLES, { width: 232 }, { growth: NEVER_SETTLES, defaultVisibleRows: 3 });
  assert.equal(list.tailRefused[0], true, 'refused while folded');
  list.setExpanded(0, true);
  const { control } = sectionLayout(list, 232, NEVER_SETTLES)[0];
  assert.equal(control.width, 30, 'the last row is 30 high: the control is not left at the height of the passes (60)');
  assert.equal(control.height, 30);
});

test('flat tags: the tail control settles on the blocker input with single-line titles', () => {
  const list = flatTagList(BLOCKER, { width: FLAT_WIDTH }, { defaultVisibleRows: 1 });
  assert.ok(list.setDataCalls < 30, `the measuring settles (${list.setDataCalls} setData calls)`);
  assert.deepEqual(flatShownTitles(list), ['A', 'B'], 'A and B fit beside a 30 px control: C is hidden');
  const { shown, control } = flatLayout(list, FLAT_WIDTH);
  assert.equal(control.width, 30, 'the control is at its base size');
  assert.equal(control.top, shown[1].top, 'the control joins the row of A and B, not an extra row');
});

test('flat tags: the tail control settles on the blocker input with the titles wrapping (titleMaxLines 2)', () => {
  const listStyle = { ...tagModel.defaultStyle(false), titleMaxLines: 2 };
  const list = flatTagList(BLOCKER, { width: FLAT_WIDTH }, { defaultVisibleRows: 1, listStyle });
  assert.match(list.data.items[0].style, /min-height: 30px/, 'a wrapping title makes its tag a minimum height');
  assert.ok(list.setDataCalls < 30, `the measuring settles (${list.setDataCalls} setData calls)`);
  assert.deepEqual(flatShownTitles(list), ['A', 'B'], 'A and B fit beside a 30 px control: C is hidden');
  const { shown, control } = flatLayout(list, FLAT_WIDTH);
  assert.equal(control.width, 30, 'the control is at its base size');
  assert.equal(control.top, shown[1].top, 'the control joins the row of A and B, not an extra row');
});

test('flat tags: the fold change is sent once, after the measuring passes of the blocker input', () => {
  const list = flatTagList(BLOCKER, { width: FLAT_WIDTH }, { defaultVisibleRows: 1 });
  const folds = list.events.filter((event) => event.name === 'foldchange');
  assert.equal(folds.length, 1, 'one foldchange for the whole measuring');
  assert.deepEqual(folds[0].detail, { canFold: true, expanded: false });
});

// Item C: the last shown row holds Long (290 wide), and the row before it holds First (36 wide). Long narrowed to 254
// (300 - 10 - 36) would fit beside First (36 + 10 + 254 = 300), so it keeps its full width and the control wraps onto a row of its own.
const WRAP_TITLES = ['First', 'Long', 'More', 'More2'];

test('sections: a narrowing that would fit on the row before keeps the full width, and the control wraps', () => {
  const view = { width: SECTION_WIDTH };
  const list = sectionTailList(WRAP_TITLES, view, { defaultVisibleRows: 2, style: { sectionStyle: 'plain', itemHeight: 36 } });
  assert.deepEqual(sectionShownTitles(list), ['First', 'Long']);
  const { shown, control } = sectionLayout(list, SECTION_WIDTH)[0];
  assert.equal(shown[1].width, 290, 'Long is not narrowed to 254');
  assert.ok(control.top > shown[1].top, 'the control wraps onto a row of its own');
  assert.equal(control.width, 36, 'at its base size');
});

test('flat tags: a narrowing that would fit on the row before keeps the full width, and the control wraps', () => {
  const listStyle = { ...tagModel.defaultStyle(false), itemHeight: 36 };
  const list = flatTagList(WRAP_TITLES, { width: FLAT_WIDTH }, { defaultVisibleRows: 2, listStyle });
  assert.deepEqual(flatShownTitles(list), ['First', 'Long']);
  assert.equal(pxOf(list.data.items[1].style, 'width'), null, 'Long keeps its full width, not 254');
  const { shown, control } = flatLayout(list, FLAT_WIDTH);
  assert.ok(control.top > shown[1].top, 'the control wraps onto a row of its own');
  assert.equal(control.width, 36, 'at its base size');
});

test('sections: a resize measures the tail control again, so a refusal at the old width does not carry over', () => {
  const view = { width: 232 };
  const list = sectionTailList(TAIL_TITLES, view, { growth: NEVER_SETTLES, defaultVisibleRows: 3 });
  assert.equal(list.tailRefused[0], true, 'refused at 232');
  view.width = 432;
  definitionOf().pageLifetimes.resize.call(list);
  const fresh = sectionTailList(TAIL_TITLES, { width: 432 }, { growth: NEVER_SETTLES, defaultVisibleRows: 3 });
  assert.deepEqual(sectionLayout(list, 432, NEVER_SETTLES), sectionLayout(fresh, 432, NEVER_SETTLES), 'as a list drawn at 432');
  const { shown, control } = sectionLayout(list, 432)[0];
  assert.equal(control.top, shown[shown.length - 1].top, 'the control joins the last row: the refusal is gone');
});

test('flat tags: a resize measures the tags again, so a narrowed tag takes its width at the new width', () => {
  const view = { width: 232 };
  const list = flatTagList(TAIL_TITLES, view, { defaultVisibleRows: 3 });
  assert.equal(pxOf(list.data.items[2].style, 'width'), 192, 'narrowed at 232: 232 - 10 - 30');
  view.width = 432;
  definitionOf().pageLifetimes.resize.call(list);
  const fresh = flatTagList(TAIL_TITLES, { width: 432 }, { defaultVisibleRows: 3 });
  assert.deepEqual(flatState(list), flatState(fresh), 'as a list drawn at 432');
  assert.equal(pxOf(list.data.items[2].style, 'width'), null, 'not narrowed at 432');
});

test('flat tags: a blank tag in the last row takes no room, so the titled tag beside the control is narrowed as without it', () => {
  const view = { width: 232 };
  const plain = flatTagList(TAIL_TITLES, view, { defaultVisibleRows: 3 });
  const withBlank = flatTagList([...TAIL_TITLES.slice(0, 3), '', ...TAIL_TITLES.slice(3)], view, { defaultVisibleRows: 3 });
  assert.equal(withBlank._tags.length, TAIL_TITLES.length + 1, 'the blank tag is a tag');
  assert.deepEqual(flatShownTitles(withBlank), TAIL_TITLES.slice(0, 3), 'the blank tag is not shown');
  assert.equal(pxOf(withBlank.data.items[2].style, 'width'), 192, 'Wide three is narrowed beside the control');
  const blankLayout = flatLayout(withBlank, 232);
  const plainLayout = flatLayout(plain, 232);
  assert.deepEqual(blankLayout.shown, plainLayout.shown, 'the shown tags are laid out as without it');
  assert.deepEqual(blankLayout.control, plainLayout.control, 'the control is where it is without it');
});
