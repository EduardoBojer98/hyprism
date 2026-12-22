import QtQuick

// A button that starts a search, with a turning icon beside it while the search runs.
Row {
    id: rb
    property bool busy: false
    property string text: "Refresh"
    property string busyText: "Searching…"
    property bool canStop: false   // the button stops a running search; otherwise it waits
    signal clicked()
    spacing: 10

    Text {
        anchors.verticalCenter: parent.verticalCenter
        opacity: rb.busy ? 1 : 0
        text: "\u{F0450}"
        color: Theme.accent
        font { family: Theme.iconFont; pixelSize: Theme.glyph }
        RotationAnimation on rotation { running: rb.busy && Theme.moves; from: 0; to: 360; duration: Theme.pulse * 2; loops: Animation.Infinite }
    }
    PillButton { text: rb.busy ? rb.busyText : rb.text; enabled: !rb.busy || rb.canStop; onClicked: rb.clicked() }
}
