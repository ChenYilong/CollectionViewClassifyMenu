const test = require('node:test')
const assert = require('node:assert')
const fs = require('node:fs')
const path = require('node:path')

const src = fs.readFileSync(path.join(__dirname, '../src/cyl-tag-list.js'), 'utf8')

// [EN] A layout size comes from offsetWidth and offsetHeight: getBoundingClientRect includes CSS transforms, so a list laid
//      out under a scaled dialog would keep the scaled size. Positions (`top`) may still use it.
// [CN] 布局尺寸取 offsetWidth 与 offsetHeight：getBoundingClientRect 包含 CSS 变换，在缩放对话框中布局的列表会保留缩放后的尺寸。
//      位置（`top`）仍可使用它。
test('layout sizes come from offsetWidth and offsetHeight, not getBoundingClientRect', () => {
  assert.deepStrictEqual(src.match(/getBoundingClientRect\(\)\s*\.\s*(width|height)/g) || [], [])
})
