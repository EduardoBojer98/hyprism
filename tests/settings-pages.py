#!/usr/bin/env python3
"""The Settings app's map holds together: every page in the sidebar has its file, name and search words, every page
file is in the sidebar once, and every door to a page (SettingsApp.show("x"), PanelFoot, landOn) opens one that exists."""
import collections
import pathlib
import re
import sys

QS = pathlib.Path(__file__).resolve().parent.parent / "config/quickshell/.config/quickshell"
app = (QS / "SettingsApp.qml").read_text()
listed = re.findall(r'\{ id: "(\w+)", +name: "[^"]+", +glyph: "[^"]+", +keys: "[^"]+" \}', app)
groups = re.findall(r'\{ id: "(\w+)", +name: "[^"]+", +glyph: "[^"]+", pages: \[([^\]]*)\]', app)
grouped = [p for _, pages in groups for p in re.findall(r'"(\w+)"', pages)]
moved = dict(re.findall(r'(\w+): \["(\w+)", "[^"]*"\]', re.search(r"property var moved: \((\{.*?\})\)", app).group(1)))
files = {p.name[12:-4] for p in QS.glob("SettingsPage*.qml")}
bad = [f"{p}: listed {n} times" for p, n in collections.Counter(listed).items() if n > 1]
bad += [f"{p}: in the sidebar {n} times" for p, n in collections.Counter(grouped).items() if n > 1]
bad += [f"{p}: in the sidebar but not in allSections" for p in set(grouped) - set(listed)]
bad += [f"{p}: in allSections but in no group" for p in set(listed) - set(grouped)]
bad += [f"{p}: no SettingsPage{p[0].upper()}{p[1:]}.qml" for p in listed if p[0].upper() + p[1:] not in files]
# a page may be split over files that start with its name (DisplaysPresets)
bad += [f"SettingsPage{f}.qml: not a page in the sidebar" for f in files if not any(f.lower().startswith(p) for p in listed)]
ids = set(listed) | {g for g, _ in groups} | set(moved)
bad += [f"{a} moved to {b}, which isn't a page" for a, b in moved.items() if b not in listed]
titles = set(re.findall(r'title: "([^"]+)"', "\n".join(p.read_text() for p in QS.glob("SettingsPage*.qml"))))
for f in QS.rglob("*.qml"):
    text = f.read_text()
    for m in re.findall(r'SettingsApp\.show\("(\w+)"\)|PanelFoot \{[^}\n]*page: "(\w+)"|ControlCenterSettingsLink \{[^}\n]*page: "(\w+)"', text):
        page = next(x for x in m if x)
        if page not in ids:
            bad.append(f"{f.name}: opens \"{page}\", which isn't a page")
    bad += [f"{f.name}: lands on \"{t}\", which no page has" for t in re.findall(r'landOn\("([^"]+)"\)', text) if t not in titles]
for b in bad:
    print("xx", b)
print(f"{len(listed)} pages in {len(groups)} groups, {len(bad)} problems")
sys.exit(1 if bad else 0)
