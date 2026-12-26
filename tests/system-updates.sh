#!/usr/bin/env bash
# system-updates with made-up commands: the distro checker's lists when its timer is on, its own look when it isn't.
set -euo pipefail
cd "$(dirname "$0")/.."
s=config/scripts/.local/bin/system-updates
export HYPRISM_LIB=$PWD/config/scripts/.local/lib/hyprism
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
mkdir -p "$t/bin" "$t/arch-update"
fake() { printf '#!/bin/sh\n%s\n' "$2" >"$t/bin/$1" && chmod +x "$t/bin/$1"; }
fake arch-update true
fake checkupdates 'echo "own 1 -> 2"'
fake paru 'echo "helper 1 -> 2"'
fake flatpak 'echo own.app'
# shellcheck disable=SC2016 # expanded by the fake
fake systemctl 'case $2 in is-enabled) [ -e "$XDG_STATE_HOME/on" ] ;; start) echo "new 1 -> 2" >"$XDG_STATE_HOME/arch-update/last_updates_check_packages" ;; esac'
expect() { # expect NAME WANTED [ARG]...
    local got
    got=$(PATH="$t/bin:$PATH" XDG_STATE_HOME=$t bash "$s" "${@:3}")
    [[ $got == "$2" ]] || { echo "xx system-updates: $1: $got" && exit 1; }
}
date >"$t/arch-update/last_updates_check_time"
: >"$t/arch-update/last_updates_check_packages"
printf 'App 2\n\n' >"$t/arch-update/last_updates_check_flatpak"
own=$(PATH="$t/bin:$PATH" XDG_STATE_HOME=$t bash "$s")
[[ $own == *flatpak=own.app && $own != *"App 2"* ]] || { echo "xx system-updates: its timer is off: own look: $own" && exit 1; }
arch=$(PATH="$t/bin:$PATH" bash -c '. distros/arch.sh && distro_pkg_updates')
[[ $arch == $'pkg=own 1 -> 2\naur=helper 1 -> 2' ]] || { echo "xx distro_pkg_updates on Arch: $arch" && exit 1; }
touch "$t/on"
expect "its timer is on: its lists, no own look" "flatpak=App 2"
expect "check asks it to look first" $'pkg=new 1 -> 2\nflatpak=App 2' check
echo "ok: system updates"
