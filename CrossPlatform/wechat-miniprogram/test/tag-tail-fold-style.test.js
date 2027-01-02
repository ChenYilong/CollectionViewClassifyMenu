'use strict';

// The tail fold cell uses the SAME style strategy as every other tag (docs/tag-section-style.md): one shared Liquid Glass style and
// one shared flat style from the same configuration. Only the content (icon / title) is the fold control's, and foldControlColor
// tints the icon / text color only. Written statically, not yet run.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { mount } = require('./support/mount-tag-list.js');
const tagModel = require('../packages/cyl-tag-list-miniprogram/miniprogram_dist/cyl-tag-list/tag-model.js');
const model = require('../packages/cyl-tag-list-miniprogram/miniprogram_dist/cyl-tag-list/model.js');
const glass = require('../packages/cyl-tag-list-miniprogram/miniprogram_dist/cyl-animated-item/cyl_animated_item_model.js');

const DIR = path.join(__dirname, '..', 'packages', 'cyl-tag-list-miniprogram', 'miniprogram_dist', 'cyl-tag-list');
const JS = fs.readFileSync(path.join(DIR, 'cyl-tag-list.js'), 'utf8');
const WXML = fs.readFileSync(path.join(DIR, 'cyl-tag-list.wxml'), 'utf8');

const PIXEL_RATIO = 2;
const FOLD_COLOR = '#FF00FF';
// The CSS properties that make the shape: background, radius, border, glass blur.
const SHAPE_PROPERTIES = /^(background-color|background-image|border-radius|border|border-width|border-color|backdrop-filter|-webkit-backdrop-filter|box-shadow|overflow|box-sizing)$/;

test.afterEach(() => glass.cylAnimatedItemLiquidGlassSetActiveOverride(undefined));

const styleOf = (config) => model.mergeStyle(config, model.defaultStyle(PIXEL_RATIO, false));

/** The section's tailStyle, as cyl-tag-list.js builds it (model.tagLayout of a normal tag + the fold font). */
const tailCss = (config) => {
  const style = styleOf(config);
  return `${model.tagLayout(style, { title: 'x', enabled: true }, 'normal', { kind: 'none' }, style.interitemSpacing, style.lineSpacing).cellStyle}; ${model.foldControlFontCSS(style.normal.font.size)}`;
};
const tagCss = (config) => model.tagButtonView({ title: 'Tag', tagStyle: config }, '', PIXEL_RATIO).cellStyle;

/** The shape declarations of a style attribute, sorted. */
const shapeOf = (css) => css.split(';').map((d) => d.trim()).filter((d) => SHAPE_PROPERTIES.test(d.split(':')[0].trim())).sort();

const GLASS = { backgroundStyle: 'liquidGlass' };
const GLASS_STYLED = { backgroundStyle: 'liquidGlass', normal: { backgroundColor: '#80FF0000', cornerRadius: 6, borderColor: '#0000FF', borderWidth: 2 } };
const FLAT = {};
const FLAT_STYLED = { normal: { backgroundColor: '#FF0000', cornerRadius: 0, borderColor: '#00FF00', borderWidth: 1 } };

test('in a glass list the tail cell has the tag\'s glass background, radius, border and backdrop-filter', () => {
  glass.cylAnimatedItemLiquidGlassSetActiveOverride(true);
  [GLASS, GLASS_STYLED].forEach((config) => {
    assert.deepEqual(shapeOf(tailCss(config)), shapeOf(tagCss(config)));
    assert.match(tailCss(config), /backdrop-filter:blur/);
  });
  assert.match(tailCss(GLASS), /background-color:rgba\(225,222,220,0\.10\)/, 'an unset background is the frosted default, not an opaque fill');
  assert.doesNotMatch(tailCss(GLASS), /F2F2F7|242,242,247/i);
});

test('in a flat list the tail cell has the tag\'s flat background, radius and border', () => {
  glass.cylAnimatedItemLiquidGlassSetActiveOverride(true);
  [FLAT, FLAT_STYLED].forEach((config) => {
    assert.deepEqual(shapeOf(tailCss(config)), shapeOf(tagCss(config)));
    assert.doesNotMatch(tailCss(config), /backdrop-filter/);
  });
  assert.match(tailCss(FLAT_STYLED), /background-color:#FF0000/);
});

test('foldControlColor only changes the icon / text color, never the shape', () => {
  [GLASS_STYLED, FLAT_STYLED].forEach((config) => {
    glass.cylAnimatedItemLiquidGlassSetActiveOverride(true);
    const tinted = { ...config, foldControlColor: FOLD_COLOR };
    assert.equal(tailCss(tinted), tailCss(config), 'the cell CSS does not depend on foldControlColor');
    assert.equal(model.resolvedFoldControlColor(styleOf(tinted), false), FOLD_COLOR);
  });
});

test('the component takes tailStyle from model.tagLayout and adds only the fold color to it', () => {
  assert.match(JS, /const tailCss = \(height, width, ownRow\) => model\.tagLayout\(style, /);
  assert.match(WXML, /style="\{\{section\.tailStyle\}\}; color: \{\{foldColor\}\};"/);
});

// The tail fold tag is a drawn glass tag: its title and chevron go through the item's resolvers (explicit fold colour is explicit).
const DARK_FOLD_COLOR = '#2C2C2E';
const darkStyleOf = (config) => model.mergeStyle(config, model.defaultStyle(PIXEL_RATIO, true));
const adapted = (color, kind, style) => glass.cylAnimatedItemAdaptedColor(color, kind, model.itemColorProperties(style, 'normal'));

test('on dark glass an explicit dark fold colour is lifted for the tail title (4.5) and chevron (3)', () => {
  glass.cylAnimatedItemLiquidGlassSetActiveOverride(true);
  const style = darkStyleOf({ backgroundStyle: 'liquidGlass', foldControlColor: DARK_FOLD_COLOR });
  const colors = model.tailFoldColors(style, '');
  assert.equal(colors.titleColor, adapted(DARK_FOLD_COLOR, 'title', style));
  assert.equal(colors.iconColor, adapted(DARK_FOLD_COLOR, 'icon', style));
  assert.notEqual(colors.titleColor.toUpperCase(), DARK_FOLD_COLOR);
  assert.notEqual(colors.iconColor.toUpperCase(), DARK_FOLD_COLOR);
  // The component-level fold colour is explicit too.
  const given = model.tailFoldColors(darkStyleOf({ backgroundStyle: 'liquidGlass' }), DARK_FOLD_COLOR);
  assert.equal(given.titleColor, colors.titleColor);
});

test('flat, light and unset fold colours are unchanged for the tail', () => {
  glass.cylAnimatedItemLiquidGlassSetActiveOverride(true);
  const flat = darkStyleOf({ foldControlColor: DARK_FOLD_COLOR });
  assert.deepEqual(model.tailFoldColors(flat, ''), { titleColor: '#848489', iconColor: '#67676B' }, 'flat, dark: lifted (CYLTabBarController eb4b390a)');
  const light = styleOf({ backgroundStyle: 'liquidGlass', foldControlColor: DARK_FOLD_COLOR });
  assert.deepEqual(model.tailFoldColors(light, ''), { titleColor: DARK_FOLD_COLOR, iconColor: DARK_FOLD_COLOR }, 'light');
  const unset = styleOf({ backgroundStyle: 'liquidGlass' });
  const tint = model.resolvedFoldControlColor(unset, false);
  assert.deepEqual(model.tailFoldColors(unset, ''), { titleColor: tint, iconColor: tint }, 'unset, light');
});

test('the tail title and chevron carry their resolved colours; header and footer folds keep foldColor', () => {
  assert.match(JS, /model\.tailFoldColors\(style, m\.foldControl\.color\)/);
  assert.match(WXML, /class="cyl-fold-title" style="color: \{\{section\.tailTitleColor\}\};"/);
  assert.match(WXML, /class="cyl-fold-title-text" style="color: \{\{section\.tailTitleColor\}\};"/);
  assert.match(WXML, /class="cyl-fold-arrow [^"]*" style="color: \{\{section\.tailIconColor\}\};"/);
  assert.match(WXML, /class="cyl-fold-footer" style="color: \{\{foldColor\}\};/);
});

// Owner decision 3: every tag is at least as wide as the tail control, its title included.
test('a titled tail 54 px wide makes every tag at least 54 px wide, in sections and in flat tags', () => {
  const answer = (instance) => {
    instance.createSelectorQuery = () => {
      const selectors = [];
      const add = (selector) => ({ boundingClientRect(then) { selectors.push({ selector, then }); return query; } });
      const query = {
        select: add,
        selectAll: add,
        exec(callback) {
          const results = selectors.map(({ selector, then }) => {
            let result = [];
            if (selector === '.cyl-fold-tail-sizer') result = [{ width: 54, dataset: { section: 0 } }];
            if (selector === '#CYLTagListFoldSizer') result = { width: 54 };
            if (selector === '.cyl-tc-items') result = { left: 0, right: 300 };
            if (then) then(result);
            return result;
          });
          if (callback) callback(results);
        },
      };
      return query;
    };
    return instance;
  };
  const foldControl = { position: 'tail', content: 'title', title: 'More' };
  const list = answer(mount({ configuration: {} }));
  list.data.configuration = { sections: [{ items: ['1', '2'] }], defaultVisibleRows: 2, foldControl };
  list.rebuild();
  list.data.sections[0].items.forEach((item) => assert.match(item.cellStyle, /min-width: 54px/));
  assert.doesNotMatch(list.data.sections[0].tailStyle, /min-width: 54px/, 'the control keeps its own least width');

  const flat = answer(mount({ tags: [tagModel.makeTag('1'), tagModel.makeTag('2')], listStyle: tagModel.tagCloudStyle(),
    defaultVisibleRows: 2, foldControlContent: 'title' }));
  flat._render(true);
  flat.data.items.forEach((item) => assert.match(item.style, /min-width: 54px$/));
});

// The folded control joins the last shown row: that row's last tags give it room (it wrapped to a row of its own).
test('folded sections hide the tags that leave the tail control no room on the last row', () => {
  // A box of 308 px holds the row's 300 and one spacing; tags of 94 px, three to a row, ending at 298.
  const rects = Array.from({ length: 9 }, (_, i) => ({ left: (i % 3) * 102, top: Math.floor(i / 3) * 38, right: (i % 3) * 102 + 94 }));
  const list = mount({ configuration: {} });
  list.createSelectorQuery = () => {
    const selectors = [];
    const query = {
      select: (selector) => query.selectAll(selector),
      selectAll: (selector) => ({ boundingClientRect(then) { selectors.push({ selector, then }); return query; } }),
      exec(callback) {
        const results = selectors.map(({ selector, then }) => {
          let result = [];
          if (selector === '.cyl-item-s0') result = rects;
          if (selector === '.cyl-items') result = [{ width: 308, dataset: { section: 0 } }];
          if (then) then(result);
          return result;
        });
        if (callback) callback(results);
      },
    };
    return query;
  };
  list.data.configuration = {
    sections: [{ items: rects.map((r, i) => String(i)) }], defaultVisibleRows: 2, foldControl: { position: 'tail', content: 'icon' },
    style: { sectionStyle: 'plain' },
  };
  list.rebuild();
  assert.deepEqual(list.data.sections[0].items.map((item) => item.hidden),
    [false, false, false, false, false, true, true, true, true]);
});

// MARK: - A wide last tag beside the tail control (Rules A and B, iOS PR 127). A stand-in lays the tags out as the browser
// does (`.cyl-items` rows from each tag's `width`, `min-width`, `height` or `min-height` styles), so the component's own
// measuring and drawing loop runs against it.

/** The px of a declaration of a style string ("width: 160px"; "min-width" is another name), or null. The last one wins, as in CSS. */
function pxOf(css, name) {
  const found = [...(css || '').matchAll(new RegExp(`(?:^|;\\s*)${name}:\\s*(-?[\\d.]+)px`, 'g'))];
  return found.length ? Number(found[found.length - 1][1]) : null;
}

/**
 * A tag's frame: its `width` style or its natural width (never under `min-width`); its `height`, or `min-height` when it wraps.
 * `fullRow`: an end margin that fills the row (`calc(100% - …)`, a control on its own row) makes it start a row.
 */
function frameOf(css, naturalWidth) {
  return {
    width: Math.max(pxOf(css, 'width') ?? naturalWidth, pxOf(css, 'min-width') ?? 0),
    height: pxOf(css, 'height') ?? pxOf(css, 'min-height') ?? 0,
    fullRow: /margin-(?:left|right):\s*calc\(100%/.test(css),
  };
}

/**
 * A tag's frame, and a narrowed tag's height from `growth[title](width)` when the map has one: a stand-in for a title that wraps
 * when it is narrowed (a test with `growth` only; the others keep the heights of their styles).
 */
function tagFrameOf(css, naturalWidth, title, growth) {
  const frame = frameOf(css, naturalWidth);
  if (growth && growth[title] && frame.width < naturalWidth) frame.height = growth[title](frame.width);
  return frame;
}

/** The frames of one section's tags as `.cyl-items` wraps them: a tag stays in its row while the row (the box less one spacing) holds it. */
function wrapRows(tags, box, spacing, lineSpacing) {
  const frames = [];
  let left = 0;
  let top = 0;
  let line = 0;
  tags.forEach((tag) => {
    if (left > 0 && (tag.fullRow || left + tag.width + spacing > box + 0.5)) {
      top += line + lineSpacing;
      left = 0;
      line = 0;
    }
    frames.push({ left, right: left + tag.width, top, width: tag.width, height: tag.height });
    left += tag.fullRow ? box : tag.width + spacing;
    line = Math.max(line, tag.height);
  });
  return frames;
}

/** Per section: the frames of its shown tags, its fold control's frame (null when it shows none) and the box the tags wrap in. */
function layoutOf(list, listWidth, naturalWidth, growth) {
  const layout = {};
  list.data.sections.forEach((section) => {
    const style = list.model.sections[section.index].style;
    const box = model.columnAt(model.tagColumn(style), listWidth).width + style.interitemSpacing;
    const tags = section.items.filter((item) => !item.hidden)
      .map((item) => tagFrameOf(item.cellStyle, naturalWidth(item.title), item.title, growth));
    const control = section.canFold && list.data.foldPosition === 'tail' ? frameOf(section.tailStyle, 0) : null;
    const frames = wrapRows(control ? [...tags, control] : tags, box, style.interitemSpacing, style.lineSpacing);
    layout[section.index] = { shown: control ? frames.slice(0, -1) : frames, control: control ? frames[frames.length - 1] : null, box };
  });
  return layout;
}

/** A selector query answered from `layoutOf`: `.cyl-item-s<section>` (the shown tags), `.cyl-fold-tail` and `.cyl-items`. */
function layoutQuery(list, listWidth, naturalWidth, growth, titleWidth = 0) {
  const pending = [];
  const query = {
    select: (selector) => query.selectAll(selector),
    selectAll: (selector) => ({ boundingClientRect(then) { pending.push({ selector, then }); return query; } }),
    exec(callback) {
      const layout = layoutOf(list, listWidth, naturalWidth, growth);
      const results = pending.map(({ selector, then }) => {
        let result = [];
        const tags = /^\.cyl-item-s(\d+)$/.exec(selector);
        if (tags && layout[tags[1]]) result = layout[tags[1]].shown;
        // A titled control's hidden sizer: its title's width, at least its drawn minimum.
        if (selector === '.cyl-fold-tail-sizer' && titleWidth) {
          result = list.data.sections.filter((section) => section.tailSizer)
            .map((section) => ({ width: Math.max(pxOf(section.tailSizerStyle, 'min-width') ?? 0, titleWidth), dataset: { section: section.index } }));
        }
        if (selector === '.cyl-fold-tail') {
          result = Object.keys(layout).filter((index) => layout[index].control)
            .map((index) => ({ ...layout[index].control, dataset: { section: Number(index) } }));
        }
        if (selector === '.cyl-items') {
          result = Object.keys(layout).map((index) => ({ width: layout[index].box, dataset: { section: Number(index) } }));
        }
        if (then) then(result);
        return result;
      });
      if (callback) callback(results);
    },
  };
  return query;
}

/** A list drawn at `listWidth` with `configuration`, measured and folded by the component itself. */
function drawnList(configuration, listWidth, naturalWidth, growth) {
  const list = mount({ configuration: {} });
  list.createSelectorQuery = () => layoutQuery(list, listWidth, naturalWidth, growth);
  list.data.configuration = configuration;
  list.rebuild();
  return list;
}

const TAIL_TITLES = ['Wide one', 'Wide two', 'Wide three', 'Hidden four', 'Hidden five'];
const TAIL_WIDTHS = { 'Wide one': 200, 'Wide two': 200, 'Wide three': 200, 'Hidden four': 120, 'Hidden five': 120, 'Wide four': 200, 'Tall last': 160 };
const naturalWidth = (title) => TAIL_WIDTHS[title] || 0;
// Plain sections: 200 px of tags between the 16 px insets (the widest title), so the 30 px control after a 200 px tag (10 px
// apart) has no room: the third tag is narrowed to 200 - 10 - 30.
const TAIL_LIST_WIDTH = 232;
const tailSection = (items, foldControl = { position: 'tail', content: 'icon' }) => ({
  sections: [{ items }], defaultVisibleRows: 3, foldControl, style: { sectionStyle: 'plain' },
});
const shownTitles = (list) => list.data.sections[0].items.filter((item) => !item.hidden).map((item) => item.title);
const firstLayout = (list) => layoutOf(list, TAIL_LIST_WIDTH, naturalWidth)[0];

test('a collapsed section with a wide third tag narrows it so the icon control trails it on the third row', () => {
  const list = drawnList(tailSection(TAIL_TITLES), TAIL_LIST_WIDTH, naturalWidth);
  assert.deepEqual(shownTitles(list), TAIL_TITLES.slice(0, 3));
  const { shown, control } = firstLayout(list);
  assert.equal(new Set(shown.map((frame) => frame.top)).size, 3, 'three rows');
  assert.equal(shown[2].width, 160, 'the third tag is narrowed: its title truncates');
  assert.equal(control.top, shown[2].top, 'the control is on the third row');
  assert.ok(control.left >= shown[2].right, 'the control trails the tag');
  assert.equal(control.width, 30, 'the control is icon-only, the base width');
  assert.ok(control.width >= shown[2].height && control.height === shown[2].height, 'as wide as its row is high');
  assert.deepEqual(shapeOf(list.data.sections[0].tailStyle), shapeOf(list.data.sections[0].items[0].cellStyle), 'the tag corner and border');
  list.setExpanded(0, true);
  const expanded = firstLayout(list);
  assert.equal(expanded.shown.length, 5);
  assert.equal(expanded.shown[2].width, 200, 'expanded, the third tag has its full width again');
  assert.doesNotMatch(list.data.sections[0].items[2].cellStyle, /width: 160px/);
});

test('a taller tag in the last row makes the control as tall as that row, and as wide', () => {
  const titles = TAIL_TITLES.map((title, i) => (i === 2 ? { title, style: { itemHeight: 50 } } : title));
  const list = drawnList(tailSection(titles), TAIL_LIST_WIDTH, naturalWidth);
  assert.deepEqual(shownTitles(list), TAIL_TITLES.slice(0, 3));
  const { shown, control } = firstLayout(list);
  assert.equal(shown[2].height, 50);
  assert.equal(control.top, shown[2].top);
  assert.equal(control.height, 50, 'as high as its row');
  assert.equal(control.width, 50, 'as wide as that height');
  assert.equal(shown[2].width, 140, '200 - 10 - 50');
  const [section] = list.data.sections;
  assert.deepEqual(shapeOf(section.tailStyle), shapeOf(section.items[2].cellStyle), 'the control has its tag\'s shape at that height');
});

test('a minimum width of 60 makes the control 60 wide and narrows the tag beside it to leave it that room', () => {
  const foldControl = { position: 'tail', content: 'icon', minimumWidth: 60 };
  const list = drawnList(tailSection(TAIL_TITLES, foldControl), TAIL_LIST_WIDTH, naturalWidth);
  assert.deepEqual(shownTitles(list), TAIL_TITLES.slice(0, 3));
  const { shown, control } = firstLayout(list);
  assert.equal(control.width, 60);
  assert.ok(control.width >= shown[2].height, 'at least as wide as its row is high');
  assert.equal(shown[2].width, 130, '200 - 10 - 60');
  assert.equal(control.top, shown[2].top);
});

test('a blank tag in the last row takes no room: the tags are laid out as without it', () => {
  const withBlank = drawnList(tailSection([...TAIL_TITLES.slice(0, 3), '', ...TAIL_TITLES.slice(3)]), TAIL_LIST_WIDTH, naturalWidth);
  const plain = drawnList(tailSection(TAIL_TITLES), TAIL_LIST_WIDTH, naturalWidth);
  assert.equal(withBlank.data.sections[0].items.length, TAIL_TITLES.length, 'a blank tag is no tag');
  assert.deepEqual(firstLayout(withBlank), firstLayout(plain));
  assert.equal(firstLayout(withBlank).shown[2].width, 160);
});

test('a section that does not fold shows no control and keeps every tag at least the base control wide', () => {
  const configuration = {
    sections: [{ items: ['a', 'b'] }], defaultVisibleRows: 3, sectionStyle: 'plain',
    foldControl: { position: 'tail', content: 'icon', minimumWidth: 60 }, style: { sectionStyle: 'plain' },
  };
  const list = drawnList(configuration, TAIL_LIST_WIDTH, () => 20);
  assert.equal(list.data.sections[0].canFold, false);
  assert.equal(firstLayout(list).control, null);
  list.data.sections[0].items.forEach((item) => assert.match(item.cellStyle, /min-width: 60px/));
});

test('expanded, the control joins the last tag\'s row when it fits, and wraps to its own row at the base width when not', () => {
  const fits = drawnList(tailSection(TAIL_TITLES), TAIL_LIST_WIDTH, naturalWidth);
  fits.setExpanded(0, true);
  const joined = firstLayout(fits);
  assert.equal(joined.control.top, joined.shown[4].top, 'a 120 px last tag leaves room: the control joins its row');
  assert.equal(joined.control.height, 30);

  const wraps = drawnList(tailSection(['Wide one', 'Wide two', 'Wide three', 'Hidden four', 'Wide four']), TAIL_LIST_WIDTH, naturalWidth);
  wraps.setExpanded(0, true);
  const wrapped = firstLayout(wraps);
  assert.ok(wrapped.control.top > wrapped.shown[4].top, 'a 200 px last tag leaves no room: the control wraps');
  assert.equal(wrapped.control.width, 30, 'a control on its own row uses the base width');
  assert.equal(wrapped.shown[4].width, 200, 'expanded: the last tag has its full width');
});

// The owner's rule: a control that cannot share the last row with its tag wraps onto a row of its own, at its base size. A 160 px
// last tag with a 50 px tall height leaves room for the base control (160 + 10 + 30 = 200) but not the round one (160 + 10 + 50).
test('expanded, a control that fits beside a taller last tag at base size but not at round size takes its base size on its own row', () => {
  const tallLast = { title: 'Tall last', style: { itemHeight: 50 } };
  const list = drawnList(tailSection(['Wide one', 'Wide two', 'Wide three', 'Hidden four', tallLast]), TAIL_LIST_WIDTH, naturalWidth);
  list.setExpanded(0, true);
  const { shown, control } = layoutOf(list, TAIL_LIST_WIDTH, naturalWidth)[0];
  assert.equal(shown[4].width, 160);
  assert.equal(shown[4].height, 50, 'the last tag is taller than the base control');
  assert.ok(control.top > shown[4].top, 'the control is on its own row, below the last tag');
  assert.equal(control.width, 30, 'the base width, not the round one (50)');
  assert.equal(control.height, 30, 'the base height');
  assert.match(list.data.sections[0].tailStyle, /margin-right: calc\(100% - 30px\)/, 'an end margin that fills the row keeps it there');

  // The hidden sizer of a titled control measures its title at base size, not the round size of the tall row.
  const titled = drawnList({ ...tailSection(['Wide one', 'Wide two', 'Wide three', 'Hidden four', tallLast], { position: 'tail', content: 'title', title: 'More' }) },
    TAIL_LIST_WIDTH, naturalWidth);
  titled.setExpanded(0, true);
  assert.match(titled.data.sections[0].tailSizerStyle, /min-width: 30px/);
  assert.doesNotMatch(titled.data.sections[0].tailSizerStyle, /margin-right: calc/);
  assert.match(titled.data.sections[0].tailStyle, /margin-right: calc\(100% - 30px\)/);
});

test('flat tags: expanded, a control that fits beside a taller last tag at base size but not at round size takes its base size on its own row', () => {
  const tallLast = { title: 'Tall last', style: { itemHeight: 50 } };
  const list = flatList([...TAIL_TITLES.slice(0, 4), tallLast], 210);
  list._setTagsExpanded(true);
  const { shown, control } = flatLayoutOf(list, 210, naturalWidth);
  assert.equal(shown[4].height, 50, 'the last tag is taller than the base control');
  assert.ok(control.top > shown[4].top, 'the control is on its own row, below the last tag');
  assert.equal(control.width, 30, 'the base width, not the round one (50)');
  assert.equal(control.height, 30, 'the base height');
  assert.match(list.data.foldStyle, /margin-right: calc\(100% - 30px\)/);
  assert.match(list.data.foldSizerStyle, /min-width: 30px/, 'the hidden sizer measures a title at base size');
});

// Rule A in the model: the box holds one spacing more than the row, and the control needs one spacing before it.
const TWO_ROWS = { defaultVisibleRows: 2 };
const roomTail = (extra = {}) => ({
  rects: [{ left: 0, right: 50 }, { left: 0, right: 200 }, { left: 0, right: 50 }],
  width: 210, tailWidth: 30, tagMinimum: 30, spacing: 10, titles: ['a', 'Wide', 'c'], ...extra,
});

test('foldState keeps one tag of the last shown row and narrows it to the room of the control', () => {
  const rects = [{ left: 0, right: 50 }, { left: 0, right: 190 }, { left: 195, right: 200 }, { left: 0, right: 50 }];
  const state = model.foldState(TWO_ROWS, [0, 1, 1, 2], false, roomTail({ rects, titles: ['a', 'b', 'c', 'd'] }));
  assert.deepEqual(state.visible, [true, true, false, false], 'the tag after the wide one is hidden');
  assert.deepEqual(state.narrowed, { index: 1, width: 160 }, 'the one left stays, 200 - 10 - 30 wide');
  assert.deepEqual(model.foldState(TWO_ROWS, [0, 1, 2], false, roomTail()).narrowed, { index: 1, width: 160 });
});

test('foldState does not narrow a tag without a title, nor to a width under the control or a tag\'s least width', () => {
  assert.equal(model.foldState(TWO_ROWS, [0, 1, 2], false, roomTail({ titles: ['a', '', 'c'] })).narrowed, undefined, 'no title');
  assert.equal(model.foldState(TWO_ROWS, [0, 1, 2], false, roomTail({ tailWidth: 170 })).narrowed, undefined, 'under the control');
  assert.equal(model.foldState(TWO_ROWS, [0, 1, 2], false, roomTail({ tagMinimum: 170 })).narrowed, undefined, 'under the least width');
});

test('foldState shows every tag at full width when expanded, and narrows nothing when the section does not fold', () => {
  const expanded = model.foldState(TWO_ROWS, [0, 1, 2], true, roomTail());
  assert.deepEqual(expanded.visible, [true, true, true]);
  assert.equal(expanded.narrowed, undefined);
  const flat = model.foldState({ defaultVisibleRows: 3 }, [0, 1, 2], false, roomTail());
  assert.equal(flat.canFold, false);
  assert.equal(flat.narrowed, undefined);
});

// Flat tags (configuration.tags): the same rules in tag-model's foldVisibility, from the tags' frames (`top` gives the rows).
const flatRoomTail = (extra = {}) => ({
  rects: [
    { left: 0, right: 100, top: 0, title: 'a' },
    { left: 0, right: 200, top: 40, title: 'Wide' },
    { left: 210, right: 260, top: 40, title: 'More' },
    { left: 0, right: 50, top: 80, title: 'd' },
  ],
  containerRight: 232, tailWidth: 30, spacing: 10, limit: 2, tagMinimum: 30, ...extra,
});

test('foldVisibility keeps one tag of the last shown row and narrows it to the room of the control', () => {
  const state = tagModel.foldVisibility(flatRoomTail());
  assert.deepEqual(state.visible, [true, true, false, false], 'the tag after the wide one is hidden');
  assert.deepEqual(state.narrowed, { index: 1, width: 192 }, 'the one left stays, 232 - 10 - 30 wide');
});

test('foldVisibility does not narrow a tag without a title, nor to a width under the control or the least width', () => {
  const untitled = flatRoomTail().rects.map((rect, i) => (i === 1 ? { ...rect, title: '' } : rect));
  assert.equal(tagModel.foldVisibility(flatRoomTail({ rects: untitled })).narrowed, undefined, 'no title');
  const spaces = flatRoomTail().rects.map((rect, i) => (i === 1 ? { ...rect, title: ' ' } : rect));
  assert.deepEqual(tagModel.foldVisibility(flatRoomTail({ rects: spaces })).narrowed, { index: 1, width: 192 }, 'a title of spaces is a title');
  assert.equal(tagModel.foldVisibility(flatRoomTail({ tailWidth: 200 })).narrowed, undefined, 'under the control');
  assert.equal(tagModel.foldVisibility(flatRoomTail({ tagMinimum: 200 })).narrowed, undefined, 'under the least width');
});

test('foldVisibility narrows nothing when expanded', () => {
  const state = tagModel.foldVisibility(flatRoomTail({ expanded: true }));
  assert.deepEqual(state.visible, [true, true, true, true]);
  assert.equal(state.narrowed, undefined);
});

// The flat component drawn from its styles: `.cyl-tc-item` (the tags, then the fold control), `.cyl-tc-items` and the sizer.
const flatList = (tags, listWidth, extra = {}, growth = null) => {
  const list = mount({ configuration: {} });
  list.createSelectorQuery = () => flatLayoutQuery(list, listWidth, naturalWidth, growth);
  Object.assign(list.data, { defaultVisibleRows: 3, foldControlContent: 'icon' }, extra);
  list.data.configuration = { tags };
  list.rebuild();
  // The observer of defaultVisibleRows, foldControlContent and foldControlMinimumWidth measures the fold.
  list._measureFold();
  return list;
};
const flatShownTitles = (list) => list._tags.filter((tag, index) => !list.data.items[index].hidden).map((tag) => tag.title);

/** The frames of the flat tags as `.cyl-tc-items` wraps them (hidden tags have none), and the fold control's frame. */
function flatLayoutOf(list, listWidth, naturalWidth, growth) {
  const style = list._style();
  const shown = list.data.items.map((item, index) => index).filter((index) => !list.data.items[index].hidden);
  const tags = shown.map((index) => tagFrameOf(list.data.items[index].style, naturalWidth(list._tags[index].title),
    list._tags[index].title, growth));
  const control = list.data.canFold ? frameOf(list.data.foldStyle, 0) : null;
  const frames = wrapRows(control ? [...tags, control] : tags, listWidth + style.interitemSpacing, style.interitemSpacing, style.lineSpacing || 0);
  const drawn = list.data.items.map(() => ({ left: 0, top: 0, right: 0, height: 0 }));
  shown.forEach((index, k) => { drawn[index] = frames[k]; });
  return { tags: drawn, shown: frames.slice(0, shown.length), control: control ? frames[frames.length - 1] : null };
}

function flatLayoutQuery(list, listWidth, naturalWidth, growth, titleWidth = 0) {
  const pending = [];
  const query = {
    select: (selector) => query.selectAll(selector),
    selectAll: (selector) => ({ boundingClientRect(then) { pending.push({ selector, then }); return query; } }),
    exec(callback) {
      const layout = flatLayoutOf(list, listWidth, naturalWidth, growth);
      const results = pending.map(({ selector, then }) => {
        let result = null;
        if (selector === '.cyl-tc-item') result = layout.control ? [...layout.tags, layout.control] : layout.tags;
        if (selector === '.cyl-tc-items') result = { left: 0, top: 0, right: listWidth };
        // A titled control's hidden sizer: its title's width, at least its drawn minimum.
        if (selector === '#CYLTagListFoldSizer') {
          const sizer = frameOf(list.data.foldSizerStyle, 0);
          result = { ...sizer, width: Math.max(sizer.width, titleWidth) };
        }
        if (then) then(result);
        return result;
      });
      if (callback) callback(results);
    },
  };
  return query;
}

test('flat tags: a wide third tag narrows so the icon control trails it on the third row', () => {
  const list = flatList(TAIL_TITLES, TAIL_LIST_WIDTH);
  assert.deepEqual(flatShownTitles(list), TAIL_TITLES.slice(0, 3));
  const spacing = list._style().interitemSpacing;
  const control = pxOf(list.data.foldStyle, 'width');
  assert.equal(pxOf(list.data.items[2].style, 'width'), Math.floor(TAIL_LIST_WIDTH - spacing - control), 'narrowed to the room');
  const layout = flatLayoutOf(list, TAIL_LIST_WIDTH, naturalWidth);
  assert.equal(new Set(layout.shown.map((frame) => frame.top)).size, 3, 'exactly three rows');
  assert.equal(layout.control.top, layout.shown[2].top, 'the control is on the third row');
  assert.ok(control >= pxOf(list.data.foldStyle, 'height'), 'the icon control is at least as wide as its row is high');
  list._setTagsExpanded(true);
  assert.equal(flatShownTitles(list).length, 5);
  assert.equal(pxOf(list.data.items[2].style, 'width'), null, 'expanded: the tag has its full width');
});

// Capsule tags: their corner radius is half their height, so a control at the row's height must carry that radius too.
const capsuleStyle = () => {
  const style = tagModel.defaultStyle(false);
  style.normal.cornerRadius = 1000;
  return style;
};
const TALL_TAGS = [...TAIL_TITLES.slice(0, 2), { title: 'Wide three', style: { itemHeight: 50, normal: { cornerRadius: 1000 } } }, ...TAIL_TITLES.slice(3)];

test('flat tags: a taller tag in the last row makes the control as tall as that row, and as wide, with its corner radius', () => {
  const list = flatList(TALL_TAGS, TAIL_LIST_WIDTH, { listStyle: capsuleStyle() });
  const spacing = list._style().interitemSpacing;
  assert.equal(pxOf(list.data.foldStyle, 'height'), 50, 'the control is as high as the row');
  assert.equal(pxOf(list.data.foldStyle, 'width'), 50, 'and as wide');
  assert.equal(pxOf(list.data.items[2].style, 'width'), Math.floor(TAIL_LIST_WIDTH - spacing - 50));
  assert.equal(pxOf(list.data.foldStyle, 'border-radius'), 25, 'a capsule of that height');
  assert.equal(pxOf(list.data.foldStyle, 'border-radius'), pxOf(list.data.items[2].style, 'border-radius'));
});

test('flat tags: expanded, the control is as high as the last row again; folded again, as high as the folded row', () => {
  const list = flatList(TALL_TAGS, TAIL_LIST_WIDTH);
  const spacing = list._style().interitemSpacing;
  const base = tagModel.tagHeight(list._style());
  list._setTagsExpanded(true);
  assert.equal(pxOf(list.data.foldStyle, 'height'), base, 'expanded: the last row, Hidden five, is a base row');
  assert.equal(pxOf(list.data.foldStyle, 'width'), base, 'and the control is round again');
  assert.equal(pxOf(list.data.items[2].style, 'width'), null, 'the tag has its full width');
  list._setTagsExpanded(false);
  assert.equal(pxOf(list.data.foldStyle, 'height'), 50, 'folded: the row of the narrowed tag is the tall one');
  assert.equal(pxOf(list.data.items[2].style, 'width'), Math.floor(TAIL_LIST_WIDTH - spacing - 50));
});

test('flat tags: a minimum width of 60 makes the control 60 wide and narrows the tag beside it to leave it that room', () => {
  const list = flatList(TAIL_TITLES, TAIL_LIST_WIDTH, { foldControlMinimumWidth: 60 });
  const spacing = list._style().interitemSpacing;
  assert.equal(pxOf(list.data.foldStyle, 'width'), 60);
  assert.equal(pxOf(list.data.items[2].style, 'width'), Math.floor(TAIL_LIST_WIDTH - spacing - 60));
  assert.deepEqual(flatShownTitles(list), TAIL_TITLES.slice(0, 3));
});

// The owner's rule when narrowing does not settle: the narrowed 'Wide three' wraps taller as it is narrowed, so the control that
// matches its row's tallest tag grows too, and the height never settles within the passes. Then the narrowing is refused: the tag has
// its full width, and the control takes its own row at base size (not the round size of the last pass).
const NEVER_SETTLES = { 'Wide three': (width) => 200 - width };
const NEVER_SETTLES_FLAT = { 'Wide three': (width) => 232 - width };

/** The number of view updates a list makes while it draws, folds and measures (a bounded count: the passes end). */
function countUpdates(list) {
  const counted = { n: 0 };
  const setData = list.setData;
  list.setData = function (...args) {
    counted.n += 1;
    return setData.apply(this, args);
  };
  return counted;
}

test('a narrowing that never settles refuses the narrowing: the control takes its own row at base size, the last tag its full width', () => {
  const list = mount({ configuration: {} });
  list.createSelectorQuery = () => layoutQuery(list, TAIL_LIST_WIDTH, naturalWidth, NEVER_SETTLES);
  const updates = countUpdates(list);
  list.data.configuration = tailSection(TAIL_TITLES);
  list.rebuild();
  assert.ok(updates.n < 60, `the passes end (${updates.n} updates)`);
  const { shown, control } = layoutOf(list, TAIL_LIST_WIDTH, naturalWidth, NEVER_SETTLES)[0];
  assert.equal(shown[2].width, 200, 'the narrowing is refused: the tag has its full width');
  assert.equal(shown[2].height, 30);
  assert.ok(control.top > shown[2].top, 'the control is on its own row, below the last tag');
  assert.equal(control.width, 30, 'at base size, not the round size of the last pass');
  assert.equal(control.height, 30, 'at base height');
  assert.match(list.data.sections[0].tailStyle, /margin-right: calc\(100% - 30px\)/, 'an end margin keeps it on its row');
});

test('flat tags: a narrowing that never settles refuses the narrowing: the control takes its own row at base size, the last tag its full width', () => {
  const list = mount({ configuration: {} });
  list.createSelectorQuery = () => flatLayoutQuery(list, TAIL_LIST_WIDTH, naturalWidth, NEVER_SETTLES_FLAT);
  Object.assign(list.data, { defaultVisibleRows: 3, foldControlContent: 'icon' });
  const updates = countUpdates(list);
  list.data.configuration = { tags: TAIL_TITLES };
  list.rebuild();
  list._measureFold();
  assert.ok(updates.n < 60, `the passes end (${updates.n} updates)`);
  const { shown, control } = flatLayoutOf(list, TAIL_LIST_WIDTH, naturalWidth, NEVER_SETTLES_FLAT);
  assert.equal(shown[2].width, 200, 'the narrowing is refused: the tag has its full width');
  assert.equal(shown[2].height, 30);
  assert.ok(control.top > shown[2].top, 'the control is on its own row, below the last tag');
  assert.equal(control.width, 30, 'at base size, not the round size of the last pass');
  assert.equal(control.height, 30, 'at base height');
  assert.match(list.data.foldStyle, /margin-right: calc\(100% - 30px\)/, 'an end margin keeps it on its row');
});

// A titled control on its own row is as wide as its title, at base size at least (the owner's rule): the round size of a tall row is
// the joined control's, not the own row's. Its hidden sizer measures the title (`titleWidth`, 40 here), not the round size.
test('a titled control on its own row is as wide as its title, not as wide as the round size of a tall row', () => {
  const tallLast = { title: 'Tall last', style: { itemHeight: 50 } };
  const titled = { position: 'tail', content: 'title', title: 'More' };
  const list = mount({ configuration: {} });
  list.createSelectorQuery = () => layoutQuery(list, TAIL_LIST_WIDTH, naturalWidth, undefined, 40);
  list.data.configuration = tailSection(['Wide one', 'Wide two', 'Wide three', 'Hidden four', tallLast], titled);
  list.rebuild();
  list.setExpanded(0, true);
  const { shown, control } = layoutOf(list, TAIL_LIST_WIDTH, naturalWidth)[0];
  assert.equal(shown[4].height, 50, 'the last tag is taller than the base control');
  assert.ok(control.top > shown[4].top, 'the control is on its own row, below the last tag');
  assert.equal(control.width, 40, 'as wide as its title (40), not as the round size of the tall row (50)');
  assert.equal(control.height, 30, 'at base height');
});

// Flat: the title width is measured while folded, so the tall tag is in a folded row (its round size is measured there).
test('flat tags: a titled control on its own row is as wide as its title, not as wide as the round size of a tall row', () => {
  const tallLast = { title: 'Tall last', style: { itemHeight: 50 } };
  const list = mount({ configuration: {} });
  list.createSelectorQuery = () => flatLayoutQuery(list, 210, naturalWidth, undefined, 40);
  Object.assign(list.data, { defaultVisibleRows: 3, foldControlContent: 'title' });
  list.data.configuration = { tags: ['Wide one', 'Wide two', tallLast, 'Wide four'] };
  list.rebuild();
  list._measureFold();
  list._setTagsExpanded(true);
  const { shown, control } = flatLayoutOf(list, 210, naturalWidth);
  assert.equal(shown[3].height, 30, 'the last tag, Wide four, is a base row');
  assert.ok(control.top > shown[3].top, 'the control is on its own row, below the last tag');
  assert.equal(control.width, 40, 'as wide as its title (40), not as the round size of the tall tag (50)');
  assert.equal(control.height, 30, 'at base height');
});
