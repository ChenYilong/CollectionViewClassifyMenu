/**
 * The backdrop behind CYLTabBar on the example's tab pages: a diagonal gradient and two waves travelling in opposite
 * directions (docs/instructions/examples.md, "The wave animation"). CSS animates only transforms. The waves are
 * paused while the page is hidden and still after a launch with ?still=1. Decorative: hidden from screen readers.
 */
const glass = require('../../utils/glass-style.js');

Component({
  data: { still: false, paused: false },

  lifetimes: {
    attached() {
      this.setData({ still: glass.isStill() });
    },
  },

  pageLifetimes: {
    show() {
      this.setData({ paused: false });
    },
    hide() {
      this.setData({ paused: true });
    },
  },
});
