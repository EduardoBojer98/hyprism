import QtQuick
import QtQuick.Layouts

// The system dropdown's first page: four vitals, one line each for the network, battery and fans, and the busiest apps.
// It fits without scrolling; the rest is on the Details page.
ColumnLayout {
    id: page
    property bool shown: false
    signal close()
    readonly property var d: Sensors.d
    spacing: Theme.spaceM

    PanelPart {
        shown: page.shown; order: 1
        GridLayout {
            width: parent.width
            columns: 2
            columnSpacing: Theme.spaceS; rowSpacing: Theme.spaceS
            SystemTile {   // always there: a part whose tiles all start hidden would never come back
                glyph: "\u{F0EE0}"; title: "Processor"
                value: Metrics.text("cpu"); words: Sensors.loadWord("cpu"); flag: Sensors.flag("cpu"); history: "cpu"
                aside: Sensors.temp("cpu_temp"); asideFlag: Sensors.flag("cpu_temp")
            }
            SystemTile {
                visible: Metrics.has("ram")
                glyph: "\u{F035B}"; title: "Memory"
                value: Metrics.value("ram") + "%"; words: Sensors.gb((page.d.ram?.total ?? 0) - (page.d.ram?.used ?? 0)) + " GB free"
                flag: Sensors.flag("ram"); part: Metrics.value("ram") / 100
            }
            SystemTile {
                visible: Metrics.has(Sensors.g)
                glyph: "\u{F08AE}"; title: "Graphics"
                value: Metrics.text(Sensors.g); words: Sensors.loadWord(Sensors.g); flag: Sensors.flag(Sensors.g); history: Sensors.g
                aside: Sensors.temp(Sensors.g + "_temp"); asideFlag: Sensors.flag(Sensors.g + "_temp")
            }
            SystemTile {
                visible: Metrics.has("disk")
                glyph: "\u{F02CA}"; title: "Storage"
                aside: (Sensors.fullest?.mount ?? "/") === "/" ? "" : Sensors.fullest.mount
                value: Metrics.text("disk"); words: Math.round((Sensors.fullest?.total ?? 0) - (Sensors.fullest?.used ?? 0)) + " GB free"
                flag: Sensors.flag("disk"); part: Metrics.value("disk") / 100
            }
        }
    }

    PanelPart {
        shown: page.shown; order: 2
        ColumnLayout {
            width: parent.width
            spacing: Theme.spaceS
            Line_ {
                visible: Metrics.has("net")
                glyph: "\u{F05A9}"; title: Sys.networkName
                value: "↓ " + Sensors.rate(page.d.net?.down ?? 0) + "   ↑ " + Sensors.rate(page.d.net?.up ?? 0)
                spoken: "Download " + Sensors.rate(page.d.net?.down ?? 0) + ", upload " + Sensors.rate(page.d.net?.up ?? 0)
            }
            Line_ {
                visible: Metrics.has("battery")
                readonly property string state_: page.d.battery?.state ?? ""
                glyph: Sys.batteryGlyph; title: "Battery"
                value: [Metrics.has("battery_time") ? Metrics.text("battery_time") + (state_ === "charging" ? " to full" : " left") : state_.charAt(0).toUpperCase() + state_.slice(1), Metrics.text("battery")].filter(x => x).join(" · ")
            }
            Line_ {
                visible: Metrics.has("fans")
                glyph: "\u{F0210}"; title: (page.d.fans ?? []).length > 1 ? "Fans" : "Fan"
                value: (page.d.fans ?? []).every(f => f <= 0) ? "Off" : (page.d.fans ?? []).map(f => f > 0 ? f : "off").join(" and ") + " rpm"
            }
        }
    }

    PanelPart {
        shown: page.shown; order: 3
        ColumnLayout {
            width: parent.width
            spacing: Theme.spaceM
            SystemSection {   // problems with the desktop itself; absent while there are none
                visible: Sensors.problems.length > 0
                title: "Needs a look"
                value: "Details"; link: true
                onClicked: { Sensors.healthDetails(); page.close() }
                Repeater {
                    model: Sensors.problems
                    Text { required property string modelData; Layout.fillWidth: true; text: "! " + modelData; wrapMode: Text.Wrap; color: Theme.warning; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                }
            }
            SystemSection {
                title: "Busiest apps"
                value: Sensors.taskManager ? "Open " + Sensors.taskManager.name : ""; link: true
                onClicked: { Sensors.openTaskManager(); page.close() }
                SystemApps { apps: Sensors.apps.cpu }
            }
        }
    }

    // one reading on one line: icon, name, figure
    component Line_: RowLayout {
        id: line
        property string glyph
        property string title
        property string value
        property string spoken: value
        Layout.fillWidth: true
        spacing: Theme.spaceS
        Accessible.role: Accessible.StaticText
        Accessible.name: title + ", " + spoken
        Text { Layout.preferredWidth: Theme.fontSize + 5; horizontalAlignment: Text.AlignHCenter; text: line.glyph; color: Theme.subtext; font { family: Theme.iconFont; pixelSize: Theme.fontSize } }
        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: line.title; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel } }
        Text { text: line.value; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } } }
    }
}
