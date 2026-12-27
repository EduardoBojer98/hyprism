#!/usr/bin/env bash
# Where a panel puts its tiles (WidgetGrid.js): first gap that fits, a saved list cleaned up, a move by drag; and how the
# Control Center's old sections and tiles become blocks (ControlCenterConvert.js).
# Needs node; skips without it.
set -euo pipefail
f=$(dirname "$0")/../config/quickshell/.config/quickshell/WidgetGrid.js
command -v node >/dev/null || {
    echo "skipped: widget grid (no node)"
    exit 0
}
node -e '
const src = require("fs").readFileSync(process.argv[1], "utf8").replace(/^\.pragma.*$/m, "")
const { clean, pack, move, place } = new Function(src + "; return { clean, pack, move, place }")()
const eq = (got, want, what) => { if (JSON.stringify(got) !== JSON.stringify(want)) { console.error("xx " + what + ": " + JSON.stringify(got) + " != " + JSON.stringify(want)); process.exitCode = 1 } }
const at = list => { const g = pack(list); return [Object.keys(g.cells).map(k => k + g.cells[k].x + g.cells[k].y).join(" "), g.rows] }
eq(at([]), ["", 0], "nothing on it")
eq(at(["a:s", "b:s", "c:m", "d:l"]), ["a00 b10 c01 d02", 4], "in list order")
eq(at(["a:s", "b:m", "c:s"]), ["a00 b01 c10", 2], "a later small one fills the gap")
eq(at(["a:l", "b:s"]), ["a00 b02", 3], "nothing overlaps a large one")
eq(clean(["a:s", "gone:m", "a:m", "b:l", "b", 7], { a: ["s", "m"], b: ["m", "s"] }), ["a:s", "b:m"], "unknown, repeated and wrong sizes")
eq(clean(null, {}), [], "no list")
eq(move(["a:s", "b:s", "c:s"], "a", "c"), ["b:s", "c:s", "a:s"], "down")
eq(move(["a:s", "b:s", "c:s"], "c", "a"), ["c:s", "a:s", "b:s"], "up")
eq(move(["a:s"], "a", "x"), ["a:s"], "no such place")
const four = ["a:2x2", "b:2x2", "c:4x2", "d:1x1"]
eq(place(four, "a", 0.3, 0.2, 4), four, "dropped where it was: nothing changes")
eq(place(four, "a", 1.8, 0.1, 4), ["b:2x2", "a:2x2", "c:4x2", "d:1x1"], "to the right half")
eq(place(four, "a", 1, 9, 4), ["b:2x2", "c:4x2", "d:1x1", "a:2x2"], "on free cells: the end")
eq(place(["a:2x2", "b:4x2", "c:4x1"], "b", 0, 0, 4), ["b:4x2", "a:2x2", "c:4x1"], "grown wider than its place: it keeps its row")
eq(place(four, "x", 0, 0, 4), four, "not on the panel")
// the Control Center: more columns, sizes as WxH, ids with a colon
const cc = pack(["wifi:2x1", "sound:1x2", "screen:1x2", "action:shot:1x1", "bt:2x1"], 4)
eq([cc.cells.sound, cc.cells["action:shot"], cc.cells.bt, cc.rows], [{ x: 2, y: 0, w: 1, h: 2 }, { x: 0, y: 1, w: 1, h: 1 }, { x: 0, y: 2, w: 2, h: 1 }, 3], "four columns")
eq(pack(["a:4x1"], 2).cells.a.w, 2, "never wider than the panel")
eq(clean(["app:org.x:9x9"], { "app:org.x": ["1x1"] }), ["app:org.x:1x1"], "an id with a colon")

const convert = new Function(require("fs").readFileSync(process.argv[2], "utf8").replace(/^\.pragma.*$/m, "") + "; return blocks")()
eq(convert({ width: 330 }), null, "nothing old")
const std = convert({ sections: [], tiles: [], toggles: [], sliders: [], folded: ["sound", "screen", "power"], hidden: ["colorpicker", "mission", "airplane", "clipboard", "ocr", "emoji"], shortcuts: [{ kind: "action", id: "shot" }, { kind: "action", id: "picker" }] })
eq(std.blocks.slice(0, 7), ["wifi:2x1", "screen:1x2", "sound:1x2", "bt:2x1", "focus:2x1", "caffeine:2x1", "nightlight:1x1"], "the old standard panel")
eq([std.blocks.filter(b => b.startsWith("screenshot:")).length, std.blocks.includes("colorpicker:1x1"), std.blocks.includes("mic:1x2")], [1, true, false], "shortcuts once, the folded microphone off")
const mine = convert({ sections: ["toggles", "connections", "audio", "screen", "media", "power"], tiles: [], toggles: ["focus", "wifi", "bt", "nightlight", "caffeine", "phone"], sliders: [], folded: [],
    hidden: ["connections", "media", "focus", "darkmode"], shortcuts: [{ kind: "app", id: "org.x.Y" }, { kind: "command", id: "", command: "true" }, { kind: "action", id: "lock" }] })
eq(mine.blocks.filter(b => b.endsWith(":2x1")), ["wifi:2x1", "bt:2x1", "caffeine:2x1", "phone:2x1"], "large tiles off: the first with a list")
eq([mine.blocks[0], mine.blocks.includes("mic:1x2"), mine.blocks.some(b => /^(media|focus|darkmode):/.test(b)), mine.blocks.at(-1), mine.blocks.at(-2), mine.commands.length], ["floatall:1x1", true, false, "action:lock:1x1", "app:org.x.Y:1x1", 1], "order, hidden ones and shortcuts")
if (!process.exitCode) console.log("ok: widget grid")
' "$f" "${f%/*}/ControlCenterConvert.js"
