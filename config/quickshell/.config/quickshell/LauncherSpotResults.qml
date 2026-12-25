import QtQuick

// Launcher part (Spotlight and Panel): the ranked results as titled groups of one-line rows (LauncherLine). One neutral
// highlight slides between rows; in Spotlight the best match is a larger row (Panel's pane shows it big already); a group
// past Launcher.groupCap rows ends in a "Show all N" row. Same contract as LauncherResults (currentIndex, jump()).
ListView {
    id: results
    visible: Launcher.spot && !Launcher.confirmFor && Launcher.view !== "apps" && Launcher.view !== "clip" && Launcher.view !== "home"
    clip: true
    model: Launcher.open && Launcher.spot ? Launcher.listModel : []
    boundsBehavior: Flickable.StopAtBounds
    highlightFollowsCurrentItem: false
    highlightMoveDuration: 0
    // the highlight is ours, so following the keys is too; clear of the fade at the foot (MoreBelow)
    onCurrentIndexChanged: {
        if (Launcher.byPointer) return
        positionViewAtIndex(currentIndex, ListView.Contain)
        const it = itemAtIndex(currentIndex), under = it ? it.y + it.height + 32 - contentY - height : 0
        if (under > 0) contentY = Math.max(contentY, Math.min(contentY + under, originY + contentHeight - height))
    }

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
        radius: Launcher.lineRadius
        color: Theme.fillActive
        visible: results.currentItem !== null
        Behavior on y { enabled: Theme.moves; NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }
        Behavior on height { enabled: Theme.moves; NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }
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
        readonly property bool titled: newSection || (index === 1 && Launcher.mode === "search")
        readonly property real headH: titled ? head.height : 0
        readonly property real rowH: Math.max(Theme.hit, hero && !Launcher.pane ? 64 : modelData.more ? 34 : Launcher.lineHeight)
        readonly property bool current: ListView.isCurrentItem
        width: results.width
        height: headH + rowH
        LauncherHomeLabel {
            id: head
            visible: row.titled
            text: row.group
            leftPad: Theme.spaceS + Theme.spaceM
            topPad: row.index === 0 ? Theme.spaceXs : Theme.spaceM
            bottomPad: Theme.spaceXs
        }
        Item {
            id: body
            x: Theme.spaceS; y: row.headH
            width: parent.width - Theme.spaceS * 2; height: row.rowH

            LauncherLine { id: line; visible: !row.modelData.more; anchors.fill: parent; item: row.modelData; current: row.current; big: row.hero && !Launcher.pane }
            Text {
                visible: !!row.modelData.more
                x: line.textX
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.title
                color: row.current ? Theme.text : Theme.subtext
                font { family: Launcher.rowFont; pixelSize: Theme.fontLabel; weight: Font.Medium }
            }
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
            text: "Try fewer letters, or press Tab to look elsewhere"
            color: Theme.subtext
            font { family: Launcher.rowFont; pixelSize: Theme.fontCaption }
        }
    }
}
