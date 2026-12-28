#!/usr/bin/env bash
# A test desktop in a window: Hyprland and the shell from THIS checkout, in a throwaway home folder, running
# inside your real session. For seeing a change work before it is applied for real.
#
#   tests/nested.sh start          link this checkout into a throwaway home and open the window
#   tests/nested.sh shot NAME      screenshot of the test desktop -> prints the PNG's path
#   tests/nested.sh ipc ARGS...    qs ipc call ARGS... in the test shell (e.g. ipc config set appearance theme atlas)
#   tests/nested.sh hypr ARGS...   hyprctl ARGS... in the test session
#   tests/nested.sh key NAMES...   press keys in the test desktop (xkb names: Tab, Next, Return…); in Settings,
#                                  Next / Prior (Page Down / Up) scroll the page
#   tests/nested.sh scroll WHERE   scroll the open Settings page: top, bottom, +600 / -600 (pixels), or a group's
#                                  title (scroll Advanced), so rows below the fold can be shot
#   tests/nested.sh screens2       add a second screen like the laptop panel (1600x1000 logical at scale 1.2)
#   tests/nested.sh errors         the test shell's warnings and errors (nothing printed = clean)
#   tests/nested.sh stop           close the window and delete the throwaway home
#
# Under Hyprland the window sits on a virtual screen of its own (1920x1200, or HYPRISM_TEST_SIZE=WxH), so it
# never covers your work. HYPRISM_TEST_NAME=x runs a second, separate session (pass it to every command).
# Kept away from the real session: its own D-Bus session, GTK settings kept in memory, and stand-ins on the
# PATH for every command that would act on the real machine (pkill, systemctl, brightness, power, DDC…),
# which only write what they were asked to do into <home>/shims.log (nmcli, asusctl, pactl and timedatectl still answer questions).
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
run=${XDG_RUNTIME_DIR:?needs a graphical session}
name=${HYPRISM_TEST_NAME:-main} # several sessions can run side by side under different names
[[ $name =~ ^[a-z0-9]+$ ]] || {
    echo "HYPRISM_TEST_NAME: lower-case letters and digits only" >&2
    exit 2
}
state=$run/hyprism-nested-$name
usage() {
    awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "$0"
    exit "${1:-0}"
}
need_running() {
    [[ -f $state/env ]] || {
        echo "no test session: tests/nested.sh start" >&2
        exit 1
    }
    # shellcheck disable=SC1091
    . "$state/env"
}
inside() { env HOME="$T" XDG_CONFIG_HOME="$T/.config" XDG_STATE_HOME="$T/.local/state" XDG_DATA_HOME="$T/.local/share" \
    XDG_CACHE_HOME="$T/.cache" WAYLAND_DISPLAY="$SOCK" HYPRLAND_INSTANCE_SIGNATURE="$SIG" PATH="$T/shims:$T/.local/bin:$PATH" "$@"; }

# Under Hyprland the test window goes onto a virtual screen of its own, far from your real ones: it gets a
# full-size desktop (so Settings fits), keeps drawing (a window on a hidden workspace would not), and never
# covers your work or takes your pointer.
SCREEN=hyprism-test-$name
park() {
    [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] || return 0
    local win=""
    local others # test screens already there: each new one goes further right, so they never overlap
    others=$(hyprctl monitors -j | jq '[.[] | select(.name | startswith("hyprism-test"))] | length')
    hyprctl output create headless "$SCREEN" >/dev/null || return 0
    echo "hl.monitor({ output = \"$SCREEN\", mode = \"${HYPRISM_TEST_SIZE:-1920x1200}@60\", position = \"$((20000 + others * 6000))x20000\", scale = 1 })" >"$state/outer.lua"
    hyprctl eval "$(<"$state/outer.lua")" >/dev/null || true
    for _ in $(seq 20); do
        # the nested compositor's window that isn't parked on a test screen yet (another session's already is)
        win=$(jq -rn --argjson m "$(hyprctl monitors -j)" --argjson c "$(hyprctl clients -j)" \
            '($m | map(select(.name | startswith("hyprism-test")) | .id)) as $parked | $c[] | select(.class == "aquamarine" and (.monitor as $i | $parked | index($i) | not)) | .address' | tail -1)
        [[ -n $win ]] && break
        sleep 0.25
    done
    [[ -n $win ]] || return 0
    hyprctl dispatch "hl.dsp.window.move({ monitor = \"$SCREEN\", follow = false, window = \"address:$win\" })" >/dev/null || true
    hyprctl dispatch "hl.dsp.window.fullscreen({ action = \"set\", mode = \"fullscreen\", window = \"address:$win\" })" >/dev/null || true
    echo "$win" >"$state/win"
}
# A reload of the real Hyprland (its shell saves a settings file) drops the virtual screen's rule, and workspaces trade
# screens: the test window shrinks, or stops drawing on a hidden workspace. Put both back before a picture.
repark() {
    [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} && -s $state/win ]] || return 0
    local win
    win=$(<"$state/win")
    parked() { jq -en --arg w "$win" --arg s "$SCREEN" --arg size "${HYPRISM_TEST_SIZE:-1920x1200}" --argjson m "$(hyprctl monitors -j)" --argjson c "$(hyprctl clients -j)" \
        '($m[] | select(.name == $s)) as $o | "\($o.width)x\($o.height)" == $size and $o.scale == 1
         and any($c[]; .address == $w and .monitor == $o.id and .fullscreen == 2 and .workspace.id == $o.activeWorkspace.id)' >/dev/null; }
    parked && return 0
    hyprctl eval "$(<"$state/outer.lua") hl.dispatch(hl.dsp.force_renderer_reload())" >/dev/null || true # the rule alone waits for the next change
    sleep 0.5
    hyprctl dispatch "hl.dsp.window.move({ monitor = \"$SCREEN\", follow = false, window = \"address:$win\" })" >/dev/null || true
    hyprctl dispatch "hl.dsp.window.fullscreen({ action = \"set\", mode = \"fullscreen\", window = \"address:$win\" })" >/dev/null || true
    sleep 1
    parked || echo "warning: the test window isn't on its own screen" >&2
}

# The test screens' scales (1 for the window, 1.2 for screens2's panel) must survive a Hyprland reload and
# apply_displays(): both re-apply modules/monitors.lua, whose rule for unsaved screens says scale = "auto", which
# picks 2 for the window (the shell's first start writes settings files and reloads, so this happened often).
# So the pins live in a hardware file of the throwaway home, which Hyprland runs last on every load, and it
# wraps apply_displays(). A layout saved in Settings (DISPLAYS has the screen) still wins.
pin() { # pin OUTPUT MODE POSITION SCALE: add a screen to the pinned list and apply it now
    local f=$T/.config/hypr/hardware/hyprism-test.lua
    mkdir -p "$(dirname "$f")" # no module with a Lua file = no folder yet
    echo "$1 $2 $3 $4" >>"$state/screens"
    {
        echo "-- written by tests/nested.sh: the test screens keep their scale through reloads"
        echo "local screens = {"
        while read -r o m p s; do echo "    { output = \"$o\", mode = \"$m\", position = \"$p\", scale = $s },"; done <"$state/screens"
        echo "}"
        cat <<'LUA'
local function saved(name)
    if DISPLAYS[name] then return true end
    for _, m in ipairs(hl.get_monitors()) do
        if m.name == name and m.description ~= "" and DISPLAYS[m.description] then return true end
    end
end
local function pin() for _, s in ipairs(screens) do if not saved(s.output) then hl.monitor(s) end end end
TEST_APPLY_DISPLAYS = TEST_APPLY_DISPLAYS or apply_displays -- once, though this file may be run again
function apply_displays() TEST_APPLY_DISPLAYS(); pin() end
pin()
LUA
    } >"$f"
    grep -qx hyprism-test "$T/.config/hypr/hardware/index" 2>/dev/null || echo hyprism-test >>"$T/.config/hypr/hardware/index"
    inside hyprctl eval "dofile(\"$f\")" >/dev/null
}
# every pinned screen at its scale (a layout saved in Settings excepted), or say which is not
pins_hold() {
    local now
    now=$(inside hyprctl monitors -j)
    while read -r o _ _ s; do
        jq -e --arg o "$o" --argjson s "$s" '.[] | select(.name == $o) | .scale == $s' <<<"$now" >/dev/null || {
            echo "$o is at scale $(jq -r --arg o "$o" '.[] | select(.name == $o) | .scale' <<<"$now"), pinned $s" >&2
            return 1
        }
    done <"$state/screens"
}

case ${1:-} in
    start)
        [[ -n ${WAYLAND_DISPLAY:-} ]] || {
            echo "start this from inside a Wayland session" >&2
            exit 1
        }
        [[ ! -f $state/env ]] || {
            echo "a test session is already running: tests/nested.sh stop" >&2
            exit 1
        }
        mkdir -p "$state"
        T=$(mktemp -d "$run/hyprism-home.XXXXXX")
        mkdir -p "$T/shims" "$T/.config" "$T/.local/state" "$T/.local/share" "$T/.cache"
        for c in pkill killall systemctl loginctl hypridle hyprlock gsettings brightnessctl ddcutil asusctl powerprofilesctl \
            nmcli bluetoothctl wpctl playerctl udiskie monswitch powermode notify-send xdg-open gtk-launch hyprshutdown sudo pkexec pactl timedatectl; do
            printf '#!/bin/sh\necho "%s $*" >>"%s/shims.log"\n' "$c" "$T" >"$T/shims/$c"
            chmod +x "$T/shims/$c"
        done
        # these may answer questions, so pages show real data; anything that changes something stays a note
        for c in nmcli asusctl pactl timedatectl; do
            real=$(command -v "$c") || continue
            printf 'case "$*" in *show-password*) ;; *show* | *"profile get"* | *list*) exec %s "$@" ;; esac\n' "$real" >>"$T/shims/$c"
        done
        env HOME="$T" XDG_CONFIG_HOME="$T/.config" XDG_STATE_HOME="$T/.local/state" "$repo/install.sh" --yes --only links >"$T/install.log" 2>&1 || {
            echo "linking failed: $T/install.log" >&2
            exit 1
        }
        # the private bus must not start a document portal: it would unmount $run/doc and kill the real one. Nor the desktop
        # portal: without the other it ends at once, and Qt asked for it again some 60 times a second (a busy "idle" shell)
        mkdir -p "$T/dbus-services"
        for c in Documents Desktop; do
            printf '[D-BUS Service]\nName=org.freedesktop.portal.%s\nExec=/bin/false\n' "$c" >"$T/dbus-services/org.freedesktop.portal.$c.service"
        done
        printf '<busconfig>\n  <servicedir>%s/dbus-services</servicedir>\n  <include>/usr/share/dbus-1/session.conf</include>\n</busconfig>\n' "$T" >"$T/dbus.conf"
        # compositor sockets (wayland-N) and Hyprland instance folders that exist now; the new ones are ours
        seen() { find "$run" -maxdepth 2 \( -name 'wayland-[0-9]*' ! -name '*.lock' -o -path "$run/hypr/*" \) -prune -printf '%p\n' 2>/dev/null | sort; }
        before=$(seen)
        env HOME="$T" XDG_CONFIG_HOME="$T/.config" XDG_STATE_HOME="$T/.local/state" XDG_DATA_HOME="$T/.local/share" XDG_CACHE_HOME="$T/.cache" \
            PATH="$T/shims:$T/.local/bin:$PATH" HYPRISM_TEST=1 GSETTINGS_BACKEND=memory HYPRISM_LIB="$T/.local/lib/hyprism" \
            setsid dbus-run-session --config-file="$T/dbus.conf" -- Hyprland -c "$T/.config/hypr/hyprland.lua" >"$T/hyprland.log" 2>&1 &
        echo $! >"$state/pid"
        SIG="" SOCK=""
        for _ in $(seq 40); do
            sleep 0.5
            new=$(comm -13 <(echo "$before") <(seen) || true)
            SIG=$(grep "^$run/hypr/" <<<"$new" | head -1 | xargs -r basename || true)
            SOCK=$(grep -E '/wayland-[0-9]+$' <<<"$new" | head -1 | xargs -r basename || true)
            [[ -n $SIG && -n $SOCK ]] && break
        done
        [[ -n $SIG && -n $SOCK ]] || {
            echo "the test session did not start: $T/hyprland.log" >&2
            exit 1
        }
        printf 'T=%q\nSIG=%q\nSOCK=%q\n' "$T" "$SIG" "$SOCK" >"$state/env"
        park
        sleep 4 # the shell needs a moment to draw
        # Hyprland's automatic scale picks 2 for the test window on some setups: pin 1 so pictures are comparable
        pin "$(inside hyprctl monitors -j | jq -r '.[0].name')" preferred 0x0 1
        # the check: the pin must outlast a reload (what used to flip the window to scale 2)
        inside hyprctl reload >/dev/null
        sleep 1
        pins_hold || echo "warning: the test screen lost its scale on reload (tests/nested.sh pin)" >&2
        # a fresh home opens the first-run Welcome, which holds the keyboard (keys never reached Settings):
        # closed here; `ipc welcome open` brings it back for a picture of it
        inside qs ipc call welcome close >/dev/null 2>&1 || true
        echo "test session up: home $T, display $SOCK"
        ;;
    shot)
        need_running
        out=$T/${2:-shot}.png
        repark
        pins_hold || { # never a zoomed picture: put the scale back first
            inside hyprctl eval "dofile(\"$T/.config/hypr/hardware/hyprism-test.lua\")" >/dev/null
            sleep 1
        }
        inside grim "$out"
        echo "$out"
        ;;
    ipc)
        need_running
        shift
        inside qs ipc call "$@"
        ;;
    hypr)
        need_running
        shift
        inside hyprctl "$@"
        ;;
    key)
        need_running
        shift
        for k in "$@"; do inside wtype -k "$k"; done # key names as in xkb: Tab, Next (Page Down), Return, Escape…
        ;;
    scroll)
        need_running
        inside qs ipc call settings scroll "${2:?scroll top|bottom|+N|-N|GROUP TITLE}"
        sleep 0.3 # a frame or two, so a shot right after shows it
        ;;
    screens2)
        need_running
        # the window's own screen stays at 1.0 (an external monitor); a second, invisible screen plays the laptop
        # panel: 1920x1200 at 1.2 = 1600x1000 logical. `shot` captures both side by side.
        w=$(inside hyprctl monitors -j | jq -r '.[0].width')
        inside hyprctl output create headless TEST-2 >/dev/null
        pin TEST-2 1920x1200@60 "${w}x0" 1.2
        sleep 2
        inside hyprctl monitors -j | jq -r '.[] | "\(.name) \(.width)x\(.height) scale \(.scale) at \(.x),\(.y)"'
        ;;
    errors)
        need_running
        inside qs log 2>/dev/null | grep -E ' (WARN|ERROR|CRITICAL|FATAL)' | grep -v 'org.freedesktop.Notifications\|StatusNotifierWatcher' | sed 's/\x1b\[[0-9;]*m//g' | sort | uniq -c | sort -rn | head -40 || true
        ;;
    stop)
        need_running
        inside hyprctl dispatch 'hl.dsp.exit()' >/dev/null 2>&1 || kill "$(cat "$state/pid")" 2>/dev/null || true
        sleep 1
        pkill -f "Hyprland -c $T/" 2>/dev/null || true
        hyprctl output remove "$SCREEN" >/dev/null 2>&1 || true # not running under Hyprland = no virtual screen
        # daemons the test bus started on demand (kdeconnectd...) outlive dbus-run-session: end all with the test HOME
        for p in $(pgrep -u "$UID"); do
            grep -qz "^HOME=$T\$" "/proc/$p/environ" 2>/dev/null && kill "$p" 2>/dev/null || true
        done
        [[ $T == "$run"/hyprism-home.* ]] && rm -rf "$T"
        rm -rf "$state"
        echo "test session closed"
        ;;
    -h | --help) usage ;;
    *) usage 2 >&2 ;;
esac
