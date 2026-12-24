.pragma library

// What a clipboard entry is, for its icon, its filter and how it reads. Tested by tests/clip-kind.sh.

// #rgb, #rgba, #rrggbb, #rrggbbaa, rgb(r, g, b) or rgba(r, g, b, a) as [r, g, b, a], each 0..1; null: not a colour
function colour(text) {
    const t = text.trim()
    let m = /^#([0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})$/i.exec(t)
    if (m) {
        const h = m[1].length < 6 ? m[1].replace(/./g, "$&$&") : m[1]
        return [0, 2, 4, 6].map(i => i < h.length ? parseInt(h.slice(i, i + 2), 16) / 255 : 1)
    }
    m = /^rgba?\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*(?:,\s*([\d.]+)\s*)?\)$/i.exec(t)
    if (!m) return null
    const c = [m[1] / 255, m[2] / 255, m[3] / 255, m[4] === undefined ? 1 : Number(m[4])]
    return c.every(v => v >= 0 && v <= 1) ? c : null
}

// a web address as { host, rest }; null: anything else
function link(text) {
    const m = /^https?:\/\/(?:[^\s\/@]*@)?(?:www\.)?([^\s\/?#]+)([^\s]*)$/i.exec(text.trim())
    return m ? { host: m[1], rest: m[2] === "/" ? "" : m[2] } : null
}

// image | files | link | colour | text; `kind` is clipstore's own (image, files, text)
function of(kind, text) { return kind !== "text" ? kind : link(text) ? "link" : colour(text) ? "colour" : "text" }

// whole days from `time` to `now` (ms) on the calendar: 0 today, 1 yesterday
function daysAgo(time, now) {
    const day = t => { const d = new Date(t); return Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / 86400000 }
    return day(now) - day(time)
}
