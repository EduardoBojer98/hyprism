import QtQuick
import Quickshell.Io
import qs

// World clock: up to four places (Settings > Widgets), a light dial where it is day and a dark one where it is night.
WidgetBody {
    id: b
    readonly property var zones: Array.from(Config.widgets.clocks).slice(0, 4)
    property var offsets: ({})              // zone -> minutes from UTC; the system knows about summer time
    readonly property int here: -Sys.now.getTimezoneOffset()
    function look() { if (live && zones.length) { reader.running = false; reader.running = true } }
    onLiveChanged: look()
    onZonesChanged: look()
    Component.onCompleted: look()
    Process {
        id: reader
        command: ["sh", "-c", 'for z; do [ -f "/usr/share/zoneinfo/$z" ] && printf "%s %s\\n" "$z" "$(TZ=$z date +%z)"; done', "zones"].concat(b.zones)
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {}
                for (const l of text.trim().split("\n")) { const m = /^(\S+) ([+-])(\d\d)(\d\d)$/.exec(l); if (m) o[m[1]] = (m[2] === "-" ? -1 : 1) * (Number(m[3]) * 60 + Number(m[4])) }
                b.offsets = o
            }
        }
    }
    opens: "Choose the places"
    function go() { Widgets.close(); SettingsApp.show("widgets") }
    WidgetLabel { visible: b.zones.length === 0; anchors.centerIn: parent; look: "caption"; text: "Click to choose places" }
    Row {
        id: row
        anchors { fill: parent; margins: Theme.spaceS; topMargin: b.pad; bottomMargin: Theme.spaceS }
        Repeater {
            model: b.zones
            Column {
                id: place
                required property string modelData
                readonly property bool known: b.offsets[modelData] !== undefined
                readonly property int ahead: known ? b.offsets[modelData] - b.here : 0
                readonly property date then: new Date(Sys.now.getTime() + ahead * 60000)   // their time on this clock
                readonly property bool day: then.getHours() >= 7 && then.getHours() < 19
                anchors.verticalCenter: parent.verticalCenter
                width: row.width / Math.max(3, b.zones.length)
                spacing: 1
                Dial {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(place.width - Theme.spaceM, row.height - words.height - 1)
                    face: place.day ? Theme.text : Theme.raised; ink: place.day ? Theme.base : Theme.text
                    border { width: place.day ? 0 : 1; color: Theme.strokeStrong }
                    hours: place.then.getHours(); minutes: place.then.getMinutes()
                    opacity: place.known ? 1 : 0.3
                }
                Column {
                    id: words
                    width: parent.width
                    topPadding: Theme.spaceXs
                    WidgetLabel { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: place.known ? Sys.time(place.then) : "?"; font.weight: Font.DemiBold }
                    WidgetLabel { width: parent.width; horizontalAlignment: Text.AlignHCenter; look: "caption"; text: place.modelData.split("/").pop().replace(/_/g, " ") }
                    WidgetLabel {
                        readonly property string hours: (place.ahead > 0 ? "+" : "−") + (Math.abs(place.ahead) / 60).toFixed(2).replace(/\.?0+$/, "") + " h"
                        readonly property int turn: Calendar.daysBetween(Sys.now, place.then)
                        width: parent.width; horizontalAlignment: Text.AlignHCenter; look: "caption"; color: Theme.muted
                        text: !place.known ? "Unknown place" : place.ahead === 0 ? "Same time" : hours + (turn > 0 ? ", tomorrow" : turn < 0 ? ", yesterday" : "")
                    }
                }
            }
        }
    }
}
