'use strict';

// The layout stand-in of the tail fold tests (test/tail-fold-*.test.js). It answers the component's selector queries with the
// frames a browser gives the tags: the `.cyl-items` rows of sections, the `.cyl-tc-items` rows of flat tags and the fold control
// (`.cyl-fold-tail`, `#CYLTagListFoldSizer`). The width is `view.width`, read at each query, so a test resizes by changing it.
// A flat row is aligned as its `rowAlignment` lays it out (center, trailing); a section row is leading, as its CSS is.

const path = require('node:path');
const model = require('../../packages/cyl-tag-list-miniprogram/miniprogram_dist/cyl-tag-list/model.js');
const { mount, PACKAGE } = require('./mount-tag-list.js');

// The natural width of each title used by the tail fold tests (a tag without a `width` style is this wide).
const TITLE_WIDTHS = {
  'Wide one': 200, 'Wide two': 200, 'Wide three': 200, 'Hidden four': 120, 'Hidden five': 120,
  A: 100, B: 100, C: 40, D: 100, First: 36, Long: 290, More: 100, More2: 100, Wide: 240, Next: 100,
};
const naturalWidth = (title) => TITLE_WIDTHS[title] || 0;

const TAIL_TITLES = ['Wide one', 'Wide two', 'Wide three', 'Hidden four', 'Hidden five'];
// A stand-in for a title that wraps when it is narrowed: its height at each width (the tests with `growth` only).
const NEVER_SETTLES = { 'Wide three': (width) => 200 - width };

/** The px of a declaration of a style string ("width: 160px"; "min-width" is another name), or null. The last one wins. */
function pxOf(css, name) {
  const found = [...(css || '').matchAll(new RegExp(`(?:^|;\\s*)${name}:\\s*(-?[\\d.]+)px`, 'g'))];
  return found.length ? Number(found[found.length - 1][1]) : null;
}

/** A tag's frame size: its `width` style or its natural width (never under `min-width`), its `height` or `min-height`. */
function frameOf(css, naturalWidthOf) {
  return {
    width: Math.max(pxOf(css, 'width') ?? naturalWidthOf, pxOf(css, 'min-width') ?? 0),
    height: pxOf(css, 'height') ?? pxOf(css, 'min-height') ?? 0,
    fullRow: /margin-(?:left|right):\s*calc\(100%/.test(css),
  };
}

/** A tag's frame size; a tag narrowed to `width` has the height `growth[title](width)` when the map has one. */
function tagFrameOf(css, naturalWidthOf, title, growth) {
  const frame = frameOf(css, naturalWidthOf);
  if (growth && growth[title] && frame.width < naturalWidthOf) frame.height = growth[title](frame.width);
  return frame;
}

/**
 * The frames of tags wrapped in rows: a tag stays in its row while the row (the box less one spacing) holds it. A full-row
 * tag (an end margin that fills the row) starts a row. `align` shifts each row as the CSS does (center, trailing).
 */
function wrapRows(tags, box, spacing, lineSpacing, align = 'leading') {
  const rows = [];
  let row = [];
  let left = 0;
  let top = 0;
  let line = 0;
  tags.forEach((tag) => {
    if (left > 0 && (tag.fullRow || left + tag.width + spacing > box + 0.5)) {
      rows.push(row);
      row = [];
      top += line + lineSpacing;
      left = 0;
      line = 0;
    }
    const frame = { left, right: left + tag.width, top, width: tag.width, height: tag.height, fullRow: tag.fullRow };
    row.push(frame);
    left += tag.fullRow ? box : tag.width + spacing;
    line = Math.max(line, tag.height);
  });
  if (row.length) rows.push(row);
  const container = box - spacing;
  rows.forEach((items) => {
    if (align === 'leading' || items.some((frame) => frame.fullRow)) return;
    const extent = Math.max(...items.map((frame) => frame.right)) - Math.min(...items.map((frame) => frame.left));
    const shift = align === 'center' ? (container - extent) / 2 : container - extent;
    items.forEach((frame) => { frame.left += shift; frame.right += shift; });
  });
  return rows.flat();
}

/** Per section: the frames of its shown tags, its fold control's frame (null when it shows none) and the box the tags wrap in. */
function sectionLayout(list, listWidth, growth = null) {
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

/** The frames of the flat tags (hidden tags have none: zeros), the fold control's frame and the shown tags' frames. */
function flatLayout(list, listWidth, growth = null) {
  const style = list._style();
  const align = ['center', 'trailing'].includes(style.rowAlignment) ? style.rowAlignment : 'leading';
  const shown = list.data.items.map((item, index) => index).filter((index) => !list.data.items[index].hidden);
  const tags = shown.map((index) => tagFrameOf(list.data.items[index].style, naturalWidth(list._tags[index].title),
    list._tags[index].title, growth));
  const control = list.data.canFold ? frameOf(list.data.foldStyle, 0) : null;
  const frames = wrapRows(control ? [...tags, control] : tags, listWidth + style.interitemSpacing, style.interitemSpacing,
    style.lineSpacing || 0, align);
  const drawn = list.data.items.map(() => ({ left: 0, top: 0, right: 0, height: 0 }));
  shown.forEach((index, k) => { drawn[index] = frames[k]; });
  return { tags: drawn, shown: frames.slice(0, shown.length), control: control ? frames[frames.length - 1] : null };
}

/** A selector query answered from the section layout at `view.width`. */
function sectionQuery(list, view, growth) {
  const pending = [];
  const query = {
    select: (selector) => query.selectAll(selector),
    selectAll: (selector) => ({ boundingClientRect(then) { pending.push({ selector, then }); return query; } }),
    exec(callback) {
      const layout = sectionLayout(list, view.width, growth);
      const results = pending.map(({ selector, then }) => {
        let result = [];
        const tags = /^\.cyl-item-s(\d+)$/.exec(selector);
        if (tags && layout[tags[1]]) result = layout[tags[1]].shown;
        if (selector === '.cyl-fold-tail') {
          result = Object.keys(layout).filter((index) => layout[index].control)
            .map((index) => ({ ...layout[index].control, dataset: { section: Number(index) } }));
        }
        if (selector === '.cyl-items') result = Object.keys(layout).map((index) => ({ width: layout[index].box, dataset: { section: Number(index) } }));
        if (then) then(result);
        return result;
      });
      if (callback) callback(results);
    },
  };
  return query;
}

/** A selector query answered from the flat layout at `view.width`. */
function flatQuery(list, view, growth) {
  const pending = [];
  const query = {
    select: (selector) => query.selectAll(selector),
    selectAll: (selector) => ({ boundingClientRect(then) { pending.push({ selector, then }); return query; } }),
    exec(callback) {
      const layout = flatLayout(list, view.width, growth);
      const results = pending.map(({ selector, then }) => {
        let result = null;
        if (selector === '.cyl-tc-item') result = layout.control ? [...layout.tags, layout.control] : layout.tags;
        if (selector === '.cyl-tc-items') result = { left: 0, top: 0, right: view.width };
        if (selector === '#CYLTagListFoldSizer') result = frameOf(list.data.foldSizerStyle, 0);
        if (then) then(result);
        return result;
      });
      if (callback) callback(results);
    },
  };
  return query;
}

/** Counts the setData calls of a list and throws past `cap`, so a measuring loop fails the test instead of running on. */
function counted(list, cap = 200) {
  const setData = list.setData;
  list.setDataCalls = 0;
  list.setData = function (...args) {
    this.setDataCalls += 1;
    if (this.setDataCalls > cap) throw new Error(`more than ${cap} setData calls: the measuring does not settle`);
    return setData.apply(this, args);
  };
  return list;
}

/** A sectioned list of one section of `items` drawn at `view.width`, measured and folded by the component. */
function sectionTailList(items, view, options = {}) {
  const { growth = null, defaultVisibleRows = 3, foldControl = { position: 'tail', content: 'icon' }, style = { sectionStyle: 'plain' } } = options;
  const list = counted(mount({ configuration: {} }));
  list.createSelectorQuery = () => sectionQuery(list, view, growth);
  list.data.configuration = { sections: [{ items }], defaultVisibleRows, foldControl, style };
  list.rebuild();
  return list;
}

/** A flat list of `tags` drawn at `view.width`, measured and folded by the component (as its observers do). */
function flatTagList(tags, view, options = {}) {
  const { growth = null, defaultVisibleRows = 3, listStyle = null } = options;
  const list = counted(mount({ configuration: {} }));
  list.createSelectorQuery = () => flatQuery(list, view, growth);
  Object.assign(list.data, { defaultVisibleRows, foldControlContent: 'icon' }, listStyle ? { listStyle } : {});
  list.data.configuration = { tags };
  list.rebuild();
  list._measureFold();
  return list;
}

/** The shown tags' titles of a sectioned list (its first section). */
const sectionShownTitles = (list) => list.data.sections[0].items.filter((item) => !item.hidden).map((item) => item.title);
/** The shown tags' titles of a flat list. */
const flatShownTitles = (list) => list._tags.filter((tag, index) => !list.data.items[index].hidden).map((tag) => tag.title);
/** The content width of a sectioned list's first section at `width` (the column its tags wrap in). */
const sectionContentWidth = (list, width) => model.columnAt(model.tagColumn(list.model.sections[0].style), width).width;

/** What a flat list shows: which tags are hidden, the width of each tag, and the fold control's width and state. */
const flatState = (list) => ({
  hidden: list.data.items.map((item) => !!item.hidden),
  widths: list.data.items.map((item) => pxOf(item.style, 'width')),
  foldWidth: pxOf(list.data.foldStyle, 'width'),
  canFold: list.data.canFold,
});

/** The component's definition (its lifecycles and page lifetimes), for a test that calls one of them on a mounted list. */
function definitionOf() {
  let definition;
  global.Component = (def) => { definition = def; };
  const file = path.join(PACKAGE, 'cyl-tag-list', 'cyl-tag-list.js');
  delete require.cache[require.resolve(file)];
  require(file);
  delete global.Component;
  return definition;
}

module.exports = {
  TAIL_TITLES,
  NEVER_SETTLES,
  naturalWidth,
  pxOf,
  frameOf,
  wrapRows,
  sectionLayout,
  flatLayout,
  sectionTailList,
  flatTagList,
  sectionShownTitles,
  flatShownTitles,
  sectionContentWidth,
  flatState,
  definitionOf,
};
