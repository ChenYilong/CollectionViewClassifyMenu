// [EN] The content-height report of CYLTagListView (onContentHeightChange), as decided by CYLContentHeightReporter: the first
//      height once the width is known, a new height when folding or the bottom inset changes it, and no repeat of an
//      unchanged height. Run by `node --test`; the ArkUI view that adds the bottom inset to the content height is not covered.
// [CN] CYLTagListView 的内容高度上报（onContentHeightChange），由 CYLContentHeightReporter 决定：宽度已知后上报第一个高度，
//      折叠或底部留白改变高度时再次上报，未变化的高度不重复上报。由 `node --test` 运行；把底部留白加到内容高度上的 ArkUI 视图不在覆盖范围内。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';

const { CYLContentHeightReporter } = await import('../src/main/ets/components/CYLContentHeightReporter.ts');

test('nothing is reported until the width is known, then the first height once', () => {
  const reporter = new CYLContentHeightReporter();
  assert.equal(reporter.next(300, false), undefined);
  assert.equal(reporter.next(300, false), undefined);
  assert.equal(reporter.next(300, true), 300);
});

test('a first height of 0 is reported once the width is known', () => {
  const reporter = new CYLContentHeightReporter();
  assert.equal(reporter.next(0, true), 0);
  assert.equal(reporter.next(0, true), undefined);
});

test('a change of the height (folding, or the bottom inset) is reported again', () => {
  const reporter = new CYLContentHeightReporter();
  assert.equal(reporter.next(300, true), 300);
  // The bottom inset is added to the content height by the view: the total changes.
  assert.equal(reporter.next(356, true), 356);
  // Folding a section makes the content shorter.
  assert.equal(reporter.next(200, true), 200);
});

test('an unchanged height is not repeated', () => {
  const reporter = new CYLContentHeightReporter();
  assert.equal(reporter.next(420, true), 420);
  assert.equal(reporter.next(420, true), undefined);
  assert.equal(reporter.next(420, true), undefined);
});

test('a width that becomes known later reports the height it has then, once', () => {
  const reporter = new CYLContentHeightReporter();
  assert.equal(reporter.next(500, false), undefined);
  assert.equal(reporter.next(500, true), 500);
  assert.equal(reporter.next(500, true), undefined);
});
