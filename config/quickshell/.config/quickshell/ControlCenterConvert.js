.pragma library
// The Control Center before settings format 10 had sections, large and round tiles, sliders and shortcuts, each a list of
// its own. This turns them into the one list of blocks ("id:WxH") of the Orbs layout. Tested by tests/widget-grid.sh.

const oldTiles = ["wifi", "bt", "focus", "caffeine"]
const oldToggles = ["nightlight", "phone", "darkmode", "floatall", "micmute", "airplane", "monitor", "keylight", "keyboard", "touchpad",
                    "touchscreen", "record", "screenshot", "clipboard", "ocr", "emoji", "colorpicker", "mission"]
const oldSections = ["connections", "screen", "audio", "toggles", "media", "power"]
const withList = ["wifi", "bt", "focus", "caffeine", "phone"]
const sameAs = { shot: "screenshot", picker: "colorpicker", overview: "mission" }   // an action that is a tile already

// the saved order, then what was never saved at its default place (as the old panel did)
function order(saved, standard, elsewhere) {
    const out = saved.filter((x, i) => saved.indexOf(x) === i)
    standard.forEach((id, i) => { if (!out.includes(id) && !elsewhere.includes(id)) out.splice(Math.min(i, out.length), 0, id) })
    return out
}

// cc: the raw controlCenter section. { blocks, commands }: `commands` are shortcuts that ran a command line, as
// { label, icon, command }; the caller makes actions of them and adds their blocks. Null: nothing old in it.
function blocks(cc) {
    const list = k => Array.isArray(cc[k]) ? cc[k].filter(x => typeof x === "string") : []
    if (!["sections", "tiles", "toggles", "hidden", "shortcuts"].some(k => Array.isArray(cc[k]))) return null
    const hidden = list("hidden"), shows = x => !hidden.includes(x)
    let tiles = order(list("tiles"), oldTiles, list("toggles")).filter(shows)
    let small = order(list("toggles"), oldToggles, list("tiles")).filter(shows)
    if (!shows("connections")) {   // no large tiles: the panel drew the first four with a list as large ones
        const all = small.concat(tiles.filter(x => !small.includes(x)))
        tiles = all.filter(x => withList.includes(x)).slice(0, 4)
        small = all.filter(x => !tiles.includes(x))
    } else { small = tiles.slice(4).concat(small); tiles = tiles.slice(0, 4) }

    const sections = order(list("sections"), oldSections, [])
    const folded = Array.isArray(cc.folded) ? cc.folded : ["sound"]
    const bars = sections.filter(shows).reduce((out, s) => out.concat(s === "screen" ? ["screen"] : s !== "audio" ? []
        : order(list("sliders"), ["sound", "mic"], []).filter(p => shows(p) && (p === "sound" || !folded.includes("sound")))), [])
    // two wide ones beside the upright sliders; more would make the panel much taller than the old one
    const wide = tiles.map((x, i) => x + (i < 2 ? ":2x1" : ":1x1")), tall = bars.map(x => x + ":1x2")
    const barsFirst = shows("connections") && sections.indexOf("connections") > Math.min(sections.indexOf("audio"), sections.indexOf("screen"))
    // upright sliders are two rows tall: the second tile goes after them, so it lands under the first
    const top = barsFirst ? tall.concat(wide) : wide.slice(0, 1).concat(tall, wide.slice(1))

    const out = []
    let placed = false
    for (const s of sections) {
        if (["connections", "screen", "audio"].includes(s)) { if (!placed) out.push(...top); placed = true }
        else if (!shows(s)) continue
        else if (s === "toggles") out.push(...small.map(x => x + ":1x1"))
        else if (s === "media" || s === "power") out.push(s + ":4x1")
    }
    const commands = []
    // a file without the key had the two standard shortcuts
    for (const c of Array.isArray(cc.shortcuts) ? cc.shortcuts : [{ kind: "action", id: "shot" }, { kind: "action", id: "picker" }]) {
        if (c?.kind === "command") { if (c.command) commands.push(c); continue }
        if (!["app", "action", "settings"].includes(c?.kind) || typeof c.id !== "string") continue
        const id = c.kind === "action" && sameAs[c.id] ? sameAs[c.id] : c.kind + ":" + c.id
        if (!out.some(k => k.slice(0, k.lastIndexOf(":")) === id)) out.push(id + ":1x1")
    }
    return { blocks: out, commands: commands }
}
