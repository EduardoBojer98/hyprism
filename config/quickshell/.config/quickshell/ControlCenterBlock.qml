import QtQuick
import QtQuick.Layouts

// Control Center part (cards): the panel's top block, up to four large tiles on one card beside the upright sliders
// (volume, microphone, brightness), in the order of ControlCenter.blockParts. What they open slides out underneath.
ColumnLayout {
    id: mod
    property var host: null   // the panel it sits in (PanelState)
    readonly property bool editing: (host?.editor ?? null) !== null
    readonly property var parts: ControlCenter.blockParts
    readonly property var tiles: ControlCenter.split.tiles
    readonly property var bars: parts.filter(p => p !== "connections")
    spacing: ControlCenter.gap

    // what each upright slider sets
    function level(p) {
        if (p === "screen") return { label: "Brightness", icon: "\u{F00DF}", value: Sys.brightness / 100, hint: "", list: screenMore.hasMore ? "screen" : "" }
        const n = p === "mic" ? Sys.source : Sys.sink, off = n?.audio?.muted ?? false
        return { label: p === "mic" ? "Microphone" : "Volume", value: off ? 0 : (n?.audio?.volume ?? 0), hint: off ? "Unmute" : "Mute", list: p === "mic" ? "in" : "out",
                 icon: p === "mic" ? (off ? "\u{F036D}" : "\u{F036C}") : off ? "\u{F075F}" : "\u{F057E}" }
    }
    function set(p, v) {
        if (p === "screen") return Sys.setBrightness(v * 100)
        const a = (p === "mic" ? Sys.source : Sys.sink)?.audio
        if (a) { a.muted = false; a.volume = v }
    }
    function mute(p) { const a = (p === "mic" ? Sys.source : Sys.sink)?.audio; if (a) a.muted = !a.muted }

    Item {
        id: stage
        visible: mod.parts.length > 0
        Layout.fillWidth: true
        readonly property int gap: ControlCenter.gap + 2
        readonly property bool quad: mod.parts.includes("connections")
        readonly property real barW: quad ? Math.round(width * (mod.bars.length > 2 ? 0.145 : 0.19)) : (width - gap * (mod.bars.length - 1)) / Math.max(1, mod.bars.length)
        readonly property real quadW: width - mod.bars.length * (barW + gap)
        function xOf(p) { return mod.parts.slice(0, Math.max(0, mod.parts.indexOf(p))).reduce((x, q) => x + (q === "connections" ? quadW : barW) + gap, 0) }
        implicitHeight: Math.max(quad ? grid.implicitHeight + card.pad * 2 : 0, mod.bars.length > 0 ? Theme.ccWell * 5 : 0)

        Rectangle {
            id: card
            readonly property int pad: Theme.spaceM
            visible: stage.quad
            x: stage.xOf("connections")
            width: stage.quadW; height: parent.height
            radius: Theme.radius > 0 ? Theme.radiusLarge + 6 : 0
            color: Theme.fill
            DropSpot { enabled: mod.editing; anchors.fill: parent; key: "cc-tile"; mode: "fill"; radius: card.radius; onPlaced: id => mod.host.editor.placedIn("tiles", id) }
            Grid {
                id: grid
                anchors { left: parent.left; right: parent.right; margins: Theme.spaceXs; verticalCenter: parent.verticalCenter }
                columns: mod.bars.length === 0 ? Math.max(1, mod.tiles.length) : mod.tiles.length > 2 ? 2 : 1
                rowSpacing: Theme.spaceM
                Repeater {
                    model: mod.tiles
                    Item {
                        id: cell
                        required property string modelData
                        readonly property var it: ControlCenter.items[modelData] ?? ({ glyph: "", label: "", status: "" })
                        width: grid.width / grid.columns
                        height: round.implicitHeight
                        ControlCenterRound {
                            id: round
                            width: parent.width
                            enabled: !mod.editing
                            host: mod.host; raised: true
                            glyph: cell.it.glyph
                            label: cell.it.label
                            status: cell.it.status || " "
                            tip: cell.it.hint ?? ""
                            active: ControlCenter.isOn(cell.modelData)
                            expandable: cell.it.list !== undefined
                            isExpanded: expandable && mod.host.expanded === cell.it.list
                            onToggled: ControlCenter.activate(cell.modelData)
                            onExpand: mod.host.toggleExpanded(cell.it.list)
                        }
                        ControlCenterPiece { over: round; host: mod.host; what: cell.modelData; name: cell.it.label; glyph: cell.it.glyph }
                    }
                }
            }
        }
        Repeater {
            model: mod.bars
            Item {
                id: slot
                required property string modelData
                readonly property var l: mod.level(modelData)
                x: stage.xOf(modelData)
                width: stage.barW; height: stage.height
                ControlCenterTall {
                    id: tall
                    width: parent.width; height: parent.height
                    enabled: !mod.editing
                    host: mod.host
                    label: slot.l.label; icon: slot.l.icon; hint: slot.l.hint; value: slot.l.value
                    expandable: slot.l.list !== ""
                    isExpanded: expandable && mod.host.expanded === slot.l.list
                    onMoved: v => mod.set(slot.modelData, v)
                    onIconClicked: mod.mute(slot.modelData)
                    onExpand: mod.host.toggleExpanded(slot.l.list)
                }
                ControlCenterPiece { over: tall; host: mod.host; kind: "cc-part"; what: slot.modelData; name: slot.l.label; glyph: slot.l.icon; radius: tall.radius }
            }
        }
    }

    ControlCenterDrops { host: mod.host; ids: mod.tiles }
    ControlCenterSliders { host: mod.host; inPanel: true; drawer: true; parts: ControlCenter.shows("audio") ? ["sound", "mic"].filter(p => ControlCenter.shownSliders.includes(p)) : [] }
    ControlCenterSliders { id: screenMore; host: mod.host; inPanel: true; drawer: true; parts: ControlCenter.shows("screen") ? ["display"] : [] }
}
