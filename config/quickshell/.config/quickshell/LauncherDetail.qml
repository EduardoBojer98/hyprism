import Quickshell
import Quickshell.Widgets
import QtQuick

// Launcher part (Spotlight style): the pane beside the results for the selected one: a big icon, its name and
// description or path, and its actions as pills. A calculator or converter result is shown big, with Copy.
// The app actions are the context menu's own (LauncherMenu); Quick Look and the file actions use the same
// calls as elsewhere.
Item {
    id: pane
    readonly property var r: Launcher.picked
    readonly property bool calc: r?.kind === "Calculator" || r?.kind === "tz"
    readonly property string kind: r?.kind ?? ""
    readonly property string path: r?.key?.startsWith("file:") ? r.key.slice(5) : ""
    readonly property string kindName: ({ Applications: "Application", Files: "File", Folders: "Folder", Calculator: "Calculator",
                                          Settings: "Setting", Actions: "Action", Command: "Command", Web: "Web search" })[kind] ?? ""
    readonly property string verb: ({ Calculator: "Copy", Actions: "Run", Command: "Run", Web: "Search" })[kind] ?? "Open"
    readonly property bool pinned: r?.entry ? Config.dock.pinned.includes(r.entry.id) : false

    Rectangle { anchors { left: parent.left; top: parent.top; bottom: parent.bottom; topMargin: Theme.spaceM; bottomMargin: Theme.spaceM } width: 1; color: Theme.stroke }

    Column {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceL; leftMargin: Theme.spaceXl }
        spacing: Theme.spaceM
        visible: pane.r !== null && !pane.r.more

        Item {   // the big icon on a soft plate
            width: Theme.iconApp * 1.5; height: width
            Rectangle { anchors.fill: parent; radius: Launcher.corner === 0 ? 0 : Theme.radiusLarge; color: Theme.fill }
            IconImage {
                anchors.centerIn: parent
                width: Theme.iconApp; height: width
                visible: !!pane.r?.icon
                source: pane.r?.icon ? Quickshell.iconPath(pane.r.icon, "application-x-executable") : ""
            }
            Text {
                anchors.centerIn: parent
                visible: !pane.r?.icon
                text: pane.r?.glyph ?? ""
                color: Theme.accent
                font { family: Theme.iconFont; pixelSize: Theme.iconApp * 0.7 }
            }
        }
        Text {
            width: parent.width
            text: pane.r?.title ?? ""
            wrapMode: Text.Wrap
            maximumLineCount: pane.calc ? 1 : 2
            elide: Text.ElideRight
            color: Theme.text
            font { family: Launcher.rowFont; pixelSize: pane.calc ? Theme.fontHero : Theme.fontHeading; weight: Font.DemiBold }
        }
        Text {
            visible: pane.kindName !== "" && !pane.calc
            text: pane.kindName
            color: Theme.accent
            font { family: Launcher.rowFont; pixelSize: Theme.fontCaption; weight: Font.DemiBold; capitalization: Font.AllUppercase; letterSpacing: 0.8 }
        }
        Text {
            width: parent.width
            visible: text !== ""
            text: pane.r?.subtitle ?? ""
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 4
            elide: Text.ElideMiddle
            color: Theme.subtext
            font { family: Launcher.rowFont; pixelSize: Theme.fontLabel }
        }
        Flow {
            width: parent.width
            spacing: Theme.spaceS
            PillButton { primary: true; text: pane.verb + "  \u21B5"; onClicked: Launcher.activate(pane.r) }
            PillButton { visible: pane.path !== "" && Config.launcher.quickLook; text: "Quick Look"; onClicked: QuickLook.open(pane.path, true) }
            PillButton { visible: pane.path !== ""; text: "Show in Files"; onClicked: { Launcher.close(); Quickshell.execDetached(["xdg-open", pane.path.replace(/\/[^/]*\/?$/, "") || "/"]) } }
            PillButton { visible: pane.path !== ""; text: "Copy path"; onClicked: { Launcher.close(); Quickshell.execDetached(["wl-copy", pane.path]) } }
            PillButton { visible: !!pane.r?.entry; text: pane.pinned ? "Unpin from Dock" : "Pin to Dock"; onClicked: { Launcher.appMenu.togglePin(pane.r.entry); Launcher.field.forceActiveFocus() } }
            PillButton { visible: !!pane.r?.entry; text: "Show in Files"; onClicked: Launcher.appMenu.showInFiles(pane.r.entry) }
            PillButton { visible: !!pane.r?.entry; id: more; text: "More\u2026"; onClicked: Launcher.menuFor(pane.r, more) }
        }
    }
}
