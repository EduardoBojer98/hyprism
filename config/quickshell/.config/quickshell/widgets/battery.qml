import QtQuick
import qs

// Batteries: this computer, connected Bluetooth devices that tell theirs, and your phone. Square: the first as a filled
// cell; one row: up to four side by side; wide: rings with their names.
WidgetBody {
    id: b
    readonly property var list: {
        const out = Sys.hasBattery ? [{ name: "Laptop", glyph: "\u{F0322}", part: Sys.batteryPct / 100, charging: Sys.charging }] : []
        for (const d of Sys.adapter?.devices.values ?? []) if (d.connected && d.batteryAvailable) out.push({ name: d.name, glyph: Sys.btGlyph(d.icon), part: d.battery, charging: false })
        const p = Phone.phone
        if (Phone.ready && p?.charge >= 0) out.push({ name: p.name, glyph: "\u{F011C}", part: p.charge / 100, charging: p.charging === true })
        return out.slice(0, 4)
    }
    readonly property var first: list[0] ?? null
    function toneOf(d) { return d.part <= 0.2 && !d.charging ? Theme.error : d.part <= 0.4 && !d.charging ? Theme.warning : tone }
    function span(s) { return Math.floor(s / 3600) + " h " + Math.round(s % 3600 / 60) + " min" }
    readonly property string remains: !Sys.hasBattery ? "" : Sys.charging ? (Sys.battery.timeToFull > 0 ? "Full in " + span(Sys.battery.timeToFull) : "Charging")
                                 : Sys.plugged ? "Plugged in" : Sys.battery.timeToEmpty > 0 ? span(Sys.battery.timeToEmpty) + " left" : "On battery"
    opens: "Open Battery & Power"
    function go() { Widgets.close(); SettingsApp.show("power") }
    property bool watching: false
    function watch(on) { if (on !== watching) { watching = on; Phone.watch(on) } }
    onLiveChanged: watch(live)
    Component.onCompleted: watch(live)
    Component.onDestruction: watch(false)

    WidgetLabel { visible: b.list.length === 0; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: b.pad } look: "caption"; wrapMode: Text.Wrap; maximumLineCount: b.tiny ? 3 : 5; text: b.tiny ? "No battery" : "No battery here. Bluetooth devices and your phone show up once they are connected." }
    // ---- one cell
    WidgetRing {
        visible: b.tiny && b.first !== null
        anchors.centerIn: parent
        width: b.width - b.pad * 2
        value: (b.first?.part ?? 0) * b.wake
        tone: b.first ? b.toneOf(b.first) : b.tone
        Column {
            anchors.centerIn: parent
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: b.first?.charging ? "\u{F140B}" : b.first?.glyph ?? ""; color: Theme.text; font { family: Theme.iconFont; pixelSize: Theme.glyph } }
            WidgetLabel { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round((b.first?.part ?? 0) * 100) + "%"; font.weight: Font.Bold }
        }
    }
    // ---- square: the tile itself fills up
    Item {
        visible: b.cols === 2 && b.first !== null
        anchors.fill: parent
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: parent.height * (b.first?.part ?? 0) * b.wake
            gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(b.first ? b.toneOf(b.first) : b.tone, 0.62) } GradientStop { position: 1; color: Qt.alpha(b.first ? b.toneOf(b.first) : b.tone, 0.24) } }
            Rectangle { width: parent.width; height: 2; color: b.first ? b.toneOf(b.first) : b.tone }
        }
        WidgetHead { anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.pad } glyph: b.first?.charging ? "\u{F140B}" : b.first?.glyph ?? ""; title: b.first?.name ?? ""; tone: Theme.text }
        Column {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: b.pad; bottomMargin: b.pad - 4 }
            WidgetLabel { look: "figure"; text: Math.round((b.first?.part ?? 0) * 100) + "%"; font { pixelSize: Theme.fontHero; weight: Font.Bold } }
            WidgetLabel { visible: text !== "" && b.first?.name === "Laptop"; width: parent.width; text: b.remains }
        }
    }
    // ---- side by side
    Row {
        id: row
        visible: b.wide
        anchors { fill: parent; margins: b.pad; topMargin: b.rows === 1 ? Theme.spaceS : b.pad; bottomMargin: b.rows === 1 ? Theme.spaceS : b.pad }
        readonly property bool alone: b.list.length === 1
        Repeater {
            model: b.wide ? b.list : []
            Item {
                id: one
                required property var modelData
                readonly property bool beside: b.rows === 1 && b.list.length < 4 || row.alone   // the words beside the ring, not under it
                width: row.width / Math.max(1, b.list.length); height: row.height
                WidgetRing {
                    id: ring
                    x: one.beside ? 0 : (parent.width - width) / 2
                    y: one.beside ? (parent.height - height) / 2 : 0
                    width: one.beside ? Math.min(one.height, one.width * 0.5) : Math.min(one.width - Theme.spaceS, one.height - words.height - Theme.spaceXs)
                    value: one.modelData.part * b.wake
                    tone: b.toneOf(one.modelData)
                    Text { anchors.centerIn: parent; text: one.modelData.charging ? "\u{F140B}" : one.modelData.glyph; color: Theme.text; font { family: Theme.iconFont; pixelSize: Math.round(ring.width * 0.36) } }
                }
                Column {
                    id: words
                    x: one.beside ? ring.width + Theme.spaceM : 0
                    y: one.beside ? (parent.height - height) / 2 : ring.height + Theme.spaceXs
                    width: parent.width - x
                    WidgetLabel { width: parent.width; horizontalAlignment: one.beside ? Text.AlignLeft : Text.AlignHCenter; look: one.beside ? "figure" : "title"; text: Math.round(one.modelData.part * 100) + "%"; font { pixelSize: row.alone && b.rows > 1 ? Theme.fontHero : one.beside ? Theme.fontHeading : Theme.fontTitle; weight: Font.Bold } }
                    WidgetLabel { width: parent.width; horizontalAlignment: one.beside ? Text.AlignLeft : Text.AlignHCenter; look: "caption"; text: row.alone && b.remains ? one.modelData.name + ", " + b.remains.toLowerCase() : one.modelData.name }
                }
            }
        }
    }
}
