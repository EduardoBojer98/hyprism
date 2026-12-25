#!/usr/bin/env bash
# Which apps the launcher takes for another desktop's (foreign-apps.awk), on the entries in tests/fixtures-apps.
set -euo pipefail
cd "$(dirname "$0")/.."
got=$(find tests/fixtures-apps/own/applications tests/fixtures-apps/sys/applications -name '*.desktop' \
    -exec awk -v here=Hyprland -f config/quickshell/.config/quickshell/foreign-apps.awk {} + | sort | tr '\n' ' ')
[[ $got == "kde-deep xfce " ]] || {
    echo "xx another desktop's apps: got '$got', want 'kde-deep xfce '"
    exit 1
}
echo "ok: apps made for another desktop"
