#!/usr/bin/env bash
# bootstrap.sh on a clone that is already there: HYPRISM_BRANCH switches it, without it the clone keeps its branch,
# and a branch it can't switch to installs nothing. A made-up origin whose install.sh only says its branch.
# shellcheck disable=SC2016,SC2034  # checks are eval'd strings
set -euo pipefail
cd "$(dirname "$0")/.."
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
fail=0
check() { if eval "$2"; then echo "ok: $1"; else
    echo "xx $1"
    fail=1
fi; }
g() { git -c user.name=t -c user.email=t@t "$@"; }
g init -q -b main "$t/origin"
for b in main develop; do
    [[ $b == main ]] || g -C "$t/origin" switch -q -c "$b"
    printf '#!/bin/sh\necho "installs %s"\n' "$b" >"$t/origin/install.sh"
    chmod +x "$t/origin/install.sh"
    g -C "$t/origin" add install.sh
    g -C "$t/origin" commit -qm "$b"
done
g clone -q -b main "$t/origin" "$t/clone"
cp bootstrap.sh "$t/"
as=(env HOME="$t" HYPRISM_DIR="$t/clone")
if [[ $EUID -eq 0 ]]; then # CI's container: bootstrap.sh refuses root
    chmod 755 "$t" && chown -R 65534:65534 "$t"
    as=(setpriv --reuid 65534 --regid 65534 --clear-groups "${as[@]}")
fi
# shellcheck disable=SC2329 # called inside the check strings
boot() { "${as[@]}" "$@" bash "$t/bootstrap.sh" </dev/null 2>/dev/null | tail -1; }
check "a clone keeps its branch" '[[ $(boot) == "installs main" ]]'
check "HYPRISM_BRANCH switches it" '[[ $(boot HYPRISM_BRANCH=develop) == "installs develop" ]]'
check "it stays there without HYPRISM_BRANCH" '[[ $(boot) == "installs develop" ]]'
check "a branch that isn't there installs nothing" '[[ $(boot HYPRISM_BRANCH=nope || true) != *installs* ]]'
exit "$fail"
