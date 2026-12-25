import QtQuick
import QtQuick.Shapes

// The menu bar's drawn icons. Each shows its reading, not only its kind: what is there is lit, what is missing
// stays as a faint track (Wi-Fi arcs, volume waves, the sun's rays, a chip filling up). `mark` is the one coloured
// part, and only for a state: a linked device, a charger, an open menu, rain. Drawn on an 18-unit grid.
Item {
    id: ic
    property string kind: ""            // a key of `draw`
    property real level: 1              // 0..1, for the kinds that measure something
    property bool on: true              // off: the faint track only, crossed out where that says more
    property bool lit: false            // its panel is open, or its state is on: the mark shows
    property color tone: Theme.barInk
    property color mark: Theme.accent
    property int size: Theme.glyph + 2
    implicitWidth: size; implicitHeight: size

    // each returns the paths of its layers: dim (track), line and solid (in the ink), mark and markSolid (coloured)
    readonly property var draw: ({
        wifi: () => ({ dim: ic.arcs([4.6, 8.2, 11.8].slice(ic.on ? ic.bars : 0)) + (ic.on && ic.bars ? "" : ic.dot(9, 14.2, 0.7)),
                       line: ic.on ? ic.arcs([4.6, 8.2, 11.8].slice(0, ic.bars)) : ic.slash, solid: ic.on && ic.bars ? ic.dot(9, 14.2, 1.2) : "" }),
        wired: () => ({ line: "M3 3.5H15V12H12.5V14.5H5.5V12H3Z", mark: "M6.4 3.8V6.8M9 3.8V6.8M11.6 3.8V6.8" }),
        bluetooth: () => ({ [ic.on ? "line" : "dim"]: "M5.6 5.8L12.2 12L9 15.2V2.8L12.2 6L5.6 12.2", [ic.on ? "solid" : "line"]: ic.on ? "" : ic.slash,
                            markSolid: ic.on && ic.lit ? ic.dot(2.6, 9, 1.1) + ic.dot(15.4, 9, 1.1) : "" }),
        volume: () => ({ line: ic.speaker + (ic.on ? ic.waves(0, ic.bars) : "M12 7L16 11M16 7L12 11"), solid: ic.speaker, dim: ic.on ? ic.waves(ic.bars, 3) : "" }),
        sun: () => ({ solid: ic.dot(9, 9, 3), line: ic.rays(0, ic.rayCount), dim: ic.rays(ic.rayCount, 8) }),
        bell: () => ({ [ic.on ? "line" : "dim"]: ic.bellShape + "M7.4 15A1.7 1.7 0 0 0 10.6 15", solid: ic.on && ic.lit ? ic.bellShape : "" }),
        bellOff: () => ({ dim: ic.bellShape + "M7.4 15A1.7 1.7 0 0 0 10.6 15", line: ic.slash }),
        cup: () => ({ line: "M12.5 9H13.6A1.9 1.9 0 0 1 13.6 12.8H12.2M3.5 8H12.5V11.5A3.5 3.5 0 0 1 9 15H7A3.5 3.5 0 0 1 3.5 11.5Z",
                      solid: "M3.5 8H12.5V11.5A3.5 3.5 0 0 1 9 15H7A3.5 3.5 0 0 1 3.5 11.5Z", mark: "M6.3 5.4C5.3 4.4 7.3 3.6 6.3 2.4M9.7 5.4C8.7 4.4 10.7 3.6 9.7 2.4" }),
        power: () => ({ line: "M5.1 5A6 6 0 1 0 12.9 5" + (ic.lit ? "" : "M9 2.4V8.4"), mark: ic.lit ? "M9 2.4V8.4" : "" }),
        tools: () => ({ solid: ic.tile(2.8, 2.8) + ic.tile(2.8, 10.6) + ic.tile(10.6, 10.6), line: ic.tile(2.8, 2.8) + ic.tile(2.8, 10.6) + ic.tile(10.6, 10.6) + (ic.lit ? "" : ic.gem),
                        mark: ic.lit ? ic.gem : "", markSolid: ic.lit ? ic.gem : "" }),
        apps: () => ({ solid: [3.6, 9, 14.4].map(y => [3.6, 9, 14.4].map(x => ic.lit && x === 9 && y === 9 ? "" : ic.dot(x, y, 1.6)).join("")).join(""),
                       markSolid: ic.lit ? ic.dot(9, 9, 2.1) : "" }),
        play: () => ({ line: "M6 4L14 9L6 14Z", solid: "M6 4L14 9L6 14Z" }),
        beat: () => ({ line: [[3.3, 0], [7.1, 1], [10.9, 3], [14.7, 2]].map(b => { const h = [3, 5.5, 4, 1.5][(ic.step + b[1]) % 4]; return "M" + b[0] + " " + (9 - h) + "V" + (9 + h) }).join("") }),
        gauge: () => ({ dim: "M4.1 13.9A7 7 0 1 1 13.9 13.9", line: ic.level <= 0.1 ? "M9 9L6 12" : ic.level < 0.9 ? "M4.1 13.9A7 7 0 0 1 9 2M9 9V5" : "M4.1 13.9A7 7 0 1 1 13.9 13.9M9 9L12 12", solid: ic.dot(9, 9, 1.2) }),
        chip: () => ({ line: "M4.2 4.2H13.8V13.8H4.2Z", dim: "M6.6 1.6V2.4M11.4 1.6V2.4M6.6 15.6V16.4M11.4 15.6V16.4M1.6 6.6H2.4M1.6 11.4H2.4M15.6 6.6H16.4M15.6 11.4H16.4",
                       solid: "M6.4 " + (11.6 - 5.2 * ic.part) + "H11.6V11.6H6.4Z" }),
        card: () => ({ line: "M2 4.2H16V12.6H2ZM4.6 15.4V12.8M7.6 15.4V12.8", dim: ic.ring(1), solid: ic.dot(9, 8.4, 0.9), over: ic.ring(ic.part) }),
        ram: () => ({ line: "M2 5H16V11.8H2Z", dim: "M4.6 14.6V14M7.5 14.6V14M10.4 14.6V14M13.4 14.6V14" + ic.cells(ic.cellCount, 4), over: ic.cells(0, ic.cellCount) }),
        update: () => ({ line: "M3 11.4V15H15V11.4", mark: "M9 2.4V10.6M5.8 7.6L9 10.8L12.2 7.6" }),
        // keycaps. Caps Lock on is a full one with its sign cut out: it changes all you type. Num Lock only has an outline
        caps: () => ic.on ? ({ markSolid: ic.keycap + ic.capsSign }) : ({ dim: ic.keycap, solid: ic.capsSign }),
        num: () => ({ [ic.on ? "line" : "dim"]: ic.keycap, over: "M7.6 7.3L9.5 5.9V12.2" }),
        float: () => ({ line: "M6.6 6V3H15.4V10.6H13", solid: "M2.6 7H12V14.8H2.6Z" }),
        tiled: () => ({ line: "M10.4 3H15.4V7.8H10.4ZM10.4 10.2H15.4V15H10.4Z", solid: "M2.6 2.4H8V15.6H2.6Z" }),
        // the sky
        clearDay: () => ({ markSolid: ic.dot(9, 9, 3.4), mark: ic.rays(0, 8) }),
        clearNight: () => ({ line: ic.moon, solid: ic.moon }),
        partDay: () => ({ mark: "M4.2 7.6A3.3 3.3 0 0 1 10.2 4.8M6.9 1V1.4M2 2.6L2.4 3M11.4 3L11.8 2.6M0.8 6.6H1.2", line: ic.cloud(2) }),
        partNight: () => ({ mark: "M10.6 1.6A3.6 3.6 0 0 0 15.4 6.2A4 4 0 0 1 14 8M10.6 1.6A4 4 0 0 0 8 4.4", line: ic.cloud(2) }),
        cloudy: () => ({ line: ic.cloud(0.6) }),
        fog: () => ({ line: ic.cloud(-2.2), dim: "M3.4 13.4H11.6M6.4 16.2H14.6" }),
        rain: () => ({ line: ic.cloud(-2.2), mark: "M6 13.2L5.2 15.8M9.4 13.2L8.6 15.8M12.8 13.2L12 15.8" }),
        snow: () => ({ line: ic.cloud(-2.2), markSolid: ic.dot(5.4, 13.6, 0.9) + ic.dot(9, 15.6, 0.9) + ic.dot(12.6, 13.6, 0.9) }),
        storm: () => ({ line: ic.cloud(-2.2), mark: "M9.8 11.2L7.4 14H10.4L8.2 16.8" })
    })

    // pieces
    readonly property real part: Math.max(0, Math.min(1, level))
    readonly property int bars: level <= 0 ? 0 : level < 0.34 ? 1 : level < 0.67 ? 2 : 3
    readonly property int rayCount: Math.max(1, Math.round(part * 8))
    readonly property int cellCount: Math.max(1, Math.round(part * 4))
    readonly property string slash: "M3 3L15 15"
    readonly property string speaker: "M2 7.2H4.6L8.2 4.2V13.8L4.6 10.8H2Z"
    readonly property string bellShape: "M9 2.2C5.9 2.2 4.6 4.5 4.6 7.2C4.6 10.6 3.2 11.4 3.2 12.6H14.8C14.8 11.4 13.4 10.6 13.4 7.2C13.4 4.5 12.1 2.2 9 2.2Z"
    readonly property string keycap: "M5 2H13A3 3 0 0 1 16 5V13A3 3 0 0 1 13 16H5A3 3 0 0 1 2 13V5A3 3 0 0 1 5 2Z"
    readonly property string capsSign: "M9 4L13.4 8.4H11V10.6H7V8.4H4.6ZM7 12H11V13.6H7Z"
    readonly property string gem: "M13 1.8L16.4 5.2L13 8.6L9.6 5.2Z"
    readonly property string moon: "M14.6 11A6.4 6.4 0 1 1 7.2 3A5.2 5.2 0 0 0 14.6 11Z"
    function dot(x, y, r) { return "M" + (x - r) + " " + y + "a" + r + " " + r + " 0 1 0 " + 2 * r + " 0a" + r + " " + r + " 0 1 0 " + -2 * r + " 0Z" }
    function tile(x, y) { return "M" + x + " " + y + "h4.6v4.6h-4.6Z" }
    function arcs(radii) { return radii.map(r => { const k = r * 0.7071; return "M" + (9 - k) + " " + (14.2 - k) + "A" + r + " " + r + " 0 0 1 " + (9 + k) + " " + (14.2 - k) }).join("") }
    function waves(from, to) { return [2.9, 5.4, 7.9].slice(from, to).map(r => { const k = r * 0.7071; return "M" + (8.4 + k) + " " + (9 - k) + "A" + r + " " + r + " 0 0 1 " + (8.4 + k) + " " + (9 + k) }).join("") }
    function rays(from, to) {
        let d = ""
        for (let i = from; i < to; i++) { const a = i * Math.PI / 4, s = Math.sin(a), c = -Math.cos(a); d += "M" + (9 + 5.6 * s) + " " + (9 + 5.6 * c) + "L" + (9 + 7.4 * s) + " " + (9 + 7.4 * c) }
        return d
    }
    function ring(part) {   // the card's fan: how far round it is lit
        if (part <= 0.02) return ""
        const a = Math.min(0.999, part) * 2 * Math.PI, r = 2.7
        return "M9 " + (8.4 - r) + "A" + r + " " + r + " 0 " + (a > Math.PI ? 1 : 0) + " 1 " + (9 + r * Math.sin(a)) + " " + (8.4 - r * Math.cos(a))
    }
    function cells(from, to) { let d = ""; for (let i = from; i < to; i++) d += "M" + (4.6 + i * 2.93) + " 7.4V9.4"; return d }
    function cloud(dy) { return "M5 " + (13 + dy) + "H13.2A2.9 2.9 0 0 0 13.6 " + (7.2 + dy) + "A4.6 4.6 0 0 0 4.9 " + (6.6 + dy) + "A3.2 3.2 0 0 0 5 " + (13 + dy) + "Z" }

    // "beat": the bars of a playing track step twice a second (no running animation: the bar redraws only on a step)
    property int step: 0
    Timer { running: ic.kind === "beat" && ic.visible && Theme.moves; interval: Theme.pulse * 0.7; repeat: true; onTriggered: ic.step++ }

    readonly property var layers: { const f = draw[kind]; return f ? f() : ({}) }   // not draw[kind]?.(): QML answers undefined to that
    onKindChanged: if (kind !== "" && !draw[kind]) console.warn("bar: no drawn icon '" + kind + "'")
    component Layer: ShapePath {
        property string d: ""
        property color ink: ic.tone
        property bool filled: false
        strokeColor: d !== "" && !filled ? ink : "transparent"
        fillColor: d !== "" && filled ? ink : "transparent"
        strokeWidth: filled ? -1 : 1.5
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        PathSvg { path: d !== "" ? d : "M0 0" }
    }
    Shape {
        width: 18; height: 18
        scale: ic.size / 18
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        Layer { d: ic.layers.dim ?? ""; ink: Qt.alpha(ic.tone, ic.tone.a * 0.32) }
        Layer { d: ic.layers.solid ?? ""; filled: true }
        Layer { d: (ic.layers.line ?? "") + (ic.layers.over ?? "") }
        Layer { d: ic.layers.markSolid ?? ""; ink: ic.mark; filled: true }
        Layer { d: ic.layers.mark ?? ""; ink: ic.mark }
    }
}
