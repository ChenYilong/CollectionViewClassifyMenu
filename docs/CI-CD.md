---
title: CI/CD
date: 2026-12-30
tags: [ci-cd, screenshots]
---

# CI/CD

Rules for CI work: [instructions/ci-cd.md](instructions/ci-cd.md).
CI 工作规则见 [instructions/ci-cd.md](instructions/ci-cd.md)。

## Example screenshots in pull requests / PR 中的示例截图

**No screenshot is committed to this repository** (owner's rule, 2026-12-02: a Swift Package Manager clone downloads
every branch; see [instructions/docs.md](instructions/docs.md#documentation-assets)). CI keeps no `ci-screenshots`
branch and embeds no image.

**不向本仓库提交任何截图**（所有者规则，2026-12-02：Swift Package Manager 克隆会下载所有分支）。CI 不使用 `ci-screenshots`
分支，也不内嵌图片。

- The `Example screenshots` job of `.github/workflows/ios.yml` takes them and uploads the `example-screenshots` artifact.
  `ios.yml` 的 `Example screenshots` job 截图并上传 `example-screenshots` artifact。
- The `Screenshot comment` job (`scripts/ci-screenshot-comment.sh`) creates or updates one comment, marked
  `<!-- cvcm-example-screenshots -->`, that links the run page and names the artifact.
  `Screenshot comment` job 创建或更新一条带该标记的评论，链接运行页面并给出 artifact 名称。
- Which pull requests: those that change a file, other than Markdown and unit tests (`Example*/…Tests/`,
  `Example-Shared/TestSupport/`), under `CollectionViewClassifyMenu/`, `Example/`, `Example-Swift/` or
  `Example-Shared/`. Draft pull requests and pull requests from forks get no comment.
  适用的 PR：改动了上述四个目录下除 Markdown 与单元测试外文件的 PR。草稿 PR 与来自 fork 的 PR 不评论。
