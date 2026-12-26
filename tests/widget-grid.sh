#!/usr/bin/env bash
# Where the widget panel puts its tiles (WidgetGrid.js): first gap that fits, a saved list cleaned up, a move by drag.
# Needs node; skips without it.
set -euo pipefail
f=$(dirname "$0")/../config/quickshell/.config/quickshell/WidgetGrid.js
command -v node >/dev/null || {
    echo "skipped: widget grid (no node)"
    exit 0
}
node -e '
const src = require("fs").readFileSync(process.argv[1], "utf8").replace(/^\.pragma.*$/m, "")
const { clean, pack, move } = new Function(src + "; return { clean, pack, move }")()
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
if (!process.exitCode) console.log("ok: widget grid")
' "$f"
