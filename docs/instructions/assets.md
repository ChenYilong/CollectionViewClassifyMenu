# Assets

Tag: `assets`. The full rules of this tag. [AGENTS.md](../../AGENTS.md) keeps the short form under the heading
`[assets] Attachments: local image repository first`. Where attachments are stored is in [docs.md](docs.md)
("Documentation assets"); this file says how to find and load them.


## Attachments: local image repository first

Owner's rule (2026-12-02): "为agent 文档英文增加或者更新如下tag：assets。遵循如下原则：在下载、加载附件尤其是图片时，优先使用本地路径
../ChenYilong/CollectionViewClassifyMenu/docs/assets/ 路径替代https://github.com/ChenYilong/ChenYilong/CollectionViewClassifyMenu/docs/assets/
，你应默认在本项目同级别目录下已经有https://github.com/ChenYilong/ChenYilong 仓库，如果无法在本地找到附件，对https://github.com/ChenYilong/ChenYilong
执行git pull 再次寻找附件，如果还是没有，再加载https://github.com/ChenYilong/ChenYilong 的网络资源。"

Restated by the owner the same day, naming the `blob/master` URL (verbatim): "为agent 文档英文增加或者更新如下tag：assets。遵循如下原则：在下载、加载附件尤其是图片时，优先使用本地路径  ../ChenYilong/CollectionViewClassifyMenu/docs/assets/ 路径替代https://github.com/ChenYilong/ChenYilong/blob/master/ CollectionViewClassifyMenu/docs/assets/  ，你应默认在本项目同级别目录下已经有https://github.com/ChenYilong/ChenYilong 仓库，如果无法在本地找到附件，对https://github.com/ChenYilong/ChenYilong 执行git pull 再次寻找附件，如果还是没有，再加载https://github.com/ChenYilong/ChenYilong 的网络资源。"

- Every URL form of an attachment maps to the same local path: `blob/master` (the page the owner names), `tree/master`
  and the raw URL that documents embed.
- The attachments of this repository (screenshots and other images) live in the image repository
  <https://github.com/ChenYilong/ChenYilong>, folder `CollectionViewClassifyMenu/docs/assets/`. Documents link them by
  raw URL, `https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/<file>`.
- Assume a clone of the image repository sits next to this repository, in the same parent folder:
  `../ChenYilong/` seen from this repository's root. When you download, open or read an attachment, above all an image,
  map its URL to the local path and use that first:

  | URL | Local path (from this repository's root) |
  |:---|:---|
  | `https://github.com/ChenYilong/ChenYilong/blob/master/CollectionViewClassifyMenu/docs/assets/<file>` | `../ChenYilong/CollectionViewClassifyMenu/docs/assets/<file>` |
  | `https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/<file>` | `../ChenYilong/CollectionViewClassifyMenu/docs/assets/<file>` |
  | `https://github.com/ChenYilong/ChenYilong/tree/master/CollectionViewClassifyMenu/docs/assets/<file>` | `../ChenYilong/CollectionViewClassifyMenu/docs/assets/<file>` |

- Order, stop at the first that finds the file:
  1. Read `../ChenYilong/CollectionViewClassifyMenu/docs/assets/<file>`.
  2. Not there: `git -C ../ChenYilong pull`, then read it again.
  3. Still not there (or `../ChenYilong` does not exist, or the pull fails): load the network resource, the raw URL above.
- No clone next to this repository: do not create one only to read an attachment unless the task needs many of them; a
  single image can be loaded from the network (step 3). A clone, when you make one, goes to `../ChenYilong`
  (`git clone --depth 1 https://github.com/ChenYilong/ChenYilong ../ChenYilong`).
- Adding an attachment: put it into the local clone under `CollectionViewClassifyMenu/docs/assets/`, commit and push it
  there, and link the raw URL (docs.md, "Documentation assets"). Never copy it into this repository.
- Reading files in `../ChenYilong/CollectionViewClassifyMenu/` is allowed by this rule; it is an exception to
  [repo-scope.md](repo-scope.md) for attachments only. Other folders of the image repository are other projects' attachments:
  do not read them.
- Other repositories follow the same pattern with their own name: CYLTabBarController's attachments are
  `../ChenYilong/CYLTabBarController/docs/assets/`.
