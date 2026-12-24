#!/usr/bin/env bash
# The weather panel's sums (WeatherSums.js): the sun's place, the moon's phase, the sentence. Needs node; skips without it.
set -euo pipefail
f=$(dirname "$0")/../config/quickshell/.config/quickshell/WeatherSums.js
command -v node >/dev/null || {
    echo "skipped: weather sky (no node)"
    exit 0
}
node -e '
const src = require("fs").readFileSync(process.argv[1], "utf8").replace(".pragma library", "")
const F = new Function(src + "; return { light, moonPhase, outlook }")()
const eq = (got, want, what) => { if (JSON.stringify(got) !== JSON.stringify(want)) { console.error("xx " + what + ": " + JSON.stringify(got) + " != " + JSON.stringify(want)); process.exitCode = 1 } }
eq(F.light("12:00", "06:00", "18:00", true), { day: true, at: 0.5 }, "noon")
eq(F.light("06:00", "06:00", "18:00", true), { day: true, at: 0 }, "sunrise")
eq(F.light("00:00", "06:00", "18:00", false), { day: false, at: 0.5 }, "midnight")
eq(F.light("05:59", "06:00", "18:00", false).day, false, "before sunrise")
eq(F.light("12:00", "", "", true), { day: true, at: 0.5 }, "no sunrise")
eq(Math.round(F.moonPhase(Date.UTC(2026, 11, 24, 1, 28)) * 20) / 20, 0.5, "full moon of 24 December 2026")
const h = (time, code, rain) => ({ time, code, rain }), name = k => k >= 71 ? "Snow" : "Rain"
eq(F.outlook(3, [h("10:00", 3, 0), h("11:00", 61, 10), h("12:00", 61, 70)], name), "Rain from 12:00", "a 10% chance is still dry")
eq(F.outlook(61, [h("10:00", 61, 90), h("11:00", 61, 80), h("12:00", 3, 5)], name), "Dry from 12:00", "rain stops")
eq(F.outlook(0, [h("10:00", 0, 0), h("11:00", 1, 0)], name), "Dry for the next 2 hours", "dry")
eq(F.outlook(71, [h("10:00", 71, 90), h("11:00", 71, 90)], name), "Snow for the next 2 hours", "snow stays")
eq(F.outlook(0, [], name), "", "no hours")
if (!process.exitCode) console.log("ok: weather sky")
' "$f"
