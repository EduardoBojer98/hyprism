import Quickshell
import Quickshell.Widgets
import QtQuick

// Launcher part: the ranked result list for Search, Files and Actions, with section headings.
// Used by LauncherPanel.qml; reads the panel's state from the Launcher singleton.
ListView {
    id: results
    visible: !Launcher.confirmFor && !Launcher.spot && Launcher.view !== "apps" && Launcher.view !== "clip" && Launcher.view !== "home"
    clip: true
    model: Launcher.open && !Launcher.spot ? Launcher.listModel : []
    boundsBehavior: Flickable.StopAtBounds
    highlightMoveDuration: Theme.animFast

    // PgDn / PgUp: the first row of the next / the current-or-previous group
    function jump(down) {
        const m = Launcher.listModel, g = r => Search.groupOf[r?.kind] ?? r?.kind
        const top = Launcher.mode === "search"   // the top hit is a group of its own
        const same = (a, b) => g(m[a]) === g(m[b]) && !(top && (a === 0 || b === 0))
        let i = currentIndex
        if (down) { while (i < m.length - 1 && same(i, i + 1)) i++; i = Math.min(m.length - 1, i + 1) }
        else { const at = i; while (i > 0 && same(i, i - 1)) i--; if (i === at && i > 0) { i--; while (i > 0 && same(i, i - 1)) i-- } }
        currentIndex = i
    }
    // rows ease in when the list changes, a quick fade like the selection's
    populate: Transition { NumberAnimation { property: "opacity"; from: 0.3; to: 1; duration: Theme.animFast } }
    add: Transition { NumberAnimation { property: "opacity"; from: 0.3; to: 1; duration: Theme.animFast } }

    // nothing to show: a quiet glyph, what happened, and what to try instead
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

    delegate: Column {
        id: row
        required property var modelData
        required property int index
        readonly property bool topHit: index === 0 && Launcher.mode === "search"
        // Actions with nothing typed: the menu, under its own headings (Appearance, Screens & capture, …)
        readonly property bool menu: Launcher.mode === "actions" && Search.query.trim() === ""
        readonly property string group: menu ? modelData.group : Search.groupNames[Search.groupOf[modelData.kind]] ?? modelData.kind
        readonly property bool newSection: menu ? Launcher.listModel[index - 1]?.group !== modelData.group
            : index > 0 && !(index === 1 && Launcher.mode === "search")
            && (Search.groupNames[Search.groupOf[Launcher.listModel[index - 1]?.kind]] ?? Launcher.listModel[index - 1]?.kind) !== group
        width: results.width

        LauncherHomeLabel {   // the sheet tags each row instead
            visible: Launcher.layout !== "sheet" && (row.topHit || row.newSection || (row.index === 1 && Launcher.mode === "search"))
            text: row.topHit ? "Top Hit" : row.group
            leftPad: Theme.spaceM
            topPad: row.index === 0 ? 2 : Theme.spaceS
            bottomPad: Theme.spaceXs
        }

        // the row's look (Launcher.rows): standard | compact (one line) | cards (tall, big icon) | text (no icon, a kind column)
        readonly property string look: Launcher.rows
        readonly property bool oneLine: look === "compact" || look === "text"
        readonly property int iconSize: look === "text" ? 0 : Launcher.layout === "prompt" ? Theme.iconSmall : look === "compact" ? (topHit ? 28 : 18) : look === "cards" ? (topHit ? 48 : 34)
                                      : topHit ? Theme.iconLarge : Theme.iconMedium + 4
        readonly property bool sub: Config.launcher.subtitles && !!modelData.subtitle && Launcher.layout !== "sheet"
        readonly property bool current: ListView.isCurrentItem

        Rectangle {
            width: parent.width
            height: Launcher.layout === "sheet" ? Math.round(Theme.rowHeight * 1.6) : Launcher.layout === "grid" && !row.oneLine ? (row.topHit ? 64 : Theme.rowHeight + Theme.spaceM) : row.look === "cards" ? (row.topHit ? 72 : 56) : row.oneLine ? Math.max(Theme.hit, Theme.rowHeight - 6) + (row.topHit && row.look === "compact" ? 14 : 0)
                  : row.topHit ? 56 : Theme.rowHeight + 4
            radius: Launcher.corner === 0 ? 0 : row.look === "cards" ? Theme.radius : Theme.radiusSmall
            color: rowArea.containsMouse && !row.current ? Theme.fillHover : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
            LauncherSelection { on: row.current; radius: parent.radius; inset: lead.width }
            LauncherMark { visible: row.current && !Launcher.layout }
            LauncherLead { id: lead; current: row.current; number: row.index + 1; letter: Launcher.initial(row.modelData, Launcher.listModel[row.index - 1]) }

            Text {   // text rows: what kind of result, in a fixed column
                id: kindTag
                visible: row.look === "text"
                anchors { left: lead.right; leftMargin: lead.width ? 0 : Theme.spaceM; verticalCenter: parent.verticalCenter }
                width: visible ? 64 : 0
                text: (Search.groupOf[row.modelData.kind] ?? row.modelData.kind ?? "").replace(/s$/, "")
                color: row.ListView.isCurrentItem ? Launcher.selSub : Theme.accent
                font { family: Theme.monoFont; pixelSize: Theme.fontCaption }
            }
            Item {
                id: iconBox
                anchors { left: kindTag.visible ? kindTag.right : lead.right; leftMargin: kindTag.visible ? 0 : Theme.spaceM; verticalCenter: parent.verticalCenter }
                width: row.iconSize; height: width
                visible: row.iconSize > 0
                IconImage {
                    anchors.fill: parent
                    visible: !!row.modelData.icon
                    source: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon, "application-x-executable") : ""
                }
                Text {
                    anchors.centerIn: parent
                    visible: !row.modelData.icon
                    text: row.modelData.glyph ?? ""
                    color: row.ListView.isCurrentItem ? Launcher.selText : Theme.text
                    font { family: Theme.iconFont; pixelSize: row.look === "compact" ? Math.max(14, row.iconSize - 4) : Math.max(12, row.iconSize - 6) }   // compact: a glyph as big as the icons beside it
                }
            }
            Column {
                visible: !row.oneLine
                anchors { left: iconBox.right; leftMargin: Theme.spaceM; right: tag.visible ? tag.left : kindLabel.left; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    color: row.ListView.isCurrentItem ? Launcher.selText : Theme.text
                    textFormat: Launcher.layout === "prompt" ? Text.StyledText : Text.PlainText
                    text: Launcher.layout === "prompt" ? Launcher.marked(row.modelData.title, Search.query) : row.modelData.title
                    font { family: Launcher.rowFont; pixelSize: row.topHit || Launcher.layout === "sheet" ? Theme.fontTitle : row.look === "cards" ? Theme.fontSize + 1 : Theme.fontSize; weight: Launcher.layout === "sheet" ? Font.Bold : row.topHit || row.look === "cards" ? Font.DemiBold : Font.Medium }
                }
                Text {
                    width: parent.width
                    visible: row.sub
                    text: row.modelData.subtitle ?? ""
                    elide: Text.ElideMiddle
                    color: row.ListView.isCurrentItem ? Launcher.selSub : Theme.subtext
                    font { family: Launcher.rowFont; pixelSize: Theme.fontCaption }
                }
            }
            Row {   // one line: the title, then the subtitle quieter after it
                id: line
                visible: row.oneLine
                anchors { left: iconBox.visible ? iconBox.right : kindTag.visible ? kindTag.right : lead.right; leftMargin: iconBox.visible ? Theme.spaceS + 2 : 0; right: tag.visible ? tag.left : kindLabel.left; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
                spacing: Theme.spaceS
                Text {
                    id: lineTitle
                    width: Math.min(implicitWidth, line.width)
                    textFormat: Launcher.layout === "prompt" ? Text.StyledText : Text.PlainText
                    text: Launcher.layout === "prompt" ? Launcher.marked(row.modelData.title, Search.query) : row.modelData.title
                    elide: Text.ElideRight
                    color: row.ListView.isCurrentItem ? Launcher.selText : Theme.text
                    font { family: Launcher.rowFont; pixelSize: Theme.fontSize; weight: row.topHit ? Font.DemiBold : Font.Normal }
                }
                Text {
                    width: Math.max(0, line.width - lineTitle.width - line.spacing)
                    visible: row.sub && width > 30
                    anchors.baseline: lineTitle.baseline
                    text: row.modelData.subtitle ?? ""
                    elide: Text.ElideMiddle
                    color: row.ListView.isCurrentItem ? Launcher.selSub : Theme.muted
                    font { family: Launcher.rowFont; pixelSize: Theme.fontCaption }
                }
            }
            LauncherKind {
                id: kindLabel
                anchors { right: parent.right; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
                item: row.modelData
                current: row.current
                kindShown: row.topHit && row.look !== "text"   // the other rows sit under their group's heading
            }
            LauncherTag { id: tag; anchors { right: parent.right; rightMargin: Theme.spaceM + Theme.shadowOffset; verticalCenter: parent.verticalCenter } item: row.modelData; current: row.current }
            MouseArea {
                id: rowArea
                Accessible.role: Accessible.ListItem
                Accessible.name: row.modelData.title
                Accessible.onPressAction: Launcher.activate(row.modelData)
                anchors.fill: parent
                hoverEnabled: true
                onEntered: Launcher.point(rowArea, () => { results.currentIndex = row.index })
                onPositionChanged: Launcher.point(rowArea, () => { results.currentIndex = row.index })
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => mouse.button === Qt.RightButton ? Launcher.menuFor(row.modelData, rowArea, mouse.x, mouse.y) : Launcher.activate(row.modelData)
            }
        }
    }
}
