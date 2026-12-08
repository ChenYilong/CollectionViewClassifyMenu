/**
 * Path-keyed `setData` patches (issue #9: a list of many tags stutters on every tap). A tap changes a few fields (one
 * tag's `selected` and style, one section's fold flags), yet sending the whole `sections` or `items` array again makes
 * WeChat serialize every tag and diff it in the view layer. `listPatch` compares the array that is shown with the one
 * just built and returns only the changed paths ("sections[2].items[5].selected"), as the iOS menu keeps each tag's size
 * and lays out only what changed. No `wx` call, so node tests use it as it is.
 *
 * Rules, so the view ends as with a whole-array send:
 * - an array whose length changed is sent whole;
 * - an object whose keys changed, or whose field became `undefined` (setData ignores `undefined` at a path), is sent whole;
 * - positions are array positions, not the `index` fields of the data.
 */

function isPlainObject(value) {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

function sameKeys(a, b) {
  const keys = Object.keys(a);
  if (keys.length !== Object.keys(b).length) return false;
  // Own keys of b (ES2015; Object.hasOwn needs a newer base library).
  const own = new Set(Object.keys(b));
  return keys.every((key) => own.has(key));
}

/** Adds to `patch` what turns `previous` into `next` at `path`; returns `patch`. */
function valuePatch(path, previous, next, patch) {
  if (previous === next) return patch;
  if (Array.isArray(previous) && Array.isArray(next)) return listPatch(path, previous, next, patch);
  if (!isPlainObject(previous) || !isPlainObject(next) || !sameKeys(previous, next)) {
    patch[path] = next;
    return patch;
  }
  const fields = {};
  for (const key of Object.keys(next)) {
    const value = next[key];
    if (value === previous[key]) continue;
    if (value === undefined) {
      patch[path] = next;
      return patch;
    }
    valuePatch(`${path}.${key}`, previous[key], value, fields);
  }
  return Object.assign(patch, fields);
}

/**
 * The changed paths of the array `next` under `path` (e.g. "sections"), compared with `previous` (the array shown, as
 * `this.data.sections`); `{}` when nothing changed. Adds to `patch` when given.
 */
function listPatch(path, previous, next, patch = {}) {
  if (!Array.isArray(previous) || !Array.isArray(next) || previous.length !== next.length) {
    patch[path] = next;
    return patch;
  }
  next.forEach((value, i) => valuePatch(`${path}[${i}]`, previous[i], value, patch));
  return patch;
}

module.exports = { listPatch };
