# Reply greeting (tag: `reply-greeting`)

Added 2026-11-28 by the owner. Applies to every reply in this repository.

1. Start every reply with a greeting, then give the answer.
2. Format: `Hi, <OS>/<folder>:`
   - `<OS>`: the operating system of the session (`macOS`, `Windows`, `Linux`).
   - `<folder>`: the folder name of the Git project the session works in, **not** the folder the agent was started in
     (the owner starts the agent elsewhere and then `cd`s into the project). In a linked worktree, use the main
     checkout's folder: `basename "$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")"`.
3. Example: a macOS session whose folder is `/Volumes/obsidian/chenyilong/chenyilong/CYLTabBarController` starts its
   reply with `Hi, macOS/CYLTabBarController:`.

## Correction (2026-11-29, owner)

The earlier definition, "the name of the session's working folder", was ambiguous: a session started in the parent
folder `chenyilong` greeted `Hi, macOS/chenyilong:`. The macOS part was right; the folder was wrong. A session that works
in the `CYLTabBarController` project greets `Hi, macOS/CYLTabBarController:`. In item 3 above, "folder" means the Git
project's folder.

