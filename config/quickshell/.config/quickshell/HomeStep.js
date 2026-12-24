.pragma library

// The arrow keys on the launcher's suggestions: app cards in one row on top (`apps` of them), then Recent, a list of
// `recent`, beside the quick actions, a grid of `quick` in `cols` columns. Indexes run through the three in that order.
// Returns the index the arrow leads to, or `i` itself at an edge. Tested by tests/launcher-home.sh.
function step(i, dx, dy, apps, recent, quick, cols) {
    const fit = (v, n) => Math.max(0, Math.min(n - 1, v))
    const atRecent = apps, atQuick = apps + recent
    if (i < apps) {
        if (dx) return fit(i + dx, apps)
        if (dy < 0 || recent + quick === 0) return i
        const across = apps > 1 ? i / (apps - 1) : 0   // 0: the left edge, 1: the right one
        if (recent && (!quick || across < 0.5)) return atRecent
        return atQuick + fit(Math.round((recent ? across * 2 - 1 : across) * (cols - 1)), Math.min(cols, quick))
    }
    if (i < atQuick) {
        const row = i - atRecent
        if (dx) return dx > 0 && quick ? atQuick + Math.min(row, Math.ceil(quick / cols) - 1) * cols : i
        return row + dy < 0 ? (apps ? 0 : i) : atRecent + fit(row + dy, recent)
    }
    const at = i - atQuick, row = Math.floor(at / cols), col = at % cols
    if (dx < 0 && col === 0) return recent ? atRecent + Math.min(row, recent - 1) : i
    if (dx) return col + dx < cols && at + dx < quick ? i + dx : i
    if (dy > 0) return row < Math.floor((quick - 1) / cols) ? atQuick + Math.min(at + cols, quick - 1) : i
    if (row > 0) return i - cols
    const across = cols > 1 ? col / (cols - 1) : 1
    return apps ? Math.round((recent ? (1 + across) / 2 : across) * (apps - 1)) : i
}
