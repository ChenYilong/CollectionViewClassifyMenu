---
name: integrate-cvcm-h5
description: Add the CollectionViewClassifyMenu H5 tag list (the <cyl-tag-list> web component, Liquid Glass tags that look like the iOS default) to a web page or to the pages a native app shows in a web view. Use when a page needs iOS-style tag buttons or links (address suggestions, categories, shortcuts), when copying cyl-tag-list.js into a page server, or when wiring its cyltagclick event.
---

# Integrating the CVCM H5 tag list / 集成 CVCM 的 H5 标签列表

For third-party developers and their coding agents. The steps follow how CYLWebViewController's demo pages use the component
(its pull request #9: 12 pages of `CYLWebViewControllerDemo/Software/Server/`), and every fact below was read from this repository's
sources (`CrossPlatform/h5/`) or from that demo. Anything not run is marked **UNVERIFIED**.
中文摘要：本文件教第三方把网页组件 `<cyl-tag-list>`（与 iOS 默认液态玻璃标签列表一致）接入网页：怎么拿到文件、怎么由页面服务器提供、
页面怎么改、怎么响应点击、怎么核对。做法取自 CYLWebViewController 的演示页面。未运行的内容标有 **UNVERIFIED**。

## 1. What you get

- One custom element, `<cyl-tag-list>`: a glass board with capsule tags in rows, an optional heading, light and dark. No dependency, no build
  step for you: one JavaScript file (`CrossPlatform/h5/dist/cyl-tag-list.js`, about 95 lines).
- The child `<a>` and `<button>` elements are the tags, so their `href`, `id`, `class` and click handlers keep working; `items` creates them from data;
  a click fires `cyltagclick` with `{ title, index }`.
- Not included: animated icons, badges, editing, drag reordering, folding, several sections in one element (use several elements), a data source.
  For those use the mini program or a native package.
- The glass CSS is generated from the mini program's model code, so the mini program and H5 draw the same glass.
  Full reference: [docs/h5-platform.md](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/h5-platform.md).

## 2. Get the file

- There is no npm release (the package name `cyl-tag-list-h5` exists in `CrossPlatform/h5/package.json`, but the repository has no publish step): take the built file.
- Pin it to a commit, as CYLWebViewController does: download from the raw URL of a commit, never from a moving branch, and write the source and the commit into
  the first line of your copy.

```sh
COMMIT=23bde9db   # the commit CYLWebViewController copied (PR #80); use the newest commit that touches CrossPlatform/h5/dist
curl -fsSL "https://raw.githubusercontent.com/ChenYilong/CollectionViewClassifyMenu/$COMMIT/CrossPlatform/h5/dist/cyl-tag-list.js" -o cyl-tag-list.js
sed -i "1i // Copied from ChenYilong/CollectionViewClassifyMenu CrossPlatform/h5/dist/cyl-tag-list.js at $COMMIT. Do not edit here." cyl-tag-list.js
```

- Checked 2026-12-13: that raw URL answers `200 OK` for `23bde9db`; the `sed` line is **UNVERIFIED** on macOS (BSD `sed -i` needs `-i ''`).
- Never edit your copy. A change to the look is a change to the mini program's model code in CVCM, then `npm run build` in `CrossPlatform/h5/`;
  to update, download again at a newer commit and change the commit in the first line.

## 3. Serve it from the same place as the pages

- Put `cyl-tag-list.js` where your page server can serve it and give it the content type `text/javascript`. CYLWebViewController's Node demo server
  has a route for it:

```js
} else if (req.url === '/cyl-tag-list.js') { // CYLTagList web component
    fs.readFile(path.join(__dirname, 'cyl-tag-list.js'), function (err, data) {
        if (err) throw err;
        res.setHeader('Content-Type', 'text/javascript');
        res.end(data)
    })
}
```

- A page that is opened from a file (not from the server) needs a relative path to the copy instead (`src="cyl-tag-list.js"`); the demo's
  `ajaxHookTestLocalFile.html` does that, the others use `src="/cyl-tag-list.js"`.
- With a content security policy, allow the script's origin in `script-src`. **UNVERIFIED** (the demo pages set none).

## 4. Change the page

Per page, three things (this is what the 12 demo pages got):

```html
<head>
  <meta name="color-scheme" content="light dark">
  <script src="/cyl-tag-list.js"></script>
  <style>cyl-tag-list { margin: 0 -8px; }</style>
</head>
<body>
  <cyl-tag-list>
    <a href="/ajaxHookTest">Ajax hook test</a>
    <a href="/ajaxFormData">Ajax form test</a>
    <button onclick="sendAjaxFormData()">Upload</button>
  </cyl-tag-list>
</body>
```

- `color-scheme`: without it light and dark do not follow the system.
- The `<script>` before the markup is what the demo does; a script after the markup also works, because the elements upgrade when the element is defined.
  **UNVERIFIED** (read from the source, not run).
- `margin: 0 -8px`: the demo pages keep the browser's default 8px body margin; the board has its own 16px side margin (the iOS value), so the demo cancels the body
  margin. Drop the line when your body has no margin.
- Put the links and buttons you already have inside the element, nothing else changes: `href` and `onclick` keep working. An `<input type="submit">` inside it is
  styled as a tag too (the demo's form page does that), but it has no text content, so its `cyltagclick` title is empty.

## 5. React to a tap, build from data, mark a selection

```js
const list = document.querySelector('cyl-tag-list')
list.items = ['Text that you copied', { title: 'Docs', href: '/docs' }, { title: 'Chosen', selected: true }]
list.addEventListener('cyltagclick', (event) => console.log(event.detail.title, event.detail.index))
```

- `items` removes every child first: use either hand-written children or `items` in one element, not both.
- A value with `href` becomes a link, any other value a button; `selected` sets `aria-current="true"` on the link or `aria-pressed="true"` on the button,
  which is what tints the tag. Change those attributes yourself to move the selection.
- Set the text above the board with `heading="..."`; remove the attribute to hide it.
- Native app inside: the page is the same page the web view loads. To tell the native side about a tap, call your bridge in the `cyltagclick` handler
  (CYLWebViewController's `CYLJSBridge`); the component itself knows nothing about the bridge.

## 6. Check it

1. In the page's console, `customElements.get('cyl-tag-list')` is a function. `undefined`: the script did not load (wrong path, wrong content type).
2. `getComputedStyle(list.children[0]).height` is `36px` and the radius is `1000px` (the iOS values the component was checked against, measured in a
   WKWebView on an iOS 26.5 simulator).
3. In a native web view, open the page in light and in dark mode: the board and the tags change with the system.
4. Tap a link tag: the page navigates. Tap a button tag: your handler runs.
5. CYLWebViewController checked only the index and JSBridge pages on an iPhone 17 Pro simulator; the other pages were not opened one by one.
   Do not claim more than you opened.

## 7. Known limits

- No refracted rim on the glass (CSS cannot draw it); in dark mode the board is glass where the iOS example's card is solid.
- Needs custom elements and shadow DOM. Without them the script does nothing and the links and buttons show as plain ones.
- The heading is a plain `div` without `role="heading"`.
- Only checked in a WKWebView on an iOS simulator; the Android WebView, desktop browsers and WeChat are **UNVERIFIED**.

## 8. Checklist before you ship

1. One copy of `cyl-tag-list.js`, pinned to a commit named in its first line; never edited.
2. Served with `text/javascript` from the pages' origin (or a relative path for file pages).
3. Every page that uses the element has `<meta name="color-scheme" content="light dark">`.
4. Tags are real links and buttons; each one still works with the script disabled.
5. You opened every page you changed, in light and dark, before you wrote that it works.

## 9. Where to look

In the repository https://github.com/ChenYilong/CollectionViewClassifyMenu (you do not need to clone it, about 265 MB):
[docs/h5-platform.md](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/h5-platform.md) (API, sizes, limits),
`CrossPlatform/h5/README.md`, `CrossPlatform/h5/example/index.html` (a page that uses it), `CrossPlatform/h5/src/cyl-tag-list.js` (the readable source).
The demo that integrates it: https://github.com/ChenYilong/CYLWebViewController (pull request #9, folder `CYLWebViewControllerDemo/Software/Server/`).
The iOS integration skill is [docs/skills/integrate-collectionviewclassifymenu/SKILL.md](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/skills/integrate-collectionviewclassifymenu/SKILL.md).
