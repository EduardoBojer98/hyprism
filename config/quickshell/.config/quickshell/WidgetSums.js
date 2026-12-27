.pragma library
// The sums behind the widgets. Tested by tests/widget-sums.sh.

function area(size) { const s = size.split("x"); return s[0] * 10 * s[1] + Number(s[0]) }   // smaller first, narrower before wider

// the size nearest to `w` by `h` cells, for a tile whose corner is dragged. `room`: the columns from its left edge to the
// end of the grid. A wider size than that needs a pull past the end, or down: the pointer may not get further right
function nearest(sizes, w, h, room) {
    const r = room ?? 4, past = w > r + 0.12
    const off = s => { const p = s.split("x").map(Number); return Math.abs(Math.min(p[0], r) - Math.min(w, r)) + Math.abs(p[1] - h) + (p[0] > r === past ? 0 : 0.5) }
    return sizes.slice().sort((a, b) => off(a) - off(b))[0]
}

// "2026-12-31" as a date at noon, or null when there is no such day
function day(text) {
    const m = /^(\d{4})-(\d\d)-(\d\d)$/.exec(text ?? "")
    if (!m) return null
    const d = new Date(Number(m[1]), m[2] - 1, Number(m[3]), 12)
    return d.getMonth() === m[2] - 1 && d.getDate() === Number(m[3]) ? d : null
}
function key(d) { return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0") }
function back(d, n) { return new Date(d.getFullYear(), d.getMonth(), d.getDate() - n, 12) }

// how many days in a row, up to today; a day that isn't over yet doesn't break it
function streak(days, today) {
    let n = 0, at = days.includes(key(today)) ? 0 : 1
    while (days.includes(key(back(today, at)))) { n++; at++ }
    return n
}

// 0 (nothing) to 4 (the most), for a grid of days
function heat(count, most) { return count <= 0 ? 0 : Math.min(4, Math.max(1, Math.ceil(4 * count / Math.max(1, most)))) }
