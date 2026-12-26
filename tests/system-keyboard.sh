#!/usr/bin/env bash
# The keyboard layout a first install starts with: read from the system's own files, written once as
# ~/.config/hypr/settings/input.lua, and given to the login screen. A made-up /etc, a throwaway home.
# shellcheck disable=SC2016,SC2034  # checks are eval'd strings; the globals are the libs'
set -euo pipefail
cd "$(dirname "$0")/.."
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
fail=0
check() { if eval "$2"; then echo "ok: $1"; else
    echo "xx $1"
    fail=1
fi; }
mkdir -p "$t/etc/X11/xorg.conf.d"
x=$t/etc/X11/xorg.conf.d/00-keyboard.conf
# shellcheck disable=SC2329 # called inside the check strings
kb() { HYPRISM_ROOT=$t bash -c '. lib/detect.sh && system_keyboard'; }

check "no files: nothing" '[[ -z $(kb) ]]'
printf 'XKBLAYOUT="fr"\n' >"$t/etc/vconsole.conf"
check "vconsole.conf alone" '[[ $(kb) == "fr||" ]]'
m=/usr/share/systemd/kbd-model-map
if [[ -r $m ]]; then
    printf 'KEYMAP=de-latin1-nodeadkeys\n' >"$t/etc/vconsole.conf"
    check "only a console keymap" '[[ $(kb) == "de|nodeadkeys|" ]]'
    printf 'KEYMAP="ru"\n' >"$t/etc/vconsole.conf"
    check "two layouts always get a switch key" '[[ $(kb) == "ru,us||grp:alt_shift_toggle" ]]'
    printf 'KEYMAP=nonsense\n' >"$t/etc/vconsole.conf"
    check "an unknown keymap: nothing" '[[ -z $(kb) ]]'
fi
printf 'XKBLAYOUT="fr"\n' >"$t/etc/vconsole.conf"
printf '  Option "XkbLayout" "de,us"\n  Option "XkbVariant" "nodeadkeys,"\n  Option "XkbOptions" "compose:ralt,grp:alt_shift_toggle"\n' >"$x"
check "X11 file wins, with variant and switch key" '[[ $(kb) == "de,us|nodeadkeys,|grp:alt_shift_toggle" ]]'
printf '  Option "XkbLayout" "de\\"; os.execute(1)"\n' >"$x"
rm "$t/etc/vconsole.conf"
check "a value that could break out of the Lua file is dropped" '[[ -z $(kb) ]]'

# the login screen: Settings' layouts first, the system's without them
# shellcheck disable=SC2329 # called inside the check strings
login() { HOME=$t/lh HYPRISM_ROOT=$t bash -c '. lib/detect.sh && login_keyboard'; }
printf '  Option "XkbLayout" "de"\n' >"$x"
mkdir -p "$t/lh/.config/hypr/settings"
check "login screen: the system's without Settings" '[[ $(login) == "de||" ]]'
printf 'return {\n    ["kb_layout"] = "us,rs",\n    ["kb_variant"] = ",latin",\n    ["kb_options"] = "grp:caps_toggle",\n}\n' >"$t/lh/.config/hypr/settings/input.lua"
check "login screen: the layouts from Settings" '[[ $(login) == "us,rs|,latin|grp:caps_toggle" ]]'

# the links step writes the file once, and never over yours
printf '  Option "XkbLayout" "ro"\n  Option "XkbVariant" "std"\n' >"$x"
link() { HOME=$t/home XDG_STATE_HOME=$t/home/state HYPRISM_ROOT=$t HYPRISM_HARDWARE=$t/hw.toml ./install.sh --yes --only links >/dev/null 2>&1; }
f=$t/home/.config/hypr/settings/input.lua
if command -v stow >/dev/null; then
    mkdir -p "$t/home"
    link || true
    check "a first install writes the system layout" 'grep -q "\"kb_layout\"\] = \"ro\", \[\"kb_variant\"\] = \"std\"" "$f"'
    echo '-- mine' >"$f"
    link || true
    check "your own input.lua is left alone" '[[ $(cat "$f") == "-- mine" ]]'
fi
exit "$fail"
