import QtQuick
import qs

// Quick controls: switches as round buttons, lit when on, and in the wide one the volume and the brightness.
WidgetBody {
    id: b
    readonly property var wanted: [{ id: "wifi-toggle", name: "Wi-Fi", hue: 205 }, { id: "bt", name: "Bluetooth", hue: 225 }, { id: "nightlight", name: "Night Light", hue: 35 }, { id: "darkmode", name: "Dark", hue: 262 },
                                   { id: "dnd", name: "Quiet", hue: 330 }, { id: "caffeine", name: "Awake", hue: 24 }, { id: "airplane", name: "Airplane", hue: 190 }]
    readonly property int fits: wide ? 5 : 4
    readonly property var list: wanted.filter(w => Actions.available(Actions.get(w.id))).slice(0, fits)
    onLiveChanged: if (live) Sys.readBrightness()
    Grid {
        id: grid
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.wide ? Theme.spaceM : Theme.spaceS }
        columns: b.wide ? b.fits : 2
        Repeater {
            model: b.list
            WidgetRow {
                id: one
                required property var modelData
                readonly property var action: Actions.get(modelData.id)
                readonly property bool on: Actions.isOn(action)
                readonly property color hue: Theme.hue(modelData.hue)
                width: grid.width / grid.columns
                height: b.cols === 2 ? (b.height - Theme.spaceS * 2) / 2 : b.card.panel.unit - Theme.spaceM * 2
                color: "transparent"
                label: modelData.name + (on ? ", on" : ", off")
                onClicked: Actions.run(action.id)
                Column {
                    anchors.centerIn: parent
                    width: parent.width
                    spacing: Theme.spaceXs
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.round(one.height - said.implicitHeight - Theme.spaceS); height: width; radius: Theme.radius === 0 ? 0 : width / 2
                        color: one.on ? one.hue : one.lit ? Theme.fillActive : Theme.fillHover
                        scale: one.lit && Theme.moves ? 1.06 : 1
                        Behavior on color { ColorAnimation { duration: Theme.anim } }
                        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }
                        Text { anchors.centerIn: parent; text: one.action?.icon ?? ""; color: one.on ? Theme.base : Theme.text; font { family: Theme.iconFont; pixelSize: Theme.iconMedium } }
                    }
                    WidgetLabel { id: said; width: parent.width; horizontalAlignment: Text.AlignHCenter; look: "caption"; text: one.modelData.name; color: one.on ? Theme.text : Theme.subtext }
                }
            }
        }
    }
    Column {
        visible: b.wide && b.rows > 1
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: b.pad }
        spacing: Theme.spaceS
        Slider { width: parent.width; accessibleName: "Volume"; icon: Sys.muted ? "\u{F075F}" : "\u{F057E}"; value: Sys.muted ? 0 : Sys.volume; onMoved: v => { const a = Sys.sink?.audio; if (a) { a.muted = false; a.volume = v } } onIconClicked: Sys.toggleMute() }
        Slider { visible: Sys.brightness >= 0; width: parent.width; accessibleName: "Brightness"; icon: "\u{F00DF}"; value: Sys.brightness / 100; onMoved: v => Sys.setBrightness(v * 100) }
    }
}
