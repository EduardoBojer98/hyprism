#!/usr/bin/env bash
# The sums behind the widgets (WidgetSums.js): dates, a habit's days in a row, the size nearest to a dragged corner.
# Needs node; skips without it.
set -euo pipefail
cd "$(dirname "$0")/.."
f=config/quickshell/.config/quickshell/WidgetSums.js
command -v node >/dev/null || {
    echo "skipped: widget sums (no node)"
    exit 0
}
# shellcheck disable=SC2016  # JavaScript, not shell
node -e '
const s = new Function(require("fs").readFileSync(process.argv[1], "utf8").replace(/^\.pragma.*$/m, "") + "; return { nearest, day, key, streak, heat, area }")()
const eq = (got, want, what) => { if (JSON.stringify(got) !== JSON.stringify(want)) { console.log("xx " + what + ": " + JSON.stringify(got) + " != " + JSON.stringify(want)); process.exitCode = 1 } }
eq(s.nearest(["1x1", "2x2", "4x2", "4x4"], 4, 3), "4x2", "a corner between two sizes: the first of them")
eq(s.nearest(["1x1", "2x2", "4x2", "4x4"], 9, 9), "4x4", "past the largest")
const c = ["2x2", "1x1", "4x2", "4x4"]
eq([s.nearest(c, 2, 2, 2), s.nearest(c, 2.2, 2, 2), s.nearest(c, 2, 3.6, 2), s.nearest(c, 1.2, 1.1, 2)], ["2x2", "4x2", "4x4", "1x1"], "in the right half: wider by a pull past the end, or down")
eq(["4x4", "1x1", "4x1", "2x2"].sort((a, b) => s.area(a) - s.area(b)), ["1x1", "2x2", "4x1", "4x4"], "smaller first")
eq([s.day("2026-02-31"), s.day("31.12.2026"), s.day(undefined)], [null, null, null], "no such day")
eq(s.key(s.day("2028-02-29")), "2028-02-29", "a leap day")
const today = s.day("2026-03-01")
eq(s.streak([], today), 0, "never")
eq(s.streak(["2026-02-27", "2026-02-28", "2026-03-01"], today), 3, "over the end of a month")
eq(s.streak(["2026-02-27", "2026-02-28"], today), 2, "today is not over yet")
eq(s.streak(["2026-02-26", "2026-02-27"], today), 0, "a missed day ends it")
eq([s.heat(0, 9), s.heat(1, 100), s.heat(100, 100), s.heat(1, 0)], [0, 1, 4, 4], "heat")
if (!process.exitCode) console.log("ok: widget sums")
' "$f"
