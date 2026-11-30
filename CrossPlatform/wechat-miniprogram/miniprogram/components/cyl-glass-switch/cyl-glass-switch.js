/**
 * The row with the example's Liquid Glass switch, on the first page of each tab (the iOS example has it in the
 * navigation bar). It sends "glasschange" after a change; the page restyles its tag list and tab bar.
 */
const glass = require('../../utils/glass-style.js');
const { t } = require('../../utils/i18n.js');

Component({
  data: { title: '', checked: true },

  lifetimes: {
    attached() {
      this.setData({ title: t('液态玻璃'), checked: glass.isGlass() });
    },
  },

  pageLifetimes: {
    // The switch is shared: another tab may have changed it.
    show() {
      this.setData({ checked: glass.isGlass() });
    },
  },

  methods: {
    onChange(event) {
      glass.setGlass(event.detail.value);
      this.setData({ checked: glass.isGlass() });
      this.triggerEvent('glasschange', { glass: glass.isGlass() });
    },
  },
});
