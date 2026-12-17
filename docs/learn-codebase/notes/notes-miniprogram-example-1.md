# WeChat mini program example app, scripts and data (CrossPlatform/wechat-miniprogram, outside packages/ and test/)

Commit read: 2e537dae (master). Date: 2026-12-16. Status: unverified (read only; nothing was built, run or tested).
Library: notes-miniprogram-1.md. Tests and CI: notes-miniprogram-tests-1.md.
Depth: shell files (app.js, app.json, theme.json, utils/, custom-tab-bar/, components/, engines/index, scripts/*.js) read in full; page logic
(pages/**.js) read as header comments and the model modules' openings, not line by line; python scripts read as their docstrings and CLI
contract; generated data and binaries skimmed (listed at the end).

## Project files
- package.json: private `cyl-tag-list-miniprogram-example` 0.1.0; `npm test` = `node --test test/*.test.js`; `verify-package` script; one
  dependency `cyl-collection-view-classify-menu-miniprogram` = `file:packages/cyl-tag-list-miniprogram`. package-lock.json (669 B) skimmed.
- project.config.json: appid `touristappid` (DevTools rejects it; the README says to use a git-ignored project.private.config.json), libVersion 3.6.0,
  `packNpmManually` with packNpmRelationList to ./package.json -> ./miniprogram/, minified, es6, enhance, urlCheck.
- .gitignore: node_modules, miniprogram/miniprogram_npm, project.private.config.json, .deps, miniprogram/cyl_components, engines/pag,
  engines/cyl-animated-item-*, old-name engine folders (before the 2026-12-08 rename).
- README.md (7.6 KB): table iOS screen -> page, layout, run steps, checks. Its layout block is stale (see leads).

## App shell (miniprogram/)
- app.js: requires utils/tag-animations.js (registers animation files before any tag shows) and glass-style.js, `glass.launch(options)`.
- app.json: 22 pages; custom tab bar (`tabBar.custom`) with 5 list entries (product, search-home, scenarios, styles, animations; scenarios is the plus
  button's page); `darkmode` true with theme.json (light / dark colors incl. `groupedBackgroundColor` #F2F2F7 / #000000); `lazyCodeLoading`
  requiredComponents; subpackage `engines` (page `index/index`, never opened) preloaded for the animations and styles pages.
- Pages not in the README table: `pages/sample-word-picker` and `pages/many-tags` (issue #9 measuring page, `?tags=10000`, `?repeat=100`,
  `&rows=`, `&fold=`, `&pause=0`; logs a `CYLPerf` line).
- custom-tab-bar/configuration.js: CYLTabBarController configuration (4 tabs + plus button at index 2, size {44, 44}, themes light / dark with
  selected #007AFF / #0A84FF, title #8E8E93, StyleType liquidGlass or flatDesign from the glass switch). `identifierForRoute` maps `scenarios` to `plus`.
  custom-tab-bar/index.js: `onSelect` -> `wx.switchTab`, `syncWithRoute(route)` called from each tab page's onShow, `setHidden`.
- utils/glass-style.js: one switch Liquid Glass / flat (default glass; `?still=1` launch query freezes the backdrop waves for screenshots);
  `styled`, `look`, `restyled`, `tabBarStyleType`. utils/i18n.js: `t()` keyed by the Chinese source text (data/strings.js) and the library locale.
  utils/places-db.js: JavaScript stand-in for SQLite (`statement()` builds the same SQL text, `places()` evaluates it; ORDER BY rating DESC, id).
  utils/selections.js: saved selections in wx storage under `cyl.selections.<scenario>` (scenarios `menu.classify`, `menu.filter`).
  utils/android-sample.js: sample colors and toast helpers. utils/tag-animations.js: `animations.configure` with the example registry and wasm paths
  (`/cyl_components/cyl-animated-item-rive-miniprogram/rive/rive.wasm.br`, `/engines/cyl-animated-item-pag-miniprogram/libpag/libpag.wasm.br`).
- components/: cyl-async-engine-view (stand-in that picks PAG or SVGA by file extension and forwards the engine contract; a TODO says delete it when
  CYLTabBarController can bind async subpackage engines, docs/animated-item-migration.md), cyl-backdrop (animated gradient behind the tab bar),
  cyl-glass-switch, cyl-sample-toast.
- engines/index/index.js: an empty `Page({})` that only makes the subpackage legal. engines/svga: 6 `.svga.bin` files (home, activity, chat,
  search, profile, list; skimmed, binary).

## Pages (miniprogram/pages, 21 folders; 1:1 ports of the iOS example)
product (tab: product + review keyword preview), search-home (tab), scenarios (plus page: scenario list + database row counts), styles (tab: 33 style
actions in 6 sections, demo.js has the identifiers), animations (tab: sections lottie, lottie-images, lottie-green, pag, rive, rive-icons, svga,
svga-dark, gif, images; speed 0.25-4 step 0.25, loop, Play all), reviews (memory / network simulated / database modes; query.js, store.js, list.js are
wx-free), classify (menu-linkage.js: classify menu + multiple filter + SQL), search-category (category tab bar, job sidebar, industries),
search-discover (seeded SplitMix64 + Swift shuffle + Lemire bound, implemented with 16-bit limbs, no BigInt), configuration (file vs dictionary),
tag-cloud, sample-tag-cloud (+ -sub, -list, -recycler, -hot-search), sample-image-tag (+ -edit, -list), sample-tag-container, sample-word-picker, many-tags.
Pattern: each page has a wx-free model module (demo.js, data.js, *-model.js, store/query/list) that node tests load, and a thin page file.
Every page that shows `<cyl-tag-list` must bind `generic:cyl-lottie-view="cyl-lottie"`, `cyl-rive-view="cyl-rive"`, `cyl-pag-view` and `cyl-svga-view`
to `cyl-async-engine-view` (enforced by test/animated-item.test.js).

## Scripts (scripts/)
- fetch-cyltabbar.js: pins CYLTabBarController at ca4caa27e03347702916fb1f684b21394d123c52; sparse-checkout into .deps/, copies five packages
  (cyl-tab-bar-controller-miniprogram, cyl-animated-item-lottie/rive/pag/svga-miniprogram) to miniprogram/cyl_components or miniprogram/engines
  (git-ignored), vendors cyl-animated-item, cyl-animation-placeholder, cyl-dealloc-block-executor, cyl-badge and cyl-utils into the library with
  LICENSE and COMMIT, copies the upstream test to test/cyl-animated-item.upstream.test.js, copies PAG files from
  `Example-Shared/PAGResources/pag-ios` as `*.pag.bin`. `--check` fails on any difference (and when the PAG files are absent).
- verify-package.js: `npm pack` of the library, compares the tarball file list with miniprogram_dist + package.json + README + LICENSE, installs
  the tarball and compares file bytes; `--restore` relinks.
- export-animations.py (Pillow; `--check`), export-search-data.py (`--check`), draw-sample-images.py (draws samples; no `--check` seen).
  The repository-level generator for strings, places, reviews, classify data and core tables is `scripts/export-miniprogram-data.py` (exists at the root).

## Generated or skimmed
Generated (header says "Do not edit"): data/strings.js (43 KB), data/places.js, data/reviews.js, data/classify-menu.js, data/animations/index.js,
data/search/search-discover.js, lottie JS (data/lottie/*.js, data/animations/lottie/*.js, 28 KB largest), core-tables.js. Binary or image assets skimmed
by listing only: miniprogram/images (67 files), data/animations/gif (3 GIFs + stills), data/animations/rive (8 `.riv.bin`), engines/svga.

## Leads (unverified)
1. wechat-miniprogram/README.md:52 lists `components/cyl-tag-animation-view/`; the real components are cyl-async-engine-view, cyl-backdrop, cyl-glass-switch,
   cyl-sample-toast. README.md Layout also names `packages/cyl-collection-view-classify-menu-miniprogram/` instead of `packages/cyl-tag-list-miniprogram/`.
2. README page table omits sample-word-picker and many-tags.
3. Mini program CI (.github/workflows/miniprogram.yml) runs fetch-cyltabbar --check, which needs `Example-Shared/PAGResources` fetched by
   `scripts/fetch-animation-resources.py PAGResources` first (the workflow does it); a local `--check` without it fails with the "PAG files" message.
4. project.config.json keeps `touristappid`; the owner rule is never to commit a real AppID. Nothing to change; recorded so no agent "fixes" it.
