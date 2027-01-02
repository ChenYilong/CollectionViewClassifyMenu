# cyl-tag-list-web

网页版 CYLTagList：外观与 iOS 默认液态玻璃标签一致。 / CYLTagList for web pages: Liquid Glass tags that look like the iOS default.

```html
<script src="dist/cyl-tag-list.js"></script>

<cyl-tag-list heading="Recent searches">
  <a href="/a">First</a>
  <button type="button">Second</button>
</cyl-tag-list>
```

| 中文 | English |
|:---|:---|
| 子链接与按钮即标签，其 `href`、`id` 与点击事件照常工作。 | The child links and buttons are the tags. Their `href`, `id` and click handlers keep working. |
| `list.items = ['one', { title: 'two', href: '/two', selected: true }]` 由数据创建标签。 | `list.items = ['one', { title: 'two', href: '/two', selected: true }]` creates the tags from data. |
| 点击时派发 `cyltagclick`，带 `{ title, index }`。 | `cyltagclick` fires with `{ title, index }`. |
| 折叠：`default-visible-rows="2"`（原生 `defaultVisibleRows`，0 为不折叠）。超过该行数时末尾出现箭头标签：折叠时它是最后一个可见项（最后一行的标签为它让位），点击展开，展开后它跟在最后一项之后，再点收起。属性 `expanded` 或 `list.expanded = true` 控制状态，派发 `cylfoldchange`，带 `{ expanded }`；箭头的 `aria-label` 取自 `more-label` / `less-label`（默认按最近的 `lang`：`zh` 为 更多 / 收起，其余为 More / Less）。 | Folding: `default-visible-rows="2"` (the native `defaultVisibleRows`; 0 never folds). With more rows than that a chevron tag appears at the end: folded, it is the last visible item (tags on the last row give way to it) and a tap expands; expanded, it follows the last tag and a tap collapses. The `expanded` attribute or `list.expanded = true` sets the state; `cylfoldchange` fires with `{ expanded }`; the chevron's `aria-label` comes from `more-label` / `less-label` (default by the nearest `lang`: 更多 / 收起 for `zh`, else More / Less). |
| 按钮加 `aria-pressed="true"`、链接加 `aria-current="true"` 即为选中着色。 | `aria-pressed="true"` on a button, or `aria-current="true"` on a link, tints the tag. |
| 副标题（默认关闭，同原生 `showsSubtitle`）：列表加 `shows-subtitle`（或 `list.showsSubtitle = true`），标签加 `data-subtitle`（`items` 中为 `subtitle`），显示为标题下方的小号单行，过长时截断。此时标签的 `aria-label` 设为“标题, 副标题”（页面自己写的 `aria-label` 不会被替换）；`cyltagclick` 的 `title` 仍只是标题。 | Subtitle (off by default, the native `showsSubtitle`): `shows-subtitle` on the list (or `list.showsSubtitle = true`) and `data-subtitle` on a tag (`subtitle` in `items`) show a small single line under the title, truncated when too long. The tag's `aria-label` is then "title, subtitle" (an `aria-label` the page wrote is not replaced); the `title` of `cyltagclick` stays the title alone. |
| 后沿装饰图（原生 `trailingAccessoryImage`）：列表的 `trailing-accessory`（或 `list.trailingAccessory`）取 `chevron`（内置箭头）或图片地址；单个标签用 `data-trailing-accessory`（`items` 中为 `trailingAccessory`）覆盖，`none`（`items` 中为 `null`）去掉它。它是 `aria-hidden` 的装饰，从右到左时位于左侧，内置箭头随之翻转（图片不翻转）；尾部折叠控件不带它。 | Trailing accessory (the native `trailingAccessoryImage`): `trailing-accessory` on the list (or `list.trailingAccessory`) is `chevron` (built in) or an image URL; `data-trailing-accessory` on a tag (`trailingAccessory` in `items`) overrides it, and `none` (`null` in `items`) removes it. It is `aria-hidden` decoration; in right-to-left it is on the left and the built-in chevron is mirrored (images are not); the tail fold control has none. |
| 颜色与字号用自定义属性覆盖（设在列表、祖先或单个标签上）：`--cyl-subtitle-color`、`--cyl-subtitle-font-size`、`--cyl-accessory-color`（只作用于内置箭头）。带这两项功能的标签，其内容会被包进 `data-cyl-part` 的 `span`。 | Colours and size are overridden with custom properties (on the list, an ancestor or one tag): `--cyl-subtitle-color`, `--cyl-subtitle-font-size`, `--cyl-accessory-color` (the built-in chevron only). A tag with either feature has its content wrapped in `data-cyl-part` spans. |
| `items` 的 `href` 原样写入链接，不做过滤：不要传入不受信任的地址（例如 `javascript:`）。 | The `href` of `items` is set on the link as given, unfiltered: do not pass untrusted URLs (`javascript:` and the like). |
| 浅色与深色跟随系统；页面需声明 `<meta name="color-scheme" content="light dark">`。 | Light and dark follow the system; the page should declare `<meta name="color-scheme" content="light dark">`. |
| 折射：在 Chromium 内核中，标签底板的边缘用 SVG 位移贴图弯折背景（底板模糊降为 4px）。标签与折叠按钮位于底板之内，看不到折射；WebKit（包括所有 iOS 浏览器与 WKWebView）不绘制它，保持着色、16px 模糊与高光。系统开启“降低透明度”时关闭折射。玻璃后面要有彩色或有纹理的页面才看得出来。页面的 CSP 需允许 `img-src data:`。 | Refraction: in Chromium the rim of the board bends the backdrop through an SVG displacement map (the board's blur drops to 4px). The tags and the fold button sit inside the board and show none. WebKit (every iOS browser and WKWebView) does not draw it and keeps the tint, the 16px blur and the highlight. "Reduce transparency" turns it off. Glass only shows over a colourful or textured page. A page with a CSP must allow `img-src data:`. |
| 不支持动画图标、角标与编辑；需要时请用小程序或原生包。 | No animated icons, badges or editing. For those, use the mini program or a native package. |
| 完整的用法、API 参考、尺寸与已知限制见 [docs/h5-platform.md](../../docs/h5-platform.md)。 | The full usage, API reference, sizes and known limits are in [docs/h5-platform.md](../../docs/h5-platform.md). |
| 开发：`npm run build` 由 `src/` 与小程序模型代码生成 `dist/`；`npm test` 检查 `dist/` 是否最新。 | Develop: `npm run build` writes `dist/` from `src/` and the mini program's model code. `npm test` checks that `dist/` is current. |
