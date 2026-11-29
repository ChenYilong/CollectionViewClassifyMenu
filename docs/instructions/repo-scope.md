# Repository scope for file reading (tag: `repo-scope`)

Added 2026-11-29 by the owner. Applies to every session and tool in this repository.

1. By default, file reading is limited to files under this repository's path.
2. Reading anything outside it needs the owner's authorization first. Without that permission, do not read outside the
   repository.
3. The boundary is the Git project whose folder name the reply greeting adds (`Hi, <OS>/<folder>:`, see
   [reply-greeting.md](reply-greeting.md)).
4. Reading includes opening, searching and listing files, also through shell commands, scripts and subagents.
5. When a task or another rule here needs a file outside the repository (for example another project's source or
   `.gitignore`), stop, name the path and the reason, and ask first.
