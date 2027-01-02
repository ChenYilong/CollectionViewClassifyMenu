'use strict';
// The saved frames of the tag list are keyed by position ("section-item"): they follow their items when the list moves,
// inserts, removes or deletes them, so a tag scrolled back into view keeps its own frame.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { mount, PACKAGE } = require('./support/mount-tag-list');

const tagModel = require(path.join(PACKAGE, 'cyl-tag-list', 'tag-model.js'));

/** Flat tags a, b, c, d and their saved frames by position. */
function flatList(titles = ['a', 'b', 'c', 'd']) {
  return mount({ tags: titles.map((title) => tagModel.makeTag(title)) });
}

const frames = (instance) => [...instance._heldFrames.entries()].map(([key, held]) => [key, held.url, held.progress]);

test('a removed tag takes its frame, and the tags after it keep theirs at their new places', () => {
  const instance = flatList();
  instance._heldFrames = new Map([['0-1', { url: 'b', progress: 0.4, playing: false }], ['0-3', { url: 'd', progress: 0.7, playing: false }]]);
  instance.removeTag(1);
  assert.deepEqual(frames(instance), [['0-2', 'd', 0.7]]);
});

test('an inserted tag moves the frames of the tags from its place on', () => {
  const instance = flatList();
  instance._heldFrames = new Map([['0-0', { url: 'a', progress: 0.4, playing: false }], ['0-2', { url: 'c', progress: 0.6, playing: false }]]);
  instance.insertTag(tagModel.makeTag('x'), 1);
  assert.deepEqual(frames(instance), [['0-0', 'a', 0.4], ['0-3', 'c', 0.6]]);
});

test('a cancelled move puts the frame of the tag back where it was', () => {
  const instance = flatList();
  // c was dragged to the front: its frame was saved at its new place, and the cancel takes it back to place 2.
  instance._tags = [instance._tags[2], instance._tags[0], instance._tags[1], instance._tags[3]];
  instance._heldFrames = new Map([['0-0', { url: 'c', progress: 0.5, playing: false }]]);
  instance._dragging = { from: 2, current: 0, start: { x: 0, y: 0 }, moved: true };
  instance._reorderCancel();
  assert.deepEqual(frames(instance), [['0-2', 'c', 0.5]]);
});

test('removing every tag drops the frames of the tags, not those of sections', () => {
  const instance = flatList();
  instance._heldFrames = new Map([['0-1', { url: 'b', progress: 0.4, playing: false }], ['2-0', { url: 'z', progress: 0.2, playing: false }]]);
  instance.removeAllTags();
  assert.deepEqual(frames(instance), [['2-0', 'z', 0.2]]);
});

test('a deleted item of a section takes its frame, and the items after it move up', () => {
  const configuration = {
    sections: [{ title: 'S', items: ['A', { title: 'B', deletable: true }, 'C'] }],
  };
  const instance = mount({ configuration });
  instance._heldFrames = new Map([['0-1', { url: 'b', progress: 0.3, playing: false }], ['0-2', { url: 'c', progress: 0.6, playing: false }]]);
  instance.onItemDelete({ currentTarget: { dataset: { key: '0-1' } } });
  assert.deepEqual(frames(instance), [['0-1', 'c', 0.6]]);
});
