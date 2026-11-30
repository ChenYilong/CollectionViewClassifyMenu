# Repository scope for file reading (tag: `repo-scope`)

Added 2026-11-29 by the owner. Applies to every session and tool in this repository.

1. By default, file reading is limited to files under this repository's path.
2. Reading anything outside it needs authorization first, from the owner or from the advisor under item 6. Without that
   permission, do not read outside the repository.
3. The boundary is the Git project whose folder name the reply greeting adds (`Hi, <OS>/<folder>:`, see
   [reply-greeting.md](reply-greeting.md)).
4. Reading includes opening, searching and listing files, also through shell commands, scripts and subagents.
5. When a task or another rule here needs a file outside the repository (for example another project's source or
   `.gitignore`), stop, name the path and the reason, and ask first: the advisor for what item 6 lets it approve, the
   owner for everything else.
6. **Advisor authorization** (added 2026-11-30: the owner delegated this to the advisor, the stronger reviewer model a
   session can consult).
   - **How:** before reading, write the exact paths and why the task needs them in a visible line, then consult the
     advisor (it sees only the conversation). Read only what it approves. No advisor, or no clear answer: ask the owner.
   - **It can approve** only paths this project uses: this repository's other checkouts, build mirrors and build output;
     the toolchains its scripts run (through those scripts and the programs they name, without browsing them); the
     session's own temporary files; the session memory notes about this project; files the owner named.
   - **It never approves:** other projects' folders; credentials and keys; personal files and app settings; listing or
     searching a whole folder (the home folder, a folder that holds several projects, `/tmp`) to find something. Name
     the path, or ask the owner for it. Read nothing unrelated to this project.
   - **Limits:** the approval covers this rule only. It does not answer a sandbox or permission prompt, is no reason to
     turn off the sandbox, and covers no writing, downloading, merging or deleting. Rules that name the owner (for
     example reading iTerm2 colours, [examples.md](examples.md)) stay with the owner.
   - **Record:** write each approved path outside the build and toolchain folders into the task log.
