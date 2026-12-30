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

## Not done / 未完成

- [EN] iOS only; Android, HarmonyOS, the mini program, Flutter and React Native have no counterpart.
- [CN] 仅 iOS；Android、HarmonyOS、小程序、Flutter 与 React Native 暂无对应接口。
