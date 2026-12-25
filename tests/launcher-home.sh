#!/usr/bin/env bash
# The arrow keys on the launcher's suggestions (HomeStep.js). Needs node; skips without it.
set -euo pipefail
f=$(dirname "$0")/../config/quickshell/.config/quickshell/HomeStep.js
command -v node >/dev/null || {
    echo "skipped: launcher home (no node)"
    exit 0
}
node -e '
const src = require("fs").readFileSync(process.argv[1], "utf8").replace(".pragma library", "")
const step = new Function(src + "; return step")()
const eq = (got, want, what) => { if (got !== want) { console.error("xx " + what + ": " + got + " != " + want); process.exitCode = 1 } }
// three apps 0 1 2, Recent 3 4 5, quick actions 6 7 / 8 9
const all = (i, dx, dy) => step(i, dx, dy, 3, 3, 4, 2)
eq(all(0, 0, 1), 3, "down from the left card: Recent")
eq(all(1, 0, 1), 6, "down from the middle card: the quick actions")
eq(all(2, 0, 1), 7, "down from the right card: the right quick action")
eq(all(3, 1, 0), 6, "right from Recent: the quick action beside it")
eq(all(5, 1, 0), 8, "right from the last recent row: the last row of quick actions")
eq(all(8, -1, 0), 4, "left from the second row of quick actions: the second recent item")
eq(all(3, 0, -1), 0, "up from Recent: the first card")
eq(all(7, 0, -1), 2, "up from the right quick action: the right card")
eq(all(9, 0, 1), 9, "down at the foot stays")
eq(all(2, 1, 0), 2, "right at the edge stays")
// no recent items: the quick actions span the panel in four columns
eq(step(0, 0, 1, 3, 0, 4, 4), 3, "without Recent: down from the left card")
eq(step(2, 0, 1, 3, 0, 4, 4), 6, "without Recent: down from the right card")
eq(step(3, -1, 0, 3, 0, 4, 4), 3, "without Recent: left at the edge stays")
eq(step(4, 0, 1, 0, 0, 5, 4), 4, "down onto a short last row")
// every key from every place stays inside the list, and every place can be reached from the first one
for (const [a, r, q, c] of [[3, 3, 4, 2], [3, 1, 5, 2], [3, 0, 4, 4], [0, 3, 0, 2], [2, 0, 0, 1], [1, 2, 3, 2], [0, 0, 6, 4], [3, 3, 1, 1], [6, 3, 4, 1]]) {
    const n = a + r + q, seen = new Set([0]), todo = [0]
    while (todo.length) {
        const i = todo.pop()
        for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
            const to = step(i, dx, dy, a, r, q, c)
            if (!(Number.isInteger(to) && to >= 0 && to < n)) eq(to, "0.." + (n - 1), "out of the list from " + i + " in " + [a, r, q, c])
            else if (!seen.has(to)) { seen.add(to); todo.push(to) }
        }
    }
    eq(seen.size, n, "places reached in " + [a, r, q, c])
}
if (!process.exitCode) console.log("ok: launcher home")
' "$f"
