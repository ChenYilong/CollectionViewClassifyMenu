// The WeChat Mini Program example of CollectionViewClassifyMenu (CrossPlatform/wechat-miniprogram/README.md).
// Registers the example's animation files and engines with the tag list library before any page shows a tag.
require('./utils/tag-animations.js');
const glass = require('./utils/glass-style.js');

App({
  onLaunch(options) {
    glass.launch(options);
  },
});
