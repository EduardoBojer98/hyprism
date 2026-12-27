import QtQuick
import Quickshell.Io
import qs

// World clock: up to four places (Settings > Widgets), a light dial where it is day and a dark one where it is night. Large:
// a line for each, with where the sun is in their day.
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
    function go() { Widgets.close(); SettingsApp.show("widgets"); SettingsApp.landOn("World clock") }
    function timeAt(zone) { return new Date(Sys.now.getTime() + ((offsets[zone] ?? here) - here) * 60000) }   // their time on this clock
    function apart(zone) {
        if (offsets[zone] === undefined) return "Unknown place"
        const ahead = offsets[zone] - here, turn = Calendar.daysBetween(Sys.now, timeAt(zone))
        return ahead === 0 ? "Same time" : (ahead > 0 ? "+" : "\u2212") + (Math.abs(ahead) / 60).toFixed(2).replace(/\.?0+$/, "") + " h" + (turn > 0 ? ", tomorrow" : turn < 0 ? ", yesterday" : "")
    }
    function isDay(d) { return d.getHours() >= 7 && d.getHours() < 19 }
    function nameOf(zone) { return zone.split("/").pop().replace(/_/g, " ") }
    WidgetLabel { visible: b.zones.length === 0; anchors.centerIn: parent; look: "caption"; text: "Click to choose places" }
    Row {
        id: row
        visible: !b.tall
        anchors { fill: parent; margins: Theme.spaceS; topMargin: b.pad }
        Repeater {
            model: b.tall ? [] : b.zones
            Item {
                id: place
                required property string modelData
                readonly property date then: b.timeAt(modelData)
                readonly property bool day: b.isDay(then)
                width: row.width / Math.max(3, b.zones.length); height: row.height
                Dial {
                    id: dial
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(place.width - Theme.spaceM, row.height - words.height - Theme.spaceS)
                    face: place.day ? Theme.text : Theme.raised; ink: place.day ? Theme.base : Theme.text
                    border { width: place.day ? 0 : 1; color: b.tone }
                    hours: place.then.getHours(); minutes: place.then.getMinutes()
                    spin: b.wake
                    opacity: b.offsets[place.modelData] !== undefined ? 1 : 0.3
                }
                Column {
                    id: words
                    anchors { top: dial.bottom; topMargin: Theme.spaceXs }
                    width: parent.width
                    WidgetLabel { width: parent.width; horizontalAlignment: Text.AlignHCenter; look: "title"; text: Sys.time(place.then); font.weight: Font.Bold }
                    WidgetLabel { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: b.nameOf(place.modelData) }
                    WidgetLabel { width: parent.width; horizontalAlignment: Text.AlignHCenter; look: "caption"; text: b.apart(place.modelData) }
                }
            }
        }
    }
    Column {
        id: lines
        visible: b.tall
        anchors { fill: parent; margins: b.pad; topMargin: Theme.spaceS; bottomMargin: Theme.spaceS }
        Repeater {
            model: b.tall ? b.zones : []
            Item {
                id: line
                required property string modelData
                readonly property date then: b.timeAt(modelData)
                readonly property real at: (then.getHours() * 60 + then.getMinutes()) / 1440
                width: lines.width; height: lines.height / Math.max(3, b.zones.length)
                Column {
                    anchors { left: parent.left; right: big.left; bottom: sun.top; bottomMargin: Theme.spaceS }
                    WidgetLabel { width: parent.width; look: "title"; text: b.nameOf(line.modelData) }
                    WidgetLabel { width: parent.width; look: "caption"; text: b.apart(line.modelData) }
                }
                WidgetLabel { id: big; anchors { right: parent.right; bottom: sun.top; bottomMargin: Theme.spaceXs } look: "figure"; text: Sys.time(line.then); font { pixelSize: Theme.fontDisplay + 8; weight: Font.Bold } }
                Rectangle {   // their day from midnight to midnight, and where it is now
                    id: sun
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: Theme.spaceM }
                    height: 8; radius: Theme.radius === 0 ? 0 : 4
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.2; color: Qt.alpha(b.tone, 0.35) }
                        GradientStop { position: 0.3; color: Theme.hue(28) }
                        GradientStop { position: 0.5; color: Theme.hue(46) }
                        GradientStop { position: 0.75; color: Theme.hue(330) }
                        GradientStop { position: 0.86; color: Qt.alpha(b.tone, 0.35) }
                    }
                    Rectangle { x: line.at * (parent.width - width); anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; radius: 7; color: Theme.text; border { width: 3; color: Theme.base } }
                }
            }
        }
    }
}
