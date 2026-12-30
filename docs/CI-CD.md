---
title: CI/CD
date: 2026-12-30
tags: [ci-cd, screenshots]
---

# CI/CD

| 中文 | English |
| --- | --- |
| CI 工作规则见 [instructions/ci-cd.md](instructions/ci-cd.md)。 | Rules for CI work: [instructions/ci-cd.md](instructions/ci-cd.md). |

## PR 中的示例截图 / Example screenshots in pull requests

| 中文 | English |
| --- | --- |
| **不向本仓库提交任何截图**（所有者规则，2026-12-02：Swift Package Manager 克隆会下载所有分支，见 [instructions/docs.md](instructions/docs.md#documentation-assets)）。CI 不使用 `ci-screenshots` 分支，也不内嵌图片。 | **No screenshot is committed to this repository** (owner's rule, 2026-12-02: a Swift Package Manager clone downloads every branch; see [instructions/docs.md](instructions/docs.md#documentation-assets)). CI keeps no `ci-screenshots` branch and embeds no image. |
| `.github/workflows/ios.yml` 的 `Example screenshots` job 截图并上传 `example-screenshots` artifact。 | The `Example screenshots` job of `.github/workflows/ios.yml` takes them and uploads the `example-screenshots` artifact. |
| `Screenshot comment` job（`scripts/ci-screenshot-comment.sh`）创建或更新一条带 `<!-- cvcm-example-screenshots -->` 标记的评论，链接运行页面并给出 artifact 名称。 | The `Screenshot comment` job (`scripts/ci-screenshot-comment.sh`) creates or updates one comment, marked `<!-- cvcm-example-screenshots -->`, that links the run page and names the artifact. |
| 合并冲突闸门：本 job 依赖 `ios.yml` 的第一个 job `Merge conflict check`（`scripts/check-merge-conflicts.sh`），有冲突的 PR 不评论。草稿 PR 同样跳过。 | Merge-conflict gate: the job needs `ios.yml`'s first job, `Merge conflict check` (`scripts/check-merge-conflicts.sh`), so a pull request with conflicts gets no comment. A draft pull request is skipped too. |
| 适用的 PR：改动了 `CollectionViewClassifyMenu/`、`Example/`、`Example-Swift/` 或 `Example-Shared/` 下除 Markdown 与单元测试（`Example*/…Tests/`、`Example-Shared/TestSupport/`）外文件的 PR。来自 fork 的 PR 不评论。 | Which pull requests: those that change a file, other than Markdown and unit tests (`Example*/…Tests/`, `Example-Shared/TestSupport/`), under `CollectionViewClassifyMenu/`, `Example/`, `Example-Swift/` or `Example-Shared/`. Pull requests from forks get no comment. |
