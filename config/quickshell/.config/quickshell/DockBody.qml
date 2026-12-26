import QtQuick

// What one dock widget draws and does (dock/<id>.qml), inside the frame DockWidget.qml gives it. It fills the tile, which
// clips it to its rounded corners. To add one: a file here and a row in Theme.dockWidgets.
//   shown      false takes it off the dock for now (nothing playing)
//   tip        the tooltip, and its name for a screen reader
//   alert      a red rim
//   badge      a short count in the corner, in badgeTone
Item {
    required property var w                 // the frame: w.opt(key), w.lit, w.kick, w.beside()
    readonly property var dock: w.dock
    readonly property real s: w.s           // the tile's side
    readonly property color ink: dock.ink
    readonly property color paper: dock.ds.fill === "ink" ? Theme.text : Theme.base   // what the ink is written on
    property bool shown: true
    property string tip: ""
    property bool alert: false
    property string badge: ""
    property color badgeTone: Theme.accent
    function primary() {}                   // click, Enter
    function secondary() {}                 // right-click, Menu
    function scrolled(delta) {}

    component Figure: Text {   // a number
        font { family: Theme.font; weight: Font.DemiBold; features: { "tnum": 1 } }
    }
    component Glyph: Text { font.family: Theme.iconFont }
}
