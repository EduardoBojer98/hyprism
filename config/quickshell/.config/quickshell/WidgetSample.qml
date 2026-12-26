import Quickshell.Widgets
import QtQuick

// A dock widget drawn live but not on the dock (Settings > Dock): dock/<id>.qml with just enough of a dock around it.
// It has no clicks of its own; what holds it decides.
ClippingRectangle {
    id: sample
    required property string modelData       // the widget's id
    property real s: 48
    property bool lit: false                 // plays the hover
    property real kick: 1
    readonly property var dock: ({ ink: Theme.text, ds: Theme.dockStyle, shape: Theme.radius === 0 ? "block" : "tile", screen: null })
    function opt(k) { return Config.dock.widgetOptions?.[modelData]?.[k] ?? (Theme.dockWidgets[modelData]?.options ?? []).map(o => o.key === k ? o.def ?? o.values?.[0] : undefined).find(v => v !== undefined) }
    function beside() {}
    width: s; height: s
    radius: Theme.radius === 0 ? 0 : Math.round(s * 0.27)
    color: Theme.fill
    onLitChanged: if (lit && Theme.moves) kicker.restart()
    NumberAnimation { id: kicker; target: sample; property: "kick"; from: 0; to: 1; duration: Theme.pulse; easing.type: Theme.easing }
    Loader {
        id: body
        anchors.fill: parent
        visible: item?.shown ?? false
        Component.onCompleted: setSource("dock/" + sample.modelData + ".qml", { w: sample })
    }
    Text {   // nothing to show now (nothing playing, no city)
        visible: !body.visible
        anchors.centerIn: parent
        text: ({ media: "\u{F075A}", weather: "\u{F0595}", battery: "\u{F0079}", volume: "\u{F057E}" })[sample.modelData] ?? "\u{F056E}"
        color: Theme.subtext
        font { family: Theme.iconFont; pixelSize: Math.round(sample.s * 0.5) }
    }
}
