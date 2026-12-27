# Hyprism (this repo)

Hyprland and Quickshell desktop. Read `docs/CONVENTIONS.md` before a change (rules, naming, "How to add things");
`CONTRIBUTING.md` has the branch, changelog and release steps.

## How a change goes live
- `~/.config` and `~/.local/bin` link to the files in the checkout Hyprism was installed from
  (`readlink -f ~/.config/quickshell/shell.qml` shows which), on the branch checked out there. An edit in that
  checkout is live at once; an edit in another worktree or branch is not, until it is merged there.
- QML: the shell reloads itself when a file changes. If it doesn't show, run `shell-stop`; the shell starts again
  within 3 seconds. Never `qs kill`: it crashes after a reload.
- A new or renamed file is not linked yet: `./install.sh --only links` (ask first; `--dry-run` shows it).
- Before saying "done", say which checkout and branch has the change, and whether the running desktop shows it.

## Checks
- Every change: `tests/lint.sh`. Installer or package changes: also `tests/all.sh arch` and `tests/all.sh fedora`.
- Shell changes: `tests/nested.sh start`, then `tests/nested.sh shot NAME` for a screenshot. Try things there, not
  in the live session.

## Git
- Work on `develop` or a branch off it, never on `main`.
- A user-visible change adds a line under "Unreleased" in `CHANGELOG.md`, in the same commit.
- This repo is public: no names, addresses, tokens or machine details in files or commits.
