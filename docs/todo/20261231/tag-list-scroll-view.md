# TODO (branch feat/tag-list-scroll-view): expose the tag list's scroll view / 公开 TagList 的滚动视图

[EN] Context: the CYLTabBarController example shows a large tag list as tall as its content inside a table cell, so every cell
exists at once and each tab switch pays for all of them. Letting the list scroll itself needs a host to reach its scroll view
(pull to refresh, placeholders, `setContentScrollView`), which was private.

User's prompt: "you can ask cvcm to edit code, or you can edit and create new pr , and based on new pr to fix CVCM keeps its
UICollectionView private."

[CN] 背景：CYLTabBarController 示例把很大的 TagList 按内容全高放在一个表格 cell 里，所有 cell 同时存在，每次切换 Tab 都要为它们
付出耗时。让列表自身滚动时，宿主需要拿到它的滚动视图（下拉刷新、占位图、`setContentScrollView`），而它原来是私有的。

## Acceptance (100 = full, 60 = pass) / 验收

- [EN] `CYLTagListView.scrollView` is public and the library builds (60). The example uses it and a tab switch is measured (40).
- [CN] `CYLTagListView.scrollView` 公开且库编译通过（60）。示例使用它并测量 Tab 切换耗时（40）。

## Platforms / 各平台

User's follow-up prompt: "not only swift , but also all platforms like android harmonyos miniprogram flutter rn"

| Platform / 平台 | Scrolls itself / 自身滚动 | Handle for a host / 宿主可拿到的对象 |
|:---|:---|:---|
| iOS | yes / 是 | `scrollView` |
| Android | yes / 是 | `scrollView` |
| HarmonyOS | yes / 是 | `scroller` |
| Flutter | yes unless `sizesToContent` / 是（`sizesToContent` 除外） | none / 无 |
| React Native | yes when given a fixed height / 固定高度时是 | none / 无 |
| Mini Program / 小程序 | no: the page scrolls / 否：由页面滚动 | none needed / 不需要 |

[EN] Flutter and React Native draw the native list: its scroll view cannot cross the bridge, so pull to refresh or scroll
events there would need new events, which are not added. The mini program component has no scroll view of its own.

[CN] Flutter 与 React Native 显示的是原生列表：滚动视图无法跨越桥接层，下拉刷新或滚动事件需要新增事件，本次未添加。小程序组件没有
自己的滚动视图。

**Removed (owner, 2026-12-31):** self-scrolling did not reduce the tab switch delay, so the public scroll view accessor added here was removed again before release.
