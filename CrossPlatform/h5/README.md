# cyl-tag-list-h5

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
| 按钮加 `aria-pressed="true"`、链接加 `aria-current="true"` 即为选中着色。 | `aria-pressed="true"` on a button, or `aria-current="true"` on a link, tints the tag. |
| 浅色与深色跟随系统；页面需声明 `<meta name="color-scheme" content="light dark">`。 | Light and dark follow the system; the page should declare `<meta name="color-scheme" content="light dark">`. |
| CSS 画不出 iOS 26 玻璃的折射：网页标签只有着色、模糊与高光。 | CSS cannot draw the refraction of iOS 26 glass: the web tag has the tint, the blur and the highlight. |
| 不支持动画图标、角标与编辑；需要时请用小程序或原生包。 | No animated icons, badges or editing. For those, use the mini program or a native package. |
| 完整的用法、API 参考、尺寸与已知限制见 [docs/h5-platform.md](../../docs/h5-platform.md)。 | The full usage, API reference, sizes and known limits are in [docs/h5-platform.md](../../docs/h5-platform.md). |
| 开发：`npm run build` 由 `src/` 与小程序模型代码生成 `dist/`；`npm test` 检查 `dist/` 是否最新。 | Develop: `npm run build` writes `dist/` from `src/` and the mini program's model code. `npm test` checks that `dist/` is current. |
