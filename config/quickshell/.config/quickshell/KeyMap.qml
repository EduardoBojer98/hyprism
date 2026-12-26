import QtQuick

// The keyboard you use, drawn in its own shape with its own letters (Keyboard.board): Settings > Keyboard, and
// Settings > Shortcuts, where the keys that do something under the held modifiers are filled in and pointing at one
// says what. `taken` is { "key in lower case": "what it does" }.
Item {
    id: map
    property var taken: ({})
    property string said: ""        // what the key under the pointer does
    property var combos: null       // { "SHIFT+SUPER+s": what it does }: also say what a laptop's F keys do with Fn
    property bool plain: false      // only the picture: every key in the text colour
    property int layoutIndex: 0     // which of its layouts; shortcuts go by the first one, whichever is in use
    readonly property var shape: Keyboard.shapeOf(Keyboard.board)
    readonly property string spec: Keyboard.specOf(Keyboard.board, layoutIndex)
    readonly property var letters: Keyboard.letters[spec] ?? [Array.from("QWERTYUIOP[]"), Array.from("ASDFGHJKL;'\\"), Array.from("ZXCVBNM,./"), Array.from("`1234567890-=\\/¥")]

    // xkb's names for the keys a shortcut can hold; a letter is its own name
    // shortcut: letters beyond ASCII have longer names in xkb (scaron), so a shortcut on one isn't filled in
    readonly property var named: ({ "`": "grave", "-": "minus", "=": "equal", "[": "bracketleft", "]": "bracketright", "\\": "backslash", ";": "semicolon", "'": "apostrophe",
                                    ",": "comma", ".": "period", "/": "slash", "+": "plus", "<": "less", "#": "numbersign" })

    // The symbols on a ROG laptop's F keys (`hotkeys`), and what each sends with Fn: a key, or a shortcut the keyboard
    // types by itself; sleep and airplane mode are the system's own
    readonly property var fnRow: ({
        F1: ["\u{F075F}", "xf86audiomute"], F2: ["\u{F030C}", "xf86kbdbrightnessdown"], F3: ["\u{F030C}", "xf86kbdbrightnessup"], F4: ["\u{F0E5B}", "xf86launch3"],
        F5: ["\u{F0210}", "xf86launch4"], F6: ["\u{F0104}", "SHIFT+SUPER+s"], F7: ["\u{F00DE}", "xf86monbrightnessdown"], F8: ["\u{F00E0}", "xf86monbrightnessup"],
        F9: ["\u{F0379}", "SUPER+p"], F10: ["\u{F07F8}", "xf86touchpadtoggle"], F11: ["\u{F04B2}", "", "Sleep"], F12: ["\u{F001D}", "", "Airplane mode"] })
    readonly property bool hasFnRow: shape.size.startsWith("laptop") && (Keyboard.board?.hotkeys ?? false)
    function doing(k) {
        const own = taken[k.k] ?? "", fn = hasFnRow && combos ? fnRow[k.t] : null
        const also = fn ? fn[2] ?? combos[fn[1]] ?? "" : ""
        return own && also ? own + "; with Fn: " + also : also ? "With Fn: " + also : own
    }

    // every key as { t: label, k: name, x, y, w, h } in key units
    readonly property var keys: {
        const out = [], laptop = shape.size.startsWith("laptop"), jis = shape.form === "jis", abnt = shape.form === "abnt"
        const pair = shape.size === "60" || shape.size === "65"        // no F row: Esc sits before the 1
        const small = shape.size === "65" || shape.size === "75"      // the arrow keys sit in the main block
        const f = pair ? 0 : laptop ? 0.7 : 1                                     // the height of the F row
        const hot = hasFnRow ? 0.75 : 0
        const top = hot + f + (laptop || small || pair ? 0 : 0.25)   // where the number row starts
        const W = laptop ? 14.6 : 15                                   // a laptop's right edge comes in a little
        // a run of keys from x on: [label, name, width], or a number for a gap
        function run(x, y, list, h) {
            for (const i of list) {
                if (typeof i === "number") { x += i; continue }
                out.push({ t: i[0], k: i[1] ?? i[0].toLowerCase(), x: x, y: y, w: i[2] ?? 1, h: h ?? 1 })
                x += i[2] ?? 1
            }
            return x
        }
        const chars = row => row.map(c => [c, named[c] ?? c.toLowerCase()])
        const fs = (a, b) => Array.from({ length: b - a + 1 }, (_, i) => ["F" + (a + i)])

        if (hot) run(2, 0, [["\u{F057F}", "xf86audiolowervolume"], ["\u{F057E}", "xf86audioraisevolume"], ["\u{F036D}", "xf86audiomicmute"], ["ROG", "xf86launch1"]], 0.55)
        if (laptop) run(0, hot, [["Esc", "escape"], 0.37].concat(fs(1, 4), 0.115, fs(5, 8), 0.115, fs(9, 12), [["Del", "delete"]]), f)
        else if (shape.size === "75") run(0, 0, [["Esc", "escape"]].concat(fs(1, 12), [["Prt", "print"], ["Ins", "insert"], ["Del", "delete"]]))
        else if (!pair) run(0, 0, [["Esc", "escape"], 1].concat(fs(1, 4), 0.5, fs(5, 8), 0.5, fs(9, 12)))

        const row = letters[3], first = pair ? [["Esc", "escape"]] : jis ? [["半/全", "zenkaku_hankaku"]] : chars([row[0]])
        run(0, top, first.concat(chars(row.slice(1, 13)), jis ? chars([row[15]]) : [], [["⌫", "backspace", W - 13 - (jis ? 1 : 0)]]))
        const second = run(0, top + 1, [["Tab", "tab", 1.5]].concat(chars(letters[0])))
        const third = run(0, top + 2, [["Caps", "caps_lock", 1.75]].concat(chars(letters[1].slice(0, 11))))
        const beside = chars([letters[1][11]])[0]
        if (shape.form !== "ansi") {   // the tall Enter, with a key beside it
            run(third, top + 2, [beside])
            run(third + 1, top + 1, [["Enter", "return", W - third - 1]], 2)
        } else {
            run(second, top + 1, [[beside[0], beside[1], W - second]])
            run(third, top + 2, [["Enter", "return", W - third]])
        }
        const last = run(0, top + 3, (shape.form === "iso" || abnt ? [["Shift", "shift_l", 1.25]].concat(chars([row[13]])) : [["Shift", "shift_l", 2.25]])
            .concat(chars(letters[2]), jis || abnt ? chars([row[14]]) : []))
        run(last, top + 3, [["Shift", "shift_r", (small ? 14 : W) - last]])

        // the space bar, which on a Japanese board gives up room to three keys
        const space = w => jis ? [["無変換", "muhenkan"], ["Space", "space", w - 3], ["変換", "henkan_mode"], ["かな", "hiragana_katakana"]] : [["Space", "space", w]]
        const y = top + 4
        if (laptop) {
            const x = run(0, y, [["Ctrl", "control_l", 1.25], ["Fn", "-"], ["Super", "super_l"], ["Alt", "alt_l"]].concat(space(5), [["Alt", "alt_r"], ["Ctrl", "control_r", 1.25]]))
            const a = (W - x) / 3
            run(x, y + 0.5, [["←", "left", a], ["↓", "down", a], ["→", "right", a]], 0.5)
            run(x + a, y, [["↑", "up", a]], 0.5)
        } else if (small) {
            run(0, y, [["Ctrl", "control_l", 1.25], ["Super", "super_l", 1.25], ["Alt", "alt_l", 1.25]].concat(space(6.25), [["Alt", "alt_r"], ["Fn", "-"], ["Ctrl", "control_r"], ["←", "left"], ["↓", "down"], ["→", "right"]]))
            run(14, top + 3, [["↑", "up"], ["End", "end"]])
            ;[pair ? ["Del", "delete"] : ["Home", "home"], ["PgUp", "prior"], ["PgDn", "next"]].forEach((k, i) => run(15, top + i, [k]))
        } else {
            run(0, y, [["Ctrl", "control_l", 1.25], ["Super", "super_l", 1.25], ["Alt", "alt_l", 1.25]].concat(space(6.25), [["Alt", "alt_r", 1.25], pair ? ["Fn", "-", 1.25] : ["Super", "super_r", 1.25], ["Menu", "menu", 1.25], ["Ctrl", "control_r", 1.25]]))
        }
        if (shape.size === "tkl" || shape.size === "full") {
            run(15.25, 0, [["Prt", "print"], ["ScrLk", "scroll_lock"], ["Pause", "pause"]])
            run(15.25, top, [["Ins", "insert"], ["Home", "home"], ["PgUp", "prior"]])
            run(15.25, top + 1, [["Del", "delete"], ["End", "end"], ["PgDn", "next"]])
            run(16.25, top + 3, [["↑", "up"]])
            run(15.25, y, [["←", "left"], ["↓", "down"], ["→", "right"]])
        }
        if (shape.size.endsWith("full")) {
            const n = c => [c, "kp_" + c], at = laptop ? 14.85 : 18.5
            run(at, top, [["Num", "num_lock"], ["/", "kp_divide"], ["*", "kp_multiply"], ["-", "kp_subtract"]])
            run(at, top + 1, [n("7"), n("8"), n("9")]); run(at + 3, top + 1, [["+", "kp_add"]], 2)
            run(at, top + 2, [n("4"), n("5"), n("6")])
            run(at, top + 3, [n("1"), n("2"), n("3")]); run(at + 3, top + 3, [["Enter", "kp_enter"]], 2)
            run(at, y, [["0", "kp_0", 2], [".", "kp_decimal"]])
        }
        return out
    }
    readonly property real across: Math.max(...keys.map(k => k.x + k.w))
    readonly property real unit: Math.min(46, width / across)
    readonly property int gap: unit < 34 ? 3 : 4
    implicitHeight: Math.max(...keys.map(k => k.y + k.h)) * unit * 0.82 - gap
    Accessible.role: Accessible.Graphic
    Accessible.name: (Keyboard.board ? Keyboard.boardName(Keyboard.board) : "Keyboard") + (plain ? "" : ". Keys in use: " + Object.keys(taken).join(", "))
    Component.onCompleted: Keyboard.readBoards()

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: map.across * map.unit - map.gap
        height: parent.height
        Repeater {
            model: map.keys
            Rectangle {
                id: key
                required property var modelData
                readonly property string does: map.doing(modelData)
                readonly property string sign: map.hasFnRow ? map.fnRow[modelData.t]?.[0] ?? "" : ""
                x: modelData.x * map.unit; y: modelData.y * map.unit * 0.82
                width: modelData.w * map.unit - map.gap; height: modelData.h * map.unit * 0.82 - map.gap
                radius: Math.min(Theme.radiusSmall / 2, height / 3)
                color: does ? (hover.hovered ? Theme.accent : Theme.accentWash) : Theme.fill
                border { width: 1; color: does ? Theme.accent : Theme.stroke }
                Text {
                    visible: key.sign !== ""
                    anchors { left: parent.left; leftMargin: 5; verticalCenter: parent.verticalCenter }
                    text: key.sign
                    color: legend.color
                    font { family: Theme.iconFont; pixelSize: Theme.glyphXs }
                }
                Text {
                    id: legend
                    anchors { fill: parent; margins: 2; leftMargin: key.sign ? 17 : 2 }
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: key.modelData.t
                    fontSizeMode: Text.Fit
                    minimumPixelSize: Theme.fontBadge - 1
                    color: key.does ? (hover.hovered ? Theme.accentText : Theme.text) : map.plain ? Theme.subtext : Theme.muted
                    font { family: key.modelData.t.codePointAt(0) > 0xF0000 ? Theme.iconFont : Theme.font; pixelSize: Theme.fontCaption; weight: key.does ? Font.DemiBold : Font.Normal }
                }
                HoverHandler { id: hover; onHoveredChanged: map.said = hovered ? key.does : map.said === key.does ? "" : map.said }
            }
        }
    }
}
