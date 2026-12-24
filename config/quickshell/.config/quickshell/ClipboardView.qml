import QtQuick

// The clipboard history list, under day headings with the pins on top. Used by the Super+V popup and inside
// Spotlight. Keyboard handling stays with the owner, through up() / down() / paste() / remove() / pin() / expand().
Item {
    id: view
    readonly property var current: Clipboard.shown[list.currentIndex] ?? null
    readonly property alias list: list
    property bool plain: false   // inside the launcher: rows on the sheet, not a box each

    function up() { list.decrementCurrentIndex() }
    function down() { list.incrementCurrentIndex() }
    function reset() { list.currentIndex = 0; list.positionViewAtBeginning() }
    function paste() { if (current) Clipboard.paste(current) }
    function remove() { if (current) Clipboard.run(["delete", current.id]) }
    function pin() { if (current) Clipboard.run([current.pinned ? "unpin" : "pin", current.id]) }
    function expand() { if (current) Clipboard.expandedId = Clipboard.expandedId === current.id ? "" : current.id }

    ListView {
        id: list
        anchors.fill: parent
        clip: true
        spacing: Theme.spaceXs
        model: Clipboard.shown
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: Theme.animFast
        delegate: ClipboardRow {
            required property var modelData
            required property int index
            width: list.width
            entry: modelData
            current: ListView.isCurrentItem
            plain: view.plain
            onPointed: list.currentIndex = index
            onHeightChanged: if (expanded && ListView.isCurrentItem) Qt.callLater(() => list.positionViewAtIndex(index, ListView.Contain))   // opened: all of it in view
        }
    }
    Column {
        anchors.centerIn: parent
        visible: list.count === 0
        spacing: Theme.spaceS
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Config.clipboard.paused ? "\u{F03E4}" : Clipboard.filter ? "\u{F0349}" : "\u{F0147}"
            color: Theme.muted
            font { family: Theme.iconFont; pixelSize: Theme.iconMedium }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Clipboard.filter ? "Nothing matches" : Config.clipboard.paused ? "History is paused" : "Copy something and it shows up here"
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontSize }
        }
    }
    MoreBelow { flick: list; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }
}
