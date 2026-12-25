#!/usr/bin/env bash
# Retakes the README pictures from the current code, in a throwaway nested test desktop (tests/nested.sh, session
# "r", 1920x1200): docs/screenshots/themes/lumen-<mode>.webp (Spotlight over the wallpaper) and
# docs/screenshots/features/*.webp in dark, cropped to the panel they show. Needs ImageMagick (magick).
# The pictures are public: the test desktop gets a made-up Wi-Fi and computer name first (neutral below).
# Hyprland's "started without start-hyprland" banner is gone after one config reload, so the script reloads.
# Not part of tests/lint.sh: it opens a window and takes about two minutes. Run by hand: tests/screenshots.sh
# Look at every picture before you commit it.
set -euo pipefail
cd "$(dirname "$0")/.."
export HYPRISM_TEST_NAME=r HYPRISM_TEST_SIZE=1920x1200
n=tests/nested.sh
out=$PWD/docs/screenshots
run=${XDG_RUNTIME_DIR:?needs a graphical session}
mkdir -p "$out/themes" "$out/features"
trap '$n stop >/dev/null 2>&1 || true' EXIT

$n start
# shellcheck disable=SC1091  # written by nested.sh: T is the throwaway home
. "$run/hyprism-nested-$HYPRISM_TEST_NAME/env"

# your own apps stay out of the pictures: hidden for the test desktop only (HYPRISM_SHOT_HIDE="id id")
mkdir -p "$T/.local/share/applications"
for id in ${HYPRISM_SHOT_HIDE:-}; do
    printf '[Desktop Entry]\nType=Application\nName=hidden\nNoDisplay=true\n' >"$T/.local/share/applications/$id.desktop"
done

# neutral: the shell files that print the network's or the computer's name, copied with a made-up one
shell=$T/.config/quickshell
while IFS= read -r f; do
    sed -E 's/(find\(n => n\.connected\)\?\.name)/\1.replace(\/^.*$\/, "Home Wi-Fi")/; s/network\?\.name \?\?/(network ? "Home Wi-Fi" : null) ??/; s/\$\(cat \/etc\/hostname[^)]*\)/hyprism/; s/uname -n;/echo hyprism;/' "$f" >"$T/neutral.qml"
    rm "$f"
    mv "$T/neutral.qml" "$f"
done < <(grep -lE 'find\(n => n\.connected\)\?\.name|network\?\.name \?\?|/etc/hostname|uname -n;' "$shell"/*.qml)
$n hypr dispatch 'hl.dsp.exec_cmd("qs kill; sleep 1; qs")' >/dev/null # with those files (a hot reload misses some)
sleep 6
$n hypr reload >/dev/null
sleep 4
$n hypr reload >/dev/null # a reload straight after start can come too early to clear the banner
sleep 2
$n ipc welcome close >/dev/null
sleep 1

# snap NAME DIR [magick args...]: screenshot -> DIR/NAME.webp
snap() {
    local png
    png=$($n shot "$1")
    magick "$png" "${@:3}" -quality 86 "$out/$2/$1.webp"
    rm "$png"
    echo "wrote $2/$1.webp"
}
top=(-gravity North -crop "1050x700+0+0" +repage)
right=(-gravity NorthEast -crop "1050x700+0+0" +repage)
middle=(-gravity Center -crop "1200x800+0+0" +repage)
small=(-gravity Center -crop "900x680+0-60" +repage) # Spotlight sits a little above the middle

for mode in light dark; do
    $n ipc config set appearance mode "$mode" >/dev/null
    # up to 60 s for the wallpaper (drawn on first use)
    for _ in $(seq 120); do
        wp=$($n ipc config get wallpaper current 2>/dev/null | tr -d '"' || true)
        [[ -f $wp && ($mode == dark || $(basename "$wp") == *light*) ]] && break
        sleep 0.5
    done
    sleep 4
    $n ipc launcher toggle >/dev/null
    sleep 1.5
    snap "lumen-$mode" themes
    $n key Escape
    sleep 1
done

# panel NAME OPEN CLOSE CROP...: open, shoot, close (OPEN and CLOSE are "ipc ..." argument strings)
panel() {
    # shellcheck disable=SC2086  # the commands are word lists on purpose
    $n ipc $2 >/dev/null
    sleep 2
    snap "$1" features "${@:4}"
    # shellcheck disable=SC2086
    $n ipc $3 >/dev/null
    sleep 1
}
panel welcome "welcome open" "welcome close" "${middle[@]}"
$n ipc launcher toggle >/dev/null
sleep 1
$n ipc launcher mode actions >/dev/null
sleep 1.5
snap menu features "${small[@]}"
$n ipc launcher toggle >/dev/null
sleep 1
panel launcher "launcher apps" "launcher toggle" "${small[@]}"
panel control-center "controlcenter toggle" "controlcenter toggle" "${right[@]}"
sleep 12 # the pictures before this one keep the processor busy
panel system "system toggle" "system toggle" "${top[@]}"
panel calendar "calendar toggle" "calendar toggle" "${top[@]}"
# notify ARGS...: a real notification on the test desktop's own bus (its notify-send on the PATH is a stand-in)
notify() { $n hypr dispatch "hl.dsp.exec_cmd(\"/usr/bin/notify-send $*\")" >/dev/null; }
notify "-a Files -i folder-download -h int:value:62 'Copying holiday.zip' '1.2 GB of 1.9 GB'"
notify "-a Calendar -i office-calendar 'Design review' 'Today at 15:00'"
notify "-a Firefox -i firefox 'Download finished' 'report-final.pdf is in Downloads'"
sleep 9 # the popups leave first
panel notifications "notifications toggle" "notifications toggle" "${top[@]}"
panel power "power toggle" "power toggle" "${middle[@]}"
panel cheatsheet "cheatsheet toggle" "cheatsheet toggle"
panel settings-home "settings open home" "settings close" "${middle[@]}"
panel settings-themes "settings open appearance" "settings close" "${middle[@]}"
panel settings-bar "settings open bar" "settings close" "${middle[@]}"
panel lock-screen "settings open lockscreen" "settings close" "${middle[@]}"

# the bar with the system-info item, its right end only
$n ipc config set bar items '{"sysinfo":{"metrics":["cpu","cpu_temp","ram","net"]}}' >/dev/null
$n ipc config set bar layout '{"start":["launcher","workspaces"],"center":["clock"],"end":["sysinfo","weather","status"]}' >/dev/null
sleep 3
snap bar-sysinfo features -gravity NorthEast -crop "900x60+0+0" +repage
$n ipc config set bar layout '{}' >/dev/null
$n ipc config set bar items '{}' >/dev/null

# a desktop in use: Files and a terminal on this repo, then Mission Control over them
$n hypr dispatch "hl.dsp.exec_cmd(\"nautilus --new-window '$PWD'\")" >/dev/null
sleep 3
cat >"$T/log.sh" <<LOG
git -C '$PWD' --no-pager log --no-merges --color=always -38 --format='%C(yellow)%h%C(reset) %<(74,trunc)%s'
exec sleep 600
LOG
$n hypr dispatch "hl.dsp.exec_cmd(\"ghostty -e sh $T/log.sh\")" >/dev/null
sleep 5
snap desktop features # the README's top picture
panel mission-control "overview toggle" "overview toggle"

echo "errors:"
$n errors
