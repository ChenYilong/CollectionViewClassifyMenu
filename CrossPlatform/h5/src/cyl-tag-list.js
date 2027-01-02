/**
 * [EN] `<cyl-tag-list>`: the tag list of CollectionViewClassifyMenu for web pages, with the iOS default look (Liquid
 *      Glass capsules on a glass board). Its child links and buttons are the tags, so their `href`, `id` and click
 *      handlers keep working; `items` creates them from data.
 * [CN] `<cyl-tag-list>`：网页版 CollectionViewClassifyMenu 标签列表，外观为 iOS 默认样式（玻璃底板上的液态玻璃胶囊）。
 *      子链接与按钮即标签，其 `href`、`id` 与点击事件照常工作；`items` 由数据创建标签。
 * [EN] Optional, as on iOS: a second line under the title (`shows-subtitle` with `data-subtitle` on a tag) and a
 *      decorative trailing image (`trailing-accessory` on the list, `data-trailing-accessory` on a tag).
 * [CN] 可选功能，同 iOS：标题下方的第二行（列表加 `shows-subtitle`，标签加 `data-subtitle`）与后沿装饰图
 *      （列表用 `trailing-accessory`，单个标签用 `data-trailing-accessory`）。
 */
(function () {
  if (typeof window === 'undefined' || !window.customElements || window.customElements.get('cyl-tag-list')) return

  // [EN] iOS sizes in points: tag height 36, spacing 12, text 17, board padding 12, side inset 16, header 44.
  // [CN] iOS 尺寸（点）：标签高 36，间距 12，文字 17，底板内边距 12，左右外边距 16，标题栏 44。
  // [EN] The fold control's default label by language; `more-label` / `less-label` override it.
  // [CN] 折叠控件按语言的默认标签；可用 `more-label` / `less-label` 覆盖。
  const LABELS = { en: { more: 'More', less: 'Less' }, zh: { more: '更多', less: '收起' } }

  // [EN] The parts of a tag with a subtitle or an accessory are in the page's DOM, out of reach of the shadow style
  //      sheet, so their style is set on them. Colours and the subtitle size are custom properties a page can override.
  // [CN] 带副标题或装饰图的标签，其组成部分位于页面 DOM 中，影子样式表无法选中，因此样式直接设在元素上。
  //      颜色与副标题字号是页面可覆盖的自定义属性。
  const LINE = 'grid-column:1;min-width:0;overflow:hidden;text-overflow:ellipsis;'
  const PART_STYLES = {
    title: LINE,
    subtitle: `${LINE}font-size:var(--cyl-subtitle-font-size,13px);line-height:16px;color:var(--cyl-subtitle-color,var(--cyl-secondary));`,
    accessory: 'grid-column:2;grid-row:1 / span 2;display:flex;margin-inline-start:8px;color:var(--cyl-accessory-color,var(--cyl-tertiary));',
  }

  function createPart(name) {
    const part = document.createElement('span')
    part.setAttribute('data-cyl-part', name)
    part.style.cssText = PART_STYLES[name]
    return part
  }

  function findPart(tag, name) {
    return Array.from(tag.children).find((child) => child.getAttribute('data-cyl-part') === name)
  }

  function titleOf(tag) {
    return (findPart(tag, 'title') || tag).textContent.trim()
  }

  // [EN] `chevron` is built in and takes the accessory colour; any other value is an image URL, drawn as it is.
  // [CN] `chevron` 为内置箭头，使用装饰图颜色；其他值是图片地址，按原样绘制。
  function createAccessory(value) {
    const part = createPart('accessory')
    part.setAttribute('data-cyl-accessory', value)
    part.setAttribute('aria-hidden', 'true')
    if (value === 'chevron') {
      part.innerHTML = '<svg width="8" height="12" viewBox="0 0 8 12"><path d="M1.5 1l5 5-5 5" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>'
    } else {
      const image = document.createElement('img')
      image.alt = ''
      image.src = value
      image.style.cssText = 'display:block;max-height:28px;'
      part.appendChild(image)
    }
    return part
  }

  // [EN] Refraction: an SVG displacement map behind the board. Only Chromium draws `url()` in `backdrop-filter`; WebKit
  //      reports it as supported and draws nothing, so the engine is detected, not the CSS feature.
  // [CN] 折射：底板后的 SVG 位移贴图。只有 Chromium 会绘制 `backdrop-filter` 里的 `url()`；WebKit 声称支持却什么都不画，
  //      因此判断浏览器内核，而不是 CSS 特性。
  const REFRACTS = (() => {
    const brands = navigator.userAgentData && navigator.userAgentData.brands
    return brands ? brands.some((entry) => entry.brand === 'Chromium') : /Chrome\//.test(navigator.userAgent)
  })()
  // [EN] The bent band along the edge, the largest shift (both px) and the board's corner radius.
  // [CN] 边缘弯折带宽度、最大偏移（单位 px）与底板圆角半径。
  const BAND = 20
  const SHIFT = 16
  const RADIUS = 10

  /**
   * [EN] A displacement map for a rounded rectangle: near the edge each pixel samples the backdrop from further inside
   *      (red is x, green is y, 128 is no shift); the middle is untouched.
   * [CN] 圆角矩形的位移贴图：边缘附近的像素取更靠内的背景（红色为 x，绿色为 y，128 表示不偏移），中间保持不变。
   */
  function refractionMap(width, height) {
    const canvas = document.createElement('canvas')
    canvas.width = width
    canvas.height = height
    const context = canvas.getContext('2d')
    if (!context) return ''
    const image = context.createImageData(width, height)
    const radius = Math.min(RADIUS, width / 2, height / 2)
    for (let y = 0; y < height; y += 1) {
      for (let x = 0; x < width; x += 1) {
        const dx = x + 0.5 - width / 2
        const dy = y + 0.5 - height / 2
        const cornerX = Math.abs(dx) - (width / 2 - radius)
        const cornerY = Math.abs(dy) - (height / 2 - radius)
        let nx = 0
        let ny = 0
        let depth
        if (cornerX > 0 && cornerY > 0) {
          const length = Math.hypot(cornerX, cornerY)
          depth = radius - length
          nx = cornerX / length
          ny = cornerY / length
        } else if (cornerX > cornerY) {
          depth = radius - cornerX
          nx = 1
        } else {
          depth = radius - cornerY
          ny = 1
        }
        const bend = Math.max(0, 1 - Math.max(0, depth) / BAND) ** 2
        const i = (y * width + x) * 4
        image.data[i] = Math.round(128 - Math.sign(dx) * nx * bend * 127)
        image.data[i + 1] = Math.round(128 - Math.sign(dy) * ny * bend * 127)
        image.data[i + 2] = 128
        image.data[i + 3] = 255
      }
    }
    context.putImageData(image, 0, 0)
    return canvas.toDataURL()
  }

  const CSS = `
    :host { display: block; font-family: -apple-system, system-ui, sans-serif; -webkit-text-size-adjust: 100%; --cyl-label: #000; --cyl-secondary: rgba(60,60,67,0.6); --cyl-tertiary: rgba(60,60,67,0.3); }
    :host([hidden]) { display: none; }
    .header { display: flex; align-items: center; height: 44px; margin: 0 16px; font-size: 15px; color: var(--cyl-secondary); }
    .header[hidden] { display: none; }
    .board { display: flex; flex-wrap: wrap; gap: 12px; margin: 4px 16px 24px; padding: 12px; __GLASS_BOARD__ }
    .board.refract { backdrop-filter: url(#cyl-refract) blur(4px) saturate(160%) brightness(1.05); }
    @media (prefers-reduced-transparency: reduce) { .board.refract { backdrop-filter: blur(16px) saturate(160%) brightness(1.05); } }
    ::slotted(*) {
      display: inline-block; box-sizing: border-box; overflow: hidden; text-overflow: ellipsis; text-align: center;
      height: 36px; max-width: 100%; margin: 0; border: 0; white-space: nowrap;
      font: 400 17px/36px -apple-system, system-ui, sans-serif; color: var(--cyl-label); text-decoration: none;
      -webkit-appearance: none; appearance: none; -webkit-tap-highlight-color: transparent; cursor: pointer;
      __GLASS_TAG__
      padding: 0 var(--cyl-item-inset);
    }
    ::slotted([aria-pressed="true"]), ::slotted([aria-current="true"]) { __GLASS_SELECTED__ }
    ::slotted(:active) { opacity: 0.6; }
    ::slotted([data-cyl-rich]) {
      display: inline-grid; grid-template-columns: minmax(0, 1fr) auto; align-content: center; align-items: center;
      height: auto; min-height: 36px; padding-top: 4px; padding-bottom: 4px; line-height: 22px;
    }
    ::slotted([hidden]), ::slotted([data-cyl-folded]) { display: none; }
    .fold {
      display: inline-flex; align-items: center; justify-content: center; flex: none; box-sizing: border-box;
      width: 36px; height: 36px; margin: 0; border: 0; color: var(--cyl-label); cursor: pointer;
      -webkit-appearance: none; appearance: none; -webkit-tap-highlight-color: transparent;
      __GLASS_TAG__
      padding: 0;
    }
    .fold[hidden] { display: none; }
    .fold:active { opacity: 0.6; }
    .fold svg { width: 12px; height: 8px; transition: transform 0.25s; }
    ::slotted(:focus-visible), .fold:focus-visible { outline: 2px solid #007AFF; outline-offset: 2px; }
    @media (prefers-reduced-motion: reduce) { .fold svg { transition: none; } }
    @media (forced-colors: active) {
      ::slotted(*), .fold { border: 1px solid ButtonText !important; }
      ::slotted([aria-pressed="true"]), ::slotted([aria-current="true"]) { background: Highlight !important; color: HighlightText !important; --cyl-subtitle-color: HighlightText !important; --cyl-accessory-color: HighlightText !important; }
      ::slotted(:focus-visible), .fold:focus-visible { outline-color: Highlight; }
    }
    .fold[aria-expanded="true"] svg { transform: rotate(180deg); }
    @media (prefers-color-scheme: dark) {
      :host { --cyl-label: #fff; --cyl-secondary: rgba(235,235,245,0.6); --cyl-tertiary: rgba(235,235,245,0.3); }
      .board { __GLASS_BOARD_DARK__ }
      ::slotted(*) { __GLASS_TAG_DARK__ }
      ::slotted([aria-pressed="true"]), ::slotted([aria-current="true"]) { __GLASS_SELECTED_DARK__ }
      .fold { __GLASS_TAG_DARK__ padding: 0; }
    }
  `

  class CYLTagList extends HTMLElement {
    static get observedAttributes() { return ['heading', 'default-visible-rows', 'expanded', 'more-label', 'less-label', 'shows-subtitle', 'trailing-accessory', 'dir'] }

    constructor() {
      super()
      const root = this.attachShadow({ mode: 'open' })
      root.innerHTML = '<style></style><div class="header" part="header" hidden></div><div class="board" part="board"><slot></slot><button class="fold" part="fold" type="button" hidden><svg viewBox="0 0 12 8" aria-hidden="true"><path d="M1 1.5l5 5 5-5" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg></button></div><svg width="0" height="0" aria-hidden="true" focusable="false" style="position:absolute"><filter id="cyl-refract" x="0" y="0" width="1" height="1" color-interpolation-filters="sRGB"><feImage x="0" y="0" preserveAspectRatio="none" result="map"/><feDisplacementMap in="SourceGraphic" in2="map" scale="' + SHIFT * 2 + '" xChannelSelector="R" yChannelSelector="G"/></filter></svg>'
      root.querySelector('style').textContent = CSS
      this._items = []
      this._fold = root.querySelector('.fold')
      this._board = root.querySelector('.board')
      this._mapSize = ''
      this._frame = 0
      this._width = -1
      this._fold.addEventListener('click', () => {
        this.expanded = !this.expanded
        this.dispatchEvent(new CustomEvent('cylfoldchange', { bubbles: true, detail: { expanded: this.expanded } }))
      })
      root.querySelector('slot').addEventListener('slotchange', () => this._scheduleLayout())
      this.addEventListener('click', (event) => {
        const tags = Array.from(this.children)
        const index = tags.findIndex((tag) => tag === event.target || tag.contains(event.target))
        if (index < 0) return
        const title = titleOf(tags[index])
        this.dispatchEvent(new CustomEvent('cyltagclick', { bubbles: true, detail: { title, index } }))
      })
    }

    connectedCallback() {
      if (window.ResizeObserver && !this._observer) {
        // [EN] The fold depends on the width (where the rows wrap): lay out again when it changes, not when the height does.
        // [CN] 折叠取决于宽度（换行位置）：宽度变化时重新布局，高度变化不触发。
        this._observer = new ResizeObserver(() => {
          const width = Math.round(this.getBoundingClientRect().width)
          if (width !== this._width) this._scheduleLayout()
        })
        this._observer.observe(this)
      }
      if (window.MutationObserver && !this._mutations) {
        // [EN] A changed subtitle, accessory or title of a tag is drawn again.
        // [CN] 标签的副标题、装饰图或标题变化后重新绘制。
        this._mutations = new MutationObserver(() => this._scheduleLayout())
        this._mutations.observe(this, { subtree: true, childList: true, characterData: true, attributeFilter: ['data-subtitle', 'data-trailing-accessory'] })
      }
      if (REFRACTS && window.ResizeObserver && !this._boardObserver) {
        // [EN] The map is drawn for one size; the board's size changes with the width, the tags and the fold.
        // [CN] 贴图按尺寸绘制；底板尺寸随宽度、标签与折叠而变化。
        this._boardObserver = new ResizeObserver(() => this._refract())
        this._boardObserver.observe(this._board, { box: 'border-box' })
      }
      if (document.fonts && document.fonts.ready) document.fonts.ready.then(() => this._scheduleLayout())
      this._scheduleLayout()
      // [EN] A value set before the element was defined shadows the accessor; hand it to the setter.
      // [CN] 元素注册前赋的值会遮蔽访问器，这里交还给 setter。
      if (Object.prototype.hasOwnProperty.call(this, 'items')) {
        const value = this.items
        delete this.items
        this.items = value
      }
    }

    disconnectedCallback() {
      if (this._observer) this._observer.disconnect()
      this._observer = null
      if (this._mutations) this._mutations.disconnect()
      this._mutations = null
      if (this._boardObserver) this._boardObserver.disconnect()
      this._boardObserver = null
      if (this._frame) cancelAnimationFrame(this._frame)
      this._frame = 0
    }

    attributeChangedCallback(name, oldValue, value) {
      if (name === 'heading') {
        const header = this.shadowRoot.querySelector('.header')
        header.textContent = value || ''
        header.hidden = !value
        return
      }
      this._scheduleLayout()
    }

    /**
     * [EN] The number of rows shown while folded (the native `defaultVisibleRows`); 0, the default, never folds.
     * [CN] 折叠时显示的行数（原生 `defaultVisibleRows`）；默认 0，不折叠。
     */
    get defaultVisibleRows() { return Math.max(0, parseInt(this.getAttribute('default-visible-rows'), 10) || 0) }

    set defaultVisibleRows(value) { this.setAttribute('default-visible-rows', String(value)) }

    /** [EN] Whether the folded rows are shown. [CN] 是否显示被折叠的行。 */
    get expanded() { return this.hasAttribute('expanded') }

    set expanded(value) { this.toggleAttribute('expanded', !!value) }

    /**
     * [EN] Whether a tag's `data-subtitle` is shown under its title (the native `showsSubtitle`); off by default.
     * [CN] 是否在标题下方显示标签的 `data-subtitle`（原生 `showsSubtitle`）；默认关闭。
     */
    get showsSubtitle() { return this.hasAttribute('shows-subtitle') }

    set showsSubtitle(value) { this.toggleAttribute('shows-subtitle', !!value) }

    /**
     * [EN] The list's trailing accessory (the native `trailingAccessoryImage`): `chevron` or an image URL; '' for none.
     * [CN] 列表的后沿装饰图（原生 `trailingAccessoryImage`）：`chevron` 或图片地址；'' 表示没有。
     */
    get trailingAccessory() { return this.getAttribute('trailing-accessory') || '' }

    set trailingAccessory(value) {
      if (value) this.setAttribute('trailing-accessory', value)
      else this.removeAttribute('trailing-accessory')
    }

    /**
     * [EN] Adds, updates or removes the subtitle and the accessory of a tag. A tag with neither is left as it was
     *      written. It writes only what differs, so the mutation observer comes to rest.
     * [CN] 添加、更新或移除标签的副标题与装饰图。两者都没有的标签保持原样。只写入有差异的内容，使变更观察器停下来。
     */
    _decorate(tag) {
      const subtitle = this.showsSubtitle ? tag.getAttribute('data-subtitle') || '' : ''
      const own = tag.getAttribute('data-trailing-accessory')
      let accessory = own === null ? this.trailingAccessory : own
      if (accessory === 'none') accessory = ''
      const rich = !!(subtitle || accessory)
      if (!rich && !tag.hasAttribute('data-cyl-rich')) return
      let title = findPart(tag, 'title')
      let second = findPart(tag, 'subtitle')
      let image = findPart(tag, 'accessory')
      if (second && !subtitle) second.remove()
      if (image && image.getAttribute('data-cyl-accessory') !== accessory) {
        image.remove()
        image = null
      }
      // [EN] The label this element set; one the page wrote is never replaced.
      // [CN] 仅处理本元素设置的标签名；页面自己写的不会被替换。
      if (!subtitle && tag.hasAttribute('data-cyl-label')) {
        tag.removeAttribute('aria-label')
        tag.removeAttribute('data-cyl-label')
      }
      if (!rich) {
        if (title) title.replaceWith(...title.childNodes)
        tag.removeAttribute('data-cyl-rich')
        return
      }
      tag.setAttribute('data-cyl-rich', '')
      if (!title) {
        title = createPart('title')
        tag.prepend(title)
      }
      const strays = Array.from(tag.childNodes).filter((node) => !(node.nodeType === 1 && node.hasAttribute('data-cyl-part')))
      if (strays.length) title.append(...strays)
      if (subtitle) {
        if (!second) {
          second = createPart('subtitle')
          title.after(second)
        }
        if (second.textContent !== subtitle) second.textContent = subtitle
        if (!tag.hasAttribute('aria-label') || tag.hasAttribute('data-cyl-label')) {
          tag.setAttribute('aria-label', `${title.textContent.trim()}, ${subtitle}`)
          tag.setAttribute('data-cyl-label', '')
        }
      }
      if (accessory) {
        if (!image) {
          image = createAccessory(accessory)
          tag.append(image)
        }
        // [EN] The grid puts the accessory on the left in right-to-left; the chevron turns with it.
        // [CN] 从右到左时网格把装饰图放到左侧；箭头随之翻转。
        if (accessory === 'chevron') image.style.transform = getComputedStyle(tag).direction === 'rtl' ? 'scaleX(-1)' : ''
      }
    }

    _refract() {
      const width = Math.round(this._board.offsetWidth)
      const height = Math.round(this._board.offsetHeight)
      const size = `${width}x${height}`
      if (size === this._mapSize || width < 1 || height < 1) return
      this._mapSize = size
      const map = refractionMap(width, height)
      const image = this.shadowRoot.querySelector('feImage')
      image.setAttribute('href', map)
      image.setAttribute('width', String(width))
      image.setAttribute('height', String(height))
      this._board.classList.toggle('refract', !!map)
    }

    _scheduleLayout() {
      if (this._frame || !this.isConnected) return
      this._frame = requestAnimationFrame(() => {
        this._frame = 0
        for (const tag of Array.from(this.children)) this._decorate(tag)
        this._layoutFold()
      })
    }

    /**
     * [EN] The tail fold control of the native list: more rows than `default-visible-rows` get a chevron tag. Folded, the
     *      rows past the limit are hidden and the chevron is the last visible item (tags give way to it on the last row);
     *      expanded, it follows the last tag. A tap on it toggles `expanded`.
     * [CN] 原生列表的末尾折叠控件：超过 `default-visible-rows` 行时出现箭头标签。折叠时隐藏多余的行，箭头是最后一个可见项
     *      （最后一行的标签为它让位）；展开时它跟在最后一个标签之后。点击它切换 `expanded`。
     */
    _layoutFold() {
      const fold = this._fold
      const tags = Array.from(this.children).filter((tag) => !tag.hidden)
      for (const tag of tags) tag.removeAttribute('data-cyl-folded')
      fold.hidden = true
      this._width = Math.round(this.getBoundingClientRect().width)
      const rows = this.defaultVisibleRows
      if (rows < 1 || tags.length === 0) return
      const tops = tags.map((tag) => Math.round(tag.getBoundingClientRect().top))
      const rowTops = Array.from(new Set(tops)).sort((a, b) => a - b)
      if (rowTops.length <= rows) return
      fold.hidden = false
      const holder = this.closest('[lang]')
      const language = ((holder && holder.getAttribute('lang')) || '').toLowerCase().split('-')[0]
      const key = this.expanded ? 'less' : 'more'
      const label = this.getAttribute(`${key}-label`) || (LABELS[language] || LABELS.en)[key]
      fold.setAttribute('aria-label', label)
      fold.setAttribute('aria-expanded', this.expanded ? 'true' : 'false')
      if (this.expanded) return
      tags.forEach((tag, index) => { if (tops[index] >= rowTops[rows]) tag.setAttribute('data-cyl-folded', '') })
      // [EN] The chevron follows the last visible tag; while it wraps below the last visible row, hide that tag.
      // [CN] 箭头跟在最后一个可见标签之后；若它换到最后可见行之下，就隐藏那个标签。
      let last = tags.findIndex((tag) => tag.hasAttribute('data-cyl-folded')) - 1
      while (last > 0 && Math.round(fold.getBoundingClientRect().top) > rowTops[rows - 1]) {
        tags[last].setAttribute('data-cyl-folded', '')
        last -= 1
      }
    }

    get items() { return this._items }

    /**
     * [EN] Replaces the tags: each value is a title, or { title, href, selected, subtitle, trailingAccessory }. With
     *      `href` the tag is a link. `trailingAccessory: null` removes the list's accessory from that tag.
     * [CN] 替换全部标签：每个值为标题，或 { title, href, selected, subtitle, trailingAccessory }。带 `href` 的标签是链接。
     *      `trailingAccessory: null` 为该标签去掉列表的装饰图。
     */
    set items(values) {
      this._items = Array.from(values || [])
      this.textContent = ''
      for (const value of this._items) {
        const item = typeof value === 'string' ? { title: value } : value
        const tag = document.createElement(item.href ? 'a' : 'button')
        if (item.href) tag.href = item.href
        else tag.type = 'button'
        if (item.selected) tag.setAttribute(item.href ? 'aria-current' : 'aria-pressed', 'true')
        tag.textContent = item.title
        if (item.subtitle) tag.setAttribute('data-subtitle', item.subtitle)
        if (item.trailingAccessory !== undefined) tag.setAttribute('data-trailing-accessory', item.trailingAccessory || 'none')
        // A tag with no title has nothing to show. It stays a child, so the click event's index still matches `items`.
        if (item.title === undefined || item.title === null || item.title === '') tag.hidden = true
        this.appendChild(tag)
      }
    }
  }

  window.customElements.define('cyl-tag-list', CYLTagList)
})()
