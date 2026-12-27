import QtQuick
import qs

// Storage. Small: the fullest disk. Wide: up to three of them. The boot partition is not yours to fill, so it stays out.
WidgetBody {
    id: b
    readonly property var disks: Array.from(Metrics.data.disk ?? []).filter(d => !/^\/(boot|efi)/.test(d.mount)).sort((x, y) => y.pct - x.pct)
    readonly property var first: disks[0] ?? null
    function nameOf(d) { return d.mount === "/" ? "System" : d.mount === "/home" ? "Home" : d.mount.split("/").pop() }
    function room(d) { const free = d.total - d.used; return (free >= 1000 ? (free / 1000).toFixed(1) + " TB" : Math.round(free) + " GB") + " free" }
    function toneOf(d) { return !d ? tone : d.pct >= 95 ? Theme.error : d.pct >= 85 ? Theme.warning : tone }
    readings: ["disk"]
    opens: "Open Storage"
    function go() { Widgets.close(); SettingsApp.show("storage") }
    WidgetRing {
        visible: b.tiny
        anchors.centerIn: parent
        width: b.width - b.pad * 2
        value: (b.first?.pct ?? 0) / 100 * b.wake
        tone: b.toneOf(b.first)
        Column {
            anchors.centerIn: parent
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\u{F02CA}"; color: Theme.text; font { family: Theme.iconFont; pixelSize: Theme.glyph } }
            WidgetLabel { anchors.horizontalCenter: parent.horizontalCenter; text: (b.first?.pct ?? 0) + "%"; font.weight: Font.Bold }
        }
    }
    WidgetHead { id: head; visible: !b.tiny; anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.pad } glyph: "\u{F02CA}"; title: b.wide ? "Storage" : b.first ? b.nameOf(b.first) : "Storage"; tone: b.tone }
    // ---- square: free room as the big figure, over blocks that fill
    Column {
        visible: b.cols === 2 && b.first !== null
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: b.pad }
        spacing: Theme.spaceS
        Column {
            width: parent.width
            WidgetLabel { look: "figure"; text: b.first ? b.room(b.first).replace(" free", "") : ""; font { pixelSize: Theme.fontDisplay + 8; weight: Font.Bold } }
            WidgetLabel { look: "caption"; text: b.first ? "free, " + b.first.pct + "% used" : "" }
        }
        Grid {
            id: blocks
            columns: 10; spacing: 3
            Repeater {
                model: 30
                Rectangle {
                    required property int index
                    width: (b.width - b.pad * 2 - 27) / 10; height: width; radius: Theme.radius === 0 ? 0 : 3
                    color: index < Math.round((b.first?.pct ?? 0) * 0.3 * b.wake) ? b.toneOf(b.first) : Qt.alpha(b.tone, 0.18)
                }
            }
        }
    }
    Column {
        visible: b.wide
        anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; margins: b.pad }
        spacing: Theme.spaceM
        WidgetLabel {   // one disk: its free room large, over the bar
            visible: b.disks.length === 1
            look: "figure"; text: b.first ? b.room(b.first) : ""
            font { pixelSize: Theme.fontHero; weight: Font.Bold }
        }
        Repeater {
            model: b.wide ? b.disks.slice(0, 3) : []
            Column {
                id: disk
                required property var modelData
                width: parent.width
                spacing: Theme.spaceXs + 1
                Item {
                    width: parent.width; height: name.implicitHeight
                    WidgetLabel { id: name; text: b.nameOf(disk.modelData); font.weight: Font.DemiBold }
                    WidgetLabel { anchors { right: parent.right; baseline: name.baseline } look: "caption"; text: disk.modelData.pct + "% used" + (b.disks.length > 1 ? ", " + b.room(disk.modelData) : "") }
                }
                Rectangle { width: parent.width; height: b.disks.length === 1 ? Theme.spaceXl : Theme.spaceM; radius: Theme.radius === 0 ? 0 : height / 2; color: Qt.alpha(b.tone, 0.18)
                    Rectangle { width: Math.max(height, parent.width * disk.modelData.pct / 100 * b.wake); height: parent.height; radius: parent.radius; color: b.toneOf(disk.modelData) } }
            }
        }
    }
}
