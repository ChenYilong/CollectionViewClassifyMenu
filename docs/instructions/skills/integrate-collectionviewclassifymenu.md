# Skill integrate-collectionviewclassifymenu: continued

Moved word for word from `docs/instructions/skills/integrate-collectionviewclassifymenu/SKILL.md` on 2026-12-27, to keep that file at 200 lines or fewer. Paths written as code in this file are relative to `docs/instructions/skills/integrate-collectionviewclassifymenu/`.

## 8. Other platforms, and web pages (H5)

The same tag list exists for Android (Kotlin), HarmonyOS (ArkTS), the WeChat mini program, Flutter and React Native; their setup is in
the [README](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/README.md) ("Other platforms' basic setup" / 其他平台的基本初始化) and [docs/cross-platform.md](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/cross-platform.md). The iOS rules above (tab bar at the bottom,
search bar covers nothing, one shared tab bar dependency) hold on every platform.

### 8a. A web page (H5): the `<cyl-tag-list>` component

Steps follow how CYLWebViewController's demo pages use it (its pull request #9, 12 pages of `CYLWebViewControllerDemo/Software/Server/`); the
facts come from `CrossPlatform/h5/` and that demo. Full reference: [docs/h5-platform.md](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/h5-platform.md).

- **What you get:** one custom element, a glass board with capsule tags in rows, an optional `heading`, light and dark, no dependency and no build step for you
  (`CrossPlatform/h5/dist/cyl-tag-list.js`, 191 lines). The child `<a>` and `<button>` elements are the tags, so `href`, `id`, `class` and click handlers keep
  working; `items` creates them from data; a click fires `cyltagclick` with `{ title, index }`; `default-visible-rows="2"` folds the extra rows behind a
  tail chevron tag (`expanded`, `more-label`, `less-label`, event `cylfoldchange` with `{ expanded }`). Not included: animated icons, badges, editing, drag reordering, a data source, several sections in one element (use several elements). The glass CSS is generated from the mini program's model code.
- **Get the file.** No npm release (`cyl-tag-list-web` exists in `package.json`, the repository has no publish step). Take the built file from the raw URL of a
  commit, never from a moving branch, and write the source and the commit into its first line, as CYLWebViewController does:

```sh
COMMIT=4cdf231e   # newest commit that touches CrossPlatform/h5/dist on 2026-12-17 (CYLWebViewController copied 23bde9db, before the fold control)
curl -fsSL "https://raw.githubusercontent.com/ChenYilong/CollectionViewClassifyMenu/$COMMIT/CrossPlatform/h5/dist/cyl-tag-list.js" -o cyl-tag-list.js
{ printf '// Copied from ChenYilong/CollectionViewClassifyMenu CrossPlatform/h5/dist/cyl-tag-list.js at %s. Do not edit here.\n' "$COMMIT"; cat cyl-tag-list.js; } > cyl-tag-list.js.tmp && mv cyl-tag-list.js.tmp cyl-tag-list.js
```

  To refresh `COMMIT`, take the output of `git log -1 --format=%h origin/master -- CrossPlatform/h5/dist` in a clone of CVCM.

  Checked 2026-12-17 on Linux: that raw URL answers `200 OK` for `4cdf231e`, and the header line (plain `printf` and `mv`, no `sed -i`) leaves a file that `node --check` accepts. Never edit the copy: a change
  of look is a change to the mini program's model code in CVCM, then `npm run build` in `CrossPlatform/h5/`; to update, download again at a newer commit.
- **Serve it from the pages' origin** with the content type `text/javascript`. The demo's Node server has a route for it:

```js
} else if (req.url === '/cyl-tag-list.js') { // CYLTagList web component
    fs.readFile(path.join(__dirname, 'cyl-tag-list.js'), function (err, data) {
        if (err) throw err;
        res.setHeader('Content-Type', 'text/javascript');
        res.end(data)
    })
}
```

  A page opened from a file uses a relative path (`src="cyl-tag-list.js"`, the demo's `ajaxHookTestLocalFile.html`); the others use `src="/cyl-tag-list.js"`.
  With a content security policy, allow the script's origin in `script-src` (**UNVERIFIED**: the demo pages set none).
- **Change each page** (what the 12 demo pages got):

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

  `color-scheme` makes light and dark follow the system. The demo loads the script before the markup; a script after it should also work because the elements
  upgrade when the element is defined (**UNVERIFIED**, read from the source). `margin: 0 -8px` cancels the browser's default 8px body margin, because the board has its
  own 16px side margin (the iOS value): drop the line when your body has no margin. Put the links and buttons you already have inside the element; an
  `<input type="submit">` inside it is styled as a tag too (the demo's form page), but it has no text content, so its `cyltagclick` title is empty.
- **React to a tap, build from data, mark a selection:**

```js
const list = document.querySelector('cyl-tag-list')
list.items = ['Text that you copied', { title: 'Docs', href: '/docs' }, { title: 'Chosen', selected: true }]
list.addEventListener('cyltagclick', (event) => console.log(event.detail.title, event.detail.index))
```

  `items` removes every child first: use hand-written children or `items` in one element, not both. A value with `href` becomes a link, any other value a button;
  `selected` sets `aria-current="true"` on the link or `aria-pressed="true"` on the button, which is what tints the tag (change them yourself to move the selection).
  `heading="..."` sets the text above the board. Inside a native web view, tell the native side about a tap by calling your bridge in the `cyltagclick` handler
  (CYLWebViewController's `CYLJSBridge`); the component knows nothing about a bridge.
- **Check it:** `customElements.get('cyl-tag-list')` is a function (otherwise the script did not load: wrong path or content type); `getComputedStyle(list.children[0]).height`
  is `36px` and the radius `1000px` (the iOS values, measured in a WKWebView on an iOS 26.5 simulator); open the page in light and in dark mode; a link tag navigates and a
  button tag runs your handler. CYLWebViewController opened only its index and JSBridge pages on an iPhone 17 Pro simulator: do not claim more than you opened.
- **Known limits:** no refracted rim on the glass (CSS cannot draw it), and in dark mode the board is glass where the iOS example's card is solid; it needs custom elements and
  shadow DOM (without them the script does nothing and the links and buttons stay plain); the heading is a plain `div` without `role="heading"`; only a WKWebView on an iOS simulator
  was checked, the Android WebView, desktop browsers and WeChat are **UNVERIFIED**.
- **Checklist (H5):** one copy of `cyl-tag-list.js`, pinned to a commit named in its first line and never edited; served as `text/javascript` from the pages' origin;
  `<meta name="color-scheme" content="light dark">` on every page that uses the element; tags are real links and buttons that still work with the script disabled;
  you opened every page you changed, in light and dark, before you wrote that it works.

## 9. Where to look

All paths are in the repository https://github.com/ChenYilong/CollectionViewClassifyMenu (branch `master`; you do not need to clone it, about 265 MB):
[README.md](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/README.md) (Swift Package Manager, quick start, tag list),
[docs/swift-package-manager.md](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/swift-package-manager.md) (sizes, traits, plan), [Example/CYLMenuExample/](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/Example/CYLMenuExample)
(tab bar, search, data source), [Example-SPM/](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/Example-SPM) (an app that uses SwiftPM only, with tests),
[docs/instructions/examples.md](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/examples.md) (search bar and tab bar rules).
For H5: [docs/h5-platform.md](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/h5-platform.md) (API, sizes, limits), `CrossPlatform/h5/README.md`, `CrossPlatform/h5/example/index.html` (a page that uses it), `CrossPlatform/h5/src/cyl-tag-list.js` (the readable source); the demo that integrates it is https://github.com/ChenYilong/CYLWebViewController (pull request #9, folder `CYLWebViewControllerDemo/Software/Server/`).
