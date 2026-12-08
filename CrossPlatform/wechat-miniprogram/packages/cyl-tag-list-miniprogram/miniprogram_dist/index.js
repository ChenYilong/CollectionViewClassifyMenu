/**
 * cyl-collection-view-classify-menu-miniprogram: the tag list and the image tag of CollectionViewClassifyMenu for WeChat Mini Programs. The
 * components are used by path (usingComponents):
 *
 *   "cyl-tag-list":  "cyl-collection-view-classify-menu-miniprogram/cyl-tag-list/cyl-tag-list" (sections from a configuration, or flat tags)
 *   "cyl-tag-image": "cyl-collection-view-classify-menu-miniprogram/cyl-tag-image/cyl-tag-image"
 *   "cyl-tag-button": "cyl-collection-view-classify-menu-miniprogram/cyl-tag-button/cyl-tag-button" (one tag on its own: icon, title, badge)
 *
 * This module gathers their models and settings for scripts: `tagList` (the configuration of sections), `tagModel`
 * (the flat tags: CYLTag, the CYLMenuStyle presets, the color themes).
 */
module.exports = {
  tagList: require('./cyl-tag-list/model.js'),
  tagModel: require('./cyl-tag-list/tag-model.js'),
  tagImage: require('./cyl-tag-image/model.js'),
  symbols: require('./cyl-tag-list/symbols.js'),
  animations: require('./cyl-tag-list/animations.js'),
  locale: require('./locale.js'),
  coreStrings: require('./core-strings.js'),
};
