# Repository scope for file reading (tag: `repo-scope`)

Added 2026-11-29 by the owner. Applies to every session and tool in this repository.

1. By default, file reading is limited to files under this repository's path.
2. **One outside file needs no authorization. Two or more need it** (the owner relaxed the rule on 2026-11-30; item 6).
3. The boundary is the Git project whose folder name the reply greeting adds (`Hi, <OS>/<folder>:`, see
   [reply-greeting.md](reply-greeting.md)).
4. Reading includes opening, searching and listing files, also through shell commands, scripts and subagents.
5. When a task or another rule here needs a file outside the repository (for example another project's source or
   `.gitignore`), a single file is read directly; for more, follow item 6.
6. **Two or more outside files** (added and relaxed 2026-11-30).
   - **Count:** distinct outside files read for one user request; the next request starts again. Reading one file again
     does not count. Listing or searching an outside folder reads many files, so it counts as two or more.
   - **Ask the advisor first** whether reading them is necessary: write the exact paths and why the task needs them in a
     visible line, then consult it (it sees only the conversation). If you already know you need two or more, ask
     before reading the first.
   - **It says they are necessary:** read them directly; its agreement is enough. **It cannot decide**, or there is no
     advisor: ask the owner.
   - **Never, whatever the count:** folders or files unrelated to this project; credentials and keys; personal files and
     app settings; searching the home folder, a folder that holds several projects, or `/tmp` to find something (name
     the path, or ask the owner for it). Rules that name the owner (for example reading iTerm2 colours,
     [examples.md](examples.md)) stay with the owner.
   - **Limits:** this authorizes reading only, under this rule. It does not answer a sandbox or permission prompt, is no
     reason to turn off the sandbox, and covers no writing, downloading, merging or deleting.
7. **Attachments** (added 2026-12-02): this repository's attachments in the image repository cloned next to it,
   `../ChenYilong/CollectionViewClassifyMenu/docs/assets/`, are read under the `assets` rule
   ([assets.md](assets.md)) and are not counted; other folders of the image repository are other projects'.
8. **Hook:** [`scripts/repo-scope-hook.py`](../../scripts/repo-scope-hook.py), set in `.claude/settings.json`.
   - It lets the first outside file of a request through, denies the next ones and outside folder searches unless their
     exact paths are on the session's approvals list (the denial names that file), and always denies outside credential
     files. It only denies: it never skips a permission prompt. Not counted: `$TMPDIR`, and this project's own Claude Code
     folders (its temporary folder under `claude-<uid>/` or `claude/`, named after the project or holding a folder named after the
     session, and `~/.claude/projects/<project>/`).
   - **It cannot check who approved:** add a path to the list only after the advisor or the owner agreed.
   - **It covers Read, Grep and Glob only**, in sessions started inside this repository's folder. Reads through shell
     commands, scripts and subagents' shells, and sessions started elsewhere, follow the rule by hand.
   - It needs `python3`, or `py` on Windows; if neither runs, the hook reports an error and blocks nothing.
   - No hook of this repository runs on Bash, so none asks for confirmation there (owner, 2026-12-01: no Bash pre-tool
     hook may ask). The written rule still applies to shell reads.
