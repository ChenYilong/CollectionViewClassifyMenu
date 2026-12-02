#!/usr/bin/env python3
"""Claude Code hook for the outside-repository reading rule (docs/instructions/repo-scope.md).

PreToolUse (Read, Grep, Glob): the first file outside this repository that is read for a user request passes; another
one is denied unless its path is on the session's approvals list. Searching or listing an outside folder reads many files,
so it needs an approval too. Outside credential files are always denied. UserPromptSubmit (argument `reset`) starts a new
count.

The hook only ever denies. Staying silent leaves Claude Code's normal permission flow in charge: it never allows
anything by itself. It cannot check who approved a path: the session adds a path to the list after the advisor (or the
owner) agreed.
"""

import fnmatch
import json
import os
import re
import subprocess
import sys
import tempfile

CREDENTIAL_FOLDERS = {".ssh", ".aws", ".gnupg", "keychains"}
CREDENTIAL_NAMES = ("*.pem", "*.key", ".env", ".env.*", ".netrc")


def real(path, base):
    path = os.path.expanduser(path)
    if not os.path.isabs(path):
        path = os.path.join(base, path)
    return os.path.realpath(path)


def inside(path, root):
    path, root = os.path.normcase(path), os.path.normcase(root)
    return path == root or path.startswith(root.rstrip(os.sep) + os.sep)


def repository_roots(project):
    """The project folder, its Git top level and every worktree of the same repository."""
    roots = {os.path.realpath(project)}
    try:
        out = subprocess.run(["git", "-C", project, "worktree", "list", "--porcelain"], capture_output=True,
                             text=True, encoding="utf-8", timeout=10).stdout
        roots.update(os.path.realpath(line[len("worktree "):]) for line in out.splitlines()
                     if line.startswith("worktree "))
    except (OSError, subprocess.SubprocessError):
        pass
    return roots


def session_folders(project, session):
    """Folders for this session's own temporary files and saved tool results: they are not counted."""
    slug = re.sub(r"[^A-Za-z0-9]", "-", project)
    found = [os.path.join(os.path.expanduser("~"), ".claude", "projects", slug)]
    shared = [os.path.join(tempfile.gettempdir(), "claude")]
    if hasattr(os, "getuid"):
        shared.append(os.path.join("/tmp", "claude-%d" % os.getuid()))
    found.extend(os.path.join(folder, slug) for folder in shared)
    # On Windows this project's temporary folder can have a hexadecimal name instead of the slug: it is the one that
    # holds a folder named after this session. A resumed session keeps older files beside it, in the same folder.
    for folder in shared:
        if session != "unknown" and os.path.isdir(folder):
            found.extend(entry.path for entry in os.scandir(folder)
                         if os.path.isdir(os.path.join(entry.path, session)))
    # This repository's attachments in the image repository cloned next to it (docs/instructions/assets.md): reading
    # them is the [assets] rule, so they are not counted. Only this repository's folder, not other projects' ones.
    found.append(os.path.join(os.path.dirname(project), "ChenYilong", "CollectionViewClassifyMenu", "docs", "assets"))
    own = os.environ.get("TMPDIR", "")
    # A TMPDIR that is /tmp, or that holds every project's temporary folder, would exempt other projects' files.
    if own and os.path.realpath(own) != os.path.realpath("/tmp") and not any(
            inside(os.path.realpath(folder), os.path.realpath(own)) for folder in shared):
        found.append(own)
    return [os.path.realpath(folder) for folder in found]


def targets(tool, given, base):
    """The paths a call reads, and whether it reads a folder (many files)."""
    if tool == "Read":
        path = given.get("file_path")
        return [(real(path, base), False)] if path else []
    root = real(given.get("path") or base, base)
    found = [(root, not os.path.isfile(root))]
    pattern = given.get("pattern", "") if tool == "Glob" else ""
    if pattern.startswith(("/", "~")) or ".." in pattern.split("/"):
        fixed = re.split(r"[*?\[{]", pattern, maxsplit=1)[0]
        found.append((real(os.path.dirname(fixed) or fixed or ".", root), True))
    return found


def is_credential(path):
    parts = [part.lower() for part in path.split(os.sep)]
    return bool(CREDENTIAL_FOLDERS.intersection(parts)) or any(
        fnmatch.fnmatch(parts[-1], name) for name in CREDENTIAL_NAMES)


def deny(reason):
    json.dump({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny",
                                      "permissionDecisionReason": reason}}, sys.stdout, ensure_ascii=False)


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    try:
        # The event is UTF-8; the system code page (for example cp936 on Windows) would garble non-ASCII paths.
        event = json.loads(sys.stdin.buffer.read().decode("utf-8"))
    except ValueError:
        return
    session = re.sub(r"[^A-Za-z0-9_-]", "", str(event.get("session_id", ""))) or "unknown"
    state = os.path.join(os.environ.get("CYL_REPO_SCOPE_STATE") or
                         os.path.join(tempfile.gettempdir(), "claude-repo-scope"), session)
    counted_file, approved_file = state + ".count", state + ".approved"
    if sys.argv[1:] == ["reset"]:
        if os.path.exists(counted_file):
            os.remove(counted_file)
        return

    base = event.get("cwd") or os.getcwd()
    project = os.environ.get("CLAUDE_PROJECT_DIR") or base
    roots = repository_roots(project)
    temporary = session_folders(project, session)

    def lines(name):
        if not os.path.exists(name):
            return []
        with open(name, encoding="utf-8") as handle:
            return [line.strip() for line in handle if line.strip()]

    approved = {os.path.normcase(real(line, base)) for line in lines(approved_file)}
    for path, is_folder in targets(event.get("tool_name", ""), event.get("tool_input") or {}, base):
        if any(inside(path, root) for root in roots):
            continue
        if is_credential(path):
            deny("repo-scope: %s looks like a credential file outside the repository. It is never read." % path)
            return
        if any(inside(path, folder) for folder in temporary):
            continue
        if os.path.normcase(path) in approved:
            continue
        counted = lines(counted_file)
        if not is_folder and (path in counted or not counted):
            if not counted:
                os.makedirs(os.path.dirname(counted_file), exist_ok=True)
                with open(counted_file, "w", encoding="utf-8") as handle:
                    handle.write(path + "\n")
            continue
        what = "searching or listing a folder" if is_folder else "a second file or more in this request"
        deny("repo-scope: %s is outside the repository (%s). Write the paths and why the task needs them, then ask the "
             "advisor whether reading them is necessary. If it agrees, add each exact path on its own line to %s and "
             "retry. If the advisor cannot decide, ask the owner. Rules: docs/instructions/repo-scope.md."
             % (path, what, approved_file))
        return


if __name__ == "__main__":
    main()
