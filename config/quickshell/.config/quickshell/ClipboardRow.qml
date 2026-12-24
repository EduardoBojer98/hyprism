import Quickshell.Widgets
import QtQuick
import "ClipKind.js" as ClipKind

// One entry of the clipboard history: a picture of what it is (a thumbnail, the colour itself, or a glyph), the text,
// and when it was copied; the pin and delete buttons take the time's place on the current one. `entry.heading` puts a
// day's name above it. Space or a right click shows the whole of it.
Item {
    id: row
    required property var entry            // from Clipboard.shown
    property bool current: false
    property bool plain: false
    readonly property bool expanded: Clipboard.expandedId === entry.id
    readonly property string type: entry.type
    readonly property var link: type === "link" ? ClipKind.link(entry.preview) : null
    readonly property var files: type === "files" ? entry.preview.trim().split("\n") : []
    readonly property string title: link ? link.host : type === "image" ? "Image"
        : type === "files" ? (expanded ? files : files.slice(0, 2)).map(p => p.split("/").pop()).join("\n") + (!expanded && files.length > 2 ? "\n+" + (files.length - 2) + " more" : "")
        : expanded ? entry.preview.trim() : entry.preview.trim().replace(/\s*\n\s*/g, " ")
    readonly property string sub: link ? link.rest : type === "image" ? entry.mime.replace("image/", "").toUpperCase() + " · " + Clipboard.sizeText(entry.size)
        : type === "files" ? files[0].replace(/\/[^\/]*$/, "") : ""
    signal pointed()
    implicitHeight: card.y + card.height

    Text {
        id: heading
        visible: !!row.entry.heading
        height: visible ? implicitHeight : 0
        leftPadding: Theme.spaceS
        topPadding: Theme.spaceS
        bottomPadding: Theme.spaceXs
        text: row.entry.heading ?? ""
        color: Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold }
    }
    Rectangle {
        id: card
        y: heading.height
        width: parent.width
        height: Math.max(tile.height, words.implicitHeight) + (whole.visible ? whole.height + Theme.spaceS : 0) + Theme.spaceS * 2
        radius: Theme.radiusSmall
        color: row.current ? Theme.accentWash : row.plain ? "transparent" : Theme.fill
        MouseArea {
            id: area
            Accessible.role: Accessible.ListItem
            Accessible.name: [row.type, row.title, row.entry.pinned ? "pinned" : ""].filter(s => s).join(", ")
            Accessible.onPressAction: Clipboard.paste(row.entry)
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPositionChanged: if (!row.current) row.pointed()   // not on entering: rows scrolled under a still pointer would take the selection from the arrows
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) Clipboard.expandedId = row.expanded ? "" : row.entry.id
                else Clipboard.paste(row.entry)
            }
        }

        ClippingRectangle {
            id: tile
            x: Theme.spaceS; y: Theme.spaceS
            width: row.type === "image" ? Math.round(height * 1.5) : height
            height: 36
            radius: Math.max(0, Theme.radiusSmall - 3)
            readonly property var rgba: row.type === "colour" ? ClipKind.colour(row.entry.preview) : null
            color: rgba ? Qt.rgba(rgba[0], rgba[1], rgba[2], rgba[3]) : Theme.fill
            border { width: rgba ? 1 : 0; color: Theme.strokeStrong }
            Image {
                anchors.fill: parent
                visible: row.type === "image"
                source: visible ? "file://" + row.entry.path : ""
                sourceSize.width: 256
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Text {
                anchors.centerIn: parent
                visible: text !== ""
                text: ({ text: "\u{F09A8}", link: "\u{F0339}", files: "\u{F0214}" })[row.type] ?? ""
                color: row.type === "text" ? Theme.subtext : Theme.accent
                font { family: Theme.iconFont; pixelSize: Theme.glyph }
            }
        }
        Column {
            id: words
            anchors { left: tile.right; leftMargin: Theme.spaceM; right: tools.visible ? tools.left : time.left; rightMargin: Theme.spaceS }
            y: Theme.spaceS + Math.max(0, (tile.height - implicitHeight) / 2)
            Text {
                width: parent.width
                text: row.title
                textFormat: Text.PlainText
                color: Theme.text
                wrapMode: Text.Wrap
                maximumLineCount: row.expanded ? 24 : row.type === "files" ? 3 : row.link ? 1 : 2
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: Theme.fontSize; weight: row.sub !== "" ? Font.Medium : Font.Normal }
            }
            Text {
                visible: row.sub !== ""
                width: parent.width
                text: row.sub
                textFormat: Text.PlainText
                color: Theme.subtext
                wrapMode: row.expanded ? Text.WrapAnywhere : Text.NoWrap
                elide: row.expanded ? Text.ElideNone : Text.ElideMiddle
                font { family: Theme.font; pixelSize: Theme.fontCaption }
            }
        }
        Text {
            id: time
            anchors { right: parent.right; rightMargin: Theme.spaceM }
            y: Theme.spaceS + (tile.height - height) / 2
            visible: !tools.visible
            text: Clipboard.timeText(row.entry)
            color: Theme.muted
            font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } }
        }
        Row {
            id: tools
            visible: row.current
            anchors { right: parent.right; rightMargin: Theme.spaceXs }
            y: Theme.spaceS + (tile.height - height) / 2
            Chip {
                icon: row.entry.pinned ? "\u{F0403}" : "\u{F0931}"
                accessibleName: row.entry.pinned ? "Unpin" : "Pin"
                active: row.entry.pinned
                activeFocusOnTab: false   // Ctrl+P and Delete do these from the search field
                onClicked: Clipboard.run([row.entry.pinned ? "unpin" : "pin", row.entry.id])
            }
            Chip { icon: "\u{F0A7A}"; accessibleName: "Delete"; activeFocusOnTab: false; onClicked: Clipboard.run(["delete", row.entry.id]) }
        }
        Image {   // the whole picture
            id: whole
            visible: row.expanded && row.type === "image"
            x: Theme.spaceS
            y: tile.y + tile.height + Theme.spaceS
            width: parent.width - Theme.spaceS * 2
            height: visible ? Math.min(300, width * implicitHeight / Math.max(1, implicitWidth)) : 0
            source: visible ? "file://" + row.entry.path : ""
            sourceSize.width: 900
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
    }
}
