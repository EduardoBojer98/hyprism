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
// a list of six, 0 to 5, and four quick actions 6 7 / 8 9
const all = (i, dx, dy) => step(i, dx, dy, 6, 4, 2)
eq(all(0, 0, 1), 1, "down the list")
eq(all(0, 0, -1), 0, "up at the top stays")
eq(all(3, 1, 0), 3, "right in the list stays")
eq(all(5, 0, 1), 6, "down from the last row: the first quick action")
eq(all(6, 1, 0), 7, "right along the quick actions")
eq(all(7, 1, 0), 7, "right at the edge stays")
eq(all(7, 0, 1), 9, "down a row of quick actions")
eq(all(9, 0, 1), 9, "down at the foot stays")
eq(all(9, 0, -1), 7, "up a row of quick actions")
eq(all(7, 0, -1), 5, "up from the quick actions: the last row of the list")
eq(step(5, 0, 1, 0, 8, 3), 7, "down onto a short last row")
eq(step(2, 0, 1, 3, 0, 1), 2, "no quick actions: down at the last row stays")
// every key from every place stays inside the list, and every place can be reached from the first one
for (const [l, q, c] of [[6, 4, 2], [8, 4, 4], [4, 5, 3], [0, 6, 3], [3, 0, 1], [1, 1, 1]]) {
    const n = l + q, seen = new Set([0]), todo = [0]
    while (todo.length) {
        const i = todo.pop()
        for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
            const to = step(i, dx, dy, l, q, c)
            if (!(Number.isInteger(to) && to >= 0 && to < n)) eq(to, "0.." + (n - 1), "out of the list from " + i + " in " + [l, q, c])
            else if (!seen.has(to)) { seen.add(to); todo.push(to) }
        }
    }
    eq(seen.size, n, "places reached in " + [l, q, c])
}
if (!process.exitCode) console.log("ok: launcher home")
' "$f"
