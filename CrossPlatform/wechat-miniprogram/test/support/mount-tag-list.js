// A shared stand-in for the mini program runtime, used by the tag list's unit tests: Component, setData, the selector
// query and the events (nothing is measured). One copy, so that the tests do not repeat it.

const path = require('node:path');

const PACKAGE = path.join(__dirname, '..', '..', 'packages', 'cyl-tag-list-miniprogram', 'miniprogram_dist');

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

/** The component with stand-ins for Component, setData and the selector query (nothing is measured: no section folds). */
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
  const events = [];
  const query = { in() { return query; }, select() { return query; }, selectAll() { return query; }, boundingClientRect() { return query; }, exec() {} };
  const instance = {
    data,
    events,
    setData(patch, callback) {
      for (const [key, value] of Object.entries(patch)) setPath(this.data, key, value);
      if (callback) callback();
    },
    triggerEvent(name, detail) { events.push({ name, detail }); },
    createSelectorQuery() { return query; },
    createIntersectionObserver() { return { relativeToViewport() { return this; }, observe() {}, disconnect() {} }; },
    ...definition.methods,
  };
  definition.lifetimes.created.call(instance);
  definition.lifetimes.attached.call(instance);
  return instance;
}

module.exports = { mount, setPath, PACKAGE };
