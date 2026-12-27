import QtQuick

// What one widget of the panel shows (widgets/<id>.qml), on the tile WidgetCard.qml gives it.
//   size       "4x2": columns by rows; `cols` and `rows` the same as numbers
//   live       the tile can be seen: anything that reads, ticks or moves runs only then
//   wake       0 to 1 while it comes into view: figures and rings grow with it
//   tone       its colour: the light on its ground, its icon and its figures
//   full       it paints the whole tile itself (a sky, a picture): no light on the ground
//   readings   Metrics ids it needs while live
//   opens      what a click on the tile does, in words ("" = nothing); go() does it
Item {
    id: body
    required property var card
    readonly property string size: card.size
    readonly property int cols: Number(size[0])
    readonly property int rows: Number(size[2])
    readonly property bool tiny: cols === 1
    readonly property bool wide: cols === 4
    readonly property bool tall: rows >= 4
    readonly property bool live: card.panel.live
    readonly property int pad: tiny ? Theme.spaceS + 2 : Theme.spaceL
    property color tone: card.info.tone
    property color ground: Theme.glassStrong
    property bool full: false
    property real wake: live ? 1 : 0
    Behavior on wake { enabled: Theme.moves && body.live; NumberAnimation { duration: Theme.pulse; easing.type: Theme.easing } }
    property string opens: ""
    function go() {}
    function settings() { card.panel.edit(); card.panel.picked = card.id_ }   // its own popup, where it stands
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
