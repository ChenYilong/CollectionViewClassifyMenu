/**
 * PR #76 review: a rebuild for another reason than new tags (the system theme changed) keeps the user's selection of the
 * flat tags the configuration gave; other configured tags start with none (node --test, with stand-ins for Component).
 */
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');

const PACKAGE = path.join(__dirname, '..', 'packages', 'cyl-tag-list-miniprogram', 'miniprogram_dist');

/** Sets `path` ("a.b[2].c") in `target`, as setData does. */
function setPath(target, keyPath, value) {
  const parts = keyPath.replace(/\[(\d+)\]/g, '.$1').split('.');
  let node = target;
  for (let i = 0; i < parts.length - 1; i += 1) {
    if (node[parts[i]] == null) node[parts[i]] = /^\d+$/.test(parts[i + 1]) ? [] : {};
    node = node[parts[i]];
  }
  node[parts[parts.length - 1]] = value;
}

function mount(properties) {
  let definition;
  global.Component = (def) => { definition = def; };
  const file = path.join(PACKAGE, 'cyl-tag-list', 'cyl-tag-list.js');
  delete require.cache[require.resolve(file)];
  require(file);
  delete global.Component;
  const data = { ...(definition.data || {}) };
  for (const [key, spec] of Object.entries(definition.properties || {})) data[key] = spec.value;
  Object.assign(data, properties);
  const instance = {
    data,
    setData(patch, callback) {
      for (const [key, value] of Object.entries(patch)) setPath(this.data, key, value);
      if (callback) callback();
    },
    triggerEvent() {},
    ...definition.methods,
  };
  definition.lifetimes.created.call(instance);
  definition.lifetimes.attached.call(instance);
  return instance;
}

test('a rebuild with the same configured tags keeps the selection, other tags start without one', () => {
  const list = mount({ configuration: { tags: ['A', 'B', 'C'] } });
  list.toggleSelection(1);
  assert.deepEqual(list._selection, [1]);
  list.rebuild();
  assert.deepEqual(list._selection, [1], 'a theme change does not clear the selection');
  list.data.configuration = { tags: ['A', 'B', 'C', 'D'] };
  list.rebuild();
  assert.deepEqual(list._selection, [], 'other configured tags start without a selection');
});
