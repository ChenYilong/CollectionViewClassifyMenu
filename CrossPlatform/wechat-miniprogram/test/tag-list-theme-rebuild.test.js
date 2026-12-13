/**
 * PR #76 review: a rebuild for another reason than new tags (the system theme changed) keeps the user's selection of the
 * flat tags the configuration gave; other configured tags start with none (node --test, with stand-ins for Component).
 */
const test = require('node:test');
const assert = require('node:assert/strict');
const { mount } = require('./support/mount-tag-list.js');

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
