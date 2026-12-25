import QtQuick

// Settings > Control Center edits the panel on the panel itself: while the panel's `host` has an `editor` (the Settings
// page), one of these lies over each piece. Click picks the piece (its options show beside the panel), a drag moves it
// among its kind, and the real control underneath stays untouched. Outside Settings it is an empty Loader.
//   cc-tile   a tile, large or small          cc-row       a whole row of the panel (`under` its own pieces, with a grip)
//   cc-part   a piece of the top block        cc-shortcut  a button in the foot        cc-head  the head (never moves)
Loader {
    id: at
    required property Item over        // what it covers
    property var host: null
    property string kind: "cc-tile"
    property var what: ""              // the piece's id (a shortcut: its place)
    property string name
    property string glyph
    property bool under: false         // its own pieces lie on top: grab it by the grip or the room around them
    property real radius: Theme.radiusLarge
    x: over?.x ?? 0; y: over?.y ?? 0; z: under ? -1 : 50   // `over` can be gone for a moment while its row is made again
    width: over?.width ?? 0; height: over?.height ?? 0
    visible: active && (over?.visible ?? false)
    active: (host?.editor ?? null) !== null

    sourceComponent: Item {   // a Loader sizes its item, and the piece is larger than what it covers
        DragItem {
            id: piece
            readonly property var editor: at.host.editor
            readonly property bool vertical: at.kind === "cc-row"
            readonly property bool picked: editor?.pick?.kind === at.kind && editor?.pick?.id === at.what
            readonly property int out: at.under || at.kind === "cc-tile" ? 5 : 0
            readonly property int grip: vertical ? ControlCenter.pad : out   // a row reaches to the panel's edge, for its grip
            x: -grip; y: -out
            width: at.width + grip + out; height: at.height + out * 2
            key: at.kind
            payload: at.what
            floatOn: editor?.floatOn ?? null
            draggable: at.kind !== "cc-head"
            radius: at.radius
            onClicked: { forceActiveFocus(); editor.choose(at.kind, at.what) }

            activeFocusOnTab: true
            Keys.onLeftPressed: if (!vertical) editor.nudge(at.kind, at.what, -1)
            Keys.onRightPressed: if (!vertical) editor.nudge(at.kind, at.what, 1)
            Keys.onUpPressed: if (vertical) editor.nudge(at.kind, at.what, -1)
            Keys.onDownPressed: if (vertical) editor.nudge(at.kind, at.what, 1)
            Keys.onSpacePressed: editor.choose(at.kind, at.what)
            Keys.onReturnPressed: editor.choose(at.kind, at.what)
            Keys.onDeletePressed: editor.remove(at.kind, at.what)
            // the row is made again after a move, so the moved piece takes the focus back
            Component.onCompleted: if (editor.refocus === at.kind + ":" + at.what) { forceActiveFocus(); editor.refocus = "" }
            Accessible.role: Accessible.Button
            Accessible.name: at.name
            Accessible.description: "Enter shows its options, the arrow keys move it, Delete takes it off the panel"
            Accessible.onPressAction: editor.choose(at.kind, at.what)

            Rectangle {
                visible: !piece.dragging
                anchors { fill: parent; leftMargin: piece.grip - piece.out }
                radius: piece.radius
                color: piece.picked && at.kind === "cc-tile" ? Theme.accentWash : "transparent"
                border { width: piece.picked ? 2 : 1; color: piece.picked ? Theme.accent : piece.hovered || piece.activeFocus ? Theme.strokeStrong : "transparent" }
            }
            Text {   // the grip of a whole row, in the panel's own edge
                visible: piece.vertical && !piece.dragging
                anchors { left: parent.left; leftMargin: 1; verticalCenter: parent.verticalCenter }
                text: "\u{F01DD}"
                color: piece.picked ? Theme.accent : piece.hovered ? Theme.text : Theme.muted
                font { family: Theme.iconFont; pixelSize: Theme.glyphS }
            }
            Column {   // while it is carried: what it is
                visible: piece.dragging
                anchors.centerIn: parent
                spacing: 2
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: at.glyph; color: Theme.accent; font { family: Theme.iconFont; pixelSize: Theme.glyphL } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: at.name; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold } }
            }
            DropSpot {
                anchors.fill: parent
                enabled: piece.draggable && !piece.dragging
                key: at.kind; owner: piece; vertical: piece.vertical
                onPlaced: (id, after) => piece.editor.placed(at.kind, id, at.what, after)
            }
        }
    }
}
