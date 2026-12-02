# 迁移：只保留一个标签容器 / Migration: one tag container

| 中文 | English |
|:---|:---|
| 本页列出合并分支（PR #32）相对 `master` 删除或改变的公开接口。这是破坏性改动；发布时使用哪个版本号尚未决定。 | This page lists the public API that the integration branch (PR #32) removes or changes compared with `master`. These are breaking changes; the version number of the release is not decided yet. |

## 删除的容器 / Removed containers

| 平台 | 删除 | 改用 |
|:---|:---|:---|
| iOS | `CYLTagView`, `CYLTagModel`, `CYLTagCell`, `CYLTagHeaderCell` （`TagCollectionView` 工程） | `CYLTagListView`, `CYLTag` |
| Android | `co.lujun.androidtagview` (`TagContainerLayout`, `TagView`), `me.kaede.tagview` (`TagView`, `Tag`), `CYLTagView`，以及 `CYLTagModel`, `CYLTagGroup`, `CYLTagCell`, `CYLTagHeaderCell` | `CYLTagListView`, `CYLTag` |
| HarmonyOS | `CYLTagView`, `CYLTagViewComponent`, `CYLTagModel`, `CYLTagGroup`, `CYLTagCell`, `CYLTagHeaderCell` | `CYLTagListView`, `CYLTag` |
| 小程序 | `cyl-tag-cloud` | `cyl-tag-list` |

| Platform | Removed | Use instead |
|:---|:---|:---|
| iOS | `CYLTagView`, `CYLTagModel`, `CYLTagCell`, `CYLTagHeaderCell` (the `TagCollectionView` project) | `CYLTagListView`, `CYLTag` |
| Android | `co.lujun.androidtagview` (`TagContainerLayout`, `TagView`), `me.kaede.tagview` (`TagView`, `Tag`), `CYLTagView` with `CYLTagModel`, `CYLTagGroup`, `CYLTagCell`, `CYLTagHeaderCell` | `CYLTagListView`, `CYLTag` |
| HarmonyOS | `CYLTagView`, `CYLTagViewComponent`, `CYLTagModel`, `CYLTagGroup`, `CYLTagCell`, `CYLTagHeaderCell` | `CYLTagListView`, `CYLTag` |
| Mini Program | `cyl-tag-cloud` | `cyl-tag-list` |

## 角标只由 CYLBadge 绘制（iOS） / Badges are drawn by CYLBadge only (iOS)

| 中文 | English |
|:---|:---|
| 删除 `CYLTag.badgeImage(text:color:diameter:)`、`badgeDotImage(color:canvas:)`、`badgeImageWidth(text:diameter:)`、`badgeImageTextPadding` 和 `badgeDotDiameter`。不再把角标画进图标。 | Removed: `CYLTag.badgeImage(text:color:diameter:)`, `badgeDotImage(color:canvas:)`, `badgeImageWidth(text:diameter:)`, `badgeImageTextPadding` and `badgeDotDiameter`. A badge is no longer drawn into the icon. |
| `CYLTag.badgeText`、`badgeColor`、`badgeAccessibilityLabel` 保留，作为 `badgeValue` 与 `badgeAttributes` 的简写。`badgeValue` 优先。 | `CYLTag.badgeText`, `badgeColor` and `badgeAccessibilityLabel` stay, as a shorthand for `badgeValue` and `badgeAttributes`. `badgeValue` wins. |
| 外观变化：以前没有图标的标签把 `badgeText` 圆点画在标题前；现在 CYLBadge 把它放在标题之后的上角（从右到左时在另一侧）。 | Visible change: a tag without an icon used to show `badgeText` before its title; CYLBadge now shows it at the top corner after the title (the other side in right-to-left). |
| 新增可选数据源方法 `menuBadgeAccessibilityLabelForItem(at:)`：读屏时代替角标的默认描述。 | New optional data source method `menuBadgeAccessibilityLabelForItem(at:)`: what VoiceOver reads instead of the badge's default description. |

![热门搜索示例：改动前后 / Hot search sample, before and after](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-badge-cylbadge-only-before-after.png)

## 分组标题默认换行 / Section headers wrap by default

| 中文 | English |
|:---|:---|
| 所有平台上 `headerMaxLines` 现在默认不限行数。需要单行标题时设为 `1`。 | `headerMaxLines` now defaults to unlimited on every platform. Set `1` for a one-line header. |

## 角标：Android / Badges on Android

| 中文 | English |
|:---|:---|
| 删除 `CYLTag.badgeImageWithText`、`badgeDotImage`、`badgeImageWidth`、`BADGE_DOT_DIAMETER`、`BADGE_IMAGE_TEXT_PADDING` 和 `CYLBadgeDrawable`。不再把角标画进图标。 | Removed: `CYLTag.badgeImageWithText`, `badgeDotImage`, `badgeImageWidth`, `BADGE_DOT_DIAMETER`, `BADGE_IMAGE_TEXT_PADDING` and `CYLBadgeDrawable`. No badge is drawn into an icon. |
| 删除 `CYLTagButton` 的 `tagBadgeValue`、`badgeColor`、`badgeLabel`、`badgeFrame` 和 `CYLTagBadgeDefaultColor`：改用 `badgeValue`、`badgeAttributes`、`badgeAnchorView`。 | Removed from `CYLTagButton`: `tagBadgeValue`, `badgeColor`, `badgeLabel`, `badgeFrame`, and `CYLTagBadgeDefaultColor`; use `badgeValue`, `badgeAttributes`, `badgeAnchorView`. |
| `badgeText`、`badgeColor`、`badgeAccessibilityLabel` 保留为简写，规则与 iOS 相同。 | `badgeText`, `badgeColor` and `badgeAccessibilityLabel` stay as a shorthand, with the iOS rules. |
| 没有图标的标签把整个角标放在标题之后。Android 标签按钮不做从右到左镜像，角标位置也不镜像。 | A tag without an icon keeps the whole badge after its title. The Android tag button does not mirror right to left, so neither does the badge. |
| `CYLClassifyMenu` 从数据源读取标题和图片，不读取角标：以前画进图片的 `badgeText` 角标不再显示（iOS 的分类菜单代码里也未见角标处理）。 | `CYLClassifyMenu` reads titles and images from its data source, not badges: a `badgeText` badge that used to be part of the image no longer shows there (no badge handling was found in the iOS classify menu either). |

## 角标：鸿蒙 / Badges on HarmonyOS

| 中文 | English |
|:---|:---|
| 删除 `CYLTag.badgeImage`、`badgeDotImage`、`badgeImageWidthForText`、`badgeTextKeepsCircle`、`badgeDotDiameter` 和 `badgeImageTextPadding`。不再把角标画进图标。 | Removed: `CYLTag.badgeImage`, `badgeDotImage`, `badgeImageWidthForText`, `badgeTextKeepsCircle`, `badgeDotDiameter` and `badgeImageTextPadding`. No badge is drawn into an icon. |
| `badgeText`、`badgeColor`、`badgeAccessibilityLabel` 保留为简写，规则与 iOS 相同；新增 `CYLTag.badgeValue`、`badgeAttributes`、数据源的 `menuBadgeValueForItem`、`menuBadgeAttributesForItem`、`menuBadgeAccessibilityLabelForItem` 和配置项键 `badgeValue`、`badgeAttributes`。 | `badgeText`, `badgeColor` and `badgeAccessibilityLabel` stay as a shorthand, with the iOS rules. New: `CYLTag.badgeValue` and `badgeAttributes`, the data source's `menuBadgeValueForItem`, `menuBadgeAttributesForItem` and `menuBadgeAccessibilityLabelForItem`, and the item keys `badgeValue` and `badgeAttributes`. |
| 没有图标的标签把整个角标放在标题之后。分类菜单也通过 CYLBadge 显示列表项角标。角标位置不做从右到左镜像。 | A tag without an icon keeps the whole badge after its title. The classify menu shows item badges through CYLBadge too. The badge's place does not mirror right to left. |

## 鸿蒙角标组合截图 / HarmonyOS badge matrix

![HarmonyOS badge matrix](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/harmony-badge-matrix.png)

| 中文 | English |
|:---|:---|
| 与上方 Android 相同的八个角标和四种情况，鸿蒙模拟器（x86_64）。八个角标都完整显示。用临时首页显示一个 `CYLTagListView`，该页面不提交。 | The same eight badges and four cases as Android, on a HarmonyOS emulator (x86_64). All eight badges are whole. Shown by a temporary index page holding one `CYLTagListView`; the page is not committed. |
| 与 iOS 的差异：从右到左时标签内部不镜像。带图标时，`99+` 和长文字角标盖住图标的大部分。 | Differs from iOS: the inside of a tag does not mirror right to left. On a tag with an icon, `99+` and long text cover most of the icon. |

## Android 角标组合截图 / Android badge matrix

![Android badge matrix](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/android-badge-matrix.png)

| 中文 | English |
|:---|:---|
| 圆点、数字、超过上限的数字和长文字，带图标与不带图标，浅色与深色，从左到右与从右到左。八个角标在四种情况下都完整显示。设备测试：`CYLTagBadgeMatrixDeviceTest`。 | Dot, number, number over the maximum and long text, with and without an icon, light and dark, left to right and right to left. All eight badges are whole in the four cases. Device test: `CYLTagBadgeMatrixDeviceTest`. |
| 本次修复：图标在标题旁边时，角标顶部曾被裁掉；现在标签会像 iOS 一样增高。 | Fixed here: beside a title, the top of the badge on an icon was cut off; the tag now grows as on iOS. |
| 与 iOS 的差异：从右到左时只调换标签顺序，标签内部不镜像。带图标时，`99+` 和长文字角标盖住图标的大部分。 | Differs from iOS: right to left mirrors the order of the tags, not the inside of a tag. On a tag with an icon, `99+` and long text cover most of the icon. |

## iOS badge 组合截图 / iOS badge matrix

![iOS badge matrix](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-badge-matrix.png)

| 中文 | English |
|:---|:---|
| 圆点、数字、超过上限的数字和长文字，带图标与不带图标，浅色与深色，从左到右与从右到左。badge 都没有遮挡标题。 | Dot, number, number over the maximum and long text, with and without an icon, light and dark, left to right and right to left. No badge covers a title. |
| 观察到的现象：标签带图标时，`99+` 和长文字 badge 盖住图标的大部分，长文字几乎盖住整个图标。 | Observed: on a tag with an icon, the `99+` and long text badges cover most of the icon; the long text covers nearly all of it. |
