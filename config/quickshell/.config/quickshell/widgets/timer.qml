import QtQuick
import qs

// Timer: a ring that runs out. Click it to start or pause; the wheel or the buttons set the minutes. It rings as a
// notification, with the panel closed too (WidgetData).
WidgetBody {
    id: b
    readonly property bool idle: !WidgetData.running && WidgetData.left === 0
    WidgetRing {
        id: ring
        x: b.pad; y: b.pad
        width: b.height - b.pad * 2
        thick: Math.round(width * 0.075)
        tone: WidgetData.running || b.idle ? b.tone : Theme.subtext
        value: WidgetData.remaining / (WidgetData.length * 60000) * b.wake
        WidgetRow {
            anchors { fill: parent; margins: ring.thick + 3 }
            radius: Theme.radius === 0 ? 0 : width / 2
            label: (WidgetData.running ? "Pause" : "Start") + " the timer, " + WidgetData.clock
            onClicked: if (WidgetData.running) WidgetData.pause(); else WidgetData.start()
            Column {
                anchors.centerIn: parent
                WidgetLabel { anchors.horizontalCenter: parent.horizontalCenter; look: "figure"; text: WidgetData.clock; font { pixelSize: Math.round(ring.width * (WidgetData.clock.length > 5 ? 0.17 : 0.24)); weight: Font.Bold } }
                WidgetLabel { visible: !b.tiny; anchors.horizontalCenter: parent.horizontalCenter; look: "caption"; text: WidgetData.running ? "Pause" : b.idle ? "Start" : "Resume" }
            }
        }
        WheelHandler { enabled: b.idle; onWheel: e => WidgetData.setLength(WidgetData.length + (e.angleDelta.y > 0 ? 1 : -1)) }
    }
    Column {
        visible: b.wide
        anchors { left: ring.right; leftMargin: b.pad; right: parent.right; rightMargin: b.pad; verticalCenter: parent.verticalCenter }
        spacing: Theme.spaceS
        WidgetLabel { look: "title"; text: b.idle ? "Timer" : WidgetData.running ? "Rings at " + Sys.time(new Date(WidgetData.endsAt)) : "Paused" }
        Grid {
            columns: 2; spacing: Theme.spaceS
            Repeater {
                model: b.idle ? [5, 10, 25, 45] : []
                Option { required property int modelData; text: modelData + " min"; on: WidgetData.length === modelData; onClicked: WidgetData.setLength(modelData) }
            }
        }
        Option { visible: !b.idle; text: "Stop"; onClicked: WidgetData.stop() }
    }
    component Option: WidgetRow {
        id: option
        property string text
        property bool on: false
        radius: Theme.radius
        width: (b.width - ring.width - b.pad * 3 - Theme.spaceS) / 2; height: Math.max(Theme.controlHeight + Theme.spaceS, Theme.hit)
        color: on ? b.tone : lit ? Theme.fillHover : Theme.fill
        label: text
        WidgetLabel { anchors.centerIn: parent; text: option.text; color: option.on ? Theme.base : Theme.text }
    }
}
