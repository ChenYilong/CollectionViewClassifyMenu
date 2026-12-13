'use strict';
// A tap on the delete indicator (CYLTagListView.deleteItem(at:)): a deletable, enabled item leaves the component's own copy of
// the configuration, the selection moves up behind it, `tagdelete` is reported, and the host's object is not changed.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');

const PACKAGE = path.join(__dirname, '..', 'packages', 'cyl-tag-list-miniprogram', 'miniprogram_dist');
const model = require(path.join(PACKAGE, 'cyl-tag-list', 'model.js'));

function mount(configuration) {
  let definition;
  global.Component = (def) => { definition = def; };
  global.wx = { getWindowInfo: () => ({ pixelRatio: 2 }), nextTick: (fn) => fn() };
  const file = path.join(PACKAGE, 'cyl-tag-list', 'cyl-tag-list.js');
  delete require.cache[require.resolve(file)];
  require(file);
  const events = [];
  const instance = {
    data: { ...(definition.data || {}) },
    setData(patch) { Object.assign(this.data, patch); },
    triggerEvent(name, detail) { events.push({ name, detail }); },
    events,
    ...definition.methods,
    // The rebuild and the drawing need the runtime's layout queries; the delete only needs the model and the selection.
    render() {},
    rebuild() {},
    dismissCallout() {},
  };
  for (const [key, spec] of Object.entries(definition.properties || {})) instance.data[key] = spec.value;
  instance.data.configuration = configuration;
  instance.model = model.normalize(configuration);
  instance.selection = instance.model.selectedItems.slice();
  return instance;
}

const configuration = () => ({
  selectionMode: 'multiple',
  selectedItems: ['0-0', '0-2'],
  sections: [{ title: 'S', items: ['A', { title: 'B', deletable: true }, 'C', { title: 'D', deletable: true, enabled: false }] }],
});
const tap = (instance, key) => instance.onItemDelete({ currentTarget: { dataset: { key } } });

test('a deletable item leaves the component copy and the selection shifts', () => {
  const host = configuration();
  const instance = mount(host);
  tap(instance, '0-1');
  assert.deepEqual(instance.data.configuration.sections[0].items.map((item) => item.title || item), ['A', 'C', { title: 'D', deletable: true, enabled: false }.title]);
  assert.deepEqual(instance.data.configuration.selectedItems, ['0-0', '0-1']);
  assert.deepEqual(instance.events, [{ name: 'tagdelete', detail: { section: 0, item: 1, title: 'B' } }]);
  assert.equal(host.sections[0].items.length, 4, 'the host object is untouched');
});

test('a tag that is not deletable, or not enabled, is not deleted', () => {
  const instance = mount(configuration());
  tap(instance, '0-0');
  tap(instance, '0-3');
  assert.equal(instance.data.configuration.sections[0].items.length, 4);
  assert.deepEqual(instance.events, []);
});
