'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const model = require('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js');

// The list title is the header of the board below it (docs/tag-section-style.md): with a title that has text, a first
// section that shows no header and the default look (insetGrouped, no header divider), the board follows the title's text
// as closely as it follows a section header's text. Every other case keeps the old strings. The Android counterpart is
// CYLTagTitleBoardGapTest, the HarmonyOS one TagTitleBoardGap.test.ets.

const TITLE = 'Sites';
const TITLE_IMAGE = 'system:star';
const HEADER_BOARD_TITLE_PADDING = 8;
const HEADER_BOARD_SPACING = 4;
const SECTION_TOP_INSET = 10;
const TITLE_FONT_SIZE = 17;
const TALL_TITLE_BOX = 60;
const LARGE_ICON = 30;
const DIVIDER = { headerSeparatorStyle: 'line' };
const PLAIN = { sectionStyle: 'plain' };
const COMPONENT = path.join(path.dirname(require.resolve('cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/model.js')), 'cyl-tag-list.js');

/** A list with a title and one section whose header is not shown (showsSectionHeaders false). */
function listOf(configuration = {}) {
  return model.normalize({ title: TITLE, showsSectionHeaders: false, sections: [{ title: 'Section', items: ['a', 'b'] }], ...configuration },
    { pixelRatio: 2 });
}

/** The distance from the bottom of the title's text (centered in its box) to the first board, from the emitted CSS numbers. */
function titleTextToBoard(m) {
  const slack = (model.titleBoxHeight(m.listTitle) - model.lineHeight(m.listTitle.style.normal.font.size)) / 2;
  return slack + model.titleBottomInset(m.listTitle) + model.headerBoardOffset(m.sections[0].style, false, true);
}

/** The distance from the bottom of a section header's text (centered in the header) to its board. */
function headerTextToBoard(style) {
  return (model.headerHeightOf(style) - model.lineHeight(style.headerFont.size)) / 2 + model.headerBoardOffset(style);
}

test('the title is as close to the board as a section header', () => {
  const m = listOf();
  assert.equal(model.titleIsBoardHeader(m, false), true);
  assert.equal(headerTextToBoard(m.sections[0].style), HEADER_BOARD_TITLE_PADDING / 2 + HEADER_BOARD_SPACING);
  assert.equal(titleTextToBoard(m), headerTextToBoard(m.sections[0].style));
  // The default title box is its text line (the 24 px item height holds the 10 px inset above it).
  assert.equal(model.titleBoxHeight(m.listTitle), model.lineHeight(TITLE_FONT_SIZE));
  assert.equal(model.titleBottomInset(m.listTitle), HEADER_BOARD_TITLE_PADDING / 2);
  const view = model.listTitleView(m.listTitle, { boardHeader: true });
  assert.match(view.rootStyle, /; margin-bottom: 4px$/);
  const layout = model.sectionLayout(m.sections[0].style, { hasHeader: false, titleIsHeader: true });
  assert.equal(layout.listStyle, `padding: ${HEADER_BOARD_SPACING}px 16px ${m.sections[0].style.sectionInsets.bottom}px 16px`);
});

test('the title box itself keeps its CSS: only the space below it is added', () => {
  const m = listOf();
  const old = model.listTitleView(m.listTitle);
  const now = model.listTitleView(m.listTitle, { boardHeader: true });
  assert.equal(old.rootStyle, 'justify-content: flex-start; min-height: 24px; padding: 10px 16px 0 16px');
  assert.equal(now.rootStyle, `${old.rootStyle}; margin-bottom: 4px`);
  assert.deepEqual({ ...now, rootStyle: '' }, { ...old, rootStyle: '' });
  const centered = listOf({ titlePosition: 'topCenter' });
  assert.match(model.listTitleView(centered.listTitle, { boardHeader: true }).rootStyle, /^justify-content: center; .*; margin-bottom: 4px$/);
});

test('with the Liquid Glass backgrounds the distance is the same', () => {
  const m = listOf({ style: { backgroundStyle: 'liquidGlass', sectionBackgroundStyle: 'liquidGlass' } });
  assert.equal(model.titleIsBoardHeader(m, false), true);
  assert.equal(titleTextToBoard(m), HEADER_BOARD_TITLE_PADDING / 2 + HEADER_BOARD_SPACING);
});

test('a taller title box lets the sections start inside its empty lower part', () => {
  const m = listOf({ titleStyle: { itemHeight: TALL_TITLE_BOX } });
  assert.equal(model.titleBoxHeight(m.listTitle), TALL_TITLE_BOX - SECTION_TOP_INSET);
  assert.ok(model.titleBottomInset(m.listTitle) < 0);
  assert.equal(titleTextToBoard(m), HEADER_BOARD_TITLE_PADDING / 2 + HEADER_BOARD_SPACING);
  assert.match(model.listTitleView(m.listTitle, { boardHeader: true }).rootStyle, /; margin-bottom: -10\.5px$/);
});

test('an icon taller than the text line is part of the box', () => {
  const m = listOf({ titleImage: TITLE_IMAGE, titleStyle: { imageSize: { width: LARGE_ICON, height: LARGE_ICON } } });
  assert.equal(model.titleIsBoardHeader(m, false), true);
  assert.equal(model.titleBoxHeight(m.listTitle), LARGE_ICON);
  assert.equal(titleTextToBoard(m), HEADER_BOARD_TITLE_PADDING / 2 + HEADER_BOARD_SPACING);
});

test('the unchanged cases: divider, plain, own header, image-only title, stacked title style, no sections', () => {
  assert.equal(model.titleIsBoardHeader(listOf({ style: DIVIDER }), false), false);
  assert.equal(model.titleIsBoardHeader(listOf({ style: PLAIN }), false), false);
  // The first section shows a header of its own (a shown title, or a header fold control on a foldable section).
  assert.equal(model.titleIsBoardHeader(listOf(), true), false);
  assert.equal(model.titleIsBoardHeader(listOf({ title: '', titleImage: TITLE_IMAGE }), false), false);
  assert.equal(model.titleIsBoardHeader(listOf({ titleStyle: { imagePlacement: 'top' } }), false), false);
  assert.equal(model.titleIsBoardHeader(listOf({ sections: [] }), false), false);
  assert.equal(model.titleIsBoardHeader(model.normalize({ sections: [{ title: '', items: ['a'] }] }), false), false);
});

test('without the rule the first section keeps its top inset, and so does every later section', () => {
  const style = listOf().sections[0].style;
  assert.equal(model.headerBoardOffset(style, false), SECTION_TOP_INSET);
  assert.equal(model.headerBoardOffset(style, false, false), SECTION_TOP_INSET);
  assert.equal(model.headerBoardOffset(style, false, true), HEADER_BOARD_SPACING);
  assert.equal(model.headerBoardOffset(style, true, false), HEADER_BOARD_SPACING);
  assert.equal(model.sectionLayout(style, { hasHeader: false }).listStyle, `padding: ${SECTION_TOP_INSET}px 16px ${style.sectionInsets.bottom}px 16px`);
  // A divider or the plain style ignore the flag: the old strings.
  const divided = listOf({ style: DIVIDER }).sections[0].style;
  assert.equal(model.headerBoardOffset(divided, false, true), SECTION_TOP_INSET);
  const plain = listOf({ style: PLAIN }).sections[0].style;
  assert.equal(model.sectionLayout(plain, { hasHeader: false, titleIsHeader: true }).listStyle, model.sectionLayout(plain, { hasHeader: false }).listStyle);
});

test('the component decides with the first section and tells the title and that section', () => {
  const source = fs.readFileSync(COMPONENT, 'utf8');
  assert.match(source, /const titleIsHeader = sectionPosition === 0 && model\.titleIsBoardHeader\(m, hasHeader\)/);
  assert.match(source, /model\.sectionLayout\(style, \{ hasHeader, titleIsHeader, hasItems: section\.items\.length > 0 \}\)/);
  assert.match(source, /model\.listTitleView\(m\.listTitle, \{ boardHeader: titleIsBoardHeader \}\)/);
});
