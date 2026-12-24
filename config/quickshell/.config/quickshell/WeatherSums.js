.pragma library
// The weather panel's sums, apart from QML so tests/weather-sky.sh can run them.

function minutes(t) { return t ? Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5)) : NaN }
function wet(code) { return code >= 51 }   // Open-Meteo's codes: drizzle, rain, snow and storms start at 51

// Where the light in the sky is: { day, at } with at = 0 (rising at the left) .. 1 (setting at the right). By day the
// sun between sunrise and sunset, by night the moon between sunset and sunrise. No sunrise (polar) = straight overhead.
function light(now, sunrise, sunset, isDay) {
    const t = minutes(now), up = minutes(sunrise), down = minutes(sunset)
    if (isNaN(t) || !(down > up)) return { day: isDay, at: 0.5 }
    if (t >= up && t < down) return { day: true, at: (t - up) / (down - up) }
    return { day: false, at: ((t - down + 1440) % 1440) / (1440 - (down - up)) }
}

// the moon's age as a part of its cycle: 0 new, 0.5 full
function moonPhase(ms) {
    const p = (ms - Date.UTC(2000, 0, 6, 18, 14)) / 86400000 / 29.530588853 % 1
    return p < 0 ? p + 1 : p
}
// the lit part of a moon of radius r centred on 0,0, as an SVG path (seen from the north; mirror it for the south)
function moonPath(phase, r) {
    const waxing = phase < 0.5, half = waxing ? phase : 1 - phase, s = waxing ? 1 : 0
    const rx = Math.abs(Math.cos(2 * Math.PI * half)) * r
    return "M0 " + -r + "A" + r + " " + r + " 0 0 " + s + " 0 " + r
        + "A" + rx + " " + r + " 0 0 " + (half > 0.25 ? s : 1 - s) + " 0 " + -r + "Z"
}

// One sentence on the next 24 hours: when it turns wet or dry. An hour counts as wet from a 30% chance.
function outlook(code, hours, nameOf) {
    const next = hours.slice(1, 24), rainy = h => wet(h.code) && h.rain >= 30
    if (!next.length) return ""
    const turn = next.find(h => rainy(h) !== wet(code))
    if (turn) return (wet(code) ? "Dry" : nameOf(turn.code)) + " from " + turn.time
    return (wet(code) ? nameOf(code) : "Dry") + " for the next " + (next.length + 1) + " hours"
}
