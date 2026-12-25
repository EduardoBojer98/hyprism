.pragma library

// The arrow keys on the launcher's suggestions: one list from top to bottom (`list` rows: apps, then recent items), and
// under it the quick actions, `quick` buttons in `cols` columns. Indexes run through both in that order.
// Returns the index the arrow leads to, or `i` itself at an edge. Tested by tests/launcher-home.sh.
function step(i, dx, dy, list, quick, cols) {
    if (i < list) return dy < 0 ? Math.max(0, i - 1) : dy > 0 && (i + 1 < list || quick) ? i + 1 : i
    const at = i - list, col = at % cols
    if (dx) return col + dx >= 0 && col + dx < cols && at + dx < quick ? i + dx : i
    if (dy > 0) return Math.floor(at / cols) < Math.floor((quick - 1) / cols) ? list + Math.min(at + cols, quick - 1) : i
    return at >= cols ? i - cols : list ? list - 1 : i
}
