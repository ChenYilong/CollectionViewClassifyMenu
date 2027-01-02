'use strict';

// The tail control beside a row that is not leading (review items G and H): the room a row has is its extent in the container
// (as foldState does for sections), whatever its alignment, and the sections' tags start at the row's leading edge in CSS, so
// a wrapping tag is not stretched to the row's height. Drawn with ./support/tail-fold-layout.js.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const tagModel = require('../packages/cyl-tag-list-miniprogram/miniprogram_dist/cyl-tag-list/tag-model.js');
const support = require('./support/tail-fold-layout.js');

const { pxOf, flatLayout, flatTagList, flatShownTitles } = support;

const DIR = path.join(__dirname, '..', 'packages', 'cyl-tag-list-miniprogram', 'miniprogram_dist', 'cyl-tag-list');

// Item G: one tag of 240 in a content of 300, with a second tag that wraps onto the next row. The row's extent is 240, so with
// the control (240 + 10 + 30 = 280) it fits, whatever its alignment. Measured against the container's edge instead, it did not.
const WIDE_AND_NEXT = ['Wide', 'Next'];

/** A flat list of WIDE_AND_NEXT, one visible row, with `rowAlignment`. */
function alignedList(rowAlignment) {
  const listStyle = { ...tagModel.defaultStyle(false), rowAlignment };
  return flatTagList(WIDE_AND_NEXT, { width: 300 }, { defaultVisibleRows: 1, listStyle });
}

test('flat tags: a centered row keeps its tag at full width when the control fits beside the row', () => {
  const list = alignedList('center');
  assert.deepEqual(flatShownTitles(list), ['Wide']);
  assert.equal(pxOf(list.data.items[0].style, 'width'), null, 'not narrowed: 240 + 10 + 30 fits in 300');
  const { shown, control } = flatLayout(list, 300);
  assert.equal(shown[0].width, 240, 'the tag is its full width');
  assert.equal(control.top, shown[0].top, 'the control joins the row');
});

test('flat tags: a trailing row keeps its tag at full width when the control fits beside the row', () => {
  const list = alignedList('trailing');
  assert.deepEqual(flatShownTitles(list), ['Wide']);
  assert.equal(pxOf(list.data.items[0].style, 'width'), null, 'not narrowed: 240 + 10 + 30 fits in 300');
  const { shown, control } = flatLayout(list, 300);
  assert.equal(shown[0].width, 240, 'the tag is its full width');
  assert.equal(control.top, shown[0].top, 'the control joins the row');
});

// Item H: `.cyl-items` had no align-items, so the flex line stretched a wrapping tag (min-height) to the tallest tag of its line,
// and the measuring read that height back: a row stayed 50 high after a fold with 30 px tags. The rule aligns the tags to the start.
test('the section tags are aligned to the start of the line, so a wrapping tag is not stretched to its row', () => {
  const css = fs.readFileSync(path.join(DIR, 'cyl-tag-list.wxss'), 'utf8');
  const rule = /\.cyl-items\s*\{([^}]*)\}/.exec(css);
  assert.ok(rule, 'the .cyl-items rule exists');
  assert.match(rule[1], /align-items:\s*flex-start/);
});
