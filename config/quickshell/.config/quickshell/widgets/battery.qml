import QtQuick
import qs

// Batteries: this computer, connected Bluetooth devices that tell theirs, and your phone. Small: the first of them.
WidgetBody {
    id: b
    readonly property var list: {
        const out = Sys.hasBattery ? [{ name: "Laptop", glyph: "\u{F0322}", part: Sys.batteryPct / 100, charging: Sys.charging }] : []
        for (const d of Sys.adapter?.devices.values ?? []) if (d.connected && d.batteryAvailable) out.push({ name: d.name, glyph: Sys.btGlyph(d.icon), part: d.battery, charging: false })
        const p = Phone.phone
        if (Phone.ready && p?.charge >= 0) out.push({ name: p.name, glyph: "\u{F011C}", part: p.charge / 100, charging: p.charging === true })
        return out.slice(0, 4)
    }
    function tone(d) { return d.charging ? Theme.success : d.part <= 0.2 ? Theme.error : Theme.accent }
    opens: "Open Battery & Power"
    function go() { Widgets.close(); SettingsApp.show("power") }
    property bool watching: false
    function watch(on) { if (on !== watching) { watching = on; Phone.watch(on) } }
    onLiveChanged: watch(live)
    Component.onCompleted: watch(live)
    Component.onDestruction: watch(false)

    WidgetLabel { visible: b.list.length === 0; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: b.pad } look: "caption"; wrapMode: Text.Wrap; text: "No battery here. Bluetooth devices and your phone show up once they are connected." }
    Row {
        id: row
        anchors { fill: parent; margins: b.pad; bottomMargin: Theme.spaceS }
        readonly property int places: b.wide ? Math.max(3, b.list.length) : 1
        Repeater {
            model: b.wide ? b.list : b.list.slice(0, 1)
            Column {
                id: one
                required property var modelData
                anchors.verticalCenter: parent.verticalCenter
                width: row.width / row.places
                spacing: Theme.spaceXs
                WidgetRing {
                    id: ring
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(one.width - Theme.spaceS, row.height - name.height - pct.height - parent.spacing)
                    value: one.modelData.part
                    tone: b.tone(one.modelData)
                    Text { anchors.centerIn: parent; text: one.modelData.charging ? "\u{F140B}" : one.modelData.glyph; color: Theme.text; font { family: Theme.iconFont; pixelSize: Math.round(ring.width * 0.36) } }
                }
                WidgetLabel { id: pct; anchors.horizontalCenter: parent.horizontalCenter; look: "title"; text: Math.round(one.modelData.part * 100) + "%" }
                WidgetLabel { id: name; width: parent.width; horizontalAlignment: Text.AlignHCenter; look: "caption"; text: one.modelData.name; topPadding: -Theme.spaceXs }
            }
        }
    }
}
