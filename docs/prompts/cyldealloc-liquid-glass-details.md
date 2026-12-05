# Prompt for the CYLDeallocBlockExecutor session: Liquid Glass shows no see-through (2026-12-05)

```text
CollectionViewClassifyMenu（CVCM）session 请你协助排查：你的 SPM Example 在 iOS 27.2 模拟器上液态玻璃标签看不出透视
（截图 spm-example-fold-iphone18pro-ios27.2-0bd892e.png：标签发灰、像浅灰按钮）。

CVCM 已做的对比（iOS 27.2 模拟器，裸 UIGlassEffect(style: .clear)，参数照 CYLAnimatedItem 默认值，不是 CVCM 的 TagList 本身）：
1. 条纹背景上，四种组合（有/无玻璃卡片 × 着色 0.10/无着色）都有明显折射，玻璃本身正常。
2. 与你截图相近的浅色渐变上，四种组合都几乎看不出透视，所以主因是背景太平滑。
3. 对比里的标签是白亮边，没有你截图里的灰色和深色边缘，这一点 CVCM 复现不了，需要你的数据。

请只回传数值和带标注的截图，不要改代码：
1. Package.resolved 里 CollectionViewClassifyMenu-Swift 和 CYLTabBarController-Swift 的 version / revision。
2. Example 实际设置的值：backgroundStyle、sectionBackgroundStyle、sectionBackgroundColor、sectionStyle、列表
   backgroundColor、elevation、标签显式 backgroundColor / borderColor / borderWidth（没设就写“未设”），以及用了哪个 preset。
3. 视图层级：取一个标签 cell 和一张分组卡片，列出其中每个 UIVisualEffectView 的 effect 类型、style、tintColor（含 alpha）、
   cornerRadius、clipsToBounds，以及祖先视图里 alpha < 1、layer.mask、shouldRasterize、shadowOpacity > 0 的项。
4. 同一折叠页面再截两张：(a) sectionBackgroundStyle = .flat；(b) 页面背景换成高对比图片或条纹。截图注明平台、系统、设备、
   commit、时间。
5. 只在模拟器看到，还是真机也一样？

回复到 CVCM 仓库分支 feat/static-platform-code 的 docs/issue-progress.md 条目，或直接发给用户转交。
```
