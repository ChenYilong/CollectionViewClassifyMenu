# 迁移：只保留一个标签容器 / Migration: one tag container

| 中文 | English |
|:---|:---|
| 本页列出合并分支（PR #32）相对 `master` 删除或改变的公开接口。这是破坏性改动；发布时使用哪个版本号尚未决定。 | This page lists the public API that the integration branch (PR #32) removes or changes compared with `master`. These are breaking changes; the version number of the release is not decided yet. |

## 删除的容器 / Removed containers

| 平台 / Platform | 删除 / Removed | 改用 / Use instead |
|:---|:---|:---|
| iOS | `CYLTagView`, `CYLTagModel`, `CYLTagCell`, `CYLTagHeaderCell` (the `TagCollectionView` project) | `CYLTagListView`, `CYLTag` |
| Android | `co.lujun.androidtagview` (`TagContainerLayout`, `TagView`), `me.kaede.tagview` (`TagView`, `Tag`), `CYLTagView` with `CYLTagModel`, `CYLTagGroup`, `CYLTagCell`, `CYLTagHeaderCell` | `CYLTagListView`, `CYLTag` |
| HarmonyOS | `CYLTagView`, `CYLTagViewComponent`, `CYLTagModel`, `CYLTagGroup`, `CYLTagCell`, `CYLTagHeaderCell` | `CYLTagListView`, `CYLTag` |
| Mini Program | `cyl-tag-cloud` | `cyl-tag-list` |

## 角标只由 CYLBadge 绘制（iOS）/ Badges are drawn by CYLBadge only (iOS)

| 中文 | English |
|:---|:---|
| 删除 `CYLTag.badgeImage(text:color:diameter:)`、`badgeDotImage(color:canvas:)`、`badgeImageWidth(text:diameter:)`、`badgeImageTextPadding` 和 `badgeDotDiameter`。不再把角标画进图标。 | Removed: `CYLTag.badgeImage(text:color:diameter:)`, `badgeDotImage(color:canvas:)`, `badgeImageWidth(text:diameter:)`, `badgeImageTextPadding` and `badgeDotDiameter`. A badge is no longer drawn into the icon. |
| `CYLTag.badgeText`、`badgeColor`、`badgeAccessibilityLabel` 保留，作为 `badgeValue` 与 `badgeAttributes` 的简写。`badgeValue` 优先。 | `CYLTag.badgeText`, `badgeColor` and `badgeAccessibilityLabel` stay, as a shorthand for `badgeValue` and `badgeAttributes`. `badgeValue` wins. |
| 外观变化：以前没有图标的标签把 `badgeText` 圆点画在标题前；现在 CYLBadge 把它放在标题之后的上角（从右到左时在另一侧）。 | Visible change: a tag without an icon used to show `badgeText` before its title; CYLBadge now shows it at the top corner after the title (the other side in right-to-left). |
| 新增可选数据源方法 `menuBadgeAccessibilityLabelForItem(at:)`：读屏时代替角标的默认描述。 | New optional data source method `menuBadgeAccessibilityLabelForItem(at:)`: what VoiceOver reads instead of the badge's default description. |

![热门搜索示例：改动前后 / Hot search sample, before and after](assets/ios-badge-cylbadge-only-before-after.png)

## 分组标题默认换行 / Section headers wrap by default

| 中文 | English |
|:---|:---|
| 所有平台上 `headerMaxLines` 现在默认不限行数。需要单行标题时设为 `1`。 | `headerMaxLines` now defaults to unlimited on every platform. Set `1` for a one-line header. |
