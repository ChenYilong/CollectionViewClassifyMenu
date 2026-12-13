const test = require('node:test')
const assert = require('node:assert')
const fs = require('node:fs')
const path = require('node:path')
const { build } = require('../build.js')

const dist = fs.readFileSync(path.join(__dirname, '../dist/cyl-tag-list.js'), 'utf8')

test('dist is up to date with src and the mini program model', () => {
  assert.strictEqual(dist, build())
})

test('the glass is the one the mini program draws', () => {
  assert.ok(!dist.includes('__GLASS_'))
  for (const value of ['border-radius:1000px', '--cyl-item-inset:14px', 'background-color:rgba(225,222,220,0.10)', 'blur(16px) saturate(160%) brightness(1.05)', 'border-radius:10px']) {
    assert.ok(dist.includes(value), value)
  }
})

test('the script does nothing without a browser', () => {
  assert.doesNotThrow(() => require('../dist/cyl-tag-list.js'))
})
