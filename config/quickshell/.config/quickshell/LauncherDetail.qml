import Quickshell
import Quickshell.Widgets
import QtQuick

// Launcher part (Panel style): the inset pane beside the results for the selected one: its icon (a picture shows itself),
// its name and what it is, and under them what you can do with it as a list. A calculator or converter result is shown big.
// The app actions are the context menu's own (LauncherMenu); Quick Look and the file actions use the same calls as elsewhere.
Item {
    id: pane
    readonly property var r: Launcher.picked
    readonly property string kind: r?.kind ?? ""
    readonly property bool calc: kind === "Calculator" || kind === "tz"
    readonly property string path: r?.key?.startsWith("file:") ? r.key.slice(5) : ""
    readonly property bool picture: /\.(png|jpe?g|webp|gif|bmp|svg|avif)$/i.test(path)
    readonly property bool pinned: r?.entry ? Config.dock.pinned.includes(r.entry.id) : false

    Rectangle {
        anchors { fill: parent; margins: Theme.spaceS; leftMargin: 0; topMargin: 0 }
        radius: Launcher.corner === 0 ? 0 : Theme.radiusSmall + 4
        color: Theme.fill

        Column {
            anchors { left: parent.left; right: parent.right; bottom: actions.top; top: parent.top; margins: Theme.spaceL; topMargin: Theme.spaceXl }
            spacing: Theme.spaceXs
            clip: true   // a very short screen: the actions stay, the picture gives way
            visible: pane.r !== null && !pane.r.more
            Item {
                width: parent.width
                height: shot.visible ? 132 : pane.calc ? 0 : Theme.iconApp * 1.5
                visible: height > 0
                Image {
                    id: shot
                    anchors.fill: parent
                    visible: pane.picture && status !== Image.Error
                    source: pane.picture ? "file://" + pane.path.split("/").map(encodeURIComponent).join("/") : ""
                    sourceSize: Qt.size(600, 600)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
                IconImage {
                    anchors.centerIn: parent
                    visible: !shot.visible && !!pane.r?.icon
                    width: parent.height; height: width
                    source: pane.r?.icon ? Quickshell.iconPath(pane.r.icon, "application-x-executable") : ""
                }
                Rectangle {
                    anchors.centerIn: parent
                    visible: !shot.visible && !pane.r?.icon
                    width: parent.height; height: width
                    radius: Launcher.corner === 0 ? 0 : width * 0.28
                    color: Theme.fill
                    Text {
                        anchors.centerIn: parent
                        text: pane.r?.glyph ?? ""
                        color: Theme.text
                        font { family: Theme.iconFont; pixelSize: Math.round(parent.width * 0.52) }
                    }
                }
            }
            Text {
                width: parent.width
                topPadding: Theme.spaceS
                horizontalAlignment: Text.AlignHCenter
                text: pane.r?.title ?? ""
                wrapMode: pane.calc ? Text.NoWrap : Text.Wrap
                fontSizeMode: pane.calc ? Text.HorizontalFit : Text.FixedSize
                minimumPixelSize: Theme.fontTitle
                maximumLineCount: pane.calc ? 1 : 2
                elide: Text.ElideRight
                color: Theme.text
                font { family: Launcher.rowFont; pixelSize: pane.calc ? Theme.fontHero : Theme.fontHeading; weight: Font.DemiBold }
            }
            Text {
                width: parent.width
                visible: text !== ""
                horizontalAlignment: Text.AlignHCenter
                text: Launcher.about(pane.r)
                wrapMode: pane.path !== "" ? Text.WrapAnywhere : Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
                color: Theme.subtext
                font { family: Launcher.rowFont; pixelSize: Theme.fontLabel }
            }
        }

        component Act: Rectangle {
            id: act
            property string glyph
            property string text
            property string cap: ""
            signal clicked()
            width: parent ? parent.width : 0
            height: Math.max(Theme.hit, Theme.rowHeight)
            radius: Launcher.lineRadius
            color: area.containsMouse ? Theme.fillHover : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
            Text {
                id: mark
                anchors { left: parent.left; leftMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
                width: Theme.glyphL
                text: act.glyph
                color: act.cap ? Theme.accent : Theme.subtext
                font { family: Theme.iconFont; pixelSize: Theme.glyph }
            }
            Text {
                anchors { left: mark.right; leftMargin: Theme.spaceS; right: key.left; verticalCenter: parent.verticalCenter }
                text: act.text
                elide: Text.ElideRight
                color: Theme.text
                font { family: Launcher.rowFont; pixelSize: Theme.fontLabel; weight: act.cap ? Font.DemiBold : Font.Normal }
            }
            KeyHint { id: key; anchors { right: parent.right; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter } text: act.cap }
            MouseArea {
                id: area
                Accessible.role: Accessible.Button
                Accessible.name: act.text
                Accessible.onPressAction: act.clicked()
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: act.clicked()
            }
        }
        Column {
            id: actions
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.spaceS }
            visible: pane.r !== null && !pane.r.more
            Act { glyph: ({ Copy: "\u{F018F}", Run: "\u{F040A}", Search: "\u{F0349}" })[Launcher.verb] ?? "\u{F03CC}"; text: Launcher.verb; cap: "\u21B5"; onClicked: Launcher.activate(pane.r) }
            Act { visible: pane.path !== "" && Config.launcher.quickLook; glyph: "\u{F0208}"; text: "Quick Look"; cap: ""; onClicked: QuickLook.open(pane.path, true) }
            Act { visible: pane.path !== ""; glyph: "\u{F024B}"; text: "Show in Files"; onClicked: { Launcher.close(); Quickshell.execDetached(["xdg-open", pane.path.replace(/\/[^/]*\/?$/, "") || "/"]) } }
            Act { visible: pane.path !== ""; glyph: "\u{F018F}"; text: "Copy path"; onClicked: { Launcher.close(); Quickshell.execDetached(["wl-copy", pane.path]) } }
            Act { visible: !!pane.r?.entry; glyph: pane.pinned ? "\u{F0404}" : "\u{F0403}"; text: pane.pinned ? "Unpin from Dock" : "Pin to Dock"; onClicked: { Launcher.appMenu.togglePin(pane.r.entry); Launcher.field.forceActiveFocus() } }
            Act { visible: !!pane.r?.entry; glyph: "\u{F024B}"; text: "Show in Files"; onClicked: Launcher.appMenu.showInFiles(pane.r.entry) }
            Act { visible: !!pane.r?.entry; id: more; glyph: "\u{F01D8}"; text: "More\u2026"; onClicked: Launcher.menuFor(pane.r, more) }
        }
    }
}
