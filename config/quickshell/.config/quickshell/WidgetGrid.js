.pragma library
// Where the widgets of the panel go (WidgetPanel.qml): two columns, each widget in the first gap it fits, in list order.
// A widget is "id:size", with size s (1 × 1), m (2 × 1) or l (2 × 2). Tested by tests/widget-grid.sh.

function idOf(key) { return key.split(":")[0] }
function sizeOf(key) { return key.split(":")[1] }
function span(size) { return size === "s" ? [1, 1] : size === "l" ? [2, 2] : [2, 1] }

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
function pack(list) {
    const taken = {}, cells = {}
    let rows = 0
    for (const key of list) {
        const s = span(sizeOf(key)), w = s[0], h = s[1]
        for (let y = 0, placed = false; !placed; y++)
            for (let x = 0; x + w <= 2 && !placed; x++) {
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
