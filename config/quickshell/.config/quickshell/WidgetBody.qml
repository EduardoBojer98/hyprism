import QtQuick

// What one widget of the panel shows (widgets/<id>.qml), on the tile WidgetCard.qml gives it.
//   size       "s" (one cell), "m" (two side by side), "l" (two by two)
//   live       the panel can be seen: anything that reads or ticks runs only then
//   readings   Metrics ids it needs while live
//   opens      what a click on the tile does, in words ("" = nothing); go() does it
//   ground     the tile's colour
Item {
    id: body
    required property var card
    readonly property string size: card.size
    readonly property bool wide: size !== "s"
    readonly property bool tall: size === "l"
    readonly property bool live: card.panel.live
    readonly property int pad: Theme.spaceM + 2
    property color ground: Theme.glassStrong
    property string opens: ""
    function go() {}
    property var readings: []
    property bool asking: false
    function ask(on) {
        if (on === asking || !readings.length) return
        asking = on
        if (on) Metrics.want(readings, 2); else Metrics.unwant(readings, 2)
    }
    onLiveChanged: ask(live)
    Component.onCompleted: ask(live)
    Component.onDestruction: ask(false)
}
