import Quickshell
import Quickshell.Widgets
import QtQuick

// Launcher part (Spotlight style): the ranked results as titled groups of roomy two-line rows. One highlight
// springs between rows (like the island's active pill); the Top Hit is a hero card; a group past Launcher.groupCap
// rows ends in a "Show all N" row. Same contract as LauncherResults (currentIndex into Launcher.listModel, jump()).
ListView {
    id: results
    visible: Launcher.spot && Launcher.view !== "apps" && Launcher.view !== "clip" && Launcher.view !== "home"
    clip: true
    model: Launcher.open && Launcher.spot ? Launcher.listModel : []
    boundsBehavior: Flickable.StopAtBounds
    highlightFollowsCurrentItem: false
    highlightMoveDuration: 0

    // PgDn / PgUp: the first row of the next / the current-or-previous group (the top hit is a group of its own)
    function jump(down) {
        const m = Launcher.listModel, g = r => Search.groupOf[r?.kind] ?? r?.kind
        const top = Launcher.mode === "search"
        const same = (a, b) => g(m[a]) === g(m[b]) && !(top && (a === 0 || b === 0))
        let i = currentIndex
        if (down) { while (i < m.length - 1 && same(i, i + 1)) i++; i = Math.min(m.length - 1, i + 1) }
        else { const at = i; while (i > 0 && same(i, i - 1)) i--; if (i === at && i > 0) { i--; while (i > 0 && same(i, i - 1)) i-- } }
        currentIndex = i
    }

    highlight: Rectangle {
        x: Theme.spaceS
        width: results.width - Theme.spaceS * 2
        y: results.currentItem ? results.currentItem.y + results.currentItem.headH : 0
        height: results.currentItem?.rowH ?? 0
        radius: Launcher.corner === 0 ? 0 : Theme.radius
        color: Theme.accentWash
        visible: results.currentItem !== null
        Behavior on y { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: Math.min(1, Theme.islandDamping + 0.25); mass: Theme.islandMass; epsilon: 0.25 } }
        Behavior on height { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: Math.min(1, Theme.islandDamping + 0.25); mass: Theme.islandMass; epsilon: 0.25 } }
        Rectangle {   // the accent bar
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            width: 3; height: parent.height * 0.5; radius: 1.5
            color: Theme.accent
        }
    }

    delegate: Item {
        id: row
        required property var modelData
        required property int index
        readonly property bool hero: index === 0 && Launcher.mode === "search" && !modelData.more
        readonly property bool menu: Launcher.mode === "actions" && Search.query.trim() === ""
        readonly property string group: menu ? modelData.group : Search.groupNames[Search.groupOf[modelData.kind]] ?? modelData.kind
        readonly property var prev: Launcher.listModel[index - 1]
        readonly property bool newSection: menu ? prev?.group !== modelData.group
            : index > 0 && !(index === 1 && Launcher.mode === "search")
            && (Search.groupNames[Search.groupOf[prev?.kind]] ?? prev?.kind) !== group
        readonly property bool titled: hero || newSection || (index === 1 && Launcher.mode === "search")
        readonly property real headH: titled ? head.height : 0
        readonly property real rowH: hero ? 76 : modelData.more ? 36 : 48
        readonly property bool current: ListView.isCurrentItem
        readonly property int iconSize: hero ? Theme.iconApp : Theme.iconLarge
        width: results.width
        height: headH + rowH
        // rows ease in on a new list, a few at a time (reduced motion: none)
        opacity: 1
        Component.onCompleted: if (Theme.animate) arrive.start()
        SequentialAnimation {
            id: arrive
            PropertyAction { target: row; property: "opacity"; value: 0.2 }
            PauseAnimation { duration: Math.min(row.index, 6) * Theme.islandStagger }
            NumberAnimation { target: row; property: "opacity"; to: 1; duration: Theme.islandFadeIn; easing.type: Theme.easing }
        }

        LauncherHomeLabel {
            id: head
            visible: row.titled
            text: row.hero ? "Top Hit" : row.group
            leftPad: Theme.spaceL
            topPad: row.index === 0 ? Theme.spaceXs : Theme.spaceS
            bottomPad: Theme.spaceXs
        }
        Rectangle {   // the hero card's own ground, under the highlight
            visible: row.hero && !row.current
            x: Theme.spaceS; y: row.headH
            width: parent.width - Theme.spaceS * 2; height: row.rowH
            radius: Launcher.corner === 0 ? 0 : Theme.radius
            color: Theme.fill
        }
        Item {
            id: body
            x: Theme.spaceS; y: row.headH
            width: parent.width - Theme.spaceS * 2; height: row.rowH

            Item {
                id: iconBox
                visible: !row.modelData.more
                anchors { left: parent.left; leftMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
                width: row.iconSize; height: width
                IconImage {
                    anchors.fill: parent
                    visible: !!row.modelData.icon
                    source: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon, "application-x-executable") : ""
                }
                Text {
                    anchors.centerIn: parent
                    visible: !row.modelData.icon
                    text: row.modelData.glyph ?? ""
                    color: row.current ? Theme.accent : Theme.text
                    font { family: Theme.iconFont; pixelSize: Math.round(row.iconSize * 0.7) }
                }
            }
            Column {
                anchors { left: row.modelData.more ? parent.left : iconBox.right; leftMargin: row.modelData.more ? Theme.spaceL + Theme.spaceXl : Theme.spaceM; right: side.left; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
                Text {
                    width: parent.width
                    text: row.modelData.title
                    elide: Text.ElideRight
                    color: row.modelData.more ? Theme.accent : Theme.text
                    font { family: Launcher.rowFont; pixelSize: row.hero ? Theme.fontHeading : Theme.fontSize; weight: row.current || row.hero ? Font.DemiBold : Font.Normal }
                }
                Text {
                    width: parent.width
                    visible: !row.modelData.more && Config.launcher.subtitles && !!row.modelData.subtitle
                    text: row.modelData.subtitle ?? ""
                    elide: Text.ElideMiddle
                    color: Theme.subtext
                    font { family: Launcher.rowFont; pixelSize: Theme.fontCaption }
                }
            }
            Row {   // right: the hero's action as a pill; other rows say what they are, the selected one what Enter does
                id: side
                anchors { right: parent.right; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
                spacing: Theme.spaceS
                Item {
                    visible: !row.hero && !row.modelData.more
                    anchors.verticalCenter: parent.verticalCenter
                    width: kindLabel.width; height: kindLabel.height
                    LauncherKind { id: kindLabel; item: row.modelData; current: row.current; kindShown: false }   // the heading names the kind; the selected row says its verb
                }
                Rectangle {
                    visible: row.hero
                    width: heroVerb.implicitWidth + Theme.spaceL * 2; height: Theme.fontLabel * 2
                    radius: height / 2
                    color: Theme.accent
                    Text { id: heroVerb; anchors.centerIn: parent; text: (({ Calculator: "Copy", Actions: "Run", Command: "Run", Web: "Search" })[row.modelData.kind] ?? "Open") + "  \u21B5"
                           color: Theme.accentText; font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold } }
                }
                Text {
                    visible: !!row.modelData.more
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.subtitle ?? ""
                    color: Theme.muted
                    font { family: Launcher.rowFont; pixelSize: Theme.fontCaption }
                }
            }
            MouseArea {
                id: rowArea
                Accessible.role: Accessible.ListItem
                Accessible.name: row.modelData.title
                Accessible.onPressAction: Launcher.activate(row.modelData)
                anchors.fill: parent
                hoverEnabled: true
                onEntered: results.currentIndex = row.index
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => mouse.button === Qt.RightButton ? Launcher.menuFor(row.modelData, rowArea, mouse.x, mouse.y) : Launcher.activate(row.modelData)
            }
        }
    }

    // nothing to show: what happened and what to try (the same words as the other styles)
    Column {
        anchors.centerIn: parent
        visible: results.count === 0
        spacing: Theme.spaceXs
        readonly property bool waiting: Launcher.mode === "files" && !Launcher.field.text
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Launcher.mode === "files" ? "\u{F024B}" : "\u{F0349}"
            color: Theme.muted
            font { family: Theme.iconFont; pixelSize: Theme.iconLarge }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: parent.waiting ? "Start typing to search your home folder"
                : Launcher.mode === "files" ? "No files match “" + Launcher.field.text.trim() + "”"
                : "Nothing matches “" + Launcher.field.text.trim() + "”"
            color: Theme.text
            font { family: Launcher.rowFont; pixelSize: Theme.fontSize; weight: Font.Medium }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !parent.waiting
            text: "Try fewer letters, or Tab to another mode"
            color: Theme.subtext
            font { family: Launcher.rowFont; pixelSize: Theme.fontCaption }
        }
    }
}
