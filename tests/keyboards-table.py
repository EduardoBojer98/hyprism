#!/usr/bin/env python3
"""Writes config/scripts/.local/lib/hyprism/keyboards.tsv: which USB ids are which size and shape of keyboard.

    python3 tests/keyboards-table.py      download the sources and write the file (by hand, now and then; not in CI)

Sources: QMK's list of the keyboards its firmware runs on (keyboards.qmk.fm), the Linux kernel's Apple ids (hid-ids.h)
and Framework's input modules. An id that two different keyboards share is left out: no answer beats a wrong one.
"""
import json
import pathlib
import re
import urllib.request

OUT = pathlib.Path(__file__).resolve().parent.parent / "config/scripts/.local/lib/hyprism/keyboards.tsv"
QMK = "https://keyboards.qmk.fm/v1/keyboards.json"
APPLE = "https://raw.githubusercontent.com/torvalds/linux/master/drivers/hid/hid-ids.h"
FRAMEWORK = {"32ac:0012": ("laptop", "ansi"), "32ac:0018": ("laptop", "iso"), "32ac:0019": ("laptop", "jis")}


def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "keyboards-table"}), timeout=60).read().decode()


def size(name, keys):
    """From QMK's name for the layout, else from the drawing: how wide it is, how many keys it has"""
    bar = 2 if "jis" in name else 5   # one piece with a real space bar: not a split, grid or number-only board
    if re.search(r"ortho|split|alice|numpad", name) or not any(k.get("w", 1) >= bar for k in keys):
        return ""
    for word, is_ in (("fullsize", "full"), ("tkl", "tkl"), ("75", "75"), ("65", "65"), ("60", "60")):
        if re.search(rf"_{word}(_|$)", name):
            return is_
    n, wide = len(keys), max(k["x"] + k.get("w", 1) for k in keys)
    tall = max(k["y"] + k.get("h", 1) for k in keys)
    if any(k.get("r") for k in keys) or n < 58:
        return ""
    if tall >= 5.9:
        return "full" if n >= 95 and wide >= 17.5 else "tkl" if 84 <= n <= 92 and 17.5 <= wide <= 19 else "75" if 78 <= n <= 90 and 15 <= wide < 17.5 else ""
    return "65" if 65 <= n <= 72 and 15.5 <= wide <= 17 else "60" if 58 <= n <= 64 and wide <= 15.5 else ""


def one(values):
    found = set(values) - {""}
    return found.pop() if len(found) == 1 else ""


found = {}
for board, info in json.loads(get(QMK))["keyboards"].items():
    usb = info.get("usb", {})
    if not usb.get("vid") or not usb.get("pid"):
        continue
    layouts = {name.lower(): l["layout"] for name, l in info.get("layouts", {}).items() if l.get("layout")}
    forms = one("" if not (m := re.findall(r"ansi|iso|jis|abnt", f"{name} {board}")) else m[-1] if len(set(m)) == 1 else "both" for name in layouts)
    sizes = one(size(name, keys) for name, keys in layouts.items())
    vid, pid = int(usb["vid"], 16), int(usb["pid"], 16)
    if vid in (0xFEED, 0x05AC, 0x0000):   # placeholders, and Apple's own number borrowed
        continue
    found.setdefault(f"{vid:04x}:{pid:04x}", set()).add((sizes, "" if forms == "both" else forms))
table = {}
for key, kinds in found.items():
    s, f = (one(k[i] for k in kinds) if len({k[i] for k in kinds}) == 1 else "" for i in (0, 1))
    if s:
        table[key] = (s, f)

for name, pid in re.findall(r"#define USB_DEVICE_ID_APPLE_(\w+)\s+0x(\w{4})", get(APPLE)):
    if m := re.fullmatch(r"(FOUNTAIN|GEYSER\w*?|WELLSPRING\w*?|ALU\w*?)_(ANSI|ISO|JIS)", name):
        table["05ac:" + pid] = ("full" if m[1] in ("ALU", "ALU_REVB") else "laptop", m[2].lower())
    elif name.startswith("MAGIC_KEYBOARD"):
        table["05ac:" + pid] = ("full" if "NUMPAD" in name else "laptop", "")
table.update(FRAMEWORK)

OUT.write_text("# USB id, size (laptop, 60, 65, 75, tkl, full), keys (ansi, iso, jis, abnt; - = not known). Written by tests/keyboards-table.py\n"
               + "".join(f"{k}\t{s}\t{f or '-'}\n" for k, (s, f) in sorted(table.items())))
print(f"{len(table)} keyboards")
