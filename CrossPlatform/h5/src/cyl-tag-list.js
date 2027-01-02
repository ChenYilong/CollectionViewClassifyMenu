/**
 * [EN] `<cyl-tag-list>`: the tag list of CollectionViewClassifyMenu for web pages, with the iOS default look (Liquid
 *      Glass capsules on a glass board). Its child links and buttons are the tags, so their `href`, `id` and click
 *      handlers keep working; `items` creates them from data.
 * [CN] `<cyl-tag-list>`：网页版 CollectionViewClassifyMenu 标签列表，外观为 iOS 默认样式（玻璃底板上的液态玻璃胶囊）。
 *      子链接与按钮即标签，其 `href`、`id` 与点击事件照常工作；`items` 由数据创建标签。
 */
(function () {
  if (typeof window === 'undefined' || !window.customElements || window.customElements.get('cyl-tag-list')) return

  // [EN] iOS sizes in points: tag height 36, spacing 12, text 17, board padding 12, side inset 16, header 44.
  // [CN] iOS 尺寸（点）：标签高 36，间距 12，文字 17，底板内边距 12，左右外边距 16，标题栏 44。
  // [EN] The fold control's default label by language; `more-label` / `less-label` override it.
  // [CN] 折叠控件按语言的默认标签；可用 `more-label` / `less-label` 覆盖。
  const LABELS = { en: { more: 'More', less: 'Less' }, zh: { more: '更多', less: '收起' } }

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
    :host { display: block; font-family: -apple-system, system-ui, sans-serif; -webkit-text-size-adjust: 100%; --cyl-label: #000; --cyl-secondary: rgba(60,60,67,0.6); }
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
    ::slotted([hidden]), ::slotted([data-cyl-folded]) { display: none; }
    ::slotted(*) { min-width: var(--cyl-tag-least-width, 0); justify-content: center; transition: border-radius 1ms; }
    ::slotted([data-cyl-narrowed]) { max-width: var(--cyl-narrow-width, 100%); }
    .fold {
      display: inline-flex; align-items: center; justify-content: center; flex: none; box-sizing: border-box;
      width: var(--cyl-tail-own-width, var(--cyl-tail-width, 36px)); height: var(--cyl-tail-height, 36px); margin: 0; margin-inline-end: var(--cyl-tail-own-end, 0); border: 0; color: var(--cyl-label); cursor: pointer;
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
      ::slotted([aria-pressed="true"]), ::slotted([aria-current="true"]) { background: Highlight !important; color: HighlightText !important; }
      ::slotted(:focus-visible), .fold:focus-visible { outline-color: Highlight; }
    }
    .fold[aria-expanded="true"] svg { transform: rotate(180deg); }
    @media (prefers-color-scheme: dark) {
      :host { --cyl-label: #fff; --cyl-secondary: rgba(235,235,245,0.6); }
      .board { __GLASS_BOARD_DARK__ }
      ::slotted(*) { __GLASS_TAG_DARK__ }
      ::slotted([aria-pressed="true"]), ::slotted([aria-current="true"]) { __GLASS_SELECTED_DARK__ }
      .fold { __GLASS_TAG_DARK__ padding: 0; }
    }
    .fold { border-radius: var(--cyl-tail-radius, 1000px); }
  `

  class CYLTagList extends HTMLElement {
    static get observedAttributes() { return ['heading', 'default-visible-rows', 'expanded', 'more-label', 'less-label', 'fold-min-width'] }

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
      // [EN] A page style that changes the tag radius fires no other event: the 1ms transition on the tags reports it.
      // [CN] 页面样式改变标签圆角时没有其他事件：由标签上 1ms 的过渡来通知。
      this.addEventListener('transitionend', (event) => {
        if (event.propertyName === 'border-top-left-radius' && event.target.parentNode === this) this._scheduleLayout()
      })
      this.addEventListener('click', (event) => {
        const tags = Array.from(this.children)
        const index = tags.findIndex((tag) => tag === event.target || tag.contains(event.target))
        if (index < 0) return
        const title = tags[index].textContent.trim()
        this.dispatchEvent(new CustomEvent('cyltagclick', { bubbles: true, detail: { title, index } }))
      })
    }

    connectedCallback() {
      if (window.ResizeObserver && !this._observer) {
        // [EN] The fold depends on the width (where the rows wrap): lay out again when it changes, not when the height does.
        // [CN] 折叠取决于宽度（换行位置）：宽度变化时重新布局，高度变化不触发。
        this._observer = new ResizeObserver(() => {
          const width = Math.round(this.offsetWidth)
          if (width !== this._width) this._scheduleLayout()
        })
        this._observer.observe(this)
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
        this._layoutFold()
      })
    }

    /**
     * [EN] The tail fold control of the native list: more rows than `default-visible-rows` get a chevron tag. Folded, the
     *      rows past the limit are hidden and the chevron is the last visible item (tags give way to it on the last row,
     *      and a tag alone on that row is narrowed, its title truncated); expanded, it follows the last tag. A tap on it
     *      toggles `expanded`.
     * [CN] 原生列表的末尾折叠控件：超过 `default-visible-rows` 行时出现箭头标签。折叠时隐藏多余的行，箭头是最后一个可见项
     *      （最后一行的标签为它让位；最后一行只剩一个标签时将其收窄，标题截断）；展开时它跟在最后一个标签之后。点击它切换 `expanded`。
     */
    _layoutFold() {
      const fold = this._fold
      const tags = Array.from(this.children).filter((tag) => !tag.hidden)
      for (const tag of tags) tag.removeAttribute('data-cyl-folded')
      // [EN] Narrowing is cleared too, so expanding restores the full width. [CN] 收窄也一并清除，展开后恢复完整宽度。
      for (const tag of this.children) tag.removeAttribute('data-cyl-narrowed')
      this.style.removeProperty('--cyl-narrow-width')
      // [EN] The own-row state (`own` below) is cleared too. [CN] 独占一行的状态（见下方 `own`）也一并清除。
      this.style.removeProperty('--cyl-tail-own-width')
      this.style.removeProperty('--cyl-tail-own-end')
      fold.hidden = true
      this._width = Math.round(this.offsetWidth)
      const rows = this.defaultVisibleRows
      // [EN] The tail control takes the radius of the tags, so page CSS on the tags reaches it too.
      // [CN] 末尾折叠控件沿用标签的圆角，页面对标签设置的 CSS 因此也作用于它。
      if (tags.length) this.style.setProperty('--cyl-tail-radius', getComputedStyle(tags[0]).borderTopLeftRadius)
      else this.style.removeProperty('--cyl-tail-radius')
      // [EN] The tail control is as high as its row and as wide as that (round), or `fold-min-width` when larger.
      // [CN] 末尾折叠控件与所在行同高，宽度等于高度（圆形），`fold-min-width` 更大时用它。
      const size = (height) => {
        this.style.setProperty('--cyl-tail-height', `${height}px`)
        this.style.setProperty('--cyl-tail-width', `${Math.max(height, Number(this.getAttribute('fold-min-width')) || 0)}px`)
      }
      // [EN] The base tag height: the shortest shown tag, so one taller tag does not make the control taller. Every tag's
      //      least width is the base width (the base height round, or `fold-min-width` when larger); it does not follow a row.
      // [CN] 基准标签高度：取可见标签中最矮的，使个别更高的标签不会让控件变高。每个标签的最小宽度为基准宽度（基准高度的圆形，
      //      `fold-min-width` 更大时用它）；它不随所在行变化。
      const heights = tags.map((tag) => Math.round(tag.offsetHeight)).filter((height) => height > 0)
      const baseHeight = heights.length ? Math.min(...heights) : 0
      const baseWidth = Math.max(baseHeight, Number(this.getAttribute('fold-min-width')) || 0)
      // [EN] A control that wraps onto its own row takes the base size (the base height high, the base width wide) and an
      //      end margin that fills the row, so it stays there: at base width it would fit beside the tag again.
      // [CN] 换到自己一行的控件取基准尺寸（高为基准标签高度，宽为基准宽度），并以末端外边距占满整行，使它留在该行：
      //      以基准宽度它会重新放回标签旁边。
      const own = () => {
        this.style.setProperty('--cyl-tail-own-width', `${baseWidth}px`)
        this.style.setProperty('--cyl-tail-own-end', `calc(100% - ${baseWidth}px)`)
        this.style.setProperty('--cyl-tail-height', `${baseHeight}px`)
      }
      // [EN] Provisional until the row is known: the tallest tag, not a fixed height.
      // [CN] 行确定前的临时尺寸：取最高的标签，而非固定高度。
      if (rows > 0) {
        size(Math.max(0, ...tags.map((tag) => Math.round(tag.offsetHeight))))
        this.style.setProperty('--cyl-tag-least-width', `${baseWidth}px`)
      } else {
        this.style.removeProperty('--cyl-tail-height')
        this.style.removeProperty('--cyl-tail-width')
        this.style.removeProperty('--cyl-tag-least-width')
      }
      if (rows < 1 || tags.length === 0) return
      const measure = () => tags.map((tag) => Math.round(tag.getBoundingClientRect().top))
      let tops = measure()
      let rowTops = Array.from(new Set(tops)).sort((a, b) => a - b)
      // [EN] The row the control joins: the last row shown.
      // [CN] 控件所在的行：最后一个可见行。
      const row = rowTops[(this.expanded ? rowTops.length : Math.min(rows, rowTops.length)) - 1]
      size(Math.max(...tags.filter((tag, index) => tops[index] === row).map((tag) => Math.round(tag.offsetHeight))))
      tops = measure()
      rowTops = Array.from(new Set(tops)).sort((a, b) => a - b)
      if (rowTops.length <= rows) return
      fold.hidden = false
      const foldTop = () => Math.round(fold.getBoundingClientRect().top)
      const holder = this.closest('[lang]')
      const language = ((holder && holder.getAttribute('lang')) || '').toLowerCase().split('-')[0]
      const key = this.expanded ? 'less' : 'more'
      const label = this.getAttribute(`${key}-label`) || (LABELS[language] || LABELS.en)[key]
      fold.setAttribute('aria-label', label)
      fold.setAttribute('aria-expanded', this.expanded ? 'true' : 'false')
      // [EN] Expanded, the control follows the last tag; when it wraps, it takes its own row at base size.
      // [CN] 展开时控件跟在最后一个标签之后；换行时独占一行，取基准尺寸。
      if (this.expanded) {
        if (foldTop() > rowTops[rowTops.length - 1]) own()
        return
      }
      tags.forEach((tag, index) => { if (tops[index] >= rowTops[rows]) tag.setAttribute('data-cyl-folded', '') })
      // [EN] The chevron follows the last visible tag; while it wraps below the last visible row, hide that tag, but keep
      //      the first tag of that row: a tag alone on the row is narrowed below instead.
      // [CN] 箭头跟在最后一个可见标签之后；若它换到最后可见行之下，就隐藏那个标签，但保留该行的第一个标签：
      //      该行只剩一个标签时改为收窄（见下）。
      const lastTop = rowTops[rows - 1]
      const first = tops.indexOf(lastTop)
      let last = tags.findIndex((tag) => tag.hasAttribute('data-cyl-folded')) - 1
      while (last > first && foldTop() > lastTop) {
        tags[last].setAttribute('data-cyl-folded', '')
        last -= 1
      }
      // [EN] The control is as high as the shown tags of its row (a hidden tag does not count), and as wide as that.
      // [CN] 控件与所在行中可见标签等高（被隐藏的标签不计入），宽度随之确定。
      const rowHeight = () => Math.max(...tags.slice(first, last + 1).map((tag) => Math.round(tag.offsetHeight)))
      size(rowHeight())
      const boardStyle = getComputedStyle(this._board)
      const inset = (name) => parseFloat(boardStyle[name]) || 0
      const insets = ['paddingLeft', 'paddingRight', 'borderLeftWidth', 'borderRightWidth'].reduce((sum, name) => sum + inset(name), 0)
      const content = this._board.offsetWidth - insets
      const gap = inset('columnGap')
      const lastTag = tags[last]
      // [EN] The last shown tag, alone on its row with a title, is narrowed so the control fits beside it and its title
      //      truncates (H5 tags do not wrap). The control is then re-sized from the row, up to three passes.
      // [CN] 行中只剩的最后一个可见标签（有标题）收窄，使控件能放在它旁边，标题截断（H5 标签不换行）。随后依该行重新设定
      //      控件尺寸，至多三轮。
      const titled = lastTag.textContent.trim() !== ''
      for (let pass = 0; titled && pass < 3 && foldTop() > lastTop; pass += 1) {
        lastTag.removeAttribute('data-cyl-narrowed')
        this.style.removeProperty('--cyl-narrow-width')
        const full = lastTag.offsetWidth
        const foldWidth = fold.offsetWidth
        const width = Math.floor(content - gap - foldWidth)
        // [EN] Narrower than the control: the control wraps instead. [CN] 比控件还窄：改由控件换行。
        if (width < foldWidth || full <= width) break
        lastTag.setAttribute('data-cyl-narrowed', '')
        this.style.setProperty('--cyl-narrow-width', `${width}px`)
        // [EN] Narrowed enough to fit on the row before, the tag moves up onto it: then it keeps its full width, and the control wraps.
        // [CN] 收窄后足以放进前一行，标签会上移到该行：于是保持完整宽度，改由控件换行。
        if (Math.round(lastTag.getBoundingClientRect().top) < lastTop) {
          lastTag.removeAttribute('data-cyl-narrowed')
          this.style.removeProperty('--cyl-narrow-width')
          break
        }
        size(rowHeight())
        if (fold.offsetWidth === foldWidth) break
      }
      // [EN] Still wrapping: the tag keeps its full width and the control takes its own base size.
      // [CN] 仍然换行：标签保持完整宽度，控件取自身的基准尺寸。
      if (foldTop() > lastTop) {
        lastTag.removeAttribute('data-cyl-narrowed')
        this.style.removeProperty('--cyl-narrow-width')
      }
      if (!lastTag.hasAttribute('data-cyl-narrowed')) size(rowHeight())
      // [EN] Still below the last shown row: the control takes its own row at base size.
      // [CN] 仍在最后可见行之下：控件独占一行，取基准尺寸。
      if (foldTop() > lastTop) own()
    }

    get items() { return this._items }

    /**
     * [EN] Replaces the tags: each value is a title, or { title, href, selected }. With `href` the tag is a link.
     * [CN] 替换全部标签：每个值为标题，或 { title, href, selected }。带 `href` 的标签是链接。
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
        // A tag with no title has nothing to show. It stays a child, so the click event's index still matches `items`.
        if (item.title === undefined || item.title === null || item.title === '') tag.hidden = true
        this.appendChild(tag)
      }
    }
  }

  window.customElements.define('cyl-tag-list', CYLTagList)
})()
