import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick

// Workspaces of one monitor, across a horizontal bar or down a vertical one, straight on the bar's ground. What a
// workspace looks like:
//   empty       a faint number, no ground
//   with apps   a quiet capsule: its number, then small icons of its apps (they stay with their number)
//   current     the capsule is tinted with the accent and its number is accent and bold; the tint springs from one to
//               the next like the island. When you are working on another screen the tint is grey, the number stays accent
//   urgent      an amber capsule that breathes a few times, then stays
//   pointed at  a lit capsule (and its windows in a tooltip); pressed it sinks a little
// Settings (the item's `cfg`): `numbers` (off: a dot, or the icons alone, the current one tinted), `icons`, `empty`.
// Click goes there, scroll steps through them. A + at the end (Settings > Workspaces > New workspace button, dynamic
// workspaces only) opens the lowest free workspace on this screen and goes there.
Item {
    id: ws
    required property var monitor
    property var cfg: ({})
    property bool vertical: false
    property int thickness: Theme.barSize               // the bar's height (or width when vertical)
    property color tone: Theme.text                     // ink on this bar's ground
    property color dim: Theme.subtext
    readonly property bool showNumbers: cfg.numbers !== false
    readonly property bool showIcons: cfg.icons !== false
    readonly property bool showEmpty: cfg.empty !== false
    readonly property int size: Math.min(thickness - Theme.spaceM, Theme.iconMedium + Theme.spaceXs)   // a capsule's thickness
    readonly property bool here: monitor?.focused ?? true                                               // you are working on this screen
    function round(side) { return Theme.radius === 0 ? 0 : side / 2 }
    readonly property int maxIcons: 3
    property int built: 0
    readonly property var all: Sys.workspacesOf(monitor)
    readonly property var list: all.filter(w => showEmpty || w.active || w.toplevels.values.length > 0)
    readonly property int current: list.findIndex(w => w.active)
    readonly property bool adds: Config.workspaces.newButton && Config.workspaces.mode !== "fixed"
    // the pointer is on this bar, so this screen has focus: the next empty workspace after this one opens here
    function addOne() { Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.focus({ workspace = "emptyn" })']) }
    function step(d) { const next = list[current + (d < 0 ? 1 : -1)]; if (next) next.activate() }
    function appOf(t) { return String(t.wayland?.appId ?? t.lastIpcObject?.class ?? "") }
    // the distinct apps on a workspace, in window order
    function apps(w) { return Array.from(new Set(w.toplevels.values.map(t => appOf(t)).filter(a => a !== ""))) }
    function tip(w) {
        const t = w.toplevels.values, own = Sys.workspaceName(w.id), called = own ? w.id + "  " + own : "Workspace " + w.id
        if (t.length === 0) return called + ", empty"
        const rows = t.slice(0, 6).map(x => "\u2022 " + String(x.title || appOf(x)).slice(0, 48))
        return called + (w.urgent ? ", needs attention" : w.hasFullscreen ? ", full screen" : "") + "\n" + rows.join("\n") + (t.length > 6 ? "\n+" + (t.length - 6) + " more" : "")
    }

    implicitWidth: flow.implicitWidth
    implicitHeight: flow.implicitHeight

    Rectangle {   // the current one's capsule
        id: thumb
        z: 1
        readonly property Item at: { ws.built; return cells.itemAt(ws.current) }   // itemAt() doesn't notify: `built` re-asks
        readonly property real damping: Math.min(1, Theme.islandDamping + 0.22)
        visible: at !== null
        x: flow.x + (at?.x ?? 0); y: flow.y + (at?.y ?? 0)
        width: at?.width ?? 0; height: at?.height ?? 0
        radius: ws.round(Math.min(width, height))
        color: ws.here ? Qt.alpha(Theme.barAccent, 0.24) : Qt.alpha(ws.tone, 0.15)
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
        Behavior on x { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: thumb.damping; mass: Theme.islandMass; epsilon: 0.25 } }
        Behavior on y { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: thumb.damping; mass: Theme.islandMass; epsilon: 0.25 } }
        Behavior on width { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: thumb.damping; mass: Theme.islandMass; epsilon: 0.25 } }
        Behavior on height { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: thumb.damping; mass: Theme.islandMass; epsilon: 0.25 } }
    }

    Grid {
        id: flow
        z: 2   // the numbers over the tint
        anchors.centerIn: parent
        // one row or one column: only `columns` is set (setting rows too adds spacing for empty rows)
        columns: ws.vertical ? 1 : Math.max(1, visibleChildren.filter(c => c.width > 0).length)
        spacing: Theme.spaceXs
        verticalItemAlignment: Grid.AlignVCenter
        horizontalItemAlignment: Grid.AlignHCenter

        Repeater {
            id: cells
            model: ws.list
            onItemAdded: ws.built++
            onItemRemoved: ws.built++
            Item {
                id: cell
                required property HyprlandWorkspace modelData
                required property int index
                readonly property bool on: index === ws.current
                readonly property var tops: ws.apps(modelData)
                readonly property bool busy: modelData.toplevels.values.length > 0
                readonly property bool icons: ws.showIcons && tops.length > 0
                readonly property bool number: ws.showNumbers
                readonly property bool urgent: modelData.urgent && !on
                readonly property color ink: on ? Theme.barAccent : urgent || busy || area.containsMouse ? ws.tone : Qt.alpha(ws.dim, 0.75)
                // the same room at both ends; a capsule is never a circle, so a lone number doesn't look like a badge
                readonly property int least: on || busy ? Math.round(ws.size * 1.35) : ws.size

                implicitWidth: ws.vertical ? ws.size : Math.max(least, content.implicitWidth + 2 * Theme.spaceS)
                implicitHeight: !ws.vertical ? ws.size : Math.max(least, content.implicitHeight + 2 * Theme.spaceS)
                scale: area.pressed ? Theme.pressScale : 1
                Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }
                Behavior on implicitWidth { enabled: Theme.animate && !ws.vertical; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
                Behavior on implicitHeight { enabled: Theme.animate && ws.vertical; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }

                Rectangle {   // the capsule: only where there are apps, or under the pointer
                    anchors.fill: parent
                    z: -1
                    radius: ws.round(ws.size)
                    color: Qt.alpha(ws.tone, cell.on ? (area.containsMouse ? 0.08 : 0) : area.containsMouse ? 0.18 : cell.busy ? 0.08 : 0)
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                }
                Rectangle {   // needs attention
                    visible: cell.urgent
                    anchors.fill: parent
                    z: -1
                    radius: ws.round(ws.size)
                    color: Qt.alpha(Theme.warning, 0.3)
                    border { width: 1.5; color: Theme.warning }
                    SequentialAnimation on opacity {
                        running: cell.urgent && Theme.animate
                        loops: 4
                        NumberAnimation { to: 0.5; duration: Theme.pulse; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: Theme.pulse; easing.type: Easing.InOutSine }
                    }
                }
                Grid {
                    id: content
                    anchors.centerIn: parent
                    columns: ws.vertical ? 1 : Math.max(1, visibleChildren.filter(c => c.width > 0).length)   // no more than there are: spare ones add spacing
                    spacing: Theme.spaceXs
                    verticalItemAlignment: Grid.AlignVCenter
                    horizontalItemAlignment: Grid.AlignHCenter
                    Text {
                        visible: cell.number
                        text: String(cell.modelData.id)
                        color: cell.ink
                        font { family: Theme.font; pixelSize: Theme.fontLabel; weight: cell.on ? Font.Bold : cell.busy ? Font.DemiBold : Font.Medium; features: { "tnum": 1 } }
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    }
                    Rectangle {   // numbers off and no icons: a dot, only a ring when empty
                        visible: !cell.number && !cell.icons
                        readonly property bool full: cell.busy || cell.on
                        width: Theme.spaceS; height: width; radius: ws.round(width)
                        color: full ? cell.ink : "transparent"
                        border { width: full ? 0 : 1.5; color: cell.ink }
                    }
                    Repeater {
                        model: cell.icons ? cell.tops.slice(0, ws.maxIcons) : []
                        IconImage {
                            required property string modelData
                            implicitSize: Theme.glyph
                            opacity: cell.on || cell.urgent || area.containsMouse ? 1 : 0.8
                            source: Quickshell.iconPath(DesktopEntries.heuristicLookup(modelData)?.icon ?? "", "application-x-executable")
                        }
                    }
                    Text {   // more apps than icons
                        visible: cell.icons && cell.tops.length > ws.maxIcons
                        text: "+" + (cell.tops.length - ws.maxIcons)
                        color: ws.dim
                        font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold }
                    }
                }
                MouseArea {
                    id: area
                    Accessible.role: Accessible.Button
                    Accessible.name: "Workspace " + cell.modelData.id + (cell.on ? ", current" : cell.urgent ? ", needs attention" : cell.busy ? "" : ", empty")
                    Accessible.onPressAction: cell.modelData.activate()
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: cell.modelData.activate()
                    onWheel: w => ws.step(w.angleDelta.y)
                }
                ToolTipText { shown: area.containsMouse; text: ws.tip(cell.modelData) }
            }
        }

        Item {   // new workspace
            visible: ws.adds
            implicitWidth: ws.size; implicitHeight: ws.size
            Rectangle {
                anchors.fill: parent
                radius: ws.round(width)
                scale: addArea.pressed ? Theme.pressScale : 1
                color: addArea.containsMouse ? Qt.alpha(ws.tone, 0.18) : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.animFast } }
            }
            Text {
                anchors.centerIn: parent
                text: "\u{F0415}"
                color: addArea.containsMouse ? ws.tone : Qt.alpha(ws.dim, 0.75)
                font { family: Theme.iconFont; pixelSize: Theme.glyphS }
            }
            MouseArea {
                id: addArea
                Accessible.role: Accessible.Button
                Accessible.name: "New workspace"
                Accessible.onPressAction: ws.addOne()
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ws.addOne()
                onWheel: w => ws.step(w.angleDelta.y)
            }
            ToolTipText { shown: addArea.containsMouse; text: "New workspace" }
        }
    }
}
