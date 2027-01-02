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
