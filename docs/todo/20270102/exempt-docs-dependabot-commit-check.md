# Exempt docs and dependabot commits from the commit message check

Owner answer (item 185, 2 Jan), as relayed by the coordinator: "exempt commits whose subject type is docs (docs: or
docs(scope):), and commits authored by dependabot[bot]. Do not use the changed-files rule; drop it. Do not exempt other
types."

Why: #120 (docs commits without the author line) and #126 (dependabot commits) failed `Commit messages`, whose last step
then cancelled the whole Localization run.

Acceptance: the script passes the ranges of #120 and #126 and still fails a non-docs commit without the author line.
