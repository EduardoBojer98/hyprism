#!/usr/bin/env bash
# Behaviour checks for the scripts that hold logic, in throwaway folders (nothing on this computer changes).
# Run by tests/lint.sh (CI) or by hand: tests/scripts.sh
# shellcheck disable=SC2016  # check takes its condition as a single-quoted string on purpose (eval runs it later)
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
bin=$PWD/config/scripts/.local/bin
export HYPRISM_LIB=$PWD/config/scripts/.local/lib/hyprism # the scripts load their library from here
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
fail=0
# check NAME CONDITION: the condition is evaluated here, so it may use the variables set above it
check() { if eval "$2"; then echo "ok: $1"; else
    echo "xx $1"
    fail=1
fi; }

# monswitch reads its config as KEY=value lines, never as shell: a command in a value is not run
mkdir -p "$t/cfg"
printf 'OUT=HDMI-A-1\nLAPTOP=0x11\nPC=$(touch %s/pwned)\n' "$t" >"$t/cfg/monswitch.conf"
# shellcheck disable=SC2034  # read inside check's condition
out=$(env -u HYPRLAND_INSTANCE_SIGNATURE XDG_CONFIG_HOME="$t/cfg" XDG_STATE_HOME="$t/state" bash "$bin/monswitch" pc 2>&1)
check "monswitch runs nothing from its config" '[[ ! -e $t/pwned ]]'
check "monswitch refuses a config value that isn't plain" '[[ $out == *"set PC"* ]]'

# desktop-reset puts Settings files aside (nothing deleted) and seeds the defaults Hyprland needs
mkdir -p "$t/home/quickshell" "$t/home/hypr/settings" "$t/home/ghostty"
echo '{"x":1}' >"$t/home/quickshell/settings.json"
echo 'return {}' >"$t/home/hypr/settings/theme.lua"
env -u HYPRLAND_INSTANCE_SIGNATURE XDG_CONFIG_HOME="$t/home" XDG_STATE_HOME="$t/state" bash "$bin/desktop-reset" >/dev/null 2>&1
# shellcheck disable=SC2034  # read inside check's condition
kept=$(find "$t/state/hyprism" -name settings.json 2>/dev/null | head -1)
check "desktop-reset keeps the old settings.json" '[[ -n $kept && $(cat "$kept") == "{\"x\":1}" ]]'
check "desktop-reset removes it from ~/.config" '[[ ! -e $t/home/quickshell/settings.json ]]'
check "desktop-reset seeds hypridle.conf" '[[ -f $t/home/hypr/settings/hypridle.conf ]]'

# shell-stop ends the shell and its quiet helpers, and never asks it to quit (`qs kill` crashes Quickshell after a reload)
mkdir -p "$t/qsbin"
bash -c 'sleep 60 & echo $! >"$1"; wait' _ "$t/helper" &
shell=$!
until [[ -s $t/helper ]]; do sleep 0.05; done
printf '#!/bin/sh\necho "$*" >>"%s/qs.log"\n[ "$1" = list ] && echo "[{\\"pid\\": %s}]"\n' "$t" "$shell" >"$t/qsbin/qs"
chmod +x "$t/qsbin/qs"
PATH="$t/qsbin:$PATH" bash "$bin/shell-stop"
check "shell-stop ends the shell" '! kill -0 "$shell" 2>/dev/null'
# gone or a zombie: in CI's container nothing reaps the orphaned helper, and `kill -0` still finds a zombie
check "shell-stop ends its helpers" '[[ $(ps -o stat= -p "$(<"$t/helper")") != [!Z]* ]]'
check "shell-stop never uses qs kill" '[[ $(<"$t/qs.log") == "list --json" ]]'
printf '#!/bin/sh\necho none; exit 255\n' >"$t/qsbin/qs"
check "shell-stop is fine with no shell running" 'PATH="$t/qsbin:$PATH" bash "$bin/shell-stop"'

# layout-keys reads a layout's own capitals from xkb, and an unknown layout is null, not an error
if python3 -I -c 'import ctypes; ctypes.CDLL("libxkbcommon.so.0")' 2>/dev/null; then
    # shellcheck disable=SC2034  # read inside check's condition
    out=$(bash "$bin/layout-keys" us rs:latin tr il nope 2>/dev/null | jq -c '[.[0][0][5], .[1][0][5], .[1][0][10], .[2][1][10], .[3][1][0], .[4]]')
    # shellcheck disable=SC2034  # read inside check's condition
    more=$(bash "$bin/layout-keys" jp br 2>/dev/null | jq -r '[.[0][3][13, 14, 15], .[1][3][13, 14]] | join(",")')
    check "layout-keys gives the keys only Japanese and Brazilian boards have" '[[ $more == "<,\\,\\,\\,/" ]]'
    check "layout-keys gives each layout's letters" '[[ $out == "[\"Y\",\"Z\",\"Š\",\"İ\",\"ש\",null]" ]]'
else echo "skipped: layout-keys (no libxkbcommon)"; fi

# keyboards: the built-in one, a cable one, a Bluetooth one and a receiver are told apart; a power button and a program's are left out
k=$t/kbd full="1000000000007 ff9f207ac14057ff febeffdfffefffff fffffffffffffffe"
mkdir -p "$k/proc/bus/input" "$k/sys/class/dmi/id" "$k/sys/devices/usb1/1-3/input" "$k/sys/devices/usb1/1-4/input"
echo "ROG Test" >"$k/sys/class/dmi/id/product_name"
echo fixed >"$k/sys/devices/usb1/1-3/removable"
echo removable >"$k/sys/devices/usb1/1-4/removable"
dev() { printf 'I: Bus=%s Vendor=%s Product=0001 Version=0\nN: Name="%s"\nS: Sysfs=%s\nB: KEY=%s\n\n' "$@"; }
{
    dev 0003 000a "Inside" /devices/usb1/1-3/input "$full"
    dev 0003 000b "Cable K" /devices/usb1/1-4/input "$full"
    dev 0005 000c "Air" /devices/virtual/misc/uhid/input "$full"
    dev 0003 000d "Some USB Receiver" /devices/usb1/1-4/input "$full"
    dev 0019 000e "Power Button" /devices/pnp "8000 10000000000000 0"
    dev 0006 000f "made up" /devices/virtual/input/input9 "$full"
} >"$k/proc/bus/input/devices"
# shellcheck disable=SC2034  # read inside check's condition
out=$(HYPRISM_ROOT=$k bash "$bin/keyboards" | jq -r 'map("\(.id) \(.slug) \(.where) \(.hotkeys)") | join(",")')
check "keyboards tells the connected ones apart" '[[ $out == "000a:0001 inside builtin true,000b:0001 cable-k usb false,000c:0001 air bluetooth false,000d:0001 some-usb-receiver receiver false" ]]'

# ...and what shape they are: by USB id, by the country a keyboard reports (in hex), and on a desktop no PS/2 port is "built in"
u=/devices/usb1/1-5/1-5
mkdir -p "$k/sys$u:1.0" "$k/sys$u:1.1/0003:X.1/input" "$k/sys/devices/b/0005:Y.1/input"
echo 3 >"$k/sys/class/dmi/id/chassis_type"
echo 02 >"$k/sys$u:1.0/bInterfaceProtocol"
echo 0d >"$k/sys/devices/b/0005:Y.1/country"
dev() { printf 'I: Bus=%s Vendor=%s Product=%s Version=0\nN: Name="%s"\nS: Sysfs=%s\nB: KEY=%s\n\n' "$@"; }
{
    dev 0011 0001 0001 "AT Keyboard" /devices/platform/i8042/input "$full"
    dev 0003 3434 0102 "Known" /devices/usb1/1-4/input "$full"
    dev 0003 05ac 024f "Keychron K2" /devices/usb1/1-4/input "$full"
    dev 0005 004c 0250 "My Apple" /devices/c/input "$full"
    dev 0005 000c 0002 "Says ISO" /devices/b/0005:Y.1/input "$full"
    dev 0003 000d 0002 "Gaming Mouse" "$u:1.1/0003:X.1/input" "$full"
} >"$k/proc/bus/input/devices"
# shellcheck disable=SC2034  # read inside check's condition
out=$(HYPRISM_ROOT=$k bash "$bin/keyboards" | jq -r 'map("\(.id) \(.where) \(.size)/\(.form)") | join(",")')
check "keyboards knows the shape of the ones that can be told" '[[ $out == "0001:0001 ps2 /,3434:0102 usb 75/iso,05ac:024f usb /,004c:0250 bluetooth full/iso,000c:0002 bluetooth /iso,000d:0002 receiver /" ]]'

# every script (nv is plain sh and has no help) answers --help: exit 0, at least 2 lines, no raw "#" comment marks
for f in "$bin"/*; do
    n=${f##*/}
    [[ $n == nv ]] && continue
    sh=bash
    grep -q python < <(head -1 "$f") && sh=python3
    # shellcheck disable=SC2034  # read inside check's condition
    help=$(env -u HYPRLAND_INSTANCE_SIGNATURE XDG_CONFIG_HOME="$t/cfg" XDG_STATE_HOME="$t/state" "$sh" "$f" --help 2>&1)
    # shellcheck disable=SC2034  # read inside check's condition
    rc=$?
    check "$n --help prints help and exits 0" '((rc == 0)) && [[ $(wc -l <<<"$help") -ge 2 ]] && ! grep -q "^#" <<<"$help"'
done

# usage prints the header comment: the same lines as the file, minus the leading "# "
# shellcheck disable=SC2034  # read inside check's condition
hdr=$(awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "$bin/remind")
check "usage output equals the script's header block" '[[ $(bash "$bin/remind" --help) == "$hdr" ]]'

# log writes under XDG_STATE_HOME, and a name that doesn't exist never fails hwmon
lib=$PWD/config/scripts/.local/lib/hyprism/common.sh
XDG_STATE_HOME="$t/logstate" bash -c '. "$1"; log hello' logtest "$lib"
check "log writes a timestamped line to its own file" 'grep -qE "^[0-9-]+ [0-9:]+ hello$" "$t/logstate/hyprism/logs/logtest.log"'
# shellcheck disable=SC2034  # read inside check's condition
none=$(bash -c 'set -e; . "$1"; hwmon nosuchname; echo end' x "$lib")
check "hwmon of an unknown name prints nothing and succeeds under set -e" '[[ $none == end ]]'

# package-manager commands live in distros/ only
check "no package-manager command in scripts or module bin dirs" '! grep -nwE "pacman|paru|yay|dnf|rpm" "$bin"/* modules/*/home/.local/bin/* 2>/dev/null | grep -q .'

# hypr-plugins build takes the newest release of the running Hyprland's 0.X series that is not newer than it
# (stand-in tools on PATH: git lists tags and records what it was asked to clone, then fails, so nothing downloads)
mkdir -p "$t/fake"
printf '#!/bin/sh\necho "{\\"tag\\":\\"$FAKE_TAG\\"}"\n' >"$t/fake/hyprctl"
printf '#!/bin/sh\n' >"$t/fake/notify-send"
printf '#!/bin/sh\nwhile [ $# -gt 0 ]; do [ "$1" = -o ] && touch "$2"; shift; done\n' >"$t/fake/g++"
printf '#!/bin/sh\n' >"$t/fake/pkg-config"
printf '#!/bin/sh\ncase "$1" in ls-remote) case "$5" in v0.57.*) printf "x\\trefs/tags/v0.57.0\\nx\\trefs/tags/v0.57.3\\n" ;; esac ;; clone) echo "$*" >"$FAKE_LOG"; exit 1 ;; esac\n' >"$t/fake/git"
chmod +x "$t"/fake/*
PATH=$t/fake:$PATH FAKE_TAG=v0.57.2 FAKE_LOG=$t/clone.args XDG_DATA_HOME="$t/plug" bash "$bin/hypr-plugins" build >/dev/null 2>&1
check "hypr-plugins build picks the newest release not newer than Hyprland" 'grep -q -- "-b v0.57.0 " "$t/clone.args"'
# shellcheck disable=SC2034  # read inside check's condition
out=$(PATH=$t/fake:$PATH FAKE_TAG=v0.99.0 FAKE_LOG=$t/clone2.args XDG_DATA_HOME="$t/plug" bash "$bin/hypr-plugins" build 2>&1)
check "hypr-plugins build says so when its series has no release, without downloading" '[[ $out == *"no v0.99 release"* && ! -e $t/clone2.args ]]'

# every distro backend defines the app-list functions
for b in distros/*.sh; do
    for fn in distro_pkg_owners distro_pkg_source distro_pkg_versions distro_pkg_info distro_pkg_url distro_pkg_remove_cmd distro_pkg_updates; do
        # shellcheck disable=SC2016  # expanded by the inner bash
        check "$b defines $fn" 'bash -c "run(){ :; }; warn(){ :; }; say(){ :; }; . \"\$1\"; declare -F \"\$2\" >/dev/null" x "$b" "$fn"'
    done
done

# the clipboard history is private: folder 700, entries not readable by others
mkdir -p "$t/clip"
XDG_DATA_HOME="$t/clip" bash "$bin/clipstore" list >/dev/null 2>&1
check "clipstore keeps its folder private (700)" '[[ $(stat -c %a "$t/clip/clipboard") == 700 ]]'
# size cap: 3 MB of unpinned history (plus a pinned 1 MB) is cut to the newest entries under the cap (2.5 MB here); a pinned one stays
now=$(date +%s%3N)
for i in 1 2 3 4; do mkdir -p "$t/clip/clipboard/$((now + i))-abc$i" && head -c $((1024 * 1024)) /dev/zero >"$t/clip/clipboard/$((now + i))-abc$i/data"; done
touch "$t/clip/clipboard/$((now + 1))-abc1/pinned"
CLIPSTORE_TOTAL_KB=2500 XDG_DATA_HOME="$t/clip" bash "$bin/clipstore" prune >/dev/null 2>&1
check "clipstore keeps unpinned history under its size cap" '[[ -d $t/clip/clipboard/$((now + 4))-abc4 && -d $t/clip/clipboard/$((now + 3))-abc3 && -d $t/clip/clipboard/$((now + 1))-abc1 && ! -d $t/clip/clipboard/$((now + 2))-abc2 ]]'
rm -rf "$t/clip/clipboard"/*-abc*
# list: newest first, text without a final newline stays in its own entry, an image has no preview, pins and files
c=$t/clip/clipboard
mkdir -p "$c/100-aa1" "$c/200-aa2" "$c/300-aa3" "$c/400-aa4"
printf 'one "quoted"\ttab' >"$c/100-aa1/data" && printf 'text/plain' >"$c/100-aa1/mime"
printf '\x89PNG' >"$c/200-aa2/data" && printf 'image/png' >"$c/200-aa2/mime" && touch "$c/200-aa2/pinned"
printf '# comment\nfile:///home/x/a.txt\n' >"$c/300-aa3/data" && printf 'text/uri-list' >"$c/300-aa3/mime"
printf 'two\nlines\n\n' >"$c/400-aa4/data" && printf 'text/plain;charset=utf-8' >"$c/400-aa4/mime"
got=$(XDG_DATA_HOME="$t/clip" bash "$bin/clipstore" list 2>/dev/null | jq -c 'map([.id, .kind, .preview, .pinned, .size])')
want='[["400-aa4","text","two\nlines",false,11],["300-aa3","files","/home/x/a.txt",false,31],["200-aa2","image","",true,4],["100-aa1","text","one \"quoted\"\ttab",false,16]]'
check "clipstore list gives each entry its own preview, kind and pin" '[[ $got == "$want" ]]'
rm -rf "${c:?}"/*-aa*

# settings-snapshot: a copy only when something changed, restore keeps the current settings first, import checks the file
snap() { HYPRISM_SETTINGS="$t/snap/settings.json" XDG_STATE_HOME="$t/snap/state" bash "$bin/settings-snapshot" "$@"; }
mkdir -p "$t/snap" && echo '{"a":1}' >"$t/snap/settings.json"
snap take start && snap take start
check "settings-snapshot skips a copy of unchanged settings" '[[ $(snap list | jq length) == 1 ]]'
first=$(snap list | jq -r '.[0].id')
echo '{"a":2}' >"$t/snap/settings.json"
snap restore "$first"
check "settings-snapshot restore brings the old settings back and keeps the newer ones" '[[ $(jq .a "$t/snap/settings.json") == 1 && $(snap list | jq -r ".[0].reason") == before-restore ]]'
echo 'not json' >"$t/snap/bad.json"
check "settings-snapshot import refuses a file that isn't settings" '! snap import "$t/snap/bad.json" 2>/dev/null && [[ $(jq .a "$t/snap/settings.json") == 1 ]]'
check "settings-snapshot refuses an id outside its folder" '! snap restore "../../etc" 2>/dev/null && ! snap delete "../../etc" 2>/dev/null && ! snap delete "" 2>/dev/null'
snap delete "$first"
check "settings-snapshot delete removes only the copy asked for" '[[ $(snap list | jq length) == 1 && $(snap list | jq -r ".[0].id") != "$first" ]]'
snap delete all
check "settings-snapshot delete all removes every copy and leaves the settings" '[[ $(snap list) == "[]" && $(jq .a "$t/snap/settings.json") == 1 ]]'

# the emoji picker builds its list from Unicode's own file (no desktop environment's data)
mkdir -p "$t/emoji"
printf '%s\n' '# group: Smileys & Emotion' '1F600 ; fully-qualified # 😀 E1.0 grinning face' '263A ; unqualified # ☺ E0.6 smiling face' \
    '# group: Animals & Nature' '1F436 ; fully-qualified # 🐶 E0.7 dog face' >"$t/emoji/emoji-test.txt"
# shellcheck disable=SC2034  # read inside check's condition
emoji=$(EMOJI_DATA="$t/emoji/emoji-test.txt" XDG_CACHE_HOME="$t/emoji/cache" bash "$bin/emojipick" list)
check "emojipick lists emoji with name and group" '[[ $emoji == $(printf "😀\tgrinning face\tSmileys & Emotion\n🐶\tdog face\tAnimals & Nature") ]]'

# idle-sleep: sleeps only when the time for the current power source (battery or mains) is set and reached
mkdir -p "$t/is/bin"
printf '#!/bin/sh\necho "$@" >>"$IS_LOG"\n' >"$t/is/bin/systemctl"
cp "$t/is/bin/systemctl" "$t/is/bin/hyprctl"
chmod +x "$t/is/bin/systemctl" "$t/is/bin/hyprctl"
# idle_sleep ROOT ARGS...: 0 when it asked systemd to suspend (called from check's conditions)
# shellcheck disable=SC2329
idle_sleep() {
    local root=$1
    shift
    : >"$t/is/log"
    IS_LOG=$t/is/log HYPRISM_ROOT=$root PATH=$t/is/bin:$PATH bash "$bin/idle-sleep" "$@" >/dev/null 2>&1
    grep -q suspend "$t/is/log"
}
mkdir -p "$t/is/bat/sys/class/power_supply/BAT0" "$t/is/bat/sys/class/power_supply/AC" "$t/is/mains/sys/class/power_supply/BAT0" \
    "$t/is/mains/sys/class/power_supply/AC" "$t/is/nobat/sys/class/power_supply/AC"
echo Battery >"$t/is/bat/sys/class/power_supply/BAT0/type"
echo Battery >"$t/is/mains/sys/class/power_supply/BAT0/type"
echo Mains >"$t/is/bat/sys/class/power_supply/AC/type"
echo Mains >"$t/is/mains/sys/class/power_supply/AC/type"
echo Mains >"$t/is/nobat/sys/class/power_supply/AC/type"
echo 0 >"$t/is/bat/sys/class/power_supply/AC/online"
echo 1 >"$t/is/mains/sys/class/power_supply/AC/online"
echo 1 >"$t/is/nobat/sys/class/power_supply/AC/online"
check "idle-sleep sleeps on battery (20/0/20)" 'idle_sleep "$t/is/bat" 20 0 20'
check "idle-sleep does not sleep on mains when mains is never (20/0/20)" '! idle_sleep "$t/is/mains" 20 0 20'
check "idle-sleep sleeps on mains at the mains time (20/30/30)" 'idle_sleep "$t/is/mains" 20 30 30'
check "idle-sleep never sleeps a computer without a battery (20/0/20)" '! idle_sleep "$t/is/nobat" 20 0 20'
check "idle-sleep waits for the full time (battery 20, elapsed 10)" '! idle_sleep "$t/is/bat" 20 0 10'
# idle-sleep with a screen off: screens on, then a wait for them to settle, then sleep (in that order)
mkdir -p "$t/is/off"
cat >"$t/is/off/hyprctl" <<'FAKE'
#!/bin/sh
[ "$1" = monitors ] && { echo '[{"dpmsStatus": false}]'; exit 0; }
echo "hyprctl $*" >>"$IS_LOG"
FAKE
cat >"$t/is/off/sleep" <<'FAKE'
#!/bin/sh
echo "sleep $*" >>"$IS_LOG"
FAKE
chmod +x "$t/is/off/hyprctl" "$t/is/off/sleep"
: >"$t/is/log"
IS_LOG=$t/is/log HYPRISM_ROOT=$t/is/bat PATH=$t/is/off:$t/is/bin:$PATH bash "$bin/idle-sleep" 20 0 20 >/dev/null 2>&1
# shellcheck disable=SC2034  # read inside check's condition
isorder=$(grep -o "dpms\|sleep 8\|suspend" "$t/is/log" | tr '\n' ' ')
check "idle-sleep turns screens on, waits, then sleeps" '[[ $isorder == "dpms sleep 8 suspend " ]]'

# screens: next to an external monitor the panel goes dark by backlight and keeps DPMS on (aquamarine issue 429)
mkdir -p "$t/sc/bin"
cat >"$t/sc/bin/hyprctl" <<'FAKE'
#!/bin/sh
[ "$1" = monitors ] && { cat "$SC_MONS"; exit 0; }
echo "hyprctl $*" >>"$SC_LOG"
FAKE
printf '#!/bin/sh\necho "brightnessctl $*" >>"$SC_LOG"\n' >"$t/sc/bin/brightnessctl"
chmod +x "$t/sc/bin/hyprctl" "$t/sc/bin/brightnessctl"
echo '[{"name": "eDP-1"}, {"name": "HDMI-A-1"}]' >"$t/sc/two"
echo '[{"name": "eDP-1"}]' >"$t/sc/one"
# screens_run MONITORS_FILE off|on: what it ran
screens_run() {
    : >"$t/sc/log"
    SC_LOG=$t/sc/log SC_MONS=$1 XDG_RUNTIME_DIR=$t/sc PATH=$t/sc/bin:$PATH bash "$bin/screens" "$2" >/dev/null 2>&1
    cat "$t/sc/log"
}
# shellcheck disable=SC2034  # read inside check's conditions
{
    sc_off=$(screens_run "$t/sc/two" off) sc_on=$(screens_run "$t/sc/two" on)
    sc_off1=$(screens_run "$t/sc/one" off) sc_on1=$(screens_run "$t/sc/one" on)
    sc_wake=$(screens_run "$t/sc/one" wake)
}
check "screens off with an external: only the external DPMS off, the panel's backlight to 0" \
    '[[ $sc_off == *"monitor = \"HDMI-A-1\""* && $sc_off != *eDP* && $sc_off == *"brightnessctl -q set 0"* ]]'
check "screens on after that: DPMS on and the panel's backlight restored" '[[ $sc_on == *enable* && $sc_on == *"brightnessctl -q -r"* ]]'
check "screens off and on with the panel alone: plain DPMS, backlight untouched" \
    '[[ $sc_off1 == *disable* && $sc_off1 != *monitor* && $sc_off1$sc_on1 != *brightnessctl* ]]'
check "screens wake: DPMS on, then a redraw; plain on does not redraw" \
    '[[ $sc_wake == *enable*force_renderer_reload* && $sc_on1 != *force_renderer_reload* ]]'

# hypr-crashlog: a sleep with no wake before the next session start is reported as a freeze
mkdir -p "$t/hc/hyprism/logs"
printf '%s\n' '2026-11-10 08:00:00 session start' '2026-11-10 09:00:00 sleep' '2026-11-10 09:30:00 wake' \
    '2026-11-10 12:00:00 sleep' '2026-11-10 14:00:00 session start' >"$t/hc/hyprism/logs/hypr-crashlog.log"
XDG_STATE_HOME=$t/hc bash "$bin/hypr-crashlog" mark sleep
# shellcheck disable=SC2034  # read inside check's condition
hc=$(XDG_STATE_HOME=$t/hc XDG_CACHE_HOME=$t/hc bash "$bin/hypr-crashlog" 2>&1)
check "hypr-crashlog reports the sleep that never woke, only that one" '[[ $hc == *"slept 2026-11-10 12:00:00, next session 2026-11-10 14:00:00"* && $hc != *"slept 2026-11-10 09"* ]]'
check "hypr-crashlog mark writes the mark" '[[ $(tail -n 1 "$t/hc/hyprism/logs/hypr-crashlog.log") == *" sleep" ]]'
# mark also notes which CRTC drives each connected screen (a swapped pair fails to restore on wake)
mkdir -p "$t/hc-drm/sys/class/drm/card1/device" "$t/hc-drm/drivers/amdgpu" "$t/hc-drm/bin"
ln -s "$t/hc-drm/drivers/amdgpu" "$t/hc-drm/sys/class/drm/card1/device/driver"
cat >"$t/hc-drm/bin/modetest" <<'FAKE'
#!/bin/sh
[ "$2" = amdgpu ] || exit 1
printf 'Connectors:\nid\tencoder\tstatus\t\tname\n101\t100\tconnected\teDP-1\n110\t108\tconnected\tHDMI-A-1\n121\t0\tdisconnected\tDP-1\n'
printf 'Encoders:\nid\tcrtc\ttype\n100\t91\tTMDS\n108\t87\tTMDS\n120\t0\tTMDS\n'
FAKE
chmod +x "$t/hc-drm/bin/modetest"
HYPRISM_ROOT=$t/hc-drm PATH=$t/hc-drm/bin:$PATH XDG_STATE_HOME=$t/hc-drm bash "$bin/hypr-crashlog" mark wake
# shellcheck disable=SC2034  # read inside check's condition
hcm=$(tail -n 2 "$t/hc-drm/hyprism/logs/hypr-crashlog.log")
check "hypr-crashlog mark notes each screen's CRTC before the mark" '[[ $hcm == *crtcs*eDP-1\>91* && $hcm == *HDMI-A-1\>87* && $hcm != *DP-1\>0* && $hcm == *" wake" ]]'
# shellcheck disable=SC2034  # read inside check's condition
hc=$(XDG_STATE_HOME=$t/hc-empty XDG_CACHE_HOME=$t/hc-empty bash "$bin/hypr-crashlog" 2>&1)
check "hypr-crashlog reports with no state yet" '[[ $hc == *"Previous boot"* ]]'
mkdir -p "$t/hc-run/hypr/sig" && echo line1 >"$t/hc-run/hypr/sig/hyprland.log"
XDG_RUNTIME_DIR=$t/hc-run HYPRLAND_INSTANCE_SIGNATURE=sig XDG_STATE_HOME=$t/hc-keep timeout 1 bash "$bin/hypr-crashlog" keep
check "hypr-crashlog keep copies the session log on first run" '[[ $(cat "$t/hc-keep/hyprism/logs/hyprland.log") == line1 ]]'

# nvidia sleep step: kernel suspend notifiers -> NVIDIA's sleep services off (their console switch broke wake);
# an older driver without them -> services on. sys_* and modinfo are stubs that only record.
# shellcheck disable=SC2329
nv_sleep() {
    mkdir -p "$t/nv/bin"
    printf '#!/bin/sh\nprintf "%%s\\n" $NV_PARAMS\n' >"$t/nv/bin/modinfo"
    chmod +x "$t/nv/bin/modinfo"
    NV_PARAMS=$1 PATH=$t/nv/bin:$PATH bash -c 'sys_disable() { echo "disable $1"; }; sys_enable() { echo "enable $*"; }
        sys_write() { echo "write $1 $2"; }; . "$0"' modules/nvidia/steps/20-sleep.sh
}
# shellcheck disable=SC2034  # read inside check's condition
nvn=$(nv_sleep "NVreg_UseKernelSuspendNotifiers:(int) NVreg_PreserveVideoMemoryAllocations:(int)")
# shellcheck disable=SC2034
nvo=$(nv_sleep "NVreg_PreserveVideoMemoryAllocations:(int)")
check "nvidia sleep: notifiers -> services off, notifier option on" '[[ $nvn == *"disable nvidia-suspend.service"* && $nvn == *"disable nvidia-resume.service"* && $nvn == *"UseKernelSuspendNotifiers=1"* && $nvn != *enable\ * ]]'
check "nvidia sleep: older driver -> services on, preserve option" '[[ $nvo == *"enable nvidia-suspend.service"* && $nvo == *"PreserveVideoMemoryAllocations=1"* && $nvo != *disable* ]]'

# startup-apps: a delay is written, read back and taken out again, and never anything but a number
mkdir -p "$t/au/autostart"
printf '[Desktop Entry]\nName=App\nExec=true\n[Desktop Action x]\nName=X\n' >"$t/au/autostart/app.desktop"
au() { XDG_CONFIG_HOME="$t/au" bash "$bin/startup-apps" "$@" 2>/dev/null; }
au delay app.desktop 15
check "startup-apps keeps a delay" '[[ $(au list | jq -r ".[0].delay") == 15 && $(sed -n 2p "$t/au/autostart/app.desktop") == X-GNOME-Autostart-Delay=15 ]]'
check "startup-apps refuses a delay that isn't a number" '! au delay app.desktop "1; x"'
au delay app.desktop 0
check "startup-apps takes a delay out" '[[ $(au list | jq -r ".[0].delay") == 0 ]] && ! grep -q Delay "$t/au/autostart/app.desktop"'

# clipstore: clearing on lock only when asked, and pins stay
mkdir -p "$t/lk/clipboard/1-aa" "$t/lk/clipboard/2-bb" "$t/lkh/.config/quickshell"
touch "$t/lk/clipboard/2-bb/pinned"
lk() {
    echo "{\"clipboard\":{\"clearOnLock\":$1}}" >"$t/lkh/.config/quickshell/settings.json"
    HYPRISM_LIB=$PWD/config/scripts/.local/lib/hyprism HOME="$t/lkh" XDG_DATA_HOME="$t/lk" bash "$bin/clipstore" locked
}
lk false
check "clipstore keeps the history on lock by default" '[[ -d $t/lk/clipboard/1-aa ]]'
chmod +x "$bin/clipstore"
lk true
check "clipstore clears on lock when asked, pins stay" '[[ ! -d $t/lk/clipboard/1-aa && -d $t/lk/clipboard/2-bb ]]'

# clipstore with a made-up clipboard: wl-paste offers $t/cb (types, data), wl-copy fills it. A restart: the history is
# on disk, `restore` puts the newest copy back, and the watcher's first run (the same content) doesn't move it
mkdir -p "$t/cb/bin" "$t/cb/run" "$t/cb/home/.config/quickshell"
# shellcheck disable=SC2016  # expanded by the stand-ins
printf '#!/bin/sh\n[ -s "$CB/data" ] || exit 1\ncase "$*" in *--list-types*) cat "$CB/types" ;; *) cat "$CB/data" ;; esac\n' >"$t/cb/bin/wl-paste"
# shellcheck disable=SC2016
printf '#!/bin/sh\necho "$2" >"$CB/types"; cat >"$CB/data"\n' >"$t/cb/bin/wl-copy"
printf '#!/bin/sh\necho "{}"\n' >"$t/cb/bin/hyprctl"
chmod +x "$t/cb/bin/"*
clip() { HYPRISM_LIB=$PWD/config/scripts/.local/lib/hyprism CB="$t/cb" PATH="$t/cb/bin:$PATH" HOME="$t/cb/home" XDG_DATA_HOME="$t/cb/share" XDG_RUNTIME_DIR="$t/cb/run" bash "$bin/clipstore" "$@" </dev/null; }
copied() { printf '%s\n' "${@:2}" >"$t/cb/types" && printf '%s' "$1" >"$t/cb/data" && clip store; } # TEXT TYPE...
# shellcheck disable=SC2329  # used in check's conditions
kept() { clip list | jq -c 'map(.preview)'; }
copied one text/plain && sleep 0.01 && copied two text/plain
before=$(clip list)
: >"$t/cb/data" # the restart: the clipboard is empty
clip restore && clip store
check "clipstore restore puts the newest copy back after a restart" '[[ $(<"$t/cb/data") == two ]]'
check "clipstore keeps the history as it was over a restart" '[[ $(clip list) == "$before" && $(kept) == "[\"two\",\"one\"]" ]]'
sleep 0.01 && copied one text/plain
check "clipstore moves a real new copy to the top after a restore" '[[ $(kept) == "[\"one\",\"two\"]" ]]'
printf 'other' >"$t/cb/data"
clip restore
check "clipstore restore leaves a clipboard that holds something alone" '[[ $(<"$t/cb/data") == other ]]'
# a switch turned off in Settings is off (jq's `// empty` took false for not set)
echo '{"clipboard":{"restore":false,"images":false}}' >"$t/cb/home/.config/quickshell/settings.json"
: >"$t/cb/data"
clip restore
check "clipstore restore can be turned off" '[[ ! -s $t/cb/data ]]'
copied PNG image/png
check "clipstore saves no images when that is off" '[[ $(clip list | jq "map(select(.kind == \"image\")) | length") == 0 ]]'
copied secret text/plain x-kde-passwordManagerHint
check "clipstore skips passwords unless told not to" '[[ $(kept) == "[\"one\",\"two\"]" ]]'

# fonts: only real fonts out of an archive, as files (a link can't be opened by a Flatpak app), and a name that is safe as a folder
if command -v fc-scan >/dev/null && command -v bsdtar >/dev/null; then
    mkdir -p "$t/zip/Outfit_Dir"
    cp config/fonts/.local/share/fonts/hyprism/Outfit-Variable.ttf "$t/zip/Outfit_Dir/"
    echo junk >"$t/zip/Outfit_Dir/broken.ttf"
    ln -s /etc/passwd "$t/zip/Outfit_Dir/link.ttf"
    bsdtar -a -cf "$t/font.zip" -C "$t/zip" Outfit_Dir
    fonts() { XDG_DATA_HOME=$t/data bash "$bin/fonts" "$@" 2>&1; }
    # shellcheck disable=SC2034  # read inside check's condition
    out=$(fonts add "$t/font.zip")
    check "fonts add takes the font from a zip, and nothing else" '[[ $out == "Outfit	$t/data/fonts/custom/Outfit/Outfit-Variable.ttf" && $(find "$t/data/fonts/custom" ! -type d | wc -l) == 1 && ! -L ${out#*	} ]]'
    check "fonts list shows it as yours" '[[ $(XDG_CONFIG_HOME=$t/none fonts list) == *"Outfit	own	1	"* ]]'
    check "fonts add refuses a file that is no font" '! fonts add "$t/zip/Outfit_Dir/broken.ttf" >/dev/null'
    check "fonts remove takes no path" '! fonts remove ../custom >/dev/null && [[ -d $t/data/fonts/custom/Outfit ]]'
else echo "skipped: fonts (no fontconfig or bsdtar)"; fi

# the Hyprland Lua the installer seeds parses
luac=$(command -v luac || command -v luac5.4 || true)
[[ -n $luac ]] && for f in config/hypr/.config/hypr/defaults/*.lua; do [[ -f $f ]] && check "parses: $f" "\"$luac\" -p \"$f\""; done

exit "$fail"
