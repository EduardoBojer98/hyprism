#!/usr/bin/env python3
"""Every setting takes every value its rule in Config.qml allows, and keeps it while others change at the same time.

Needs a running test desktop: tests/nested.sh start, then tests/settings-values.py. Ranges are tried at both ends and
the middle; lists and free text are left out. Prints what didn't stick; exits 1 on any.
"""
import concurrent.futures
import json
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
QS = ROOT / "config/quickshell/.config/quickshell"
# kept by the shell itself; caffeine.on would start the real thing
SKIP = {"imported", "on", "endsAt"}


def schema():
    text = (QS / "Config.qml").read_text()
    text = text[text.index("readonly property var schema: ({"):]
    text = re.sub(r"//.*", "", text[text.index("({") + 1:text.index("\n    })")] + "}")
    text = text.replace("Themes.ids", '["lumen"]')
    return json.loads(re.sub(r'(\w+):(?=\s*["\[{])', r'"\1":', text))


def ipc(*args):
    return subprocess.run([ROOT / "tests/nested.sh", "ipc", "config", *args], capture_output=True, text=True).stdout.strip()


def values(rule, whole):
    if rule == "bool":
        return [True, False]
    if isinstance(rule, list):
        return rule if isinstance(rule[0], str) else [*rule, sum(rule) // 2 if whole else sum(rule) / 2]
    return []


def same(got, want):
    try:
        got = json.loads(got)
    except ValueError:
        return False
    return got == want if isinstance(want, (str, bool)) else abs(got - want) < 1e-6


def check(section, rules, ints):
    count, wrong = 0, []
    for key, rule in rules.items():
        if key in SKIP or not values(rule, True):
            continue
        before = ipc("get", section, key)
        for v in values(rule, key in ints):
            count += 1
            said, got = ipc("set", section, key, json.dumps(v)), ipc("get", section, key)
            if said != "ok" or not same(got, v):
                wrong.append(f"{section}.{key} = {v!r}: said {said!r}, holds {got}")
        ipc("set", section, key, before)
    return count, wrong


def main():
    ints = set(re.findall(r"property int (\w+):", (QS / "ConfigData.qml").read_text()))
    with concurrent.futures.ThreadPoolExecutor(6) as pool:   # side by side, so a write that undoes another change shows
        results = list(pool.map(lambda s: check(*s, ints), schema().items()))
    wrong = [w for _, ws in results for w in ws]
    print(*(f"xx {w}" for w in wrong), sep="\n", end="\n" if wrong else "")
    print(f"{sum(n for n, _ in results)} values, {len(wrong)} wrong")
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main())
