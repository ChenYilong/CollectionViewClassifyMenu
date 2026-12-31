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
| **不向本仓库提交任何截图**（所有者规则，2026-12-02：Swift Package Manager 克隆会下载所有分支，见 [instructions/docs.md](instructions/docs.md#documentation-assets)）。图片放在图片仓库 <https://github.com/ChenYilong/ChenYilong>。 | **No screenshot is committed to this repository** (owner's rule, 2026-12-02: a Swift Package Manager clone downloads every branch; see [instructions/docs.md](instructions/docs.md#documentation-assets)). The images live in the image repository <https://github.com/ChenYilong/ChenYilong>. |
| `.github/workflows/ios.yml` 的 `Example screenshots` job 截图；`Screenshot comment` job（`scripts/ci-screenshot-comment.sh`）把它们推送到图片仓库 `master` 的 `CollectionViewClassifyMenu/docs/assets/ci-pr-<编号>-<名称>.png`，每个 PR 的每张截图一个文件，每次运行覆盖，每次运行最多一个提交，从不强制推送。 | The `Example screenshots` job of `.github/workflows/ios.yml` takes them; the `Screenshot comment` job (`scripts/ci-screenshot-comment.sh`) pushes them to `master` of the image repository as `CollectionViewClassifyMenu/docs/assets/ci-pr-<number>-<name>.png`: one file per screenshot and pull request, overwritten by each run, at most one commit per run, never a force push. |
| 一条带 `<!-- cvcm-example-screenshots -->` 标记的评论用表格内嵌显示图片。链接指向 `master`，不固定到某个提交：后续运行会覆盖图片。 | One comment, marked `<!-- cvcm-example-screenshots -->`, shows the images in a table. The links follow `master` and are not pinned to a commit: a later run overwrites the images. |
| 推送使用本仓库的 Secret `SWIFT_MIRROR_TOKEN`（需要对图片仓库有 `contents: write`），只交给该 job 的推送步骤。 | The push uses this repository's secret `SWIFT_MIRROR_TOKEN` (it needs `contents: write` on the image repository), given only to the push step of that job. |
| 推送前 `scripts/shrink-screenshots.py`（Pillow）把每张图缩到最宽 603 像素、256 色：54 张从 98,345,413 字节降到约 7.9 MB（2026-12-31 测量）。原尺寸图在运行的 artifact 中。图片仓库的历史保留每个旧版本；已关闭 PR 的文件不会自动删除。 | Before the push, `scripts/shrink-screenshots.py` (Pillow) scales each image to at most 603 px wide in 256 colours: 54 images go from 98,345,413 bytes to about 7.9 MB (measured 2026-12-31). The full-size images are in the run's artifact. The image repository's history keeps every old version; files of closed pull requests are not removed automatically. |
| 合并冲突闸门：本 job 依赖 `Merge conflict check`（`scripts/check-merge-conflicts.sh`）。草稿 PR 与来自 fork 的 PR 跳过。 | Merge-conflict gate: the job needs `Merge conflict check` (`scripts/check-merge-conflicts.sh`). Draft pull requests and pull requests from forks are skipped. |
| 适用的 PR：改动了 `CollectionViewClassifyMenu/`、`Example/`、`Example-Swift/` 或 `Example-Shared/` 下除 Markdown 与单元测试（`Example*/…Tests/`、`Example-Shared/TestSupport/`）外文件，或改动了 `scripts/ci-screenshot-comment.sh`、`scripts/shrink-screenshots.py`（使它们由该 PR 自己验证）的 PR。 | Which pull requests: those that change a file, other than Markdown and unit tests (`Example*/…Tests/`, `Example-Shared/TestSupport/`), under `CollectionViewClassifyMenu/`, `Example/`, `Example-Swift/` or `Example-Shared/`, or that change `scripts/ci-screenshot-comment.sh` or `scripts/shrink-screenshots.py` (so their own pull request tries them). |
