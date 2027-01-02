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

// [EN] Sets the tags and waits until the element has drawn them.
// [CN] 设置标签并等待元素绘制完成。
const setTags = (page, attributes, items) => page.evaluate(async ([attributes, items]) => {
  const list = document.querySelector('cyl-tag-list')
  list.removeAttribute('default-visible-rows')
  for (const [name, value] of Object.entries(attributes)) list.setAttribute(name, value)
  list.items = items
  await new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve)))
}, [attributes, items])

const describeTags = (page) => page.evaluate(() => Array.from(document.querySelector('cyl-tag-list').children).map((tag) => {
  const part = (name) => tag.querySelector(`[data-cyl-part="${name}"]`)
  return {
    label: tag.getAttribute('aria-label'),
    subtitle: part('subtitle') && part('subtitle').textContent,
    accessory: !!part('accessory'),
    hidden: part('accessory') && part('accessory').getAttribute('aria-hidden'),
    elements: tag.children.length,
  }
}))

test('subtitle and trailing accessory are off by default', { skip }, async () => {
  await withPage('en', async (page) => {
    await setTags(page, {}, [{ title: 'One', subtitle: 'first' }])
    assert.deepStrictEqual(await describeTags(page), [{ label: null, subtitle: null, accessory: false, hidden: null, elements: 0 }])
  })
})

test('subtitle, accessory per list and per tag, and their removal', { skip }, async () => {
  await withPage('en', async (page) => {
    await setTags(page, { 'shows-subtitle': '', 'trailing-accessory': 'chevron' },
      [{ title: 'One', subtitle: 'first' }, { title: 'Two', trailingAccessory: null }])
    assert.deepStrictEqual(await describeTags(page), [
      { label: 'One, first', subtitle: 'first', accessory: true, hidden: 'true', elements: 3 },
      { label: null, subtitle: null, accessory: false, hidden: null, elements: 0 },
    ])
    await page.click('cyl-tag-list > button:first-child')
    assert.deepStrictEqual(await page.evaluate(() => window.events), [['click', 'One', 0]])
    await page.evaluate(async () => {
      const list = document.querySelector('cyl-tag-list')
      list.showsSubtitle = false
      list.trailingAccessory = ''
      await new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve)))
    })
    assert.deepStrictEqual((await describeTags(page))[0], { label: null, subtitle: null, accessory: false, hidden: null, elements: 0 })
    assert.strictEqual(await page.textContent('cyl-tag-list > button:first-child'), 'One')
  })
})

test('the accessory mirrors in right-to-left and takes an overridden colour', { skip }, async () => {
  await withPage('en', async (page) => {
    await setTags(page, { dir: 'rtl', 'trailing-accessory': 'chevron', style: '--cyl-accessory-color: rgb(255, 0, 0)' }, ['One'])
    const result = await page.evaluate(() => {
      const tag = document.querySelector('cyl-tag-list').firstElementChild
      const part = tag.querySelector('[data-cyl-part="accessory"]')
      const title = tag.querySelector('[data-cyl-part="title"]')
      return {
        before: part.getBoundingClientRect().right <= title.getBoundingClientRect().left,
        transform: part.style.transform,
        color: getComputedStyle(part).color,
      }
    })
    assert.deepStrictEqual(result, { before: true, transform: 'scaleX(-1)', color: 'rgb(255, 0, 0)' })
  })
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
