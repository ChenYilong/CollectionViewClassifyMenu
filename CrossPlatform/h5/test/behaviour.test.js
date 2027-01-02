// [EN] The element in a browser: items, the click event, the fold and its localized label. Skipped without Playwright.
// [CN] 浏览器中的元素行为：items、点击事件、折叠及其本地化标签。未安装 Playwright 时跳过。
const test = require('node:test')
const assert = require('node:assert')
const path = require('node:path')

let playwright = null
try { playwright = require('playwright') } catch { playwright = null }
const skip = playwright ? false : 'playwright is not installed'
const script = path.join(__dirname, '../dist/cyl-tag-list.js')

async function withPage(lang, run) {
  const browser = await playwright.chromium.launch()
  try {
    const page = await browser.newPage({ viewport: { width: 320, height: 600 } })
    await page.setContent(`<!doctype html><html lang="${lang}"><body><cyl-tag-list default-visible-rows="2"></cyl-tag-list></body></html>`)
    await page.addScriptTag({ path: script })
    await page.evaluate(() => {
      window.events = []
      const list = document.querySelector('cyl-tag-list')
      list.addEventListener('cyltagclick', (event) => window.events.push(['click', event.detail.title, event.detail.index]))
      list.addEventListener('cylfoldchange', (event) => window.events.push(['fold', event.detail.expanded]))
      list.items = Array.from({ length: 14 }, (_, i) => `Category ${i}`)
    })
    await page.waitForFunction(() => !document.querySelector('cyl-tag-list').shadowRoot.querySelector('.fold').hidden)
    await run(page)
  } finally {
    await browser.close()
  }
}

const shown = (page) => page.evaluate(() => Array.from(document.querySelector('cyl-tag-list').children).filter((tag) => tag.offsetParent !== null).length)

test('items, the click event and the fold', { skip }, async () => {
  await withPage('en', async (page) => {
    assert.ok(await shown(page) < 14)
    await page.click('cyl-tag-list > button:first-child')
    await page.click('cyl-tag-list .fold')
    await page.waitForFunction(() => !document.querySelector('cyl-tag-list [data-cyl-folded]'))
    assert.strictEqual(await shown(page), 14)
    assert.deepStrictEqual(await page.evaluate(() => window.events), [['click', 'Category 0', 0], ['fold', true]])
  })
})

test('the fold label follows the language', { skip }, async () => {
  for (const [lang, more] of [['en', 'More'], ['zh-CN', '更多'], ['fr', 'More']]) {
    await withPage(lang, async (page) => {
      assert.strictEqual(await page.getAttribute('cyl-tag-list .fold', 'aria-label'), more, lang)
    })
  }
})

test('focus ring, reduced motion and forced colors', { skip }, async () => {
  await withPage('en', async (page) => {
    const style = (selector, property) => page.evaluate(([selector, property]) => {
      const list = document.querySelector('cyl-tag-list')
      const element = selector === 'svg' ? list.shadowRoot.querySelector('.fold svg') : list.firstElementChild
      return getComputedStyle(element)[property]
    }, [selector, property])
    await page.keyboard.press('Tab')
    assert.strictEqual(await style('tag', 'outlineWidth'), '2px')
    await page.emulateMedia({ reducedMotion: 'reduce' })
    assert.strictEqual(await style('svg', 'transitionDuration'), '0s')
    await page.emulateMedia({ forcedColors: 'active' })
    assert.strictEqual(await style('tag', 'borderTopStyle'), 'solid')
  })
})

test('the tail control is as high as its row and round, or fold-min-width wide', { skip }, async () => {
  const browser = await playwright.chromium.launch()
  try {
    for (const [attribute, css, width, height] of [['', '', 36, 36], ['', 'button{height:28px}', 28, 28], ['', 'button{height:52px}', 52, 52],
      ['fold-min-width="60"', 'button{height:52px}', 60, 52]]) {
      const page = await browser.newPage({ viewport: { width: 320, height: 600 } })
      const tags = Array.from({ length: 30 }, (_, i) => `<button>${i}</button>`).join('')
      await page.setContent(`<style>${css}</style><cyl-tag-list default-visible-rows="1" ${attribute}>${tags}</cyl-tag-list>`)
      await page.addScriptTag({ content: require('node:fs').readFileSync(require('node:path').join(__dirname, '../dist/cyl-tag-list.js'), 'utf8') })
      await page.waitForFunction(() => !document.querySelector('cyl-tag-list').shadowRoot.querySelector('.fold').hidden)
      const box = await page.evaluate(() => {
        const rect = document.querySelector('cyl-tag-list').shadowRoot.querySelector('.fold').getBoundingClientRect()
        return [rect.width, rect.height]
      })
      assert.deepStrictEqual(box, [width, height], `${attribute} ${css}`)
      await page.close()
    }
  } finally {
    await browser.close()
  }
})

test('the tail control takes the tag radius that page CSS sets, and goes back to round', { skip }, async () => {
  const browser = await playwright.chromium.launch()
  try {
    for (const [css, size] of [['', 36], ['button{height:52px}', 52]]) {
      const page = await browser.newPage({ viewport: { width: 320, height: 600 } })
      const tags = Array.from({ length: 30 }, (_, i) => `<button>${i}</button>`).join('')
      await page.setContent(`<style>${css}</style><cyl-tag-list default-visible-rows="1">${tags}</cyl-tag-list>`)
      await page.addScriptTag({ content: require('node:fs').readFileSync(script, 'utf8') })
      await page.waitForFunction(() => !document.querySelector('cyl-tag-list').shadowRoot.querySelector('.fold').hidden)
      const fold = () => page.evaluate(() => {
        const element = document.querySelector('cyl-tag-list').shadowRoot.querySelector('.fold')
        const rect = element.getBoundingClientRect()
        return [getComputedStyle(element).borderTopLeftRadius, rect.width, rect.height]
      })
      const radius = (value) => page.waitForFunction((value) => getComputedStyle(document.querySelector('cyl-tag-list').shadowRoot.querySelector('.fold')).borderTopLeftRadius === value, value, { timeout: 5000 })
      assert.deepStrictEqual(await fold(), ['1000px', size, size], 'default')
      // [EN] Only the stylesheet changes: no resize, attribute or slot change.
      // [CN] 只改样式表：没有尺寸、属性或插槽变化。
      const style = await page.addStyleTag({ content: 'cyl-tag-list button { border-radius: 6px }' })
      await radius('6px')
      assert.deepStrictEqual(await fold(), ['6px', size, size], 'page 6px')
      await page.emulateMedia({ colorScheme: 'dark' })
      assert.deepStrictEqual(await fold(), ['6px', size, size], 'dark')
      await style.evaluate((element) => element.remove())
      await radius('1000px')
      assert.deepStrictEqual(await fold(), ['1000px', size, size], 'back to round')
      await page.close()
    }
  } finally {
    await browser.close()
  }
})

// [EN] Refraction is checked in Chromium only: headless WebKit draws no backdrop filter at all.
// [CN] 折射只在 Chromium 中检查：无界面的 WebKit 完全不绘制 backdrop-filter。
test('the board refracts in Chromium, and the map follows its size', { skip }, async () => {
  await withPage('en', async (page) => {
    // [EN] The host's own setting leaks into headless Chromium, so both states are set here.
    // [CN] 无界面 Chromium 会继承本机设置，因此这里显式设置两种状态。
    const session = await page.context().newCDPSession(page)
    const transparency = (value) => session.send('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-reduced-transparency', value }] })
    await transparency('no-preference')
    await page.addStyleTag({ content: 'body { background: repeating-linear-gradient(90deg, #e11 0 14px, #fff 14px 28px) }' })
    const board = () => page.evaluate(() => {
      const root = document.querySelector('cyl-tag-list').shadowRoot
      const element = root.querySelector('.board')
      return {
        filter: getComputedStyle(element).backdropFilter,
        size: [element.offsetWidth, element.offsetHeight],
        map: ['width', 'height'].map((name) => Number(root.querySelector('feImage').getAttribute(name))),
      }
    })
    await page.waitForFunction(() => document.querySelector('cyl-tag-list').shadowRoot.querySelector('.board.refract'))
    const folded = await board()
    assert.match(folded.filter, /url\(/)
    assert.deepStrictEqual(folded.map, folded.size)
    const bent = await page.screenshot()
    await page.evaluate(() => document.querySelector('cyl-tag-list').shadowRoot.querySelector('feDisplacementMap').setAttribute('scale', '0'))
    assert.ok(!bent.equals(await page.screenshot()), 'the displacement changes no pixel')
    await transparency('reduce')
    assert.doesNotMatch((await board()).filter, /url\(/)
    await transparency('no-preference')
    await page.evaluate(() => { document.querySelector('cyl-tag-list').expanded = true })
    await page.waitForFunction((height) => Number(document.querySelector('cyl-tag-list').shadowRoot.querySelector('feImage').getAttribute('height')) > height, folded.size[1])
  })
})

test('no refraction outside Chromium', { skip }, async () => {
  const browser = await playwright.chromium.launch()
  try {
    const page = await browser.newPage()
    await page.addInitScript(() => Object.defineProperty(Navigator.prototype, 'userAgentData', { get: () => ({ brands: [{ brand: 'Other' }] }) }))
    await page.goto('about:blank')
    await page.setContent('<cyl-tag-list><button>One</button></cyl-tag-list>')
    await page.addScriptTag({ path: script })
    await page.waitForTimeout(100)
    assert.strictEqual(await page.evaluate(() => document.querySelector('cyl-tag-list').shadowRoot.querySelectorAll('.refract').length), 0)
  } finally {
    await browser.close()
  }
})

test('an empty item is not displayed and the later ones keep their index', { skip }, async () => {
  await withPage('en', async (page) => {
    await page.evaluate(() => { document.querySelector('cyl-tag-list').items = ['First', '', 'Third'] })
    assert.strictEqual(await shown(page), 2)
    await page.click('cyl-tag-list > button:nth-child(3)')
    assert.deepStrictEqual(await page.evaluate(() => window.events.at(-1)), ['click', 'Third', 2])
  })
})

// [EN] The iOS test's titles: the third is the widest, and the last two are hidden while folded.
// [CN] iOS 测试的标题：第三个最宽，折叠时最后两个被隐藏。
const WIDE = ['Compare with the system UITabBar', 'Push to a system UITabBarController', 'Push to another CYLFlatDesignTabBarController']
const MORE = ['Hidden one', 'Hidden two']

// [EN] A list with `items` in a page of its own: `rows` rows shown while folded, plus extra `attributes` and page `css`.
// [CN] 独立页面中的标签列表：`items` 为标签，折叠时显示 `rows` 行，另可设置 `attributes` 与页面 `css`。
async function withTagList({ rows = 3, attributes = '', css = '', items }, run) {
  const browser = await playwright.chromium.launch()
  try {
    const page = await browser.newPage({ viewport: { width: 900, height: 600 } })
    await page.setContent(`<!doctype html><html lang="en"><head><style>${css}</style></head><body><cyl-tag-list default-visible-rows="${rows}" ${attributes}></cyl-tag-list></body></html>`)
    await page.addScriptTag({ path: script })
    await page.evaluate((items) => { document.querySelector('cyl-tag-list').items = items }, items)
    await run(page)
  } finally {
    await browser.close()
  }
}

// [EN] The tags (top, width, height, shown, narrowed), the fold's box, and the board's content width and gap, as laid out.
// [CN] 当前布局下的标签（顶部、宽、高、是否可见、是否收窄）、折叠控件的框，以及底板的内容宽度与间距。
const geometry = (page) => page.evaluate(() => {
  const list = document.querySelector('cyl-tag-list')
  const root = list.shadowRoot
  const board = root.querySelector('.board')
  const style = getComputedStyle(board)
  const box = (element) => {
    const rect = element.getBoundingClientRect()
    return { top: Math.round(rect.top), width: rect.width, height: rect.height }
  }
  const tags = Array.from(list.children).map((tag) => ({
    ...box(tag), shown: tag.offsetParent !== null, narrowed: tag.hasAttribute('data-cyl-narrowed'),
  }))
  const inset = (name) => parseFloat(style[name]) || 0
  const insets = ['paddingLeft', 'paddingRight', 'borderLeftWidth', 'borderRightWidth'].reduce((sum, name) => sum + inset(name), 0)
  return {
    tags,
    shown: tags.filter((tag) => tag.shown),
    fold: root.querySelector('.fold').hidden ? null : box(root.querySelector('.fold')),
    content: board.getBoundingClientRect().width - insets,
    gap: inset('columnGap'),
  }
})

// [EN] Sets the list's content width (the board's inside width, without its padding and border) to `inside` px.
// [CN] 把列表的内容宽度（不含底板内边距与边框）设为 `inside` 像素。
const setContentWidth = (page, inside) => page.evaluate((inside) => {
  const list = document.querySelector('cyl-tag-list')
  const board = list.shadowRoot.querySelector('.board')
  const style = getComputedStyle(board)
  const inset = (name) => parseFloat(style[name]) || 0
  const insets = ['paddingLeft', 'paddingRight', 'borderLeftWidth', 'borderRightWidth'].reduce((sum, name) => sum + inset(name), 0)
  const content = board.getBoundingClientRect().width - insets
  list.style.width = `${list.getBoundingClientRect().width + inside - content}px`
}, inside)

// [EN] Sets the list as narrow as the iOS test does: the widest of the first three titles fits, but not it and the control.
// [CN] 按 iOS 测试收窄列表：前三个标题中最宽的能放下，但放不下它与折叠控件。
async function narrowToWidestTitle(page) {
  const before = await geometry(page)
  assert.strictEqual(before.tags[2].width, Math.max(...before.tags.slice(0, 3).map((tag) => tag.width)), 'the third title is the widest')
  await setContentWidth(page, Math.ceil(before.tags[2].width) + 8)
  await page.waitForFunction(() => document.querySelector('cyl-tag-list').children[2].hasAttribute('data-cyl-narrowed'))
  return before
}

// [EN] Three tags shown on three rows, the control on the third row, as big as `width` by `height`, and the third tag
// narrowed so that it and the control fit on that row.
// [CN] 显示三个标签，位于三行；控件位于第三行，尺寸为 `width` 乘 `height`；第三个标签收窄，使它与控件同处该行。
function assertThreeRowsWithControl(geo, { width, height }) {
  assert.strictEqual(geo.shown.length, 3, 'three tags are shown')
  assert.strictEqual(new Set([...geo.shown.map((tag) => tag.top), geo.fold.top]).size, 3, 'three rows')
  assert.strictEqual(geo.fold.top, geo.shown[2].top, 'the control is on the third row')
  assert.deepStrictEqual([geo.fold.width, geo.fold.height], [width, height], 'the control size')
  assert.ok(geo.fold.width >= geo.fold.height, 'the control is at least as wide as it is high')
  assert.ok(Math.abs(geo.shown[2].width - Math.floor(geo.content - geo.gap - geo.fold.width)) <= 1, 'the last tag is narrowed')
}

test('the tail control narrows a wide last tag, and expanding restores it', { skip }, async () => {
  await withTagList({ items: [...WIDE, ...MORE] }, async (page) => {
    const before = await narrowToWidestTitle(page)
    const after = await geometry(page)
    assertThreeRowsWithControl(after, { width: 36, height: 36 })
    assert.ok(await page.evaluate(() => { const tag = document.querySelector('cyl-tag-list').children[2]; return tag.scrollWidth > tag.clientWidth }), 'the title truncates')
    await page.evaluate(() => { document.querySelector('cyl-tag-list').expanded = true })
    await page.waitForFunction(() => !document.querySelector('cyl-tag-list').children[2].hasAttribute('data-cyl-narrowed'))
    const expanded = await geometry(page)
    assert.ok(expanded.tags[2].width >= before.tags[2].width - 0.5, 'expanding restores the full width')
  })
})

test('a taller last tag makes the control as tall as its row, and round', { skip }, async () => {
  await withTagList({ items: [...WIDE, ...MORE] }, async (page) => {
    await page.evaluate(() => { document.querySelector('cyl-tag-list').children[2].style.height = '52px' })
    await narrowToWidestTitle(page)
    assertThreeRowsWithControl(await geometry(page), { width: 52, height: 52 })
  })
})

test('a tall tag the control pushes out does not set the control height', { skip }, async () => {
  await withTagList({ rows: 1, css: 'cyl-tag-list > button { width: 100px }', items: ['One', 'Two', 'Three', 'Four'] }, async (page) => {
    await page.evaluate(() => { document.querySelector('cyl-tag-list').children[2].style.height = '52px' })
    await setContentWidth(page, 330)
    await page.waitForFunction(() => document.querySelector('cyl-tag-list').children[2].hasAttribute('data-cyl-folded'))
    const after = await geometry(page)
    assert.strictEqual(after.shown.length, 2, 'two tags are shown')
    assert.deepStrictEqual([after.fold.width, after.fold.height], [36, 36], 'the control is not as tall as the pushed-out tag')
    assert.strictEqual(after.fold.top, after.shown[1].top, 'the control stays on the row')
    assert.ok(after.tags.every((tag) => !tag.narrowed), 'nothing is narrowed when the control fits')
  })
})

test('fold-min-width is the width the narrowed last tag leaves for the control', { skip }, async () => {
  await withTagList({ attributes: 'fold-min-width="60"', items: [...WIDE, ...MORE] }, async (page) => {
    await narrowToWidestTitle(page)
    assertThreeRowsWithControl(await geometry(page), { width: 60, height: 36 })
  })
})

test('a blank tag after the last shown tag takes no room', { skip }, async () => {
  await withTagList({ items: [...WIDE, '', ...MORE] }, async (page) => {
    await narrowToWidestTitle(page)
    const after = await geometry(page)
    assertThreeRowsWithControl(after, { width: 36, height: 36 })
    assert.strictEqual(after.tags[3].shown, false, 'the blank tag is not shown')
  })
})

// [EN] Expanded, a control that wraps takes its own row at base size: the content fits the last (taller) tag, the gap and
//      the 36px control, but not the 52px round one.
// [CN] 展开时换行的控件独占一行并取基准尺寸：内容宽度能容纳最后一个（更高的）标签、间距与 36 像素的控件，但容纳不下 52 像素的圆形控件。
test('an expanded control that wraps takes its own row at base size', { skip }, async () => {
  await withTagList({ rows: 1, items: WIDE }, async (page) => {
    await page.evaluate(() => { document.querySelector('cyl-tag-list').children[2].style.height = '52px' })
    await page.evaluate(() => { document.querySelector('cyl-tag-list').expanded = true })
    await page.waitForFunction(() => document.querySelector('cyl-tag-list').shadowRoot.querySelector('.fold').getAttribute('aria-expanded') === 'true')
    const wide = await geometry(page)
    const tag = wide.tags[2].width
    await setContentWidth(page, Math.floor(tag + wide.gap + 44))
    await page.waitForFunction(() => document.querySelector('cyl-tag-list').shadowRoot.querySelector('.fold').getBoundingClientRect().width === 36)
    const after = await geometry(page)
    assert.ok(after.content >= tag + after.gap + 36 && after.content < tag + after.gap + 52, 'the width is between the base and the round control')
    assert.strictEqual(after.shown.length, 3, 'three tags are shown')
    assert.ok(after.tags[1].top < after.tags[2].top, 'the last tag starts its own row')
    assert.ok(after.fold.top > after.tags[2].top + after.tags[2].height, 'the control is below the last tag')
    assert.deepStrictEqual([after.fold.width, after.fold.height], [36, 36], 'the control is at base size')
    assert.ok(Math.abs(after.tags[2].width - tag) < 0.5, 'the last tag keeps its width')
  })
})

// [EN] Expanded, a control that wraps takes its own row at the base tag height, round: 52 px for 52 px tags, 28 px for 28 px.
// [CN] 展开时换行的控件独占一行，取基准标签高度并保持圆形：52 像素的标签对应 52 像素，28 像素的标签对应 28 像素。
test('the own-row control takes the base tag height, round', { skip }, async () => {
  for (const height of [52, 28]) {
    await withTagList({ rows: 1, css: `cyl-tag-list button { height: ${height}px }`, items: WIDE }, async (page) => {
      await page.evaluate(() => { document.querySelector('cyl-tag-list').expanded = true })
      await page.waitForFunction(() => document.querySelector('cyl-tag-list').shadowRoot.querySelector('.fold').getAttribute('aria-expanded') === 'true')
      const wide = await geometry(page)
      // [EN] Narrower than the control beside the last tag at its base size, so the control wraps.
      // [CN] 比控件在最后一个标签旁边以基准尺寸所需的宽度还窄，因此控件换行。
      await setContentWidth(page, Math.floor(wide.tags[2].width + wide.gap + height - 4))
      await page.waitForFunction((height) => {
        const fold = document.querySelector('cyl-tag-list').shadowRoot.querySelector('.fold')
        return fold.offsetWidth === height && fold.offsetHeight === height
      }, height)
      const after = await geometry(page)
      assert.ok(after.fold.top > after.tags[2].top, 'the control is below the last tag')
      assert.deepStrictEqual([after.fold.width, after.fold.height], [height, height], `${height} px tags`)
    })
  }
})

// [EN] A title that would fit on the row before keeps its full width, and the control wraps (the rule shared with iOS).
// [CN] 收窄后能放进前一行的标题保持完整宽度，由控件换行（与 iOS 共用的规则）。
test('a title that would fit on the row before keeps its width, and the control wraps', { skip }, async () => {
  await withTagList({ rows: 2, css: 'cyl-tag-list::part(board) { gap: 10px }', items: ['A', 'Wide title', 'Hidden one', 'Hidden two'] }, async (page) => {
    await page.evaluate(() => {
      const tags = document.querySelector('cyl-tag-list').children
      tags[0].style.width = '36px'
      tags[1].style.width = '290px'
    })
    await setContentWidth(page, 300)
    await page.waitForFunction(() => !document.querySelector('cyl-tag-list').shadowRoot.querySelector('.fold').hidden)
    const after = await geometry(page)
    assert.strictEqual(after.tags[1].narrowed, false, 'the title is not narrowed')
    assert.strictEqual(after.tags[1].width, 290, 'the title keeps its full width')
    assert.ok(after.tags[1].top > after.tags[0].top, 'the title stays on its own row')
    assert.ok(after.fold.top > after.tags[1].top, 'the control wraps below the title')
  })
})

// [EN] The least width of every tag is the base width (the base tag height, or fold-min-width), not the control of its row.
// [CN] 每个标签的最小宽度是基准宽度（基准标签高度，或 fold-min-width），而不是其所在行控件的宽度。
test('the least width of every tag is the base width, not the control of its row', { skip }, async () => {
  await withTagList({ items: [...WIDE, ...MORE] }, async (page) => {
    await page.evaluate(() => { document.querySelector('cyl-tag-list').children[2].style.height = '52px' })
    await narrowToWidestTitle(page)
    assertThreeRowsWithControl(await geometry(page), { width: 52, height: 52 })
    const least = await page.evaluate(() => Array.from(document.querySelector('cyl-tag-list').children, (tag) => getComputedStyle(tag).minWidth))
    assert.deepStrictEqual(least, Array(5).fill('36px'))
  })
})

// [EN] Sizes are layout sizes: a list laid out under a scaled ancestor keeps its 36 px control and tags, not 32 px.
// [CN] 尺寸取布局尺寸：在缩放的祖先下布局的列表，控件与标签仍为 36 像素，而不是 32 像素。
test('a list laid out under a scaled ancestor keeps its 36px control', { skip }, async () => {
  const browser = await playwright.chromium.launch()
  try {
    const page = await browser.newPage({ viewport: { width: 320, height: 600 } })
    const tags = Array.from({ length: 30 }, (_, i) => `<button>${i}</button>`).join('')
    await page.setContent(`<style>body { transform: scale(0.9); transform-origin: 0 0 }</style><cyl-tag-list default-visible-rows="1">${tags}</cyl-tag-list>`)
    await page.addScriptTag({ path: script })
    await page.waitForFunction(() => !document.querySelector('cyl-tag-list').shadowRoot.querySelector('.fold').hidden)
    const sizes = await page.evaluate(() => {
      const list = document.querySelector('cyl-tag-list')
      const fold = list.shadowRoot.querySelector('.fold')
      return { fold: [fold.offsetWidth, fold.offsetHeight], tag: list.children[0].offsetHeight }
    })
    assert.deepStrictEqual(sizes, { fold: [36, 36], tag: 36 })
  } finally {
    await browser.close()
  }
})
