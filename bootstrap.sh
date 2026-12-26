#!/usr/bin/env bash
# Hyprism in one command: installs git if needed, clones (or updates) Hyprism, then runs ./install.sh.
#
#   curl -fsSL https://raw.githubusercontent.com/EduardoBojer98/hyprism/main/bootstrap.sh | bash
#   curl -fsSL .../bootstrap.sh | bash -s -- --dry-run      any install.sh option goes after "--"
#
#   HYPRISM_DIR=~/somewhere   where to clone (default ~/hyprism)
#   HYPRISM_BRANCH=develop    which branch (default main, the stable channel; a clone you have keeps its own)
set -Eeuo pipefail

# all in one function, called on the last line: a download cut short runs nothing
main() {
    DIR=${HYPRISM_DIR:-$HOME/hyprism}
    BRANCH=${HYPRISM_BRANCH:-main}
    URL=https://github.com/EduardoBojer98/hyprism.git

    [[ $EUID -ne 0 ]] || {
        echo "Run as your normal user, not with sudo (it asks for sudo when needed)." >&2
        exit 1
    }

    if ! command -v git >/dev/null; then
        echo "==> Installing git"
        if command -v pacman >/dev/null; then
            sudo pacman -S --needed --noconfirm git
        elif command -v dnf >/dev/null; then
            sudo dnf install -y git
        else
            echo "Hyprism needs Arch, CachyOS or Fedora (no pacman or dnf found)." >&2
            exit 1
        fi
    fi

    if [[ -d $DIR/.git ]]; then
        echo "==> Hyprism is already in $DIR: updating it"
        if [[ -n ${HYPRISM_BRANCH:-} && $(git -C "$DIR" rev-parse --abbrev-ref HEAD) != "$BRANCH" ]]; then
            echo "==> Switching it to $BRANCH"
            { git -C "$DIR" fetch -q origin "+refs/heads/$BRANCH:refs/remotes/origin/$BRANCH" && git -C "$DIR" switch -q "$BRANCH"; } || {
                echo "Couldn't switch to $BRANCH (offline, no such branch, or local changes in $DIR). Nothing was installed." >&2
                exit 1
            }
        fi
        git -C "$DIR" pull --ff-only || echo "!! Couldn't update it (offline, or it has commits of its own): installing the copy as it is." >&2
    elif [[ -e $DIR ]]; then
        echo "$DIR exists and isn't a Hyprism clone. Move it, or set HYPRISM_DIR=another/folder." >&2
        exit 1
    else
        echo "==> Cloning Hyprism ($BRANCH) into $DIR"
        git clone --branch "$BRANCH" "$URL" "$DIR" || {
            echo "Couldn't download Hyprism from $URL (offline?). Check the connection and run this again." >&2
            exit 1
        }
    fi

    # curl | bash feeds this script on stdin, so install.sh's questions read from the terminal instead
    if [[ -t 0 ]] || ! { : </dev/tty; } 2>/dev/null; then
        exec "$DIR/install.sh" "$@"
    else
        exec "$DIR/install.sh" "$@" </dev/tty
    fi
}
main "$@"
