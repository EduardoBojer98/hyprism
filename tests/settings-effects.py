#!/usr/bin/env python3
"""Every setting does something: changing it changes the system, not only the settings file.

  1. every option in Config.qml is read by something other than its Settings page (no desktop needed)
  2. an option Hyprland has a value for: Hyprland itself is asked, after the change and after it is put back
  3. every other option of the sections that drive other programs: a generated file or a command to a program follows

2 and 3 need a running test desktop: tests/nested.sh start, then tests/settings-effects.py. Without one: --static.
Name sections to try only those (settings-effects.py input). Plug a laptop in: some effects rest on battery.
Programs that would change this computer are stand-ins there (tests/nested.sh), so 3 proves the command, not its result.
"""
import importlib.util
import json
import os
import pathlib
import re
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("values", ROOT / "tests/settings-values.py")
V = importlib.util.module_from_spec(spec)
spec.loader.exec_module(V)

same = lambda v: v
flag = int
# option -> Hyprland's own name for it, and what it should hold for a value of ours
HYPR = {
    "access.filter": ("decoration:screen_shader", lambda v: "" if v == "none" else f"/shaders/{v}.frag"),
    "input.repeatRate": ("input:repeat_rate", same), "input.repeatDelay": ("input:repeat_delay", same),
    "input.sensitivity": ("input:sensitivity", same), "input.accelProfile": ("input:accel_profile", same),
    "input.leftHanded": ("input:left_handed", flag), "input.numlock": ("input:numlock_by_default", flag),
    "input.mouseNaturalScroll": ("input:natural_scroll", flag), "input.mouseScrollFactor": ("input:scroll_factor", same),
    "input.naturalScroll": ("input:touchpad:natural_scroll", flag), "input.tapToClick": ("input:touchpad:tap-to-click", flag),
    "input.disableWhileTyping": ("input:touchpad:disable_while_typing", flag),
    "input.clickMethod": ("input:touchpad:clickfinger_behavior", lambda v: int(v == "clickfinger")),
    "input.scrollFactor": ("input:touchpad:scroll_factor", same),
    "input.middleEmulation": ("input:touchpad:middle_button_emulation", flag), "input.dragLock": ("input:touchpad:drag_lock", flag),
    "input.swipeInvert": ("gestures:workspace_swipe_invert", flag), "input.swipeCreate": ("gestures:workspace_swipe_create_new", flag),
    "input.swipeForever": ("gestures:workspace_swipe_forever", flag), "touch.swipe": ("gestures:workspace_swipe_touch", flag),
    "windows.layout": ("general:layout", same), "windows.newSplit": ("dwindle:force_split", same),
    "windows.smartSplit": ("dwindle:smart_split", flag), "windows.masterNew": ("master:new_status", same),
    "windows.masterSize": ("master:mfact", same), "windows.masterSide": ("master:orientation", same),
    "windows.focusOnActivate": ("misc:focus_on_activate", flag), "windows.pointerIdle": ("cursor:inactive_timeout", same),
    "windows.hideCursorTyping": ("cursor:hide_on_key_press", flag), "windows.backAndForth": ("binds:workspace_back_and_forth", flag),
    "windows.inactiveOpacity": ("decoration:inactive_opacity", same), "windows.dimInactive": ("decoration:dim_inactive", flag),
    "windows.dimStrength": ("decoration:dim_strength", same), "windows.resizeOnBorder": ("general:resize_on_border", flag),
    "windows.snap": ("general:snap:enabled", flag), "windows.snapDistance": ("general:snap:window_gap", same),
    "displays.vrr": ("misc:vrr", lambda v: ["off", "on", "fullscreen"].index(v)),
}
# sections whose options leave the shell; those in SHELL are drawn or kept by the shell itself
OUTSIDE = ("access", "appearance", "displays", "idle", "input", "terminal", "touch", "windows")
SHELL = {
    "appearance.mode", "appearance.desktopMode", "appearance.appMode", "appearance.wallpaper", "appearance.wallpaperColours",
    "appearance.fontScale", "appearance.monoTray", "displays.barOnMainOnly",
    "touch.autoRotate", "touch.oskInTablet", "touch.oskAutoTablet",   # count when the screen folds (`panel`, Osk.qml)
}
# options that only count together with another one
NEEDS = {
    "terminal.typing": ("terminal", "trail", True),
    "input.shortcut": ("input", "layouts", [{"code": "us", "variant": ""}, {"code": "de", "variant": ""}]),
}


def static():
    """Options nothing reads but their own page."""
    readers = [p for p in ROOT.glob("config/**/*") if p.is_file() and "/quickshell/Config" not in str(p)
               and (not p.name.startswith("SettingsPage")) and p.suffix not in (".md", ".png", ".jpg", ".webp", ".mp4")]
    text = "\n".join(p.read_text(errors="ignore") for p in readers)
    words = set(re.findall(r"\w+", text))
    return [f"{s}.{k}" for s, rules in V.schema().items() for k in rules if k not in words]


def hypr(option):
    out = subprocess.run([ROOT / "tests/nested.sh", "hypr", "getoption", option, "-j"], capture_output=True, text=True).stdout
    try:
        got = json.loads(out)
    except ValueError:
        return None
    return next((got[k] for k in ("int", "float", "str", "bool", "custom") if k in got), None)


def holds(option, want):
    got = hypr(option)
    if isinstance(want, str):
        return isinstance(got, str) and (got.endswith(want) if want else got in ("", "[[EMPTY]]"))
    return got is not None and not isinstance(got, str) and abs(float(got) - want) < 1e-3


def until(test, seconds=4):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        if test():
            return True
        time.sleep(0.08)
    return False


def value(text):
    try:
        return json.loads(text)
    except ValueError:
        return text


def home():
    """The test desktop's own home folder, from what nested.sh wrote down."""
    state = pathlib.Path(os.environ.get("XDG_RUNTIME_DIR", "/nowhere")) / f"hyprism-nested-{os.environ.get('HYPRISM_TEST_NAME', 'main')}/env"
    found = re.search(r"^(?:export )?T=['\"]?([^'\"\n]+)", state.read_text(), re.M) if state.exists() else None
    return pathlib.Path(found[1]) if found else None


def files(at):
    out = {}
    for d in (".config/hypr/settings", ".config/ghostty", ".config/hyprism", ".config/fish", ".config/gtk-3.0", ".config/gtk-4.0"):
        for p in (at / d).rglob("*"):
            try:
                if p.is_file():
                    out[p] = p.read_bytes()
            except OSError:
                pass
    return out


def main():
    wrong = [f"{o}: nothing reads it but its Settings page" for o in static()]
    asked = followed = 0
    if "--static" not in sys.argv:
        at = home()
        if not at:
            print("no test desktop: tests/nested.sh start (or --static)")
            return 2
        log = at / "shims.log"
        ints = set(re.findall(r"property int (\w+):", (V.QS / "ConfigData.qml").read_text()))
        todo = []   # (name, section, key, what it is now, the other values)
        only = sys.argv[1:]
        for section, rules in V.schema().items():
            for key, rule in rules.items():
                if only and section not in only:
                    continue
                name = f"{section}.{key}"
                if key in V.SKIP or name in SHELL or not (name in HYPR or section in OUTSIDE):
                    continue
                before = V.ipc("get", section, key)
                others = [v for v in V.values(rule, key in ints) if not V.same(before, v)]
                if others:   # lists and free text have none: the pages' own tests
                    todo.append((name, section, key, before, others))

        # Hyprland's own values don't touch each other: change them all, ask, put them all back, ask again
        own = [t for t in todo if t[0] in HYPR]
        asked = len(own)
        for step in ("change", "put back"):
            for _, section, key, before, others in own:
                V.ipc("set", section, key, json.dumps(others[0]) if step == "change" else before)
            for name, _, _, before, others in own:
                want = others[0] if step == "change" else value(before)
                option, to = HYPR[name]
                if not until(lambda: holds(option, to(want))):
                    wrong.append(f"{name}, {step} to {want!r}: Hyprland's {option} is {hypr(option)!r}")
        time.sleep(1)

        # the others one at a time, or a file couldn't be told which option it followed
        for name, section, key, before, others in todo:
            if name in HYPR:
                continue
            followed += 1
            need = NEEDS.get(name)
            if need:
                had = V.ipc("get", *need[:2])
                V.ipc("set", *need[:2], " " + json.dumps(need[2]))   # the space: qs ipc takes "[a, b]" apart otherwise
                time.sleep(1)
            old, size = files(at), log.stat().st_size
            for v in others:   # one may be what the theme does already
                V.ipc("set", section, key, json.dumps(v))
                if until(lambda: files(at) != old or log.stat().st_size > size, 1.5):
                    break
            else:
                wrong.append(f"{name}: no file and no program followed any of {others}")
            V.ipc("set", section, key, before)
            until(lambda: files(at) == old, 1.5)   # quiet again, so the next option isn't given this one's change
            if need:
                V.ipc("set", *need[:2], " " + had)
            size = -1
            while size != log.stat().st_size:
                size = log.stat().st_size
                time.sleep(0.2)
    print(*(f"xx {w}" for w in wrong), sep="\n", end="\n" if wrong else "")
    print(f"{asked} options asked back from Hyprland, {followed} followed by a file or a program, {len(wrong)} wrong")
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main())
