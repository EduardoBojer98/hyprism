import QtQuick
import qs

// Storage. Small: the fullest disk. Medium: up to three of them. The boot partition is not yours to fill, so it stays out.
WidgetBody {
    id: b
    readonly property var disks: Array.from(Metrics.data.disk ?? []).filter(d => !/^\/(boot|efi)/.test(d.mount)).sort((x, y) => y.pct - x.pct)
    readonly property var first: disks[0] ?? null
    function nameOf(d) { return d.mount === "/" ? "System" : d.mount === "/home" ? "Home" : d.mount.split("/").pop() }
    function room(d) { const free = d.total - d.used; return (free >= 1000 ? (free / 1000).toFixed(1) + " TB" : Math.round(free) + " GB") + " free" }
    function tone(d) { return d.pct >= 95 ? Theme.error : d.pct >= 85 ? Theme.warning : Theme.accent }
    readings: ["disk"]
    opens: "Open Storage"
    function go() { Widgets.close(); SettingsApp.show("storage") }
    Column {
        visible: !b.wide && b.first !== null
        anchors { fill: parent; margins: b.pad; bottomMargin: Theme.spaceS }
        spacing: Theme.spaceXs
        WidgetRing {
            id: ring
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.height - words.height - parent.spacing
            value: (b.first?.pct ?? 0) / 100
            tone: b.first ? b.tone(b.first) : Theme.accent
            WidgetLabel { anchors.centerIn: parent; look: "figure"; text: (b.first?.pct ?? 0) + "%"; font.pixelSize: Theme.fontHeading }
        }
        Column {
            id: words
            width: parent.width
            WidgetLabel { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: b.first ? b.room(b.first) : ""; font.weight: Font.DemiBold }
            WidgetLabel { width: parent.width; horizontalAlignment: Text.AlignHCenter; look: "caption"; text: b.first ? b.nameOf(b.first) + " disk" : "" }
        }
    }
    Column {
        visible: b.wide
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: b.pad }
        spacing: Theme.spaceM
        Repeater {
            model: b.wide ? b.disks.slice(0, 3) : []
            Column {
                id: disk
                required property var modelData
                width: parent.width
                spacing: Theme.spaceXs
                Item {
                    width: parent.width; height: name.implicitHeight
                    WidgetLabel { id: name; text: b.nameOf(disk.modelData); font.weight: Font.DemiBold }
                    WidgetLabel { anchors { right: parent.right; baseline: name.baseline } look: "caption"; text: disk.modelData.pct + "% used, " + b.room(disk.modelData) }
                }
                ClaudeMeter { width: parent.width; height: 7; plain: true; tone: b.tone(disk.modelData); part: disk.modelData.pct / 100 }
            }
        }
    }
}
