/**
 * `cyl-tag-list`: the Mini Program port of the core's `CYLTagListView`. As on iOS, Android and HarmonyOS, one view has
 * two ways to be filled:
 *
 * - Sections: the configuration dictionary of `CYLTagListView(configuration:)`, the Flutter plugin and the React Native
 *   component (model.js), drawn with `tagLayout` and CYLTabBarController's cyl-animated-item icons.
 * - Flat tags: the `tags` property and the tag methods (`addTag(_:)`, `setTags`, editing, renaming, deleting, dragging,
 *   the word picker, the cache), the core's CYLTagListView filled the android-tagview way, also with the AndroidTagView
 *   TagContainerLayout options (tag-model.js). The flat tags are one section of the list (section 0, keys "0-<index>"):
 *   used when the configuration has no `sections`.
 *
 * A Mini Program cannot host the native iOS / Android view, so this component draws the list itself with the same rules.
 *
 * Long press (docs/tag-long-press-action.md): the configuration's `longPressAction` ("callout", "report", "none", "reorder",
 * or an array: the first that can begin wins) or the property
 * `longPressAction` decides what a long press on an item does: a callout with the item's `subtitle` (a small bubble with an
 * arrow), a drag that reorders (flat tags only, with `allowsReordering` or while editing; the default of flat tags is
 * ["reorder", "report"]), or only the event `taglongpress` {section, item, title, subtitle}, which every long press sends (except "none"; a drag only when it did not move).
 * A tap, a fold, a rebuild, a scroll (`onScroll()`, which the page calls from its scroller's `bindscroll` or `onPageScroll`)
 * or another long press hides the callout; `dismissCallout()` does too. The callout goes below the tag when it would cover
 * the section header (the core's `placesBelow`). WeChat sends no tap for the
 * release of a long press.
 *
 * Sections. Properties: `configuration`, `animationSpeed` (0, the default, uses each section's `style.animationSpeed`;
 * above 0 overrides it, as `CYLTagListView.animationSpeed`), `animationLoops`, `longPressAction`.
 * Methods (through `selectComponent`): `playAll()`, `playItems(keys)`, `selectedItems()`, `setSelectedItems(keys)`,
 * `setExpanded(section, expanded)`, `isSectionExpanded(section)`, `contentHeight()`, `cellMetrics()`, `dismissCallout()`.
 * Events: `tagtap` {section, item, title, selected, sectionTitle}, `taglongpress` {section, item, title, subtitle},
 * `selectionchange` {keys, items: [{section, item, title}]}, `foldchange` {sections}, `contentheightchange` {height}.
 * A section with `showsClearButton: true` (a key of the section in `configuration.sections`) shows a trash button at the
 * trailing end of its header (style keys `clearButtonImage`, `clearButtonColor`): `clearbuttontap` {section, sectionTitle};
 * the host clears the section's data, as `menu(_:didTapClearButtonInSection:)`. The configuration's `title` is drawn over
 * flat tags as well.
 * Every icon is drawn by CYLTabBarController's cyl-animated-item (../cyl-animated-item, vendored by commit). Animations
 * play in the engine components the app gives as the abstract nodes `cyl-lottie-view`, `cyl-pag-view`, `cyl-rive-view`
 * and `cyl-svga-view` (generic:cyl-lottie-view="…"; forwarded to cyl-animated-item), with the files the app registers
 * with animations.js `configure()`; a GIF is drawn by `<image>`. Without an engine a tag shows its symbol or image.
 *
 * Flat tags. One section of tags laid out in rows (flex wrap: the rows of `CYLCollectionViewLeftAlignedLayout`, aligned
 * by `rowAlignment`). Properties: `tags` (CYLTag objects, tag-model.makeTag; a tag's `subtitle` is its callout text),
 * `listStyle` (a tag-model style: defaultStyle(), tagCloudStyle(), tagContainerStyle(), wordPickerStyle()), `colorTheme`,
 * `allowsTapping`, `removesItemsOnDelete`, `allowsReordering`, `selectionMode`, `allowsEmptySelection`,
 * `defaultTagImage`, `containerBorderWidth` / `Color` / `CornerRadius`, `showsSectionHeaders` + `sectionTitle`.
 * Setting `tags` replaces the tags (`replaceTags`); the methods below change them as the core's do. `selectedItems()` and
 * `setSelectedItems(keys)` use the keys "0-<index>".
 *
 * Events of flat tags (the core's handlers): `tagtap` {position, tag} (tagClickHandler), `tagdelete` {position, tag}
 * (tagDeleteHandler, after the tag was removed unless `removesItemsOnDelete` is false), `taglongpress` {position, tag}
 * (tagLongPressHandler), `tagmove` {from, to} (tagMoveHandler), `selectedtagdrag` {position, tag}
 * (selectedTagDragHandler), `reorderingchange` {reordering}, `contentchange` after the tags changed.
 *
 * Editing mode (iOS `CYLTagListView.setEditing(_:animated:)`): `editing` (or `setEditing(true)`) shows every enabled
 * tag's delete indicator, lets tags be dragged, makes a tap report (`tagtap`) without changing the selection, and shows
 * the add control below the tags (`showsAddItemViewWhileEditing`); `editingchange` {editing} follows, and a submitted
 * name is `requestnewitem` {name, position} (the host adds it, as iOS's `menu(_:didRequestNewItemWithName:at:)`).
 * With `cachePolicy` ('database', 'userDefaults', 'sandboxFile'; 'none' by default) and `cacheName`, the titles are
 * saved after each edit while editing (`cachedTitles()` reads them back, `saveToCache()` saves now; cache.js).
 *
 * Network sync (iOS 3fc2c23b): leaving editing sends `editingfinish` {titles} (the edited titles by cache key, "0",
 * already saved) for the host to upload; `setRemoteSource(source)` (an object with `fetchSectionsWithKeys(keys,
 * callback(sections, error))`) and `loadPolicy` ('cacheThenNetwork' by default, 'cacheFirst', 'networkFirst') drive
 * `loadSections(keys, completion(sections, origin))`; downloads are saved to the cache first.
 *
 * Renaming (iOS 990cf115): with `supportsRenamingItems`, every enabled tag shows an edit icon before its cross while
 * editing; a tap on it (or on the title, `renamesOnTitleTapWhileEditing`) starts renaming (`beginRenaming(position)`):
 * the add field shows the title and its submit renames the tag, then `tagrename` {position, title, tag}; or a host's
 * editor set with `setRenameRequestHandler(fn(position, title))` gets it, finishing with `finishRenaming(title)` or
 * `cancelRenaming()`. A tag's id (`identifier`, else its title) is kept by reordering and renaming: `cachedItems()`,
 * `editableSectionItems()`, `editingfinish` {titles, items} and `loadItems(keys, completion(items, origin))` (with the
 * remote source's `fetchItemsWithKeys`). `showsClearButton` puts a trash button in the header: `clearbuttontap`
 * {section: 0}.
 *
 * Folding (iOS `defaultVisibleRows` + `CYLMenuFoldControl` tail): with `defaultVisibleRows` > 0 the tags show that
 * many rows with a fold control (a chevron, `foldControlContent` 'icon' / 'title' / 'titleAndIcon') as the last tag;
 * a tap on it (or `setExpanded(true)`) shows every tag, the control then folding them again; `foldchange` {canFold,
 * expanded}. Editing shows every tag, as iOS.
 *
 * Word picker (iOS 选词填入): `setTagsWithCharactersOfText(text)` (one tag per character, keeps `selectionMode`),
 * `selectedText()`, `selectItemsFrom(start, end)`, and `allowsSmearSelection`: a drag that starts on a tag selects every
 * tag from it to the one under the finger (or deselects them when it started on a selected one); a tap still toggles;
 * `selectionchange` {positions}; `smearingchange` {smearing} when a smear starts and ends, so a host holds its
 * <scroll-view> meanwhile (catching touchmove alone does not stop native scrolling). Needs `selectionMode` 'multiple';
 * `tagModel.wordPickerStyle()` is the matching look.
 */
const model = require('./model.js');
const tagModel = require('./tag-model.js');
const animations = require('./animations.js');
const locale = require('../locale.js');
const theme = require('./theme.js');
const { coreString } = require('../core-strings.js');
const { CYLTagListStore, loadSections, loadItems } = require('./cache.js');
const { coreIconStyle, coreImages } = require('./editing-icons.js');
const { listPatch } = require('./data-patch.js');
const { cylEngineMethod } = require('../cyl-animated-item/cyl_engine_methods.js');
const { cylAnimationDidStart } = require('../cyl-animated-item/cyl_animation_events.js');
const { CYL_ANIMATED_ITEM_PLACEHOLDER } = require('../cyl-animated-item/cyl_animated_item_model.js');

// A 1 x 1 transparent PNG: what a tag with a saved frame and no image shows while its animation loads.
const TRANSPARENT_IMAGE = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

/** The lottie instance of a cyl-animated-item's engine (`currentFrame`, `totalFrames`), or null. */
function lottieAnimation(icon) {
  const method = cylEngineMethod(icon.selectComponent?.('#cyl-animated-item-engine'), 'cylLottieAnimation');
  return method ? method() : null;
}

/** Issue #9: lists with more tags than this draw only the sections near the screen. */
const WINDOW_MIN_TAGS = 2000;
/** The tags drawn first, before the observer reports what is near the screen. */
const WINDOW_FIRST_TAGS = 300;
/**
 * What an animated tag counts as in `WINDOW_FIRST_TAGS` (issue #9): its player (Lottie, PAG, Rive, SVGA, GIF) costs far
 * more than a title. The animations screen ×100 (sections of about four animated tags) started about 300 players at
 * once and took 29 s to load in DevTools; the observer adds the sections near the screen afterwards.
 */
const WINDOW_ANIMATED_TAG_COST = 10;
/**
 * The most bytes of tags one `setData` part carries (WeChat refuses one over 1 MB). Issue #9: each `setData` also costs
 * in proportion to the tags already drawn (about 60 ms with 1,000 drawn tags in DevTools, 4 ms with 100), so a part is
 * as large as allowed rather than a fixed count: a section of 1,000 compact tags goes in one part.
 */
const SET_DATA_CHUNK_BYTES = 400 * 1024;
/** The fewest tags in a part, whatever their size. */
const SET_DATA_MIN_CHUNK_ITEMS = 50;
/**
 * Issue #9, a windowed list that folds (`defaultVisibleRows` > 0): how many of a long section's first tags are drawn to
 * find its rows, and while it is folded. Drawing all of them (1,000) to measure showed the whole section for several
 * seconds before it folded, and kept sending every hidden tag (PR #74, WeChat DevTools run of 2026-12-11). The count
 * is per visible row, with a floor; a section whose first tags all fit in the visible rows is drawn in full instead.
 */
const FOLD_PROBE_ITEMS_PER_ROW = 20;
const FOLD_PROBE_MIN_ITEMS = 40;
/** Milliseconds without `onScroll()` that end a scroll (`pausesAnimationsWhileScrolling`). */
const SCROLL_END_DELAY = 150;
/**
 * Issue #9: how many animations held back during a scroll are handed to their icons in one update after it ends, and the
 * pause between two updates (ms). Every icon loads its file and builds its player in the logic thread: in WeChat
 * DevTools 28 animated tags drawn with their animations blocked it for 6 s (about 215 ms each), and 0.35 s with the
 * animations held back. Two per update keeps a block under half a second; a new scroll stops the hand-out.
 */
const DEFERRED_ANIMATIONS_PER_STEP = 2;
const DEFERRED_ANIMATION_STEP_DELAY = 60;
/** A section box's height per tag before any section was measured (about four tags per 40 px row). */
const ESTIMATED_HEIGHT_PER_TAG = 10;
/**
 * Rule B of the tail control (its height is the tallest tag of its row): how many times the rows are drawn again with the
 * height they measured, after a change (a tag narrowed beside the control may wrap and grow its row).
 */
const TAIL_MEASURE_PASSES = 3;

/** A tag's fields that only its icon slot reads (`iconKind !== 'none'` in cyl-tag-list.wxml). */
const ICON_FIELDS = new Set(['styleSpeed', 'animationContentMode', 'glyph', 'animationUrl', 'iconSrc', 'iconEnabled', 'gifFirstFrame', 'gifLastFrame',
  'gifDuration', 'autoplay', 'subclassIconColor', 'subclassSelectedIconColor', 'subclassDisabledIconColor', 'builtInIconColor',
  'builtInSelectedIconColor', 'builtInDisabledIconColor', 'glyphColor', 'animationData', 'slotStyle', 'iconWidth',
  'iconHeight', 'iconSize', 'iconStyle', 'glyphSize']);
/** Fields the template reads only when set (`wx:if`, `wx:for`, `!item.hidden`): left out when empty or false. */
const OPTIONAL_FIELDS = new Set(['titleTextStyle', 'spacerStyle', 'sizers', 'hidden', 'height']);

/**
 * Issue #9: a drawn tag as a windowed list sends it, about a third of the full view. WeChat's `setData` costs grow with
 * the component's data (a 1 KB patch took 76 ms with 1,000 drawn tags of 1.1 KB each in DevTools), so a windowed list
 * leaves out what the template does not read: the icon fields of a tag without an icon and the empty optional fields.
 * The cell style, the same for most tags, is an index (`cs`) into `cellStyles` (`styles`, extended here).
 */
function compactItem(view, styles) {
  const item = {};
  for (const key of Object.keys(view)) {
    const value = view[key];
    if (key === 'cellStyle') continue;
    if (view.iconKind === 'none' && ICON_FIELDS.has(key)) continue;
    if (OPTIONAL_FIELDS.has(key) && (!value || (Array.isArray(value) && !value.length))) continue;
    item[key] = value;
  }
  let index = styles.indexOf(view.cellStyle);
  if (index < 0) {
    index = styles.length;
    styles.push(view.cellStyle);
  }
  item.cs = index;
  return item;
}

/** The section the flat tags are: their keys are "0-<index>", as `selectedItems` on every platform. */
const TAGS_SECTION = 0;

/**
 * `reorderingchange` and `smearingchange` bubble and cross component boundaries, so a container that is an ancestor in
 * the host's template (through a slot), such as a page's single scroller, hears when a drag or a smear starts and ends
 * and turns its own scrolling off meanwhile.
 */
const GESTURE_EVENT = { bubbles: true, composed: true };

/** How far a press moves before it counts as a drag rather than a long press (`dragThreshold`). */
const DRAG_THRESHOLD = 8;

let nextKey = 1;

/** How many of these tags fit in `bytes` (default one `setData` part), from the size of the first ones. */
function chunkItemsOf(items, bytes = SET_DATA_CHUNK_BYTES) {
  const sample = items.slice(0, 20);
  const perItem = Math.max(1, JSON.stringify(sample).length / Math.max(1, sample.length));
  return Math.max(SET_DATA_MIN_CHUNK_ITEMS, Math.floor(bytes / (perItem * 1.25)));
}

/** True for an item list longer than its share of the first `setData` part (issue #9). */
function isTooLong(items, bytes) {
  return Array.isArray(items) && items.length > chunkItemsOf(items, bytes);
}

/** The item lists in one `setData` entry as [path, items]: every section's items for `sections`, else a key ending in `.items`. */
function itemListsOf(key, value) {
  if (key === 'sections' && Array.isArray(value)) return value.map((section, i) => [`sections[${i}].items`, section?.items]);
  return [[key, key.endsWith('.items') ? value : null]];
}

/** The entry's value with every long item list cut to its share (`bytes`) of the first part. */
function firstChunkOf(key, value, bytes) {
  const cut = (items) => items.slice(0, chunkItemsOf(items, bytes));
  if (key !== 'sections') return cut(value);
  return value.map((section) => (isTooLong(section?.items, bytes) ? { ...section, items: cut(section.items) } : section));
}

/** The rest of one long item list, from `first`, as `setData` parts by item paths ("sections[0].items[300]"). */
function laterChunksOf(path, items, first) {
  const chunks = [];
  const size = chunkItemsOf(items);
  for (let start = first; start < items.length; start += size) {
    const chunk = {};
    items.slice(start, start + size).forEach((item, i) => { chunk[`${path}[${start + i}]`] = item; });
    chunks.push(chunk);
  }
  return chunks;
}

function keyed(tag) {
  return { ...tag, _key: nextKey++ };
}

function publicTag(tag) {
  const copy = { ...tag };
  delete copy._key;
  return copy;
}

/** The core's localized fold titles (CYLMenuExpand / CYLMenuCollapse) when the string tables have them. */
function foldTitle(control, expanded) {
  if (expanded && control.collapseTitle) return control.collapseTitle;
  if (!expanded && control.title) return control.title;
  if (typeof locale.tc === 'function') {
    const k = expanded ? 'CYLMenuCollapse' : 'CYLMenuExpand';
    const text = locale.tc(k);
    if (text && text !== k) return text;
  }
  return model.foldTitle(expanded);
}

/** The callout's font size, line height factor, paddings and line limit (the wxss .cyl-callout). */
const CALLOUT_FONT_SIZE = 13;
const CALLOUT_LINE_HEIGHT = 1.35;
const CALLOUT_VERTICAL_PADDING = 16;
const CALLOUT_HORIZONTAL_PADDING = 24;
const CALLOUT_MAX_LINES = 3;
/** The average glyph width as a fraction of the font size (the same estimate the bubble's width uses). */
const CALLOUT_GLYPH_WIDTH = 0.9;

/** The bubble's estimated height for a text of `length` characters in a bubble `width` wide. */
function calloutHeight(width, length) {
  const room = width - CALLOUT_HORIZONTAL_PADDING;
  const lines = Math.min(CALLOUT_MAX_LINES, Math.max(1, Math.ceil(length * CALLOUT_FONT_SIZE * CALLOUT_GLYPH_WIDTH / room)));
  return lines * CALLOUT_FONT_SIZE * CALLOUT_LINE_HEIGHT + CALLOUT_VERTICAL_PADDING;
}

/** The window's height, or no limit when it cannot be read. */
function windowHeight() {
  try {
    return (wx.getWindowInfo ? wx.getWindowInfo() : wx.getSystemInfoSync()).windowHeight || Infinity;
  } catch (error) {
    return Infinity;
  }
}

/** The user's font size setting of WeChat against its standard 16 px (1 when unknown): what `normalize` scales fonts by. */
function fontScale() {
  const read = typeof wx === 'undefined' ? null : wx.getAppBaseInfo || wx.getSystemInfoSync;
  if (typeof read !== 'function') return 1;
  try {
    const size = read.call(wx).fontSizeSetting;
    return size > 0 ? size / 16 : 1;
  } catch (error) {
    // The setting cannot be read: the standard size, and the reason for whoever looks at the console.
    console.warn('cyl-tag-list: the font size setting is unavailable', error);
    return 1;
  }
}

/**
 * An item's own style over its section's; with an own image size (`keepsImageSize`, once measured) that size replaces the style's.
 * No tag is narrower than its section's least width (the tail control's base width, or a title's), its own style too.
 */
function itemStyleOf(item, sectionStyle, ownSize) {
  const own = item.style || sectionStyle;
  const style = ownSize ? { ...own, imageSizeWH: ownSize } : own;
  const least = sectionStyle.minimumTagSizeWH.width;
  return least > style.minimumTagSizeWH.width ? { ...style, minimumTagSizeWH: { ...style.minimumTagSizeWH, width: least } } : style;
}

function pixelRatio() {
  try {
    return (wx.getWindowInfo ? wx.getWindowInfo() : wx.getSystemInfoSync()).pixelRatio || 2;
  } catch (error) {
    return 2;
  }
}

Component({
  properties: {
    configuration: { type: Object, value: {}, observer: 'rebuild' },
    // Any type, not Number: a page whose speed is not set yet (`{{controls.speed}}` of an empty object) passes undefined,
    // which a Number property reports as a type warning; anything not above 0 uses the style's speed anyway.
    animationSpeed: { type: null, value: 0 },
    animationLoops: { type: Boolean, value: false },
    // What a long press does (a name or an array of names); null: the configuration's `longPressAction`, else a report
    // (flat tags: a drag where they reorder, else a report).
    longPressAction: { type: null, value: null },
    // Flat tags (used when the configuration has no `sections`).
    tags: { type: Array, value: [] },
    listStyle: { type: Object, value: null },
    colorTheme: { type: String, value: 'none' },
    // 'system' (default) follows the system theme; 'light' or 'dark' forces the list's defaults and callout, and its
    // tags' icon component, as iOS overrideUserInterfaceStyle does.
    userInterfaceStyle: { type: String, value: 'system' },
    allowsTapping: { type: Boolean, value: true },
    removesItemsOnDelete: { type: Boolean, value: true },
    allowsReordering: { type: Boolean, value: false },
    selectionMode: { type: String, value: 'none' },
    allowsEmptySelection: { type: Boolean, value: true },
    defaultTagImage: { type: String, value: '' },
    containerBorderWidth: { type: Number, value: 0 },
    containerBorderColor: { type: String, value: '' },
    containerCornerRadius: { type: Number, value: 0 },
    showsSectionHeaders: { type: Boolean, value: false },
    sectionTitle: { type: String, value: '' },
    editing: { type: Boolean, value: false },
    showsAddItemViewWhileEditing: { type: Boolean, value: true },
    cachePolicy: { type: String, value: 'none' },
    cacheName: { type: String, value: 'CYLTagListView' },
    loadPolicy: { type: String, value: 'cacheThenNetwork' },
    supportsRenamingItems: { type: Boolean, value: false },
    renamesOnTitleTapWhileEditing: { type: Boolean, value: true },
    showsClearButton: { type: Boolean, value: false },
    defaultVisibleRows: { type: Number, value: 0 },
    allowsSmearSelection: { type: Boolean, value: false },
    // While the tags are editing, and during a drag, the tags catch touchmove (`scrollLocked`). In WeChat's render layer
    // a catch binding only stops the event from bubbling: it does NOT stop native scrolling (a fast swipe on a tag still
    // scrolls, which is wanted). The only real lock is the HOST's: put the list in a <scroll-view> (not a page that
    // scrolls: a page with `min-height: 100vh` and taller content is itself the scroller, and nothing holds it) and set
    // its scroll-y to false on `reorderingchange` {reordering: true} (and `smearingchange` {smearing: true} for the word
    // picker), back on false; give the page `"disableScroll": true`. On by default.
    disablesScrollingWhileReordering: { type: Boolean, value: true },
    // Issue #9 (`CYLTagListView.pausesAnimationsWhileScrolling`): the animated icons pause on their frame while the list
    // scrolls and go on from it when the scroll ends. The list hears a scroll through `onScroll()`, which the page calls
    // from `onPageScroll` or its scroller's `bindscroll`; a page that never calls it keeps its icons playing. The
    // players draw from the logic thread, which also serves `setData`: with a few hundred playing while new sections were
    // drawn, the thread answered 2-3 times a second (WeChat DevTools, the example's animations 100 times). On by default.
    pausesAnimationsWhileScrolling: { type: Boolean, value: true },
    foldControlContent: { type: String, value: 'icon' },
    foldControlColor: { type: String, value: '' },
    // The tail control's least width in px; 0 (or less than the tag height) keeps it round.
    foldControlMinimumWidth: { type: Number, value: 0 },
  },

  data: {
    // The footer's chevron: the core's image in the footer's text color.
    footerChevronStyle: coreIconStyle('cyl_fold_chevron', 'currentColor'),
    sections: [],
    // Issue #9: the cell styles of a windowed list's tags (`item.cs` indexes it; see compactItem).
    cellStyles: [],
    foldPosition: 'none',
    foldContent: 'title',
    foldColor: '#808080',
    // The fold chevron turns when expanded (foldControl `rotatesImageWhenExpanded`, true by default).
    foldRotates: true,
    // The fold control's own icon (`foldControl.image`); '' draws the chevron.
    foldImage: '',
    // The title above every section (`title`, `titleImage`, `titlePosition`, `titleStyle`), or null.
    listTitle: null,
    backgroundStyle: '',
    // Right to left (style key `direction`): the list's CSS direction is in backgroundStyle, this selects the mirrored wxss rules.
    rtl: false,
    // 'cyl-light' or 'cyl-dark' while userInterfaceStyle forces a mode (the callout's style sheet).
    interfaceClass: '',
    // The fold / More control's capped font size (header and footer controls).
    foldFontStyle: '',
    // The long-press callout {text, left, top, arrow, below}, or null.
    callout: null,
    // Flat tags: shown instead of the sections.
    flat: false,
    items: [],
    list: {},
    ripples: {},
    deleteLabel: '',
    isEditing: false,
    // A drag is in progress and scrolling is held (`disablesScrollingWhileReordering`).
    scrollLocked: false,
    showsAddItem: false,
    addText: '',
    addPlaceholder: '',
    addTitle: '',
    renameLabel: '',
    clearLabel: '',
    clearImage: '',
    clearMaskStyle: '',
    clearStyle: '',
    renamingIndex: -1,
    canFold: false,
    expanded: false,
    foldTitle: '',
    foldStyle: '',
    foldSizerStyle: '',
    tagsFoldContent: 'icon',
  },

  observers: {
    tags(tags) {
      this._tagsSet = true;
      this._markTagInput();
      this._tags = (tags || []).map(keyed);
      this._selection = [];
      this._render(true);
    },
    'listStyle, colorTheme, defaultTagImage, containerBorderWidth, containerBorderColor, containerCornerRadius'() {
      this._markTagInput();
      this._render(false);
    },
    userInterfaceStyle(style) {
      this.setData({ interfaceClass: style === 'light' || style === 'dark' ? `cyl-${style}` : '' });
      this.rebuild();
    },
    editing(value) {
      this.setEditing(value);
    },
    'cachePolicy, cacheName'(policy, name) {
      this._cache = CYLTagListStore.cache(policy, name);
    },
    showsAddItemViewWhileEditing() {
      this._updateAddItem();
    },
    'supportsRenamingItems, renamesOnTitleTapWhileEditing'() {
      this._render(false);
    },
    'showsClearButton, sectionTitle'() {
      this._updateClearButton();
    },
    'defaultVisibleRows, foldControlContent, foldControlColor, foldControlMinimumWidth'() {
      this._render(false);
      this._measureFold();
    },
  },

  lifetimes: {
    created() {
      this._initTags();
    },
    attached() {
      this.expanded = {};
      if (!this._tags) this._initTags();
      this.setData({
        deleteLabel: coreString('CYLMenuDeleteTag'),
        addPlaceholder: locale.tc('CYLMenuAddTagPlaceholder'),
        addTitle: locale.tc('CYLMenuAddTag'),
        renameLabel: locale.tc('CYLMenuRenameTag'),
      });
      this._updateClearButton();
      this._cache = CYLTagListStore.cache(this.data.cachePolicy, this.data.cacheName);
      // The initial tags, when the observer has not run for them.
      if (!this._tagsSet) this._tags = (this.data.tags || []).map(keyed);
      if (this._tags.length || this.data.listStyle) this._markTagInput();
      this.rebuild();
      // The defaults follow dark mode: build again when the system theme changes.
      this.stopThemeChanges = theme.onChange(() => this.rebuild());
    },
    detached() {
      this._detached = true;
      if (this._scrollEndTimer) clearTimeout(this._scrollEndTimer);
      if (this._deferredTimer) clearTimeout(this._deferredTimer);
      if (this.stopThemeChanges) this.stopThemeChanges();
      this._stopWindow();
    },
  },

  pageLifetimes: {
    resize() {
      // The tail control was measured at the old width: a refusal, a narrowing or a height of that width is measured again.
      this._tailPasses = 0;
      this._tailRefused = false;
      this._tailRowHeight = 0;
      this._tailOwnRow = false;
      this.tailRefused = {};
      this.tailRowHeights = {};
      if (this._usesTags()) {
        this._render(false);
        if (this._tags && this._tags.length) this._measureFold();
        return;
      }
      this.rows = null;
      this.fullSections = new Set();
      if (this.model) this.render(true);
    },
  },

  methods: {
    /** Whether the configuration has `sections` (an empty array counts). */
    _hasSections() {
      const configuration = this.data.configuration;
      return !!configuration && Array.isArray(configuration.sections);
    },

    /**
     * Whether the list shows the flat tags: its configuration has no `sections` and the host gave flat input (the
     * `tags` or `listStyle` property, or a tag method). A list whose configuration is still empty shows nothing.
     */
    _usesTags() {
      return !this._hasSections() && (!!this._hasTagInput || !!this._configuredTags());
    },

    /** The configuration's `tags` (strings or `CYLTagItemKey` dictionaries), or null. */
    _configuredTags() {
      const configuration = this.data.configuration;
      return configuration && Array.isArray(configuration.tags) ? configuration.tags : null;
    },

    /** The host uses the flat tags. */
    _markTagInput() {
      this._hasTagInput = true;
    },

    _initTags() {
      this._tags = [];
      this._selection = [];
      this._pressed = -1;
      this._dragging = null;
      this._rippleId = 1;
      this._editing = false;
      this._cache = null;
      this._remoteSource = null;
      this._renaming = -1;
      this._renameRequestHandler = null;
      this._expanded = false;
      this._fold = { canFold: false, visible: [] };
    },

    rebuild() {
      this.dismissCallout();
      if (this._usesTags()) {
        // The configuration's `tags` fill the flat list unless the host set the `tags` property (`CYLTagListKey.tags`).
        // A rebuild for another reason (the system theme changed) keeps the user's selection: it starts again only when
        // the configured tags are other tags (PR #76 review).
        const configured = !this._tagsSet && this._configuredTags();
        if (configured && JSON.stringify(configured) !== this._configuredTagsJSON) {
          this._configuredTagsJSON = JSON.stringify(configured);
          this._tags = configured.map((tag) => keyed(tagModel.tagFromConfiguration(tag)));
          this._selection = [];
        }
        this._flatTitle = this._flatListTitle();
        this._render(false);
        return;
      }
      if (!this._hasSections()) {
        // Nothing to show yet (no sections, no flat tags): nothing is drawn or measured.
        this.model = model.normalize(this.data.configuration, { pixelRatio: pixelRatio(), fontScale: fontScale(), dark: theme.isDark(this.data.userInterfaceStyle) });
        this.selection = [];
        if (this.data.flat || this.data.sections.length || this.data.listTitle) {
          this.setData({ flat: false, sections: [], items: [], backgroundStyle: '', listTitle: null });
        }
        return;
      }
      if (this.data.flat) this.setData({ flat: false, items: [] });
      this.model = model.normalize(this.data.configuration, { pixelRatio: pixelRatio(), fontScale: fontScale(), dark: theme.isDark(this.data.userInterfaceStyle) });
      this.selection = this.model.selectedItems.slice();
      this.rows = null;
      this.tailTitleWidths = {};
      this.tailRowHeights = {};
      this.tailRefused = {};
      this._tailRowHeight = 0;
      this._tailPasses = 0;
      this.rowBoxes = {};
      this.fullSections = new Set();
      this.expanded = this.expanded || {};
      this._startWindow();
      this.render(true);
    },

    /**
     * Builds the view data; with `remeasure`, shows every item and measures the rows again. Without it only the changed
     * paths of `sections` are sent (a tap, a fold, a selection from code), not every tag again (issue #9).
     */
    render(remeasure) {
      const m = this.model;
      this.itemPaths = {};
      const live = this.liveSections;
      // Issue #9: a windowed list sends compact tags whose cell style is an index into `cellStyles`.
      let styles = null;
      if (live) styles = remeasure ? [] : (this.data.cellStyles || []).slice();
      const stylesBefore = styles ? styles.length : 0;
      // Issue #9 (`pausesAnimationsWhileScrolling`): a tag drawn while the list scrolls shows its still image, and gets
      // its animation after the scroll, a few tags per update. An icon that has its animation keeps it.
      const load = { before: this._animatedKeys || new Set(), now: new Set(), budget: Infinity, deferred: 0 };
      if (this._scrolling) load.budget = 0;
      else if (this._deferredAnimations > 0) load.budget = DEFERRED_ANIMATIONS_PER_STEP;
      // A selected tag rests on the last frame: its saved frame is dropped, also when it has no component (its section is
      // off the screen), since it may be deselected before it gets one.
      this.selection.forEach((key) => this._heldFrames?.delete(key));
      // Whether the list's title is the header of the first board (model.titleIsBoardHeader): known with the first section.
      let titleIsBoardHeader = false;
      const sections = m.sections.map((section, sectionPosition) => {
        // The tail control (Rule B): as high as its row (`_tailHeight`: the base tag height until the row was measured), and as wide as
        // that (tailMinimumWidth). No tag is narrower than the control at its base height, in every section, folding or not.
        const tail = m.foldControl.position === 'tail';
        const baseHeight = model.listTagHeight(m, section.style);
        const controlHeight = tail ? this._tailHeight(section.index, baseHeight) : baseHeight;
        const tailWidth = tail ? model.tailMinimumWidth(controlHeight, m.foldControl.minimumWidth) : 0;
        const baseWidth = tail ? model.tailMinimumWidth(baseHeight, m.foldControl.minimumWidth) : 0;
        const style = baseWidth > section.style.minimumTagSizeWH.width
          ? { ...section.style, minimumTagSizeWH: { ...section.style.minimumTagSizeWH, width: baseWidth } } : section.style;
        // A titled control grows with its title, measured from a hidden copy: the tags are at least that wide too. The
        // control's own style keeps `tailWidth`, so the measured width does not feed back into the copy.
        const titledTail = m.foldControl.position === 'tail' && m.foldControl.content !== 'icon';
        const titleWidth = titledTail ? this.tailTitleWidths?.[section.index] || 0 : 0;
        const tagsStyle = titleWidth > style.minimumTagSizeWH.width
          ? { ...style, minimumTagSizeWH: { ...style.minimumTagSizeWH, width: titleWidth } } : style;
        // Issue #9: a section far from the screen is a box of its (measured or estimated) height, with no tags.
        const placeholder = !!live && !live.has(section.index);
        const rows = this.rows && this.rows[section.index];
        const expanded = !!this.expanded[section.index];
        // With the control as the last tag, the last shown row gives it room; its last tag may be narrowed (`foldState`).
        const fit = tailWidth && this.rowBoxes?.[section.index]
          ? {
            ...this.rowBoxes[section.index],
            tailWidth: Math.max(tailWidth, titleWidth),
            // The control beside a row is as wide as the row's tallest tag is high, at least its drawn height: the tags' heights come
            // from the measuring with every tag shown, so the visible tags do not change the control's size, and the control follows
            // the tags that leave the row (`foldState`). A narrowed tag that grows still grows the control (the passes refuse it).
            tailWidthOf: (height) => Math.max(model.tailMinimumWidth(Math.max(height, controlHeight), m.foldControl.minimumWidth), titleWidth),
            tagMinimum: tagsStyle.minimumTagSizeWH.width,
            spacing: style.interitemSpacing,
            titles: section.items.map((item) => item.title),
          } : null;
        let fold = rows && !remeasure ? model.foldState(m, rows, expanded, fit) : { canFold: false, visible: [] };
        // A narrowing that did not settle (`_measureTailRows`) is refused while folded: the control takes its own row at base size.
        if (fold.canFold && !expanded && this.tailRefused?.[section.index]) fold = { ...fold, narrowed: undefined, tailOwnRow: true };
        // A section with no header (no shown title, no header fold control) keeps the section's top inset above its board.
        // A section's clear button (section key `showsClearButton`) is in its header, so it shows one also without a title.
        const showsHeader = model.sectionShowsHeader(m, section);
        const clearParts = this._sectionClearParts(style, section, showsHeader);
        const hasHeader = showsHeader
          || (fold.canFold && m.foldControl.position === 'headerTrailing');
        const headerIcon = m.showsSectionHeaders && section.image
          ? model.iconContent({ image: section.image, enabled: true }, 'normal', style, null) : null;
        const titleIsHeader = sectionPosition === 0 && model.titleIsBoardHeader(m, hasHeader);
        if (sectionPosition === 0) titleIsBoardHeader = titleIsHeader;
        // A section without items draws no board (the model's items: a placeholder or a partly drawn section still has its own).
        const layout = model.sectionLayout(style, { hasHeader, titleIsHeader, hasItems: section.items.length > 0 });
        // The control's style at a height and a width. On its own row (`fold.tailOwnRow`) it is at base size and fills its row with
        // an end margin, so it stays there.
        const tailCss = (height, width, ownRow) => model.tagLayout(style, { title: 'x', enabled: true }, 'normal', { kind: 'none' },
          style.interitemSpacing, style.lineSpacing, height).cellStyle
          + (width ? `; min-width: ${width}px; justify-content: center` : '')
          // Icon only: exactly that wide, without the tag's side padding, so it is round.
          + (width && m.foldControl.content === 'icon' ? `; width: ${width}px; padding-left: 0; padding-right: 0` : '')
          + (ownRow && width ? `; ${model.tailOwnRowMargin(style, width)}` : '')
          // The More tag follows the tag's font size, capped (the system font size scales the text up).
          + `; ${model.foldControlFontCSS(m.foldControl.font ? m.foldControl.font.size : style.normal.font.size, m.foldControl.font)}`;
        // A titled control's hidden sizer measures its title at base size (at least), so an own row is as wide as its title and not
        // as the round size of a tall row. Joined to its row, the control is the round size (`tailRoundStyle`).
        const tailSizerStyle = tailCss(baseHeight, baseWidth, false);
        const tailRoundStyle = tailCss(controlHeight, tailWidth, false);
        // On its own row the control is at least as wide as its title (`titleWidth`, at least base), so its end margin fills the row
        // exactly and it never overflows it. Joined to its row it is the round size, wider when its title is.
        const tailStyle = fold.tailOwnRow ? tailCss(baseHeight, Math.max(baseWidth, titleWidth), true) : tailRoundStyle;
        const tailColors = model.tailFoldColors(style, m.foldControl.color);
        return {
          index: section.index,
          title: section.title,
          showsHeader,
          // The clear button at the header's trailing end, or null; beside it the header fold control has the shared width cap.
          clear: clearParts.clear,
          foldHeaderStyle: clearParts.foldHeaderStyle,
          headerImage: headerIcon?.kind === 'image' ? headerIcon.src : '',
          headerGlyph: headerIcon?.kind === 'glyph' ? headerIcon.glyph : '',
          canFold: fold.canFold,
          expanded,
          foldTitle: foldTitle(m.foldControl, expanded),
          // The longer of the two titles: a hidden sizer in the "titleAndIcon" control, so it keeps its width when toggled.
          foldSizerTitle: model.longerFoldTitle(foldTitle(m.foldControl, false), foldTitle(m.foldControl, true)),
          tailStyle,
          // The hidden copy of a titled control: its folded title (the native least width is the folded control's).
          ...(titledTail ? { tailSizer: true, tailSizerTitle: foldTitle(m.foldControl, false), tailSizerStyle } : {}),
          // The tail is a drawn glass tag: its title and chevron colours are adapted like any tag's (header and footer folds are flat).
          tailTitleColor: tailColors.titleColor,
          tailIconColor: tailColors.iconColor,
          placeholder,
          placeholderStyle: placeholder ? `height: ${this._sectionHeight(section)}px;` : '',
          ...layout,
          items: placeholder ? [] : section.items.slice(0, this._drawnCount(section, expanded)).map((item, i) => {
            const selected = this.selection.includes(item.key);
            const state = model.stateOf(item, selected);
            const url = animations.url(item.animation, item.animationOptions, item.animationRestingProgress);
            // An item's own style (`CYLTagItemKey.style`) applies over its section's.
            const ownSize = item.keepsImageSize ? this._ownImageSize(item, state, style) : null;
            const itemStyle = itemStyleOf(item, tagsStyle, ownSize);
            const icon = model.animatedIcon({ ...item, ...animations.gifOptions(item.animation, item) }, state, itemStyle, url);
            this._budgetAnimation(item.key, icon, load);
            const tag = model.tagLayout(itemStyle, item, state, { kind: icon.iconKind }, style.interitemSpacing, style.lineSpacing,
              model.listTagHeight(m, itemStyle));
            this.itemPaths[item.key] = `sections[${sectionPosition}].items[${i}]`;
            // The last shown tag beside the control, narrowed to leave it room (`foldState`): its title truncates.
            const narrowed = fold.narrowed && fold.narrowed.index === i ? fold.narrowed.width : 0;
            const view = {
              key: item.key,
              title: item.title,
              styleSpeed: style.animationSpeed,
              ...(itemStyle.animationContentMode ? { animationContentMode: itemStyle.animationContentMode } : {}),
              ...icon,
              ...model.iconColorData(item, state, itemStyle, icon),
              ...(item.badge.showsBadge ? { badge: item.badge } : {}),
              ...(item.deletable ? model.deleteIndicatorView(itemStyle, state) : {}),
              animationData: icon.animationUrl ? animations.data(item.animation) : null,
              enabled: item.enabled,
              selected,
              hidden: fold.canFold && !expanded && !fold.visible[i],
              sizers: model.sizerFonts(itemStyle, state),
              ...tag,
              ...(narrowed ? { cellStyle: `${tag.cellStyle}; width: ${narrowed}px` } : {}),
            };
            return styles ? compactItem(view, styles) : view;
          }),
        };
      });
      this._animatedKeys = load.now;
      this._deferredAnimations = load.deferred;
      this._setDataInChunks({
        ...(styles && (remeasure || styles.length !== stylesBefore) ? { cellStyles: styles } : {}),
        ...(remeasure ? { sections } : listPatch('sections', this.data.sections, sections)),
        ...animations.wasm(),
        foldPosition: m.foldControl.position,
        foldContent: m.foldControl.content,
        foldRotates: m.foldControl.rotatesImage,
        foldImage: this._foldImage(m),
        listTitle: m.listTitle ? model.listTitleView(m.listTitle, { boardHeader: titleIsBoardHeader }) : null,
        foldColor: m.foldControl.color || model.resolvedFoldControlColor(m.style, m.foldControl.position === 'headerTrailing'),
        backgroundStyle: `background-color: ${model.resolvedBackgroundColor(m.style)}${model.directionCSS(m.style)}`,
        rtl: model.isRtl(m.style),
        foldFontStyle: m.foldControl.font ? model.foldControlFontCSS(m.foldControl.font.size, m.foldControl.font) : model.foldControlFontCSS(),
        foldHeaderStyle: model.foldHeaderWidthCSS({ rtl: model.isRtl(m.style) }),
      }, () => {
        if (remeasure) this.measure();
        else {
          this.reportHeight();
          this._measureTailRows();
        }
        if (live) this._watchSections();
        if (live && !remeasure) this._measureNewSections();
        this._loadDeferredAnimationsSoon();
        this._playRemembered();
      }, remeasure);
    },

    /**
     * Gives the tag its animation if `load.budget` allows it, else holds it back (`load.deferred`) and leaves a still
     * image in `icon`. A tag that already has its animation (`load.before`) keeps it.
     */
    _budgetAnimation(key, icon, load) {
      if (!icon.animationUrl) return;
      // A tag with a saved frame waits for the budget like any other (loading them all at once stalls); meanwhile it
      // shows nothing rather than the loading image.
      if (this._heldFrames?.has(key) && !icon.iconSrc) icon.iconSrc = TRANSPARENT_IMAGE;
      if (load.before.has(key) || load.budget > 0) {
        if (!load.before.has(key)) load.budget -= 1;
        load.now.add(key);
        return;
      }
      load.deferred += 1;
      icon.animationUrl = '';
      // Never loaded and no static image of its own: the loading image, not an empty slot.
      if (!icon.iconSrc) icon.iconSrc = CYL_ANIMATED_ITEM_PLACEHOLDER;
    },

    /**
     * Issue #9 (many tags): a list of more than `WINDOW_MIN_TAGS` tags in sections draws only the sections near the
     * screen (one screen above and below, `createIntersectionObserver`); the others are boxes of their height, measured
     * when they were drawn, else estimated from the drawn ones. Smaller lists draw everything, as before.
     */
    _startWindow() {
      this._stopWindow();
      this.sectionHeights = {};
      const sections = this.model.sections;
      const total = sections.reduce((sum, section) => sum + section.items.length, 0);
      if (total <= WINDOW_MIN_TAGS || sections.length < 2) return;
      // The first sections, up to about one screen of tags; the observer adds the rest as they come near.
      this.liveSections = new Set();
      let count = 0;
      for (const section of sections) {
        this.liveSections.add(section.index);
        count += section.items.reduce((sum, item) => sum + (item.animation ? WINDOW_ANIMATED_TAG_COST : 1), 0);
        if (count >= WINDOW_FIRST_TAGS) break;
      }
    },

    _stopWindow() {
      if (this._sectionObserver) this._sectionObserver.disconnect();
      this._sectionObserver = null;
      clearTimeout(this._windowTimer);
      this.liveSections = null;
    },

    /** A section box's height: measured when it was drawn, else the drawn sections' height per tag times its tags. */
    _sectionHeight(section) {
      const measured = this.sectionHeights[section.index];
      if (measured > 0) return measured;
      let height = 0;
      let tags = 0;
      for (const s of this.model.sections) {
        if (this.sectionHeights[s.index] > 0) {
          height += this.sectionHeights[s.index];
          tags += s.items.length;
        }
      }
      const perTag = tags > 0 ? height / tags : ESTIMATED_HEIGHT_PER_TAG;
      return Math.max(1, Math.round(perTag * Math.max(1, section.items.length)));
    },

    /** Measures the drawn sections, then watches every section's distance to the screen. */
    _watchSections() {
      this.createSelectorQuery().selectAll('.cyl-section-content').boundingClientRect().exec(([rects]) => {
        for (const rect of rects || []) {
          const index = Number(rect.dataset?.section);
          if (rect.height > 0 && Number.isFinite(index)) this.sectionHeights[index] = rect.height;
        }
      });
      if (this._sectionObserver || !this.createIntersectionObserver) return;
      const screen = wx.getWindowInfo?.().windowHeight || 700;
      this._sectionObserver = this.createIntersectionObserver({ observeAll: true })
        .relativeToViewport({ top: screen, bottom: screen });
      this._sectionObserver.observe('.cyl-section-win', (result) => this._sectionMoved(result));
    },

    /** A section came within a screen of the visible part (drawn) or left it (a box again, once its height is known). */
    _sectionMoved(result) {
      const live = this.liveSections;
      const index = Number(result.dataset?.section);
      if (!live || !Number.isFinite(index)) return;
      const near = result.intersectionRatio > 0;
      if (near === live.has(index)) return;
      if (near) live.add(index);
      else if (this.sectionHeights[index] > 0 && live.size > 1) {
        // Its components go away: the frames their icons show are saved first.
        this._saveFrames((this.model?.sections[index]?.items || []).map((item) => item.key));
        live.delete(index);
        // Its components are gone: drawn again, they play again for a remembered Play all.
        const section = this.model?.sections[index];
        // One with a saved frame is not played again from the start: it goes on from that frame.
        if (section && this._startedKeys) {
          section.items.forEach((item) => { if (!this._heldFrames?.has(item.key)) this._startedKeys.delete(item.key); });
        }
      } else return;
      clearTimeout(this._windowTimer);
      this._windowTimer = setTimeout(() => this.render(false), 0);
    },

    /**
     * `setData` in parts no larger than about `SET_DATA_CHUNK_BYTES` of tags (issue #9): WeChat refuses one `setData` over
     * 1 MB, and a drawn section of 1,000 tags is about that. An item list longer than the chunk goes first as its first
     * items, then by item paths ("sections[0].items[300]"); `done` runs after the last part.
     */
    _setDataInChunks(patch, done, whole) {
      const parts = [{}];
      const later = [];
      // The first part shares its bytes among ALL the item lists it carries, over every key of the patch: a windowed
      // render sends one key per section (`sections[3].items`, `sections[4].items`), and a share worked out per key gave
      // each of them the whole part (PR #74 review, third round).
      const listsOf = (key, value) => itemListsOf(key, value).filter(([, items]) => Array.isArray(items) && items.length);
      const entries = Object.entries(patch);
      const total = entries.reduce((sum, [key, value]) => sum + listsOf(key, value).length, 0);
      const share = SET_DATA_CHUNK_BYTES / Math.max(1, total);
      for (const [key, value] of entries) {
        const lists = listsOf(key, value);
        const tooLong = lists.filter(([, items]) => isTooLong(items, share));
        parts[0][key] = tooLong.length ? firstChunkOf(key, value, share) : value;
        for (const [path, items] of tooLong) later.push(...laterChunksOf(path, items, chunkItemsOf(items, share)));
      }
      parts.push(...later);
      // A newer call (the list rendered again before this one sent its last part) or a detached component ends this
      // chain without `done`: its later parts would write old tags, by path, into the new data (PR #74 review).
      // Only a whole render's end work is kept (`whole`): the first measurement, which nothing else starts; without it no
      // section ever folded (PR #74 review, second round). It runs once, at the end of the last send that overtook it,
      // in place of that send's own end work (the measurement renders again and reports the height itself).
      this._chunkGeneration = (this._chunkGeneration || 0) + 1;
      const generation = this._chunkGeneration;
      const carried = whole ? null : this._chunkDone;
      const finish = carried || done;
      this._chunkDone = whole ? done : carried;
      const send = (index) => {
        if (generation !== this._chunkGeneration || this._detached) return;
        if (index >= parts.length) {
          // Tags drawn during a scroll: their icons wait for its end too.
          this._pauseAnimatedIcons();
          this._chunkDone = null;
          if (finish) finish();
          return;
        }
        this.setData(parts[index], () => send(index + 1));
      };
      send(0);
    },

    /** How many tags are drawn now (issue #9: bounded in a list of many tags). */
    drawnTagCount() {
      return (this.data.sections || []).reduce((sum, section) => sum + (section.items ? section.items.length : 0), 0);
    },

    /**
     * How many of a section's tags are drawn. All of them, except in a windowed list that folds: a long section that is
     * not expanded draws its first tags only (see `FOLD_PROBE_ITEMS_PER_ROW`), enough to find the visible rows and to show
     * them; `_widenProbes` marks the rare section whose first tags all fit in the visible rows, which is drawn in full.
     */
    _drawnCount(section, expanded) {
      const limit = this.model.defaultVisibleRows;
      const count = section.items.length;
      if (!this.liveSections || limit <= 0 || expanded) return count;
      if (this.fullSections?.has(section.index)) return count;
      return Math.min(count, Math.max(FOLD_PROBE_MIN_ITEMS, limit * FOLD_PROBE_ITEMS_PER_ROW));
    },

    /**
     * After a measurement of `indexes`: a section drawn by its first tags only whose tags all fit in the visible rows
     * may have more rows further on, so it is drawn in full and measured again. True when one was marked.
     */
    _widenProbes(indexes) {
      let widened = false;
      indexes.forEach((index) => {
        const section = this.model.sections.find((candidate) => candidate.index === index);
        const rows = this.rows?.[index];
        if (!section || !rows || rows.length >= section.items.length) return;
        if (model.foldState(this.model, rows, false).canFold) return;
        this.fullSections.add(index);
        if (this.measuredSections) this.measuredSections.delete(index);
        widened = true;
      });
      return widened;
    },

    /** A titled tail control is measured first: when its width changes, the tags are drawn again at least that wide. */
    measure() {
      const control = this.model.foldControl;
      if (control.position !== 'tail' || control.content === 'icon') {
        this._measureRows();
        return;
      }
      this.createSelectorQuery().selectAll('.cyl-fold-tail-sizer').boundingClientRect().exec(([rects]) => {
        let changed = false;
        for (const rect of rects || []) {
          const index = Number(rect.dataset?.section);
          if (rect.width > 0 && Number.isFinite(index) && this.tailTitleWidths?.[index] !== rect.width) {
            this.tailTitleWidths = { ...this.tailTitleWidths, [index]: rect.width };
            changed = true;
          }
        }
        if (changed) this.render(true);
        else this._measureRows();
      });
    },

    /** A section's tag frames and the width of the box they wrap in, for the room of the tail control (`foldState`). */
    _keepRowBox(index, rects, boxes) {
      const box = (boxes || []).find((candidate) => Number(candidate.dataset?.section) === index);
      if (!box || !rects || !rects.length) return;
      this.rowBoxes = { ...this.rowBoxes, [index]: { rects, width: box.width } };
    },

    /** Measures the top of every item to find the rows, then folds the sections that need more rows. */
    _measureRows() {
      const query = this.createSelectorQuery();
      this.model.sections.forEach((section) => {
        query.selectAll(`.cyl-item-s${section.index}`).boundingClientRect();
      });
      // Every tag's title, in the same order (the fold control is not shown while measuring).
      query.selectAll('.cyl-title').boundingClientRect();
      // The box each section's tags wrap in.
      query.selectAll('.cyl-items').boundingClientRect();
      // The sections drawn when the query is sent: one the observer adds before the answer comes has no tags in it.
      const drawn = this.liveSections ? new Set(this.liveSections) : null;
      query.exec((results) => {
        const boxes = results.pop() || [];
        const titles = results.pop() || [];
        const cells = results.flat();
        this.metrics = cells.map((cell, i) => ({ cell, title: titles[i] }));
        if (this.model.defaultVisibleRows <= 0) {
          this.reportHeight();
          return;
        }
        this.rows = results.map((rects) => model.rowsFromTops((rects || []).map((r) => r.top)));
        this.rowBoxes = {};
        this.model.sections.forEach((section, i) => this._keepRowBox(section.index, results[i], boxes));
        // A windowed list: only the drawn sections had tags to measure; the others are measured when they are drawn.
        // Only those whose tags answered count as measured (PR #74 review): a section marked measured with no rows
        // was never measured again, so it never folded.
        this.measuredSections = drawn
          ? new Set(this.model.sections.filter((section, i) => drawn.has(section.index) && (results[i] || []).length > 0)
            .map((section) => section.index))
          : null;
        if (this.measuredSections) this._widenProbes([...this.measuredSections]);
        this.render(false);
        this.reportFoldState();
      });
    },

    /** The height of a section's tail control: the tallest tag of its row as last measured (`_measureTailRows`), else `base`. */
    _tailHeight(index, base) {
      const measured = this.tailRowHeights && this.tailRowHeights[index];
      return measured > 0 ? measured : base;
    },

    /**
     * Rule B of the tail control (as high as its row, iOS CYLMenuFoldControl): after a draw, each section's control takes the
     * tallest tag of the last shown row (at most `maxItemHeight`), or the base tag height when there is none. A height
     * that changed draws the rows again (`render(true)` measures them, so every tag's least width follows), at most
     * TAIL_MEASURE_PASSES times: a tag narrowed beside the control may wrap and grow its row.
     */
    _measureTailRows() {
      const m = this.model;
      if (!m || m.foldControl.position !== 'tail' || !this.rows || !(m.defaultVisibleRows > 0) || !this.createSelectorQuery) return;
      const query = this.createSelectorQuery();
      m.sections.forEach((section) => query.selectAll(`.cyl-item-s${section.index}`).boundingClientRect());
      query.selectAll('.cyl-fold-tail').boundingClientRect();
      query.exec((results) => {
        const controls = results[m.sections.length] || [];
        const heights = { ...this.tailRowHeights };
        const capped = (this._tailPasses || 0) >= TAIL_MEASURE_PASSES;
        const unsettled = [];
        let changed = false;
        m.sections.forEach((section, i) => {
          // A section whose narrowing was refused is drawn folded at base size and not measured again while folded, so the
          // measuring ends; expanded, the refusal does not apply and its control is measured as any other.
          if (this.tailRefused?.[section.index] && !this.expanded?.[section.index]) return;
          const control = controls.find((rect) => Number(rect.dataset?.section) === section.index);
          if (!control) return;
          const base = model.listTagHeight(m, section.style);
          // The tallest tag of the last shown row (the row the control joins), whether or not it joins: a control that wraps onto
          // its own row keeps the height of the row it would join.
          const tags = results[i] || [];
          const lastTop = tags.reduce((top, rect) => Math.max(top, rect.top), -Infinity);
          const tallest = tags.filter((rect) => Math.abs(rect.top - lastTop) < 1)
            .reduce((height, rect) => Math.max(height, rect.height), 0);
          const height = Math.round(tallest > 0 ? Math.min(tallest, m.maxItemHeight) : base);
          if (height === this._tailHeight(section.index, base)) return;
          // Still changing after the last pass: the narrowing did not settle, so it is refused (`render`).
          if (capped) {
            unsettled.push(section.index);
            return;
          }
          heights[section.index] = height;
          changed = true;
        });
        if (unsettled.length) {
          this._tailPasses = 0;
          this.tailRefused = { ...this.tailRefused, ...Object.fromEntries(unsettled.map((index) => [index, true])) };
          // The refused controls are drawn at base size: their last measured height (from the passes) is dropped, so it is not read again.
          this.tailRowHeights = { ...this.tailRowHeights, ...Object.fromEntries(unsettled.map((index) => [index, 0])) };
          this.render(false);
          return;
        }
        if (!changed) {
          this._tailPasses = 0;
          return;
        }
        // Bounded: TAIL_MEASURE_PASSES passes, then the check above refuses what is still changing.
        this._tailPasses = (this._tailPasses || 0) + 1;
        this.tailRowHeights = heights;
        this.render(true);
      });
    },

    /**
     * A windowed list (issue #9): measures the rows of the sections drawn since the last measurement, then folds those
     * that need more rows than `defaultVisibleRows`. `measure()` runs once, when only the first sections have tags; without
     * this a section drawn later had no rows, so it showed every tag and no fold control (PR #74 review, item 9).
     */
    _measureNewSections() {
      const live = this.liveSections;
      const measured = this.measuredSections;
      if (!live || !measured || !this.rows || this.model.defaultVisibleRows <= 0) return;
      const pending = [...live].filter((index) => !measured.has(index));
      if (!pending.length) return;
      const query = this.createSelectorQuery();
      pending.forEach((index) => query.selectAll(`.cyl-item-s${index}`).boundingClientRect());
      query.selectAll('.cyl-items').boundingClientRect();
      query.exec((results) => {
        const boxes = results?.[pending.length] || [];
        if (this.liveSections !== live || this.measuredSections !== measured) return;
        let folds = false;
        const answered = [];
        pending.forEach((index, i) => {
          const rects = results?.[i] || [];
          // Not drawn any more (it left the screen before the answer): measured the next time it is drawn.
          if (!rects.length) return;
          this.rows[index] = model.rowsFromTops(rects.map((r) => r.top));
          this._keepRowBox(index, rects, boxes);
          measured.add(index);
          answered.push(index);
          folds = folds || model.foldState(this.model, this.rows[index], false).canFold;
        });
        const widened = this._widenProbes(answered);
        if (!folds && !widened) return;
        this.render(false);
        this.reportFoldState();
      });
    },

    /**
     * `foldchange` {sections: [{section, canFold, expanded}]} after a measurement or a fold change, so a page knows
     * whether a section folds (the core's fold state) without reading the component's data.
     */
    reportFoldState() {
      if (!this.rows) return;
      const sections = this.model.sections.map((section) => ({
        section: section.index,
        canFold: model.foldState(this.model, this.rows[section.index] || [], false).canFold,
        expanded: !!this.expanded[section.index],
      }));
      this.triggerEvent('foldchange', { sections });
    },

    /**
     * Expands or folds a section, as a tap on its fold control (the core's `setExpanded(_:forSection:animated:)`).
     * Flat tags: `setExpanded(expanded)` (or `setExpanded(0, expanded)`) shows every tag, or folds them to
     * `defaultVisibleRows` again.
     */
    setExpanded(section, expanded) {
      if (this._usesTags()) {
        this._setTagsExpanded(arguments.length < 2 ? section : expanded);
        return;
      }
      if (!!this.expanded[section] === !!expanded) return;
      this.expanded[section] = !!expanded;
      this.render(false);
      this.reportFoldState();
    },

    isSectionExpanded(section) {
      if (this._usesTags()) return this._expanded;
      return !!this.expanded[section];
    },

    /**
     * Selects exactly `keys` ("<section>-<item>") without rebuilding or measuring again (the core's selection from
     * code: `selectItem(at:)` / `selectedIndexPaths`); no event is sent, as on iOS. Flat tags: the keys "0-<index>".
     */
    setSelectedItems(keys) {
      if (this._usesTags()) {
        const sections = [{ items: this._tags.map((tag, item) => ({ item })) }];
        this._selection = model.sanitizeSelection(keys || [], sections).map((k) => model.parseKey(k).item);
        this._render(false);
        return;
      }
      this.selection = model.sanitizeSelection(keys || [], this.model.sections);
      this.render(false);
    },

    reportHeight() {
      this.createSelectorQuery().select('.cyl-tag-list').boundingClientRect().exec(([rect]) => {
        if (!rect) return;
        this.height = rect.height;
        this.triggerEvent('contentheightchange', { height: rect.height });
      });
    },

    /**
     * The own size, in points, of the image an item shows (`CYLTagItemKey.keepsImageSize`), or null until it is known: the
     * image is measured once (`wx.getImageInfo`), then the list is drawn again with it.
     */
    _ownImageSize(item, state, style) {
      const src = model.iconContent({ ...item, animation: '' }, state, style, null).src;
      if (!src || typeof wx === 'undefined' || !wx.getImageInfo) return null;
      this._imageSizes = this._imageSizes || {};
      if (src in this._imageSizes) return this._imageSizes[src];
      this._imageSizes[src] = null;
      wx.getImageInfo({
        src,
        success: (info) => {
          const ratio = pixelRatio();
          this._imageSizes[src] = { width: info.width / ratio, height: info.height / ratio };
          if (!this._detached && this.model) this.render(false);
        },
      });
      return null;
    },

    /** The image of the fold control (`foldControl.image`) as a source the template can draw, '' for the chevron. */
    _foldImage(m) {
      if (!m.foldControl.image) return '';
      const icon = model.iconContent({ image: m.foldControl.image, enabled: true }, 'normal', m.style, null);
      return icon.kind === 'image' ? icon.src : '';
    },

    /**
     * The delete indicator of a deletable, enabled item in a section (`CYLTagListView.deleteItem(at:)`): the component's own
     * copy of the configuration loses the item and the selection shifts (the host's object is not changed, as the Swift
     * configuration data source removes from its own copy), then `tagdelete` {section, item, title} (`didDeleteItemAt`).
     * The host mirrors the removal in its own data when it keeps the configuration (README).
     */
    onItemDelete(event) {
      const k = event.currentTarget.dataset.key;
      const item = model.itemAt(this.model, k);
      if (!item?.deletable || !item.enabled) return;
      this.dismissCallout();
      const configuration = this.data.configuration;
      const sections = configuration.sections.map((section, s) => (s === item.section
        ? { ...section, items: section.items.filter((_, i) => i !== item.item) } : section));
      const selectedItems = this.selection.filter((selected) => selected !== k).map((selected) => {
        const parsed = model.parseKey(selected);
        return parsed.section === item.section && parsed.item > item.item ? model.key(parsed.section, parsed.item - 1) : selected;
      });
      this.triggerEvent('tagdelete', { section: item.section, item: item.item, title: item.title });
      this.setData({ configuration: { ...configuration, sections, selectedItems } });
    },

    onItemTap(event) {
      this.dismissCallout();
      const k = event.currentTarget.dataset.key;
      const item = model.itemAt(this.model, k);
      if (!item || !item.enabled) return;
      if (item.type === 'create') {
        // The "+ new tag" item asks the host for a new item, with the title as the name to create; it is never selected.
        this.triggerEvent('requestnewitem', { section: item.section, item: item.item, name: item.title });
        return;
      }
      const result = model.tap(this.model, this.selection, k);
      if (result.changed) {
        this.selection = result.selectedItems;
        this.render(false);
      }
      if (result.selected) {
        // A tapped tag plays its animated icon, as a tapped tab does (the core's handleTap), after its state is set.
        wx.nextTick(() => this.playItems([k]));
      }
      const section = this.model.sections[item.section];
      this.triggerEvent('tagtap', {
        section: item.section, item: item.item, title: item.title, selected: result.selected, sectionTitle: section.title,
      });
      if (result.changed) this.triggerEvent('selectionchange', this.selectionPayload());
    },

    onFoldTap(event) {
      this.dismissCallout();
      if (this._usesTags()) {
        this._setTagsExpanded(!this._expanded);
        return;
      }
      const section = Number(event.currentTarget.dataset.section);
      this.expanded[section] = !this.expanded[section];
      this.render(false);
      this.reportFoldState();
    },

    /** The list scrolled (the page's scroller or `onPageScroll`): hides the callout, as the core does on a content offset change. */
    onScroll() {
      this.dismissCallout();
      if (this._detached || !this.data.pausesAnimationsWhileScrolling) return;
      // There is no end-of-scroll event: a quiet period ends the scroll (CYLDeallocBlockExecutor's controller does the same).
      if (this._scrollEndTimer) clearTimeout(this._scrollEndTimer);
      this._scrollEndTimer = setTimeout(() => this._scrollEnded(), SCROLL_END_DELAY);
      if (this._scrolling) return;
      this._scrolling = true;
      this._saveFrames([...(this._animatedKeys || [])]);
      this._pauseAnimatedIcons();
    },

    /**
     * Saves the frame each of these tags' icons shows, for a component made again later (`_restoreFrame`). Only the
     * Lottie engine tells its frame; other engines, a selected tag and an icon not loaded yet keep what was saved.
     */
    _saveFrames(keys) {
      if (typeof this.selectComponent !== 'function') return;
      for (const key of keys) {
        const icon = this.selectComponent(`#anim-${key}`);
        if (!icon?.data?.animationUrl || icon.data.selected) continue;
        const animation = lottieAnimation(icon);
        // No lottie instance, or one without a second frame.
        if (!animation?.totalFrames || animation.totalFrames <= 1) continue;
        if (!this._heldFrames) this._heldFrames = new Map();
        this._heldFrames.set(key, {
          url: icon.data.animationUrl,
          progress: animation.currentFrame / (animation.totalFrames - 1),
          playing: !!icon.cylIsPlaying,
        });
      }
    },

    /** An icon's file has loaded: after the item's own handling of it, a saved frame goes back on. */
    onIconReady(event) {
      const key = event.currentTarget.dataset.key;
      if (this._heldFrames?.has(key)) setTimeout(() => this._restoreFrame(key), 0);
    },

    _restoreFrame(key) {
      const held = this._heldFrames?.get(key);
      const icon = held && !this._detached ? this.selectComponent(`#anim-${key}`) : null;
      if (!icon || icon.data.animationUrl !== held.url || icon.data.selected) return;
      icon.cylStopAtProgress(held.progress);
      if (!held.playing) return;
      if (!this._scrolling) this._playHeld(key);
      else (this._resumeHeld || (this._resumeHeld = new Set())).add(key);
    },

    /** Plays an icon on from its saved frame (`playAnimation()` would start from the first one). */
    _playHeld(key) {
      const held = this._heldFrames?.get(key);
      const icon = this.selectComponent(`#anim-${key}`);
      if (!held || !icon || icon.data.animationUrl !== held.url) return;
      const goToAndPlay = cylEngineMethod(icon.selectComponent('#cyl-animated-item-engine'), 'cylGoToAndPlay');
      const animation = lottieAnimation(icon);
      if (!goToAndPlay || !animation) return;
      goToAndPlay(Math.round(held.progress * (animation.totalFrames - 1)), true);
      icon.cylIsPlaying = true;
      cylAnimationDidStart(icon, { type: 'lottie', loop: !!icon.data.loop });
    },

    /**
     * Issue #9: after a scroll, hands the animations held back during it to their icons, `DEFERRED_ANIMATIONS_PER_STEP`
     * per update (each update is a render that sends only the changed tags' paths). Nothing while the list scrolls.
     */
    _loadDeferredAnimationsSoon() {
      if (this._scrolling || this._detached || this.deferredAnimationCount() <= 0 || this._deferredTimer) return;
      this._deferredTimer = setTimeout(() => {
        this._deferredTimer = null;
        if (this._scrolling || this._detached || this.deferredAnimationCount() <= 0) return;
        this.render(false);
      }, DEFERRED_ANIMATION_STEP_DELAY);
    },

    /** How many drawn tags wait for their animation (held back during a scroll). */
    deferredAnimationCount() {
      return this._deferredAnimations || 0;
    },

    /** Whether the list counts as scrolling now (`onScroll()` was called less than `SCROLL_END_DELAY` ms ago). */
    isScrolling() {
      return !!this._scrolling;
    },

    /**
     * Pauses the playing animated icons (`pausesAnimationsWhileScrolling`) and remembers them. Called when a scroll starts
     * and again after tags were drawn during it: an icon drawn while the list scrolls starts when its file is ready.
     */
    _pauseAnimatedIcons() {
      if (!this._scrolling || typeof this.selectAllComponents !== 'function') return;
      if (!this._pausedIcons) this._pausedIcons = new Set();
      for (const icon of this.selectAllComponents('.cyl-animated-icon') || []) {
        if (typeof icon.pauseAnimation === 'function' && icon.pauseAnimation()) this._pausedIcons.add(icon);
      }
    },

    /** The scroll ended: the icons this list paused go on from their frame. An icon someone else paused stays paused. */
    _scrollEnded() {
      this._scrollEndTimer = null;
      this._scrolling = false;
      const paused = this._pausedIcons ? [...this._pausedIcons] : [];
      this._pausedIcons = null;
      for (const icon of paused) {
        if (typeof icon.resumeAnimation === 'function') icon.resumeAnimation();
      }
      // The icons made again during the scroll stand on their saved frame: they play on from it now.
      const restored = this._resumeHeld ? [...this._resumeHeld] : [];
      this._resumeHeld = null;
      restored.forEach((key) => this._playHeld(key));
      this._loadDeferredAnimationsSoon();
    },

    /** Hides the long-press callout. */
    dismissCallout() {
      if (this.data.callout) this.setData({ callout: null });
    },

    /**
     * A long press on an item, of a section or a flat tag: the first action of `longPressAction` that can begin decides
     * (model.longPressDecision). "reorder" begins a drag of a flat tag (`_reorderBegin`; the touches then drive
     * `_reorderChanged`, `_reorderEnd` and `_reorderCancel`).
     */
    onItemLongPress(event) {
      const flat = this._usesTags();
      const item = flat ? this._tagItem(this._index(event)) : model.itemAt(this.model, event.currentTarget.dataset.key);
      if (!item) return;
      const own = this.data.longPressAction;
      let actions = own ? model.longPressActions(own) : null;
      if (!own) actions = flat ? model.longPressActions(model.LONG_PRESS_ACTION.reorder) : this.model.longPressActions;
      const decision = model.longPressDecision(actions, item.subtitle.length > 0, flat && this._canReorder());
      this.dismissCallout();
      if (decision === model.LONG_PRESS_ACTION.reorder) {
        this._reorderBegin(item.item, event);
        return;
      }
      if (flat) {
        // The press ends without a drag: the tag is no longer highlighted.
        this._pressed = -1;
        this._render(false);
      }
      if (decision === model.LONG_PRESS_ACTION.none) return;
      if (decision === model.LONG_PRESS_ACTION.callout) this.showCallout(item);
      this._reportLongPress(item);
    },

    /** `taglongpress`: {position, tag} for a flat tag, {section, item, title, subtitle} for a section's item. */
    _reportLongPress(item) {
      if (!item) return;
      if (this._usesTags()) {
        const tag = this._tags[item.item];
        if (tag) this.triggerEvent('taglongpress', { position: item.item, tag: publicTag(tag) });
        return;
      }
      this.triggerEvent('taglongpress', { section: item.section, item: item.item, title: item.title, subtitle: item.subtitle });
    },

    /** A flat tag as an item of the list's section 0 ({key, section, item, title, subtitle}), or null. */
    _tagItem(index) {
      const tag = this._tags[index];
      if (!tag) return null;
      return {
        key: model.key(TAGS_SECTION, index),
        section: TAGS_SECTION,
        item: index,
        title: String(tag.title),
        subtitle: tag.subtitle != null ? String(tag.subtitle) : '',
      };
    },

    /** Shows the callout above the item (below when there is no room), its arrow at the item's center. */
    showCallout(item) {
      const query = this.createSelectorQuery();
      query.select(`#cyl-item-${item.key}`).boundingClientRect();
      query.select('.cyl-tag-list').boundingClientRect();
      // The item's section header, which the bubble must not cover (null when the section has none).
      query.select(`#cyl-header-s${item.section}`).boundingClientRect();
      query.exec(([itemRect, listRect, headerRect]) => {
        if (!itemRect || !listRect) return;
        const center = itemRect.left - listRect.left + itemRect.width / 2;
        // The bubble is at most 240 wide; keep it inside the list and point the arrow at the item.
        const width = Math.min(240, Math.max(60, item.subtitle.length * 13 * 0.9 + 24));
        const left = Math.max(8, Math.min(listRect.width - 8 - width, center - width / 2));
        const below = model.calloutPlacesBelow(itemRect, calloutHeight(width, item.subtitle.length), headerRect, windowHeight());
        this.setData({
          callout: {
            text: item.subtitle,
            left,
            top: below ? itemRect.bottom - listRect.top : itemRect.top - listRect.top,
            arrow: Math.max(14, Math.min(width - 14, center - left)),
            below,
          },
        });
      });
    },

    selectionPayload() {
      return {
        keys: this.selection.slice(),
        items: this.selection.map((k) => {
          const item = model.itemAt(this.model, k);
          return { section: item.section, item: item.item, title: item.title };
        }),
      };
    },

    /** Every selected item's key ("<section>-<item>"; flat tags: "0-<index>"). */
    selectedItems() {
      if (this._usesTags()) return this.selectedIndexes().map((index) => model.key(TAGS_SECTION, index));
      return this.selection.slice();
    },

    contentHeight() {
      return this.height || 0;
    },

    /**
     * The tag and title frames of the last measurement (every tag shown), for layout checks against the core:
     * [{key, title, width, height, titleWidth, left, right}], left and right being the title's distance to the tag's edges.
     * Sections only (empty for flat tags).
     */
    cellMetrics() {
      if (this._usesTags()) return [];
      const keys = this.model.sections.flatMap((section) => section.items.map((item) => [item.key, item.title]));
      return (this.metrics || []).map(({ cell, title }, i) => ({
        key: keys[i] && keys[i][0],
        title: keys[i] && keys[i][1],
        width: cell.width,
        height: cell.height,
        titleWidth: title ? title.width : 0,
        left: title ? title.left - cell.left : 0,
        right: title ? cell.right - title.right : 0,
      }));
    },

    /**
     * Plays the animated icons of these items from progress 0 (`CYLTagButton.playAnimation()`), through each item's
     * cyl-animated-item `playAnimation()`: the engine from progress 0, a GIF from its first frame (one pass of
     * `gifDuration` ms when the tag has stills), a file still loading once it is ready.
     */
    playItems(keys) {
      const started = [];
      (keys || []).forEach((k) => {
        const item = this.selectComponent(`#anim-${k}`);
        const url = item && item.data && item.data.animationUrl;
        if (!url) return;
        // cyl-animated-item plays it: the engine from progress 0, a GIF again from its first frame (one pass with stills),
        // a file still loading once it is ready.
        if (typeof item.playAnimation === 'function') {
          item.playAnimation();
          started.push(k);
        }
      });
      return started;
    },

    /**
     * Restarts every animated icon on the list from progress 0 (Play all, `playAllAnimations()`); flat tags have none.
     * The request is remembered: an icon whose component does not exist yet (a section of a long list that is only a box
     * until it is near the screen, a tag folded away) plays when it is drawn (`_playRemembered`), with the `loop` of that
     * moment, as on HarmonyOS `playAllRequestedStorage` and Android `playAllRequested`.
     */
    playAll() {
      if (this._usesTags()) return;
      this._playAllRequested = true;
      // Play all starts from the first frame.
      this._heldFrames?.clear();
      this._resumeHeld = null;
      this._startedKeys = new Set(this.playItems(this._allItemKeys()));
    },

    /** The keys of every tag of every section, drawn or not. */
    _allItemKeys() {
      return this.model.sections.flatMap((section) => section.items.map((item) => item.key));
    },

    /** Plays the icons that were drawn after `playAll()` and have not played for it yet. */
    _playRemembered() {
      if (!this._playAllRequested || this._usesTags() || !this.model) return;
      const started = this._startedKeys || (this._startedKeys = new Set());
      this.playItems(this._allItemKeys().filter((key) => !started.has(key))).forEach((key) => started.add(key));
    },

    // MARK: Flat tags (the core's tag methods)

    /** The tags, in order (getTags()). */
    getTags() {
      return this._tags.map(publicTag);
    },

    /** Adds a tag (addTag(_:)). */
    addTag(tag) {
      this._markTagInput();
      this._tags.push(keyed(tag));
      this._render(true);
    },

    /** Adds tags (addTags(_:)). */
    addTags(tags) {
      this._markTagInput();
      this._tags.push(...tags.map(keyed));
      this._render(true);
    },

    /** Inserts a tag; selections at or after it move down; an index past the end adds it at the end. */
    insertTag(tag, index) {
      this._markTagInput();
      const position = Math.min(Math.max(0, index), this._tags.length);
      this._tags.splice(position, 0, keyed(tag));
      this._selection = tagModel.shiftSelection(this._selection, position, 1);
      this._render(true);
    },

    /** Removes a tag (remove(position)); selections after it move up; out-of-range indexes are ignored. */
    removeTag(index) {
      if (index < 0 || index >= this._tags.length) return;
      this._tags.splice(index, 1);
      this._selection = tagModel.removeSelection(this._selection, index);
      this._render(true);
    },

    /** Removes every tag. */
    removeAllTags() {
      this._markTagInput();
      this._tags = [];
      this._selection = [];
      this._render(true);
    },

    /** Replaces the tags (setTags). */
    replaceTags(tags) {
      this._markTagInput();
      this._tags = tags.map(keyed);
      this._selection = [];
      this._render(true);
    },

    // MARK: Selection of flat tags

    /** The selected positions, ascending (selectedIndexPaths). */
    selectedIndexes() {
      return this._selection.slice().sort((a, b) => a - b);
    },

    /** toggleSelection(at:): in 'none' mode it still selects (any number), as AndroidTagView's long press. */
    toggleSelection(index) {
      if (index < 0 || index >= this._tags.length) return;
      this._selection = tagModel.toggleSelection(this._selection, index, this.data.selectionMode);
      this._render(false);
    },

    // MARK: Word picker (iOS setTags(withCharactersOf:), selectedText, smear selection)

    /** One tag per character of `text` (graphemes); keeps `selectionMode`, unlike setting `tags`. */
    setTagsWithCharactersOfText(text) {
      this._markTagInput();
      this._tags = tagModel.characters(text).map((title) => keyed(tagModel.makeTag(title)));
      this._selection = [];
      this._render(true);
    },

    /** The titles of the selected tags joined in order: the picked text. */
    selectedText() {
      return this.selectedIndexes().map((index) => String(this._tags[index].title)).join('');
    },

    /** Selects the enabled tags from `start` through `end` (either order) without an event. Needs 'multiple'. */
    selectItemsFrom(start, end) {
      if (this.data.selectionMode !== 'multiple' || !this._tags[start] || !this._tags[end]) return;
      this._selection = tagModel.smearSelection(this._selection, start, end, true, this._tags);
      this._render(false);
    },

    /** Whether a smear may start on the tag at `index`. */
    _canSmearFrom(index) {
      const tag = this._tags[index];
      return !!this.data.allowsSmearSelection && this.data.selectionMode === 'multiple' && !this._editing
        && !!tag && tag.isEnabled !== false;
    },

    /** The smear's next tag: the one under the finger extends the range from the first one. */
    _smearTo(index) {
      const smear = this._smear;
      if (!smear || index < 0 || !this._canSmearFrom(index)) return;
      const next = tagModel.smearSelection(smear.base, smear.anchor, index, smear.selects, this._tags);
      if (next.join(',') === this._selection.slice().sort((a, b) => a - b).join(',')) return;
      this._selection = next;
      this._render(false);
      this.triggerEvent('selectionchange', { positions: next.slice() });
    },

    /** Deselects every tag without an event (deselectAllItems()). */
    deselectAll() {
      this._selection = [];
      this._render(false);
    },

    // MARK: Editing (iOS CYLTagListView editing mode and cache)

    /** Whether the tags are in editing mode (`isEditing`). */
    isEditing() {
      return this._editing;
    },

    /** `setEditing(_:animated:)`: enters or leaves editing mode, then `editingchange` {editing}. */
    setEditing(editing) {
      const value = !!editing;
      if (value === this._editing) return;
      this._editing = value;
      if (!value) {
        this._endRenaming();
        // The edited titles and items, for the host to upload (the cache already has them).
        this.triggerEvent('editingfinish', { titles: this.editableSectionTitles(), items: this.editableSectionItems() });
      }
      this._dragging = null;
      this.setData({ isEditing: value, addText: value ? this.data.addText : '' });
      this._updateScrollLock();
      this._updateAddItem();
      // Editing shows every tag; leaving it folds again.
      this._measureFold();
      this._render(false);
      this.triggerEvent('editingchange', { editing: value });
    },

    /** `cachedTitles(inSection:)`: the titles saved in the cache, in order; undefined when nothing was saved or no cache. */
    cachedTitles() {
      return this._cache ? this._cache.cachedTitles('0') : undefined;
    },

    /** `saveEditableSectionsToCache()`: saves the current titles to the cache (the tags are saved after each edit). */
    saveToCache() {
      // With ids, so a renamed tag stays the same tag.
      if (this._cache) this._cache.saveItems(this.editableSectionItems()['0'], '0');
    },

    /** `cachedItems(forSection:)`: the saved items ({identifier, title}); undefined when nothing was saved. */
    cachedItems() {
      return this._cache ? this._cache.cachedItems('0') : undefined;
    },

    /** `editableSectionItems()`: the items by cache key ({"0": [{identifier, title}]}): the id, else the title. */
    editableSectionItems() {
      return { 0: this._tags.map((tag) => ({ identifier: this._identifier(tag), title: String(tag.title) })) };
    },

    /** `loadItems(withKeys:completion:)`: `loadSections` with ids (the remote source's `fetchItemsWithKeys`). */
    loadItems(keys, completion) {
      loadItems({ cache: this._cache, remote: this._remoteSource, policy: this.data.loadPolicy, keys, completion });
    },

    // MARK: Renaming (iOS 990cf115)

    /** `renamingIndexPath`: the position of the tag being renamed; -1 otherwise. */
    renamingIndex() {
      return this._renaming;
    },

    /** `renameRequestHandler`: your own editor, `fn(position, title)`, instead of the add field; null: the add field. */
    setRenameRequestHandler(handler) {
      this._renameRequestHandler = typeof handler === 'function' ? handler : null;
      this._updateAddItem();
    },

    /** Whether the tag at `index` can be renamed now (editing, enabled, `supportsRenamingItems`). */
    isRenamable(index) {
      const tag = this._tags[index];
      return !!tag && this._editing && this.data.supportsRenamingItems && tag.isEnabled !== false;
    },

    /** `beginRenaming(at:)`: the add field shows the tag's title; its submit renames it (or the host's editor gets it). */
    beginRenaming(index) {
      if (!this.isRenamable(index)) return;
      this._renaming = index;
      const title = String(this._tags[index].title);
      if (this._renameRequestHandler) {
        this._renameRequestHandler(index, title);
        return;
      }
      this.setData({ renamingIndex: index, addText: title, addPlaceholder: locale.tc('CYLMenuRenamePlaceholder'), addTitle: locale.tc('CYLMenuRenameDone') });
      this._updateAddItem();
    },

    /** `cancelRenaming()`: ends renaming without a change. */
    cancelRenaming() {
      if (this._renaming < 0) return;
      this._endRenaming();
      this.setData({ addText: '' });
    },

    /**
     * `finishRenaming(to:)`: renames the tag to `title` (trimmed; an empty or unchanged one only ends renaming), saves
     * the cache and sends `tagrename` {position, title, tag}.
     */
    finishRenaming(title) {
      const index = this._renaming;
      if (index < 0) return;
      this._endRenaming();
      this.setData({ addText: '' });
      const name = String(title == null ? '' : title).trim();
      const tag = this._tags[index];
      if (!tag || !name || name === String(tag.title)) return;
      // The id stays with the tag: a tag without one keeps its old title as its id.
      if (!this._hasIdentifier(tag)) tag.identifier = String(tag.title);
      tag.title = name;
      this._render(true);
      this.triggerEvent('tagrename', { position: index, title: name, tag: publicTag(tag) });
    },

    /** `submitNewItem(named:)`: adds a tag from your own editor, as the add field's submit does (trimmed). */
    submitNewItem(name) {
      const trimmed = String(name == null ? '' : name).trim();
      if (!trimmed) return;
      this.cancelRenaming();
      this.triggerEvent('requestnewitem', { name: trimmed, position: this._tags.length });
      this.saveToCache();
    },

    onRename(event) {
      this.beginRenaming(this._index(event));
    },

    // MARK: Folding of flat tags (iOS defaultVisibleRows, CYLMenuFoldControl tail)

    /** Whether the folded tags are shown (`isExpanded(section:)`). */
    isExpanded() {
      return this._expanded;
    },

    /** `setExpanded(_:forSection:animated:)` of the flat tags: shows every tag, or folds them to `defaultVisibleRows`. */
    _setTagsExpanded(expanded) {
      const value = !!expanded;
      if (value === this._expanded) return;
      this._expanded = value;
      // The control is as high as the row it sits in now (_measureTailRow: the last row when expanded, the folded one when not).
      this._applyFold(false, () => this._measureTailRow(() => this._notifyFoldChange()));
    },

    /** `foldchange` {canFold, expanded}: sent once the fold is measured (not once per measuring pass of the tail control). */
    _notifyFoldChange() {
      this.triggerEvent('foldchange', { canFold: this._fold.canFold, expanded: this._expanded });
    },

    /**
     * Shows every tag, measures their rows and the fold control, then folds (a layout change measures again). `finish` runs once
     * the fold and the tail control are settled (`foldchange`, by default).
     */
    _measureFold(finish = () => this._notifyFoldChange()) {
      if (!(this.data.defaultVisibleRows > 0) || this._editing || !this.createSelectorQuery) {
        if (this._fold.canFold || this.data.canFold) {
          this._fold = { canFold: false, visible: [] };
          this._applyFold();
        }
        return;
      }
      this._fold = { canFold: false, visible: [] };
      this._applyFold(true, () => {
        const query = this.createSelectorQuery();
        query.selectAll('.cyl-tc-item').boundingClientRect();
        query.select('.cyl-tc-items').boundingClientRect();
        query.select('#CYLTagListFoldSizer').boundingClientRect();
        query.exec((results) => {
          const [rects, container, sizer] = results || [];
          if (!rects || !container) return;
          // A titled control wider than the least width: the tags are drawn again at least that wide, then measured
          // again. Expanded, it shows the other title; the width of the folded one stays.
          if (this.data.foldControlContent !== 'icon' && !this._expanded && sizer?.width > 0
              && sizer.width !== this._tailTitleWidth) {
            this._tailTitleWidth = sizer.width;
            this._render(false);
            this._measureFold(finish);
            return;
          }
          const listStyle = this._style();
          const baseHeight = tagModel.tagHeight(listStyle);
          const minimum = this.data.foldControlMinimumWidth;
          // The titles let the fold narrow the last tag (its title truncates); no tag is narrower than the control at base width.
          // The fold control beside a row is as wide as that row's tallest tag is high, at least its drawn height (`tailWidthOf`), so
          // it follows the tags that leave the row; the heights are those of every tag shown by this measuring (a narrowed tag that
          // grows still grows the control: `_measureTailRow` refuses what does not settle).
          const heldHeight = this._tailRowHeight || baseHeight;
          this._fold = tagModel.foldVisibility({
            rects: rects.map((rect, index) => ({
              left: rect.left,
              top: rect.top,
              right: rect.right,
              height: rect.height,
              title: (this._tags || [])[index] ? this._tags[index].title : '',
            })),
            containerLeft: container.left,
            containerRight: container.right,
            tailWidthOf: (height) => Math.max(sizer ? sizer.width : 0, model.tailMinimumWidth(Math.max(height || 0, heldHeight), minimum)),
            spacing: listStyle.interitemSpacing,
            limit: this.data.defaultVisibleRows,
            expanded: false,
            tagMinimum: model.tailMinimumWidth(baseHeight, minimum),
          });
          // Applied, then the last row is measured again: the control is as high as that row (_measureTailRow), which settles
          // the fold and sends `foldchange` once.
          this._applyFold(false, () => this._measureTailRow(finish));
        });
      });
    },

    /** The items' hidden flags and the fold control from the last measurement (`measuring`: the sizer, every tag). */
    _applyFold(measuring = false, callback) {
      const fold = this._fold;
      const folded = fold.canFold && !this._expanded && !this._editing;
      const narrowed = this._foldNarrowed(fold, folded);
      const patch = {
        canFold: fold.canFold && !this._editing,
        expanded: this._expanded,
        measuringFold: measuring,
        foldTitle: locale.tc(this._expanded ? 'CYLMenuCollapse' : 'CYLMenuExpand'),
      };
      (this.data.items || []).forEach((item, index) => {
        patch[`items[${index}].hidden`] = !!item.empty || (folded && fold.visible.length > index ? !fold.visible[index] : false);
      });
      // The tag narrowed now, and the one narrowed before, change their width only (measuring: every tag is its base width).
      const previous = this._narrowed ? this._narrowed.index : -1;
      const current = narrowed ? narrowed.index : -1;
      this._narrowed = narrowed;
      const styles = this._tagStyles || [];
      [previous, current].filter((index, k, all) => index >= 0 && index < styles.length && all.indexOf(index) === k)
        .forEach((index) => { patch[`items[${index}].style`] = this._tagStyleAt(index, narrowed); });
      this.setData(patch, () => {
        // Tags that the fold showed now have their components: a remembered Play all reaches them.
        this._playRemembered();
        if (callback) callback();
      });
    },

    /** The fold's narrowed tag while folded (`foldVisibility`), else null. */
    _foldNarrowed(fold, folded) {
      return folded && fold.narrowed && !this._tailRefused ? fold.narrowed : null;
    },

    /** A tag's style as drawn: its base style (`_tagStyles`, from `_render`) and, for the tag the fold narrowed, its width. */
    _tagStyleAt(index, narrowed) {
      const base = (this._tagStyles || [])[index];
      return narrowed && narrowed.index === index ? `${base}; width: ${narrowed.width}px` : base;
    },

    /**
     * Rule B of flat tags (iOS CYLMenuFoldControl as the last tag): the control is as high as the tallest tag of the last shown
     * row. When it does not join that row it wraps alone, at base size (`_tailOwnRow`). A changed height draws the control again and measures
     * the rows again (`TAIL_MEASURE_PASSES` at most).
     */
    _measureTailRow(finish = () => this._notifyFoldChange()) {
      const limit = this.data.defaultVisibleRows;
      if (!(limit > 0) || !this._fold.canFold || this._editing || !this.createSelectorQuery) {
        finish();
        return;
      }
      const query = this.createSelectorQuery();
      query.selectAll('.cyl-tc-item').boundingClientRect();
      query.select('.cyl-tc-items').boundingClientRect();
      query.select('#CYLTagListFoldSizer').boundingClientRect();
      query.exec((results) => {
        const [all, container, sizer] = results || [];
        if (!all || !container || !sizer) {
          finish();
          return;
        }
        // The tags come first: the fold control, drawn after them with the same class, is not one of them.
        const shown = all.slice(0, (this._tags || []).length)
          .map((rect, index) => ({ rect, index }))
          .filter(({ rect }) => rect.left !== 0 || rect.right !== 0);
        const rows = tagModel.rowsFromTops(shown.map(({ rect }) => rect.top));
        // Folded: the last row of the limit; expanded: the control follows the last tag, so the last row of every tag.
        const target = this._expanded ? Math.max(...rows) : limit - 1;
        const lastRow = shown.filter((item, k) => rows[k] === target && (this._expanded || this._fold.visible[item.index]));
        const listStyle = this._style();
        const baseHeight = tagModel.tagHeight(listStyle);
        const tallest = lastRow.length ? Math.max(...lastRow.map(({ rect }) => rect.height)) : 0;
        const wanted = tallest > 0 ? Math.round(tallest) : baseHeight;
        // The control joins the row when the row's extent (as the row is aligned) leaves room for it at its round width, the
        // round width of the row's tallest tag; else it wraps onto a row of its own, at base size (`_render`).
        let joins = false;
        if (lastRow.length) {
          const left = Math.min(...lastRow.map(({ rect }) => rect.left));
          const right = Math.max(...lastRow.map(({ rect }) => rect.right));
          const round = Math.max(sizer.width, model.tailMinimumWidth(wanted, this.data.foldControlMinimumWidth));
          joins = right - left + listStyle.interitemSpacing + round <= container.right - container.left + 0.5;
        }
        const ownRow = !joins;
        const current = this._tailRowHeight || baseHeight;
        // Still changing after the last pass: the narrowing did not settle, so it is refused and the control takes its own row.
        const capped = wanted !== current && (this._tailPasses || 0) >= TAIL_MEASURE_PASSES;
        if (capped) this._tailRefused = true;
        const own = ownRow || !!this._tailRefused;
        const ownChanged = own !== !!this._tailOwnRow;
        this._tailOwnRow = own;
        if (wanted === current || (this._tailPasses || 0) >= TAIL_MEASURE_PASSES) {
          this._tailPasses = 0;
          if (ownChanged || capped) this._render(false);
          finish();
          return;
        }
        this._tailPasses = (this._tailPasses || 0) + 1;
        this._tailRowHeight = wanted;
        this._render(false);
        this._measureFold(finish);
      });
    },

    onClearTap() {
      this.triggerEvent('clearbuttontap', { section: 0 });
    },

    /**
     * The clear button of a section's header was tapped (section key `showsClearButton`): `clearbuttontap`
     * {section, sectionTitle}; the host clears the section's data (`menu(_:didTapClearButtonInSection:)`).
     */
    onSectionClearTap(event) {
      const index = Number(event.currentTarget.dataset.section);
      const section = this.model ? this.model.sections.find((s) => s.index === index) : null;
      this.triggerEvent('clearbuttontap', { section: index, sectionTitle: section ? section.title : '' });
    },

    /** A section's clear button and the width cap of its header fold control: nothing when the section shows no clear button. */
    _sectionClearParts(style, section, showsHeader) {
      if (!showsHeader || !section.showsClearButton) return { clear: null, foldHeaderStyle: '' };
      return {
        clear: this._sectionClear(style, section.title),
        foldHeaderStyle: model.foldHeaderWidthCSS({ rtl: model.isRtl(style), shared: true }),
      };
    },

    /** The view data of a section header's clear button: the core's trash masked in the clear color, or the style's own image. */
    _sectionClear(style, title) {
      const view = model.sectionClearButtonView(style);
      const clear = locale.tc('CYLMenuClearSection');
      return {
        image: style.clearButtonImage || coreImages.cyl_trash,
        maskStyle: style.clearButtonImage ? '' : coreIconStyle('cyl_trash', view.color),
        imageStyle: view.imageStyle,
        boxStyle: view.boxStyle,
        label: title ? `${clear} ${title}` : clear,
      };
    },

    /**
     * The list's title over flat tags (the configuration's `title`, `titleImage`, `titlePosition`, `titleStyle`, as over
     * sections; `CYLTagListView.title` with `replaceTags`), or null. Flat tags draw no board, so it is never a board's header.
     */
    _flatListTitle() {
      const configuration = this.data.configuration;
      if (!configuration || (configuration.title == null && configuration.titleImage == null)) return null;
      const m = model.normalize(configuration, { pixelRatio: pixelRatio(), fontScale: fontScale(), dark: theme.isDark(this.data.userInterfaceStyle) });
      return m.listTitle ? model.listTitleView(m.listTitle) : null;
    },

    _hasIdentifier(tag) {
      const id = tag.identifier;
      return (typeof id === 'string' && id.length > 0) || (typeof id === 'number' && id !== 0);
    },

    _identifier(tag) {
      return this._hasIdentifier(tag) ? String(tag.identifier) : String(tag.title);
    },

    _endRenaming() {
      if (this._renaming < 0 && this.data.renamingIndex < 0) return;
      this._renaming = -1;
      this.setData({ renamingIndex: -1, addPlaceholder: locale.tc('CYLMenuAddTagPlaceholder'), addTitle: locale.tc('CYLMenuAddTag') });
      this._updateAddItem();
    },

    /** The add field: while editing and `showsAddItemViewWhileEditing`, or while renaming without the host's editor. */
    _updateAddItem() {
      const renaming = this._renaming >= 0 && !this._renameRequestHandler;
      this.setData({ showsAddItem: this._editing && (this.data.showsAddItemViewWhileEditing || renaming) });
    },

    _updateClearButton() {
      if (!this.data.showsClearButton) {
        this.setData({ clearImage: '', clearMaskStyle: '' });
        return;
      }
      const style = this._style();
      const side = Math.ceil(tagModel.lineHeight(style.headerFontSize || 15));
      const clear = locale.tc('CYLMenuClearSection');
      this.setData({
        // The core's trash is masked in the clear color; an app's own image is shown as it is.
        clearImage: style.clearButtonImage || coreImages.cyl_trash,
        clearMaskStyle: style.clearButtonImage ? ''
          : coreIconStyle('cyl_trash', style.clearButtonColor || style.headerTextColor || '#999999'),
        clearStyle: `width: ${side}px; height: ${side}px`,
        clearLabel: this.data.sectionTitle ? `${clear} ${this.data.sectionTitle}` : clear,
      });
    },

    /** `editableSectionTitles()`: the titles by cache key ({"0": titles}, the flat tags being one section). */
    editableSectionTitles() {
      return { 0: this._tags.map((tag) => String(tag.title)) };
    },

    /** `remoteSource`: the server the tags are also kept on (`fetchSectionsWithKeys(keys, callback)`); null: none. */
    setRemoteSource(source) {
      this._remoteSource = source || null;
    },

    /**
     * `loadSections(withKeys:completion:)`: the titles under `keys` (["0"]) from the cache and the remote source in the
     * order of `loadPolicy`; `completion(sections, origin)` once or twice; downloads are saved to the cache first.
     */
    loadSections(keys, completion) {
      loadSections({ cache: this._cache, remote: this._remoteSource, policy: this.data.loadPolicy, keys, completion });
    },

    onAddInput(event) {
      this.setData({ addText: event.detail.value });
    },

    /** `CYLTagListAddItemView.submit()`: the trimmed name as `requestnewitem` {name, position}; the field is cleared. */
    onAddSubmit() {
      const name = String(this.data.addText || '').trim();
      if (!name) return;
      if (this._renaming >= 0) {
        // A submit while renaming renames.
        this.finishRenaming(name);
        return;
      }
      this.setData({ addText: '' });
      this.triggerEvent('requestnewitem', { name, position: this._tags.length });
      this.saveToCache();
    },

    // MARK: Rendering of flat tags

    _style() {
      // Without a style of its own, the defaults follow dark mode as a section list's do.
      return this.data.listStyle || tagModel.defaultStyle(theme.isDark(this.data.userInterfaceStyle));
    },

    _render(contentChanged) {
      if (!this._tags || !this._usesTags()) return;
      // A change of the tags measures the control's row again (_measureFold, _measureTailRow).
      if (contentChanged) {
        this._tailRowHeight = 0;
        this._tailPasses = 0;
        this._tailOwnRow = false;
        this._tailRefused = false;
      }
      const listStyle = this._style();
      const context = {
        listStyle,
        theme: this.data.colorTheme,
        selection: this._selection,
        pressed: this._pressed,
        defaultTagImage: this.data.defaultTagImage,
        dragging: this._dragging ? this._dragging.current : -1,
        editing: this._editing,
      };
      const renames = this._editing && this.data.supportsRenamingItems;
      const items = this._tags.map((tag, index) => {
        const item = tagModel.renderTag(tag, index, { ...context, renamable: renames });
        item.renamesOnTitleTap = !!item.editingIcons && this.data.renamesOnTitleTapWhileEditing;
        // The key of the list's section 0: the element's id, so the long-press callout finds the tag.
        item.listKey = model.key(TAGS_SECTION, index);
        // Editing shows a blank tag marked deletable (and enabled, so it can be deleted); other blank tags stay hidden.
        item.empty = !this.data.defaultTagImage && tagModel.isEmptyTag(tag)
          && !(this._editing && tag.isDeletable && tag.isEnabled !== false);
        // A space (a word picker cell) is read as "Space", not as silence.
        if (String(tag.title).length > 0 && String(tag.title).trim().length === 0) {
          item.accessibilityLabel = coreString('CYLMenuSpaceCharacter');
        }
        return item;
      });
      const list = tagModel.renderList(listStyle, {
        containerBorderWidth: this.data.containerBorderWidth,
        containerBorderColor: this.data.containerBorderColor,
        containerCornerRadius: this.data.containerCornerRadius,
      });
      // While editing, every change of the tags is saved (a delete, an added tag, a drop; iOS saves after each edit).
      if (contentChanged && this._editing) this.saveToCache();
      const fold = this._fold || { canFold: false, visible: [] };
      const folded = fold.canFold && !this._expanded && !this._editing;
      // The control is as high as its row once measured (_measureTailRow; the base tag height until then) and as wide as that.
      // No tag is narrower than the control at base height (baseWidth), and a titled control is wider than that (its measured
      // width, _measureFold): so are the tags.
      const limit = this.data.defaultVisibleRows;
      const baseHeight = tagModel.tagHeight(listStyle);
      const controlHeight = limit > 0 && this._tailRowHeight ? this._tailRowHeight : baseHeight;
      const tailWidth = limit > 0 ? model.tailMinimumWidth(controlHeight, this.data.foldControlMinimumWidth) : 0;
      const baseWidth = limit > 0 ? model.tailMinimumWidth(baseHeight, this.data.foldControlMinimumWidth) : 0;
      const leastWidth = baseWidth && this.data.foldControlContent !== 'icon'
        ? Math.max(baseWidth, this._tailTitleWidth || 0) : baseWidth;
      const narrowed = this._foldNarrowed(fold, folded);
      items.forEach((item, index) => {
        item.hidden = item.empty || (folded && fold.visible.length > index ? !fold.visible[index] : false);
        if (leastWidth) item.style = `${item.style}; min-width: ${leastWidth}px`;
      });
      // The tags' own styles are kept for _applyFold; the tag the fold narrowed gets its width on top.
      this._tagStyles = items.map((item) => item.style);
      this._narrowed = narrowed;
      items.forEach((item, index) => { item.style = this._tagStyleAt(index, narrowed); });
      // On its own row (`_tailOwnRow`, from _measureTailRow) the control is at base size and fills its row with an end margin; its
      // hidden sizer keeps the round size, the width it would join the row at.
      const ownRow = limit > 0 && !!this._tailOwnRow;
      const drawnHeight = ownRow ? baseHeight : controlHeight;
      // The control is drawn at its height: its corner radius (a capsule's half height) follows that height too.
      const tail = tagModel.renderTag(tagModel.makeTag('x'), 0, {
        listStyle: { ...listStyle, itemHeight: drawnHeight },
        theme: this.data.colorTheme,
      });
      const foldColor = this.data.foldControlColor || listStyle.normal.textColor;
      const foldCss = (height, width, onOwnRow) => `${tail.style}; ${width ? `height: ${height}px; min-width: ${width}px; justify-content: center; ` : ''}`
        + `${width && this.data.foldControlContent === 'icon' ? `width: ${width}px; padding-left: 0; padding-right: 0; ` : ''}`
        + `${onOwnRow && width ? `${model.tailOwnRowMargin(listStyle, width)}; ` : ''}color: ${foldColor}; font-size: ${listStyle.normal.fontSize}px`;
      // The chevron as large as an editing icon: the title's cap height x 1.25 (a text glyph drew a 6 px dash).
      const chevronSide = tagModel.editingIconSide(listStyle.normal.fontSize);
      this.setData({
        flat: true,
        sections: [],
        backgroundStyle: '',
        // The configuration's title is drawn over flat tags too (it was only drawn over sections).
        listTitle: this._flatTitle || null,
        // A tap or a press changes a few tags: only their changed paths are sent, not every tag again (issue #9).
        ...(contentChanged || !this.data.flat ? { items } : listPatch('items', this.data.items, items)),
        list,
        foldStyle: foldCss(drawnHeight, ownRow ? leastWidth : tailWidth, ownRow),
        foldSizerStyle: foldCss(baseHeight, baseWidth, false),
        foldChevronStyle: `width: ${chevronSide}px; height: ${chevronSide}px; `
          + coreIconStyle('cyl_fold_chevron', foldColor),
        tagsFoldContent: this.data.foldControlContent,
        foldTitle: locale.tc(this._expanded ? 'CYLMenuCollapse' : 'CYLMenuExpand'),
      }, () => {
        if (contentChanged) {
          this.triggerEvent('contentchange', { count: this._tags.length });
          this._measureFold();
        }
      });
    },

    _index(event) {
      return Number(event.currentTarget.dataset.index);
    },

    // MARK: Touches of flat tags (press, smear, and the phases of a drag that a long press began)

    onTouchStart(event) {
      const index = this._index(event);
      const touch = event.touches[0];
      this._touchStart = { x: touch.clientX, y: touch.clientY };
      // `allowsSmearSelection`: the tag the finger went down on anchors a smear; the frames find the tags it crosses.
      this._smear = null;
      this._smearPending = this._canSmearFrom(index) ? { anchor: index, rects: null } : null;
      if (this._smearPending && this.createSelectorQuery) {
        const pending = this._smearPending;
        this._measure((rects) => { pending.rects = rects; });
      }
      // Pressed: CYLMenuStyle.highlightedBackgroundColor, only while taps are allowed.
      if (this.data.allowsTapping && this._pressed !== index) {
        this._pressed = index;
        this._render(false);
      }
      const item = this.data.items[index];
      if (item && item.rippleColor) this._showRipple(index, touch, item);
    },

    onTouchMove(event) {
      const touch = event.touches[0];
      const drag = this._dragging;
      const pending = this._smearPending;
      if (!drag && pending && this._touchStart) {
        if (!this._smear && Math.hypot(touch.clientX - this._touchStart.x, touch.clientY - this._touchStart.y) > DRAG_THRESHOLD) {
          this._smear = { anchor: pending.anchor, base: this._selection.slice(), selects: !this._selection.includes(pending.anchor) };
          this._pressed = -1;
          // The host holds its scroller now (a catch binding does not stop native scrolling).
          this.triggerEvent('smearingchange', { smearing: true }, GESTURE_EVENT);
          this._smearTo(pending.anchor);
        }
        if (this._smear && pending.rects) {
          const target = pending.rects.findIndex((rect) => rect && touch.clientX >= rect.left && touch.clientX <= rect.right
            && touch.clientY >= rect.top && touch.clientY <= rect.bottom);
          this._smearTo(target);
        }
        if (this._smear) return;
      }
      if (!drag) {
        if (this._pressed >= 0 && this._touchStart
          && Math.hypot(touch.clientX - this._touchStart.x, touch.clientY - this._touchStart.y) > 10) {
          this._pressed = -1;
          this._render(false);
        }
        return;
      }
      this._reorderChanged(touch);
    },

    onTouchEnd() {
      if (this._smear) this.triggerEvent('smearingchange', { smearing: false }, GESTURE_EVENT);
      this._smear = null;
      this._smearPending = null;
      if (this._pressed >= 0) {
        this._pressed = -1;
        this._render(false);
      }
      if (this._dragging) this._reorderEnd();
    },

    onTouchCancel() {
      if (this._smear) this.triggerEvent('smearingchange', { smearing: false }, GESTURE_EVENT);
      this._smear = null;
      this._smearPending = null;
      this._pressed = -1;
      if (this._dragging) this._reorderCancel();
      this._render(false);
    },

    /** Whether the flat tags can move now: `allowsReordering`, or editing. */
    _canReorder() {
      return !!this.data.allowsReordering || this._editing;
    },

    /** The "reorder" long-press action begins: the tag is picked up (beginInteractiveMovementForItem). */
    _reorderBegin(index, event) {
      const touch = (event.touches && event.touches[0]) || this._touchStart || { clientX: 0, clientY: 0 };
      this._pressed = -1;
      // It is reported as a long press if it does not move.
      this._dragging = {
        from: index,
        current: index,
        start: { x: touch.clientX != null ? touch.clientX : touch.x, y: touch.clientY != null ? touch.clientY : touch.y },
        moved: false,
        rects: null,
      };
      const drag = this._dragging;
      this._updateScrollLock();
      this._render(false);
      this.triggerEvent('reorderingchange', { reordering: true }, GESTURE_EVENT);
      if (this._selection.includes(index)) {
        this.triggerEvent('selectedtagdrag', { position: index, tag: publicTag(this._tags[index]) });
      }
      this._measure((rects) => {
        if (this._dragging === drag) drag.rects = rects;
      });
    },

    /** The drag moves (updateInteractiveMovementTargetPosition): the tag moves to the place under the finger. */
    _reorderChanged(touch) {
      const drag = this._dragging;
      if (Math.hypot(touch.clientX - drag.start.x, touch.clientY - drag.start.y) > DRAG_THRESHOLD) drag.moved = true;
      if (!drag.rects) return;
      const target = drag.rects.findIndex((rect) => rect && touch.clientX >= rect.left && touch.clientX <= rect.right
        && touch.clientY >= rect.top && touch.clientY <= rect.bottom);
      if (target < 0 || target === drag.current) return;
      // The interactive movement: the item moves to the place under the finger, within the section.
      this._tags = tagModel.moveItem(this._tags, drag.current, target);
      this._selection = tagModel.moveSelection(this._selection, drag.current, target);
      drag.current = target;
      drag.rects = null;
      this._render(false);
      this._measure((rects) => {
        if (this._dragging === drag) drag.rects = rects;
      });
    },

    /** The drag ends (endInteractiveMovement): `tagmove` when it moved, else the long press is reported. */
    _reorderEnd() {
      const drag = this._dragging;
      this._dragging = null;
      this._updateScrollLock();
      this._render(false);
      this.triggerEvent('reorderingchange', { reordering: false }, GESTURE_EVENT);
      if (drag.current !== drag.from) {
        // The new order survives a relaunch when the list has a cache.
        this.saveToCache();
        this.triggerEvent('tagmove', { from: drag.from, to: drag.current });
        this.triggerEvent('contentchange', { count: this._tags.length });
      }
      // A long press that did not move is reported (onTagLongClick).
      if (!drag.moved) this._reportLongPress(this._tagItem(drag.current));
    },

    /** The drag is cancelled (cancelInteractiveMovement): back to where it was. */
    _reorderCancel() {
      const drag = this._dragging;
      this._tags = tagModel.moveItem(this._tags, drag.current, drag.from);
      this._selection = tagModel.moveSelection(this._selection, drag.current, drag.from);
      this._dragging = null;
      this._updateScrollLock();
      this.triggerEvent('reorderingchange', { reordering: false }, GESTURE_EVENT);
    },

    /** Holds page scrolling while editing or dragging (`disablesScrollingWhileReordering`): the items catch touchmove. */
    _updateScrollLock() {
      const locked = !!this.data.disablesScrollingWhileReordering && (this._editing || !!this._dragging);
      if (locked !== this.data.scrollLocked) this.setData({ scrollLocked: locked });
    },

    onTap(event) {
      this.dismissCallout();
      const index = this._index(event);
      if (!this.data.allowsTapping) return;
      const tag = this._tags[index];
      if (!tag || tag.isEnabled === false) return;
      const before = this._selection;
      // Editing: a tap reports the tag without changing the selection.
      if (!this._editing) {
        this._selection = tagModel.tapSelection(before, index, this.data.selectionMode, this.data.allowsEmptySelection);
      }
      if (this._selection !== before) this._render(false);
      this.triggerEvent('tagtap', { position: index, tag: publicTag(tag) });
    },

    onDelete(event) {
      const index = this._index(event);
      const tag = this._tags[index];
      if (!tag || !(tag.isDeletable || this._editing) || tag.isEnabled === false) return;
      if (this.data.removesItemsOnDelete) {
        this._tags.splice(index, 1);
        this._selection = tagModel.removeSelection(this._selection, index);
        this._pressed = -1;
        this._render(true);
      }
      this.triggerEvent('tagdelete', { position: index, tag: publicTag(tag) });
    },

    noop() {},

    _measure(callback) {
      this.createSelectorQuery().selectAll('.cyl-tc-item').boundingClientRect((rects) => {
        callback(rects || []);
      }).exec();
    },

    /** AndroidTagView's ripple: a circle from the touch point to the farthest corner, fading out. */
    _showRipple(index, touch, item) {
      this.createSelectorQuery().select(`#cyl-item-${item.listKey}`).boundingClientRect((rect) => {
        if (!rect) return;
        const x = touch.clientX - rect.left;
        const y = touch.clientY - rect.top;
        const dx = Math.max(x, rect.width - x);
        const dy = Math.max(y, rect.height - y);
        const radius = Math.sqrt(dx * dx + dy * dy);
        const id = this._rippleId++;
        const key = item.key;
        const style = `left: ${x - radius}px; top: ${y - radius}px; width: ${2 * radius}px; height: ${2 * radius}px; `
          + `background-color: ${item.rippleColor}; animation-duration: ${item.rippleDuration}s`;
        this.setData({ [`ripples.k${key}`]: [{ id, style }] });
        setTimeout(() => {
          const current = this.data.ripples[`k${key}`];
          if (current && current[0] && current[0].id === id) this.setData({ [`ripples.k${key}`]: null });
        }, item.rippleDuration * 1000);
      }).exec();
    },
  },
});
