.pragma library
// Where the tiles of a panel go: each in the first gap it fits, in list order. The widget panel (WidgetPanel.qml) has two
// columns, the Control Center (ControlCenterGrid.qml) four or eight. A tile is "id:size", with size s (1 × 1), m (2 × 1),
// l (2 × 2) or "4x1" (width x height); an id may hold colons itself. Tested by tests/widget-grid.sh.

function idOf(key) { const i = key.lastIndexOf(":"); return i < 0 ? key : key.slice(0, i) }
function sizeOf(key) { const i = key.lastIndexOf(":"); return i < 0 ? undefined : key.slice(i + 1) }
function span(size) { return /^\dx\d$/.test(size) ? size.split("x").map(Number) : size === "s" ? [1, 1] : size === "l" ? [2, 2] : [2, 1] }

// the saved list without unknown widgets, repeats and sizes a widget doesn't come in; sizes: { id: ["s", "m"] }
function clean(list, sizes) {
    const seen = []
    return Array.from(list ?? []).map(String).filter(k => {
        const id = idOf(k)
        if (!sizes[id] || seen.includes(id)) return false
        seen.push(id)
        return true
    }).map(k => idOf(k) + ":" + (sizes[idOf(k)].includes(sizeOf(k)) ? sizeOf(k) : sizes[idOf(k)][0]))
}

// { cells: { id: { x, y, w, h } }, rows }, in cells
function pack(list, columns) {
    const cols = columns ?? 2
    const taken = {}, cells = {}
    let rows = 0
    for (const key of list) {
        const s = span(sizeOf(key)), w = Math.min(s[0], cols), h = s[1]
        for (let y = 0, placed = false; !placed; y++)
            for (let x = 0; x + w <= cols && !placed; x++) {
                const spots = []
                for (let i = 0; i < w; i++) for (let j = 0; j < h; j++) spots.push((x + i) + "," + (y + j))
                if (spots.some(p => taken[p])) continue
                spots.forEach(p => { taken[p] = true })
                cells[idOf(key)] = { x: x, y: y, w: w, h: h }
                rows = Math.max(rows, y + h)
                placed = true
            }
    }
    return { cells: cells, rows: rows }
}

// the list with widget `id` taken to the place of `target`, both ids; what lay between moves up or down one
function move(list, id, target) {
    const from = list.findIndex(k => idOf(k) === id), to = list.findIndex(k => idOf(k) === target)
    if (from < 0 || to < 0 || from === to) return list
    const out = list.slice()
    out.splice(to, 0, out.splice(from, 1)[0])
    return out
}

// the list with widget `id` where it lands nearest to cell `x`, `y` (parts of a cell too); as near where it is: it stays
function place(list, id, x, y, columns) {
    const now = list.findIndex(k => idOf(k) === id)
    if (now < 0) return list
    const rest = list.filter((k, i) => i !== now)
    let best = list, least = Infinity
    for (let i = 0; i <= rest.length; i++) {
        const l = rest.slice(0, i).concat([list[now]], rest.slice(i)), c = pack(l, columns).cells[id]
        const off = Math.abs(c.x - x) + Math.abs(c.y - y) + Math.abs(i - now) * 0.001
        if (off < least) { least = off; best = l }
    }
    return best
}
