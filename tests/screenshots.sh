#!/usr/bin/env bash
# Retakes the README pictures from the current code, in a throwaway nested test desktop (tests/nested.sh, session
# "r", 1920x1200): docs/screenshots/themes/lumen-<mode>.webp (Spotlight over the wallpaper) and
# docs/screenshots/features/*.webp in dark, cropped to the panel they show. Needs ImageMagick (magick).
# The pictures are public: the test desktop gets a made-up Wi-Fi, computer and user name first (neutral below).
# Hyprland's "started without start-hyprland" banner is gone after one config reload, so the script reloads.
# Then docs/screenshots/demo.webp and demo.mp4: a short tour, recorded with wf-recorder (needs ffmpeg and wtype too).
# Not part of tests/lint.sh: it opens a window. Run by hand: tests/screenshots.sh [pictures|demo] (both without a word).
# Only some pictures: HYPRISM_SHOT_ONLY="launcher desktop" tests/screenshots.sh pictures
# The look and layout of a real desktop in it: HYPRISM_SHOT_SETTINGS=~/.config/quickshell/settings.json (`looks` below: the
# bar, Control Center, widgets, colours and font; no places, apps or names). Without it: the defaults.
# Look at every picture before you commit it.
set -euo pipefail
cd "$(dirname "$0")/.."
what=${1:-all}
export HYPRISM_TEST_NAME=r$$ HYPRISM_TEST_SIZE=1920x1200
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

# neutral: the shell files that print the network's, the computer's or your name, copied with a made-up one
shell=$T/.config/quickshell
while IFS= read -r f; do
    sed -E 's/(find\(n => n\.connected\)\?\.name)/\1.replace(\/^.*$\/, "Home Wi-Fi")/; s/network\?\.name \?\?/(network ? "Home Wi-Fi" : null) ??/; s/\$\(cat \/etc\/hostname[^)]*\)/hyprism/; s/uname -n;/echo hyprism;/; s/\$\(cat \/sys\/class\/dmi\/id\/product_family[^)]*\)/Laptop/; s/(niceName: )Quickshell.*$/\1"Sam"/; s/if \(text\) root\.niceName = text/{}/' "$f" >"$T/neutral.qml"
    rm "$f"
    mv "$T/neutral.qml" "$f"
done < <(grep -lE 'find\(n => n\.connected\)\?\.name|network\?\.name \?\?|/etc/hostname|uname -n;|niceName: ' "$shell"/*.qml)
# and a plain set of modules
printf '%s\n' '#!/bin/sh' "echo '[{\"name\":\"laptop\",\"on\":true},{\"name\":\"tablet\",\"on\":true}]'" >"$T/shims/hyprism"
chmod +x "$T/shims/hyprism"
# the graphics card's load is the whole computer's, your real desktop included: a calm sample
sed 's/v=$(rd "$d\/gpu_busy_percent")/v=14/' "$T/.local/bin/metrics" >"$T/shims/metrics"
chmod +x "$T/shims/metrics"
git clone -q "$PWD" "$T/hyprism"                                # what Files and the terminal show, in a folder with a plain path
$n hypr dispatch 'hl.dsp.exec_cmd("shell-stop; qs")' >/dev/null # with those files (a hot reload misses some)
sleep 6
$n hypr reload >/dev/null
sleep 4
$n hypr reload >/dev/null # a reload straight after start can come too early to clear the banner
sleep 2
$n ipc welcome close >/dev/null
sleep 1

# made-up things to show: to-dos and habits, a calendar, places for the weather
day() { date -d "$1" +%Y%m%d; }
mkdir -p "$T/.local/share/hyprism"
cat >"$T/.local/share/hyprism/widgets.json" <<JSON
{"notes": "Book train tickets\nIdeas for the garden", "timer": {"length": 25, "endsAt": 0, "left": 0},
 "todos": [{"text": "Send the invoice", "done": true}, {"text": "Review the pull request", "done": false}, {"text": "Water the plants", "done": false}],
 "habits": [{"name": "Read 20 pages", "days": ["$(date -d yesterday +%F)", "$(date +%F)"]}], "countdowns": [{"name": "Trip to Lisbon", "date": "$(date -d '+23 days' +%F)"}]}
JSON
cat >"$T/work.ics" <<ICS
BEGIN:VCALENDAR
BEGIN:VEVENT
UID:1
DTSTART:$(day tomorrow)T093000
RRULE:FREQ=WEEKLY;COUNT=20
SUMMARY:Team call
END:VEVENT
BEGIN:VEVENT
UID:2
DTSTART;VALUE=DATE:$(day '+2 days')
SUMMARY:Dentist
END:VEVENT
END:VCALENDAR
ICS
echo "$T/work.ics" | HOME=$T XDG_CONFIG_HOME=$T/.config XDG_CACHE_HOME=$T/.cache "$T/.local/bin/calendar-events" add Work >/dev/null
$n ipc config set weather locations ' [{"name":"Lisbon","region":"","country":"Portugal","latitude":38.72,"longitude":-9.14}]' >/dev/null
$n ipc config set widgets items ' ["weather:4x2","clock:2x2","calendar:2x2","todo:4x2","system:4x2"]' >/dev/null
# a coding agent at work, for its bar item and widget
cat >"$T/shims/agent-sessions" <<AGENTS
#!/bin/sh
case "\$1" in
    watch | once)
        echo '{"sessions": [{"id": "1", "agent": "", "name": "Add a dark mode switch", "project": "website", "state": "busy", "need": "", "text": "Running the tests", "since": $(date -d '-4 min' +%s), "full": 0.35, "ask": null}], "models": [], "hook": true}'
        [ "\$1" = once ] || exec sleep 900
        ;;
    usage) echo '[]' ;;
    projects) echo '[]' ;;
esac
AGENTS
chmod +x "$T/shims/agent-sessions"
looks='{bar: ["batteryPercent", "clock24", "items", "layout", "margin", "pillsAtEdge", "seconds"], controlCenter: ["blocks", "layout", "style", "width"],
    widgets: ["items", "cell", "ring", "seconds", "side"], dock: ["size", "iconSize", "launcherIcon", "widgets"], appearance: ["custom", "iconTheme"]}'
if [[ -n ${HYPRISM_SHOT_SETTINGS:-} ]]; then
    while IFS=$'\t' read -r section key value; do
        $n ipc config set "$section" "$key" " $value" >/dev/null # the space: qs drops the outer brackets of a list without it
    done < <(jq -r ". as \$s | $looks | to_entries[] | .key as \$k | .value[] | select(\$s[\$k][.] != null) | [\$k, ., (\$s[\$k][.] | tojson)] | join(\"\t\")" "$HYPRISM_SHOT_SETTINGS")
fi
$n hypr dispatch 'hl.dsp.exec_cmd("shell-stop; qs")' >/dev/null # reads them at its start
sleep 7
$n ipc welcome close >/dev/null

# snap NAME DIR [magick args...]: screenshot -> DIR/NAME.webp
want() { [[ -z ${HYPRISM_SHOT_ONLY:-} || " $HYPRISM_SHOT_ONLY " == *" $1 "* ]]; }
snap() {
    local png
    want "$1" || return 0
    png=$($n shot "$1")
    magick "$png" "${@:3}" -quality 86 "$out/$2/$1.webp"
    rm "$png"
    echo "wrote $2/$1.webp"
}
top=(-gravity North -crop "1050x700+0+0" +repage)
right=(-gravity NorthEast -crop "1050x700+0+0" +repage)
# a panel opens at its bar item: where that is in the layout in use
at() { # at ITEM -> top (in the island) or right
    $n ipc config get bar layout | jq -r --arg i "$1" 'if (.center // []) | index($i) then "top" else "right" end'
}
left=(-gravity NorthWest -crop "1050x700+0+150" +repage)
middle=(-gravity Center -crop "1200x800+0+0" +repage)
small=(-gravity Center -crop "900x680+0-60" +repage) # Spotlight sits a little above the middle

pictures() {
    local where
    for mode in light dark; do
        want "lumen-$mode" || [[ $mode == dark ]] || continue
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
        want "$1" || return 0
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
    ! want system || sleep 12 # the pictures before this one keep the processor busy
    local -n crop=top
    [[ $($n ipc config get bar layout) == *'"sysinfo"'* ]] && local -n crop=right # without the item it opens in the middle
    panel system "system toggle" "system toggle" "${crop[@]}"
    panel calendar "calendar toggle" "calendar toggle" "${top[@]}"
    where=$(at weather)
    local -n crop=$where
    panel weather "weather toggle" "weather toggle" "${crop[@]}"
    panel widgets "widgets toggle" "widgets toggle" -gravity NorthEast -crop "1050x1000+0+0" +repage
    $n hypr dispatch 'hl.dsp.exec_cmd("wl-paste --watch clipstore store")' >/dev/null
    sleep 1
    for text in "https://hypr.land" "#34d399" "Meeting moved to 15:00"; do
        WAYLAND_DISPLAY=$SOCK wl-copy "$text"
        sleep 1
    done
    panel clipboard "clipboard toggle" "clipboard toggle" "${left[@]}"
    panel capture "capture toggle" "capture toggle" "${left[@]}"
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
    panel settings-widgets "settings open widgets" "settings close" "${middle[@]}"
    panel lock-screen "settings open lockscreen" "settings close" "${middle[@]}"

    # the bar with the system-info item, its right end only
    local items layout
    items=$($n ipc config get bar items) layout=$($n ipc config get bar layout)
    $n ipc config set bar items '{"sysinfo":{"metrics":["cpu","cpu_temp","ram","net"]}}' >/dev/null
    $n ipc config set bar layout '{"start":["launcher","workspaces"],"center":["clock"],"end":["sysinfo","weather","status"]}' >/dev/null
    sleep 3
    snap bar-sysinfo features -gravity NorthEast -crop "900x60+0+0" +repage
    $n ipc config set bar layout " ${layout:-{\}}" >/dev/null
    $n ipc config set bar items " ${items:-{\}}" >/dev/null

    in_use
    snap desktop features
    panel mission-control "overview toggle" "overview toggle"
}

# a desktop in use: Files and a terminal on this repo
in_use() {
    $n hypr dispatch "hl.dsp.exec_cmd(\"nautilus --new-window $T/hyprism\")" >/dev/null
    sleep 3
    cat >"$T/log.sh" <<LOG
git -C '$T/hyprism' --no-pager log --no-merges --color=always -38 --format='%C(yellow)%h%C(reset) %<(74,trunc)%s'
exec sleep 600
LOG
    $n hypr dispatch "hl.dsp.exec_cmd(\"ghostty -e sh $T/log.sh\")" >/dev/null
    sleep 5
}

# the tour: what is on screen for how long, about half a minute
demo() {
    local raw=$T/demo.mp4 pid custom
    custom=$($n ipc config get appearance custom)
    write() { HOME=$T WAYLAND_DISPLAY=$SOCK wtype -d 90 "$1"; }
    show() { # show SECONDS ipc words...
        $n ipc "${@:2}" >/dev/null
        sleep "$1"
    }
    $n ipc config set appearance mode dark >/dev/null
    in_use
    WAYLAND_DISPLAY=$SOCK wf-recorder -y -r 30 -c libx264 -p crf=18 -f "$raw" >/dev/null 2>&1 &
    pid=$!
    sleep 1.5
    show 0.8 launcher toggle
    write "5 km in mi"
    sleep 1.8
    $n key Escape Escape
    sleep 0.5
    show 2 controlcenter toggle
    show 0.5 controlcenter toggle
    show 2.2 calendar toggle
    show 0.5 calendar toggle
    show 2.2 agents toggle
    show 0.5 agents toggle
    show 2 weather toggle
    show 0.5 weather toggle
    show 2.4 widgets toggle
    show 0.5 widgets toggle
    show 1.6 settings open home
    show 1.6 settings open bar
    show 1.2 settings open appearance
    show 1.6 config set appearance custom '{"lumen":{"accent":"#60a5fa"}}'
    show 1.6 config set appearance custom '{"lumen":{"accent":"#f59e0b"}}'
    show 1.2 config set appearance custom " ${custom:-{\}}"
    show 0.6 settings close
    show 2 overview toggle
    show 1.2 overview toggle
    kill -INT "$pid"
    wait "$pid" || true
    ffmpeg -loglevel error -y -i "$raw" -vf scale=1280:-2 -c:v libx264 -crf 26 -preset slow -pix_fmt yuv420p -movflags +faststart -an "$out/demo.mp4"
    ffmpeg -loglevel error -y -i "$raw" -vf fps=12,scale=960:-2:flags=lanczos -c:v libwebp_anim -q:v 55 -loop 0 -an "$out/demo.webp"
    ls -l "$out"/demo.*
}

[[ $what == demo ]] || pictures
[[ $what == pictures ]] || demo

echo "errors:"
$n errors
