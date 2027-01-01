# H5（网页）平台指南 / H5 (web) platform guide

| 中文 | English |
|:---|:---|
| 本文是 `CrossPlatform/h5/` 的使用指南与 API 参考：网页组件 `<cyl-tag-list>`，外观与 iOS 默认液态玻璃标签列表一致。它从微信小程序组件移植，玻璃的 CSS 由小程序的模型代码生成。任务记录与验收评分在 [h5.md](h5.md)。 | This is the user guide and API reference of `CrossPlatform/h5/`: the web component `<cyl-tag-list>`, which looks like the iOS default Liquid Glass tag list. It is ported from the WeChat Mini Program component, and its glass CSS is generated from the mini program's model code. The task record and the acceptance score are in [h5.md](h5.md). |
| 文档任务（2026-12-13，分支 `docs/h5-platform`，基于 `feat/h5-tag-list`）：为 H5 平台补文档。指令原文：“为cvcm的h5平台补文档”。验收：用法、API、尺寸、构建与测试、与其他平台的差异、已知限制都写清；每一句都能在 `CrossPlatform/h5/` 的源码或 [h5.md](h5.md) 的实测中找到依据；`scripts/bilingual-docs.py check` 通过。 | Documentation task (2026-12-13, branch `docs/h5-platform`, based on `feat/h5-tag-list`): document the H5 platform. Prompt (translation): "write the docs for CVCM's H5 platform". Acceptance: usage, API, sizes, build and tests, differences from the other platforms and known limits are written down; every statement can be found in the sources of `CrossPlatform/h5/` or in the measurements of [h5.md](h5.md); `scripts/bilingual-docs.py check` passes. |

## 何时使用 / When to use it

| 中文 | English |
|:---|:---|
| 在网页（H5）里显示与 iOS 一致的标签列表，例如 CYLWebViewController 的演示页面里的地址栏建议。需要动画图标、角标、编辑或拖动排序时，请用小程序或原生包：H5 版不提供。 | Use it to show the iOS-style tag list in a web page (H5), for example the address field's suggestions in CYLWebViewController's demo pages. For animated icons, badges, editing or drag reordering use the mini program or a native package: the H5 version has none of them. |

## 快速开始 / Quick start

```html
<meta name="color-scheme" content="light dark">
<script src="dist/cyl-tag-list.js"></script>

<cyl-tag-list heading="Recent searches">
  <a href="/a">First</a>
  <button type="button">Second</button>
</cyl-tag-list>
```

```js
const list = document.querySelector('cyl-tag-list')
list.items = ['one', { title: 'two', href: '/two', selected: true }]
list.addEventListener('cyltagclick', (event) => console.log(event.detail.title, event.detail.index))
```

| 中文 | English |
|:---|:---|
| 先构建一次：在 `CrossPlatform/h5/` 运行 `npm run build`（或直接使用已提交的 `dist/cyl-tag-list.js`），再用 `<script>` 加载它；脚本注册自定义元素 `cyl-tag-list`。示例页是 `example/index.html`。 | Build once: run `npm run build` in `CrossPlatform/h5/` (or use the committed `dist/cyl-tag-list.js`), then load it with a `<script>`; the script registers the custom element `cyl-tag-list`. The example page is `example/index.html`. |
| 页面需要声明 `<meta name="color-scheme" content="light dark">`，浅色与深色才会跟随系统。 | The page should declare `<meta name="color-scheme" content="light dark">`, so that light and dark follow the system. |
| 让 AI 助手集成：用 [integrate-collectionviewclassifymenu 这个 Skill](instructions/skills/integrate-collectionviewclassifymenu.md#8a-a-web-page-h5-the-cyl-tag-list-component) 的第 8a 节，它按 CYLWebViewController 演示页面的做法（复制文件、由页面服务器提供、改页面）接入。 | Let an AI assistant integrate it: use section 8a of the [integrate-collectionviewclassifymenu skill](instructions/skills/integrate-collectionviewclassifymenu.md#8a-a-web-page-h5-the-cyl-tag-list-component); it follows what CYLWebViewController's demo pages do (copy the file, serve it from the page server, change the pages). |
| 包名为 `cyl-tag-list-web`（`package.json`，入口 `dist/cyl-tag-list.js`）。仓库里没有把它发布到 npm 的步骤，目前请直接使用 `dist/` 中的文件。 | The package name is `cyl-tag-list-web` (`package.json`, entry `dist/cyl-tag-list.js`). The repository has no step that publishes it to npm; for now use the file in `dist/`. |

## API 参考 / API reference

| 中文 | English |
|:---|:---|
| 元素 `<cyl-tag-list>`：一个玻璃底板，里面按行排列标签；一个元素对应 iOS 的一个分组。要显示多个分组，就用多个元素（见示例页）。 | The element `<cyl-tag-list>`: one glass board with the tags wrapped in rows; one element is one section of iOS. For several sections use several elements (see the example page). |
| 子元素即标签：子 `<a>` 与 `<button>` 是标签本身，它们的 `href`、`id`、`class` 和自己的点击处理函数照常工作；标签的标题是它的文字内容（去掉首尾空白）。 | The children are the tags: child `<a>` and `<button>` elements are the tags themselves, so their `href`, `id`, `class` and their own click handlers keep working; a tag's title is its text content, trimmed. |
| 属性 `heading`：底板上方的标题文字（字号 15，次要颜色，高 44）。为空或去掉该属性时标题隐藏。 | Attribute `heading`: the text above the board (size 15, secondary colour, 44 high). It is hidden when empty or when the attribute is removed. |
| 属性 `hidden`：隐藏整个列表（`display: none`）。 | Attribute `hidden`: hides the whole list (`display: none`). |
| 属性 `items`（可读写）：设置时先清空全部子元素，再按数组创建标签。数组的每个值是标题字符串，或 `{ title, href, selected }`：带 `href` 的创建 `<a>`，否则创建 `type="button"` 的 `<button>`；`selected` 为真时，链接得到 `aria-current="true"`，按钮得到 `aria-pressed="true"`。读取返回最近一次设置的数组，不是当前的子元素；元素注册之前赋的值会在元素连接到页面时交给这个设置函数。 | Property `items` (get and set): setting it first removes every child, then creates the tags from the array. Each value is a title string or `{ title, href, selected }`: a value with `href` creates an `<a>`, any other creates a `<button type="button">`; when `selected` is true the link gets `aria-current="true"` and the button `aria-pressed="true"`. Reading returns the array last set, not the current children; a value assigned before the element was defined is handed to this setter when the element connects to the page. |
| 选中态：给按钮加 `aria-pressed="true"`、给链接加 `aria-current="true"`，标签就以蓝色（`rgba(0,122,255,0.3)`，iOS 的选中着色）显示；手工修改这两个属性即可切换。 | Selected state: `aria-pressed="true"` on a button or `aria-current="true"` on a link tints the tag blue (`rgba(0,122,255,0.3)`, the iOS selected tint); change those attributes by hand to switch it. |
| 事件 `cyltagclick`：点击某个标签时派发（会冒泡），`event.detail` 是 `{ title, index }`，`index` 是该标签在子元素中的位置。事件之外，标签自己的点击处理与链接跳转不受影响。 | Event `cyltagclick`: dispatched when a tag is clicked (it bubbles); `event.detail` is `{ title, index }`, where `index` is the tag's position among the children. Apart from the event, the tag's own click handlers and link navigation are not affected. |
| 折叠：属性 `default-visible-rows`（原生 `defaultVisibleRows`，默认 0 不折叠）。行数超过它时，末尾出现箭头标签：折叠时它是最后一个可见项（最后一行的标签为它让位），展开时它跟在最后一个标签之后，点击切换。属性 `expanded`（或 `list.expanded = true`）表示展开；点击箭头时派发 `cylfoldchange`（会冒泡），`event.detail` 是 `{ expanded }`。箭头的 `aria-label` 取自 `more-label` / `less-label`（默认 More / Less），并带 `aria-expanded`。宽度变化时重新计算换行与折叠。 | Folding: attribute `default-visible-rows` (the native `defaultVisibleRows`; 0, the default, never folds). With more rows than that, a chevron tag appears at the end: folded, it is the last visible item (tags on the last row give way to it); expanded, it follows the last tag; a tap toggles. The attribute `expanded` (or `list.expanded = true`) means expanded; a tap on the chevron dispatches `cylfoldchange` (it bubbles) with `event.detail` `{ expanded }`. The chevron's `aria-label` comes from `more-label` / `less-label` (default More / Less), with `aria-expanded`. Rows and folding are laid out again when the width changes. |
| 副标题与后沿装饰图（未验证）：属性 `shows-subtitle`、`trailing-accessory`（`chevron` 或图片 URL）；每个标签用 `data-subtitle`、`data-trailing-accessory`（`none` 去掉），`items` 中用 `subtitle`、`trailingAccessory`（`null` 去掉）；CSS 变量 `--cyl-subtitle-color`、`--cyl-subtitle-font-size`、`--cyl-accessory-color`。 | Subtitle and trailing accessory (unverified): attributes `shows-subtitle` and `trailing-accessory` (`chevron` or an image URL); per tag `data-subtitle` and `data-trailing-accessory` (`none` removes it), in `items` `subtitle` and `trailingAccessory` (`null` removes it); CSS variables `--cyl-subtitle-color`, `--cyl-subtitle-font-size`, `--cyl-accessory-color`. |
| 样式钩子：影子 DOM 暴露三个 `part`：`header`（标题）、`board`（底板）和 `fold`（箭头标签），可用 `cyl-tag-list::part(board)` 调整。主机上的自定义属性 `--cyl-label`（文字颜色）与 `--cyl-secondary`（标题颜色）在深色下自动换值。 | Style hooks: the shadow DOM exposes three parts, `header`, `board` and `fold` (the chevron tag), which `cyl-tag-list::part(board)` and the like can adjust. The custom properties `--cyl-label` (text colour) and `--cyl-secondary` (heading colour) on the host change their values in dark mode. |

## 尺寸 / Sizes

| 中文 | English |
|:---|:---|
| 数值与 iOS 一致（单位：CSS 像素，对应 iOS 的点），在 iOS 26.5 模拟器（iPhone 17 Pro）的 WKWebView 里用 `getComputedStyle` 核对过：标签高 36、字号 17、圆角 1000px（胶囊）、左右内边距 14px；标签间距 12；底板内边距 12、圆角 10px；左右外边距 16；标题栏高 44；两行标签的行距为 48。 | The values are those of iOS (unit: CSS pixels, which stand for iOS points), checked with `getComputedStyle` in a WKWebView on an iOS 26.5 simulator (iPhone 17 Pro): tag height 36, text 17, radius 1000px (a capsule), side inset 14px; spacing 12; board padding 12, radius 10px; side margin 16; header height 44; the step between two rows of tags is 48. |
| 底板的外边距是上 4、下 24（`margin: 4px 16px 24px`），所以相邻两个元素之间有 24 的间隔。 | The board's margin is 4 above and 24 below (`margin: 4px 16px 24px`), so two lists one after the other are 24 apart. |

## 玻璃从哪里来 / Where the glass comes from

| 中文 | English |
|:---|:---|
| 标签与底板的玻璃 CSS 不是手写的：`build.js` 调用小程序模型代码 `cylAnimatedItemBackground('liquidGlass', …)`，分别生成浅色与深色的标签、选中标签和底板，再填入 `src/cyl-tag-list.js` 的占位符（`__GLASS_…__`），写成 `dist/cyl-tag-list.js`。所以小程序和 H5 画出同一种玻璃，例如标签填充 `rgba(225,222,220,0.10)` 加 `backdrop-filter: blur(16px) saturate(160%) brightness(1.05)`。 | The glass CSS of the tags and the board is not written by hand: `build.js` calls the mini program's model code `cylAnimatedItemBackground('liquidGlass', …)` for the light and the dark tag, the selected tag and the board, and fills the placeholders (`__GLASS_…__`) of `src/cyl-tag-list.js`, writing `dist/cyl-tag-list.js`. So the mini program and H5 draw the same glass, for example the tag fill `rgba(225,222,220,0.10)` with `backdrop-filter: blur(16px) saturate(160%) brightness(1.05)`. |
| 改玻璃数值请改小程序的模型代码，再运行 `npm run build`；不要手工修改 `dist/`（文件头写着 “Do not edit”）。 | To change the glass values change the mini program's model code and run `npm run build`; do not edit `dist/` by hand (its first line says "Do not edit"). |

## 构建与测试 / Build and test

| 中文 | English |
|:---|:---|
| `npm run build`：由 `src/` 与小程序模型代码写出 `dist/cyl-tag-list.js`。 | `npm run build`: writes `dist/cyl-tag-list.js` from `src/` and the mini program's model code. |
| `npm test`（`node --test`，8 个测试，浏览器测试需要 Playwright 的 Chromium）：`dist/` 与 `build()` 的结果逐字相同；玻璃数值就是小程序画的那些（`border-radius:1000px`、`--cyl-item-inset:14px`、标签填充、模糊、底板圆角 10px）；没有浏览器时加载脚本不会报错（它先检查 `window` 与 `customElements`，缺任何一个就直接返回）。 | `npm test` (`node --test`, 8 tests; the browser tests need Playwright's Chromium): `dist/` is byte for byte the result of `build()`; the glass values are the ones the mini program draws (`border-radius:1000px`, `--cyl-item-inset:14px`, the tag fill, the blur, the board's radius 10px); loading the script without a browser does not throw (it checks `window` and `customElements` first and returns when either is missing). |
| 这些测试不渲染页面。渲染与尺寸是在 iOS 模拟器的 WKWebView 里手工核对的，结果与截图见 [h5.md](h5.md)。 | These tests do not render a page. Rendering and sizes were checked by hand in a WKWebView on an iOS simulator; the results and screenshots are in [h5.md](h5.md). |

## 与其他平台的差异 / Differences from the other platforms

| 中文 | English |
|:---|:---|
| 范围：H5 只提供一个玻璃底板里的文字标签、链接与按钮、标题、选中态、点击事件、末尾箭头折叠（`default-visible-rows`）、浅色与深色。没有配置字典（`CYLTagListView(configuration:)` 的键），没有选择模式、分组标题栏、动画图标、角标、编辑和拖动排序。 | Scope: H5 offers the text tags, links and buttons in one glass board, the heading, the selected state, the tap event, the tail fold control (`default-visible-rows`), light and dark. It has no configuration dictionary (the keys of `CYLTagListView(configuration:)`), and no selection mode, section headers, animated icons, badges, editing or drag reordering. |
| 数据来源：不使用数据源与代理，而是 DOM 子元素或 `items`；点击事件是 DOM 事件 `cyltagclick`，不是 `tagtap`（小程序）或 `onTagTap`（Flutter、React Native）。 | Data: no data source and delegate; the DOM children or `items` instead; the tap event is the DOM event `cyltagclick`, not `tagtap` (mini program) or `onTagTap` (Flutter, React Native). |
| 玻璃：Chromium 内核中底板边缘有 SVG 位移折射；标签与折叠按钮位于底板之内（底板是它们的 backdrop root），没有折射；WebKit 不绘制。深色下，iOS 示例的原生卡片是纯色，而 H5 的底板仍是玻璃，两者的明暗关系相反（[h5.md](h5.md) 因此扣 3 分）。 | Glass: in Chromium the board's rim refracts through SVG displacement; the tags and the fold button sit inside the board (their backdrop root) and do not; WebKit draws none. In dark mode the native card of the iOS example is solid while the H5 board is still glass, so the contrast between tag and board is inverted ([h5.md](h5.md) takes 3 points off for it). |

## 已知限制 / Known limits

| 中文 | English |
|:---|:---|
| 标签没有折射；它们只用 `backdrop-filter` 模糊，不支持它的浏览器只显示着色。 | The tags do not refract; they blur with `backdrop-filter` only, so a browser without it shows the tint alone. |
| 需要自定义元素与影子 DOM。缺少它们时脚本什么也不做，`<cyl-tag-list>` 会成为未知元素，子链接与按钮显示为普通的链接与按钮。 | It needs custom elements and shadow DOM. Without them the script does nothing, `<cyl-tag-list>` stays an unknown element, and its child links and buttons show as plain links and buttons. |
| 设置 `items` 会清空全部现有子元素，包括手写的标签；不能同时使用两种方式。 | Setting `items` removes every existing child, the hand-written tags included; the two ways cannot be mixed. |
| 标题 `heading` 是影子 DOM 里的普通 `div`，没有 `role="heading"`，屏幕阅读器不会把它读作标题。 | The `heading` is a plain `div` in the shadow DOM without `role="heading"`, so a screen reader does not announce it as a heading. |
| 没有浏览器端的自动化测试；浅色与深色只在 iOS 模拟器的 WKWebView 里比对过，没有在 Android 的 WebView、桌面浏览器或微信里验证。 | There is no automated browser test; light and dark were compared only in a WKWebView on an iOS simulator, and not verified in the Android WebView, a desktop browser or WeChat. |
