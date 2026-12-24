#!/usr/bin/env bash
# What the clipboard history takes an entry for (ClipKind.js). Needs node; skips without it.
set -euo pipefail
f=$(dirname "$0")/../config/quickshell/.config/quickshell/ClipKind.js
command -v node >/dev/null || {
    echo "skipped: clip kind (no node)"
    exit 0
}
node -e '
const src = require("fs").readFileSync(process.argv[1], "utf8").replace(".pragma library", "")
const K = new Function(src + "; return { of, colour, link, daysAgo }")()
const eq = (got, want, what) => { if (JSON.stringify(got) !== JSON.stringify(want)) { console.error("xx " + what + ": " + JSON.stringify(got) + " != " + JSON.stringify(want)); process.exitCode = 1 } }
for (const [text, want] of [["#fff", "colour"], [" #10b981\n", "colour"], ["rgb(244, 114, 82)", "colour"], ["rgba(0,0,0,.5)", "colour"], ["rgb(300, 0, 0)", "text"],
                            ["#12345", "text"], ["#include", "text"], ["https://a.example/x?y=1", "link"], ["see https://a.example", "text"], ["ana@example.com", "text"], ["", "text"]])
    eq(K.of("text", text), want, JSON.stringify(text))
eq(K.of("image", ""), "image", "an image stays one")
eq(K.colour("#f000"), [1, 0, 0, 0], "short hex with alpha")
eq(K.link("https://www.example.com/"), { host: "example.com", rest: "" }, "a bare site")
eq(K.link("https://ana:secret@example.com/a"), { host: "example.com", rest: "/a" }, "a password in an address is not shown")
const at = (d, h) => new Date(2026, 11, d, h).getTime()
eq([K.daysAgo(at(24, 0), at(24, 23)), K.daysAgo(at(23, 23), at(24, 1)), K.daysAgo(at(17, 12), at(24, 1))], [0, 1, 7], "days go by the calendar, not by 24 hours")
if (!process.exitCode) console.log("ok: clip kind")
' "$f"
