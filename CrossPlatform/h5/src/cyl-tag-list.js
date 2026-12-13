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
  const CSS = `
    :host { display: block; font-family: -apple-system, system-ui, sans-serif; -webkit-text-size-adjust: 100%; --cyl-label: #000; --cyl-secondary: rgba(60,60,67,0.6); }
    :host([hidden]) { display: none; }
    .header { display: flex; align-items: center; height: 44px; margin: 0 16px; font-size: 15px; color: var(--cyl-secondary); }
    .header[hidden] { display: none; }
    .board { display: flex; flex-wrap: wrap; gap: 12px; margin: 4px 16px 24px; padding: 12px; __GLASS_BOARD__ }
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
    ::slotted([hidden]) { display: none; }
    @media (prefers-color-scheme: dark) {
      :host { --cyl-label: #fff; --cyl-secondary: rgba(235,235,245,0.6); }
      .board { __GLASS_BOARD_DARK__ }
      ::slotted(*) { __GLASS_TAG_DARK__ }
      ::slotted([aria-pressed="true"]), ::slotted([aria-current="true"]) { __GLASS_SELECTED_DARK__ }
    }
  `

  class CYLTagList extends HTMLElement {
    static get observedAttributes() { return ['heading'] }

    constructor() {
      super()
      const root = this.attachShadow({ mode: 'open' })
      root.innerHTML = '<style></style><div class="header" part="header" hidden></div><div class="board" part="board"><slot></slot></div>'
      root.querySelector('style').textContent = CSS
      this._items = []
      this.addEventListener('click', (event) => {
        const tags = Array.from(this.children)
        const index = tags.findIndex((tag) => tag === event.target || tag.contains(event.target))
        if (index < 0) return
        const title = tags[index].textContent.trim()
        this.dispatchEvent(new CustomEvent('cyltagclick', { bubbles: true, detail: { title, index } }))
      })
    }

    connectedCallback() {
      // [EN] A value set before the element was defined shadows the accessor; hand it to the setter.
      // [CN] 元素注册前赋的值会遮蔽访问器，这里交还给 setter。
      if (Object.prototype.hasOwnProperty.call(this, 'items')) {
        const value = this.items
        delete this.items
        this.items = value
      }
    }

    attributeChangedCallback(name, oldValue, value) {
      const header = this.shadowRoot.querySelector('.header')
      header.textContent = value || ''
      header.hidden = !value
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
        this.appendChild(tag)
      }
    }
  }

  window.customElements.define('cyl-tag-list', CYLTagList)
})()
