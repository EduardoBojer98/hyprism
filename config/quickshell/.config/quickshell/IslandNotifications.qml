import QtQuick

// The island's notification centre (opened from the bell, Super+N or `qs ipc call notifications toggle` while the
// island is on): a big count and what it holds, Do Not Disturb and Clear all, then the history grouped by app
// (a group shows its newest card until you open it), Earlier (the dismissed ones), and a link to its settings.
// Parts arrive in turn like the calendar's (IslandPart); the list scrolls inside, so the island never outgrows
// its surface. The time is not drawn here: Island.qml parks the collapsed pill's time in `timeChip`.
//
//   4  Notifications                        19:23
//      2 apps · 1 new
//   (🔕 Do Not Disturb)              (Clear all)
//   ─────────────────────────────────────────────
//   [ cards … ]
//                         ⚙ Notification settings
Item {
    id: v
    property bool shown: false
    readonly property Item timeChip: chip
    readonly property int pad: Theme.islandPad + 2
    readonly property var n: Notifications
    readonly property int total: n.history.length
    readonly property int apps: n.groups.length
    readonly property int fresh: { n.seenBefore; return n.history.filter(x => n.missed(x)).length }
    readonly property real maxList: Theme.panelMaxHeight - list.y - footer.height - pad   // the surface's room for this view

    implicitWidth: Math.max(400, n.cardWidth + pad * 2)
    implicitHeight: footer.y + footer.height + pad - 8

    // keyboard: Up / Down walk the cards (Tab reaches the buttons too), Delete dismisses the focused one
    Keys.onDownPressed: NotificationCenter.step(Window.activeFocusItem ?? v, true)
    Keys.onUpPressed: NotificationCenter.step(Window.activeFocusItem ?? v, false)
    Keys.onDeletePressed: Window.activeFocusItem?.notificationCard && Window.activeFocusItem.notification?.dismiss()

    Item { id: chip; x: v.width - v.pad - 60; y: v.pad + 2; width: 60; height: 20 }

    // ---- the count and what it holds ---------------------------------------------------------------------
    IslandPart {
        shown: v.shown; order: 0
        x: v.pad; y: v.pad - 6; width: v.width - v.pad * 2 - chip.width; height: 52
        Text {
            id: big
            anchors.verticalCenter: parent.verticalCenter
            text: v.total
            color: v.total > 0 ? Theme.islandAccent : Theme.islandFaint
            font { family: Theme.displayFont; pixelSize: Theme.fontHero; weight: Theme.displayWeight; letterSpacing: -1; features: { "tnum": 1 } }
        }
        Column {
            anchors { left: big.right; leftMargin: 12; right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 2
            Text {
                text: v.total === 1 ? "Notification" : "Notifications"
                color: Theme.islandInk
                font { family: Theme.font; pixelSize: Theme.islandTitle; weight: Font.DemiBold }
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: v.n.dnd ? "Do Not Disturb · " + v.n.dndStatus
                    : v.total === 0 ? "You're all caught up"
                    : (v.apps === 1 ? "1 app" : v.apps + " apps") + (v.fresh > 0 ? " · " + v.fresh + " new" : "")
                color: v.n.dnd ? Theme.islandAccent : Theme.islandDim
                font { family: Theme.font; pixelSize: Theme.islandLabel }
            }
        }
    }

    // ---- Do Not Disturb and Clear all ----------------------------------------------------------------------
    IslandPart {
        id: actions
        shown: v.shown; order: 1
        x: v.pad; y: v.pad + 54; width: v.width - v.pad * 2; height: 30
        Pill {
            glyph: v.n.dnd ? "\u{F009B}" : "\u{F009A}"
            label: "Do Not Disturb"
            on: v.n.dnd
            toggle: true
            onClicked: v.n.toggleDnd()
        }
        Pill {
            anchors.right: parent.right
            visible: v.total > 0
            glyph: "\u{F0A79}"
            label: "Clear all"
            onClicked: v.n.clearAll()
        }
    }
    IslandPart {
        shown: v.shown; order: 1
        x: v.pad; y: actions.y + actions.height + 10; width: v.width - v.pad * 2; height: 1
        Rectangle { anchors.fill: parent; color: Theme.islandFill }
    }

    // ---- the history, then Earlier; scrolls once it is taller than the island's room ------------------------
    IslandPart {
        id: list
        shown: v.shown; order: 2
        x: v.pad; y: actions.y + actions.height + 21; width: v.width - v.pad * 2
        height: Math.min(body.implicitHeight, v.maxList)
        clip: true
        Flickable {
            id: flick
            anchors.fill: parent
            contentHeight: body.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            Column {
                id: body
                width: flick.width
                spacing: v.n.gap + Theme.spaceXs

                Column {   // nothing yet
                    visible: v.total === 0
                    width: parent.width
                    topPadding: 22; bottomPadding: 22
                    spacing: 6
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: v.n.dnd ? "\u{F009B}" : "\u{F009E}"
                        color: Theme.islandFaint
                        font { family: Theme.iconFont; pixelSize: Theme.iconLarge }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: v.n.dnd ? "Only critical notifications show; they still land here" : "New notifications show up here"
                        color: Theme.islandDim
                        font { family: Theme.font; pixelSize: Theme.islandLabel }
                    }
                }

                Repeater {
                    model: v.n.groups
                    Column {
                        id: group
                        required property var modelData
                        readonly property int count: modelData.items.length
                        readonly property bool unfolded: count === 1 || NotificationCenter.unfolded[modelData.app] === true
                        width: body.width
                        spacing: v.n.gap
                        Item {   // an app with several: its name, how many, open or fold, clear them
                            visible: group.count > 1
                            width: parent.width; height: 26
                            Text {
                                anchors { left: parent.left; leftMargin: 2; right: groupBtns.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                text: group.modelData.app + "  <font color='" + Theme.islandFaint + "'>" + group.count + "</font>"
                                textFormat: Text.StyledText
                                elide: Text.ElideRight
                                color: Theme.islandDim
                                font { family: Theme.font; pixelSize: Theme.islandLabel; weight: Font.DemiBold }
                            }
                            Row {
                                id: groupBtns
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                spacing: 2
                                Pill { small: true; label: group.unfolded ? "Show less" : "Show all"; onClicked: NotificationCenter.fold(group.modelData.app, group.unfolded) }
                                IslandButton { size: 24; glyphSize: Theme.islandEmph; glyph: "\u{F0156}"; label: "Clear " + group.modelData.app; onClicked: v.n.clearApp(group.modelData.app) }
                            }
                        }
                        Repeater {
                            model: group.unfolded ? group.modelData.items : group.modelData.items.slice(0, 1)
                            NotificationCard {
                                required property var modelData
                                width: group.width
                                flat: true
                                notification: modelData
                                onExpandRequested: NotificationCenter.fold(group.modelData.app, false)
                            }
                        }
                    }
                }

                Item {   // Earlier: the dismissed ones, as plain records
                    visible: v.n.earlier.length > 0
                    width: parent.width; height: 28
                    Text {
                        anchors { left: parent.left; leftMargin: 2; verticalCenter: parent.verticalCenter }
                        text: "Earlier  <font color='" + Theme.islandFaint + "'>" + v.n.earlier.length + "</font>"
                        textFormat: Text.StyledText
                        color: Theme.islandDim
                        font { family: Theme.font; pixelSize: Theme.islandLabel; weight: Font.DemiBold }
                    }
                    Row {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 4
                        Pill { small: true; label: NotificationCenter.showEarlier ? "Hide history" : "Show history"; onClicked: NotificationCenter.showEarlier = !NotificationCenter.showEarlier }
                        Pill { small: true; label: "Clear history"; onClicked: v.n.clearEarlier() }
                    }
                }
                Repeater {
                    // shortcut: the newest 20 only, each card costs a little; raise it if more are wanted
                    model: NotificationCenter.showEarlier ? v.n.earlier.slice(0, 20) : []
                    NotificationCard {
                        required property var modelData
                        width: body.width
                        flat: true
                        notification: modelData
                    }
                }
            }
        }
        Rectangle {   // the list goes on below: a fade into the island at its foot
            visible: flick.contentY + flick.height < flick.contentHeight - 1
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 24
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(Theme.islandGround, 0) }
                GradientStop { position: 1; color: Theme.islandGround }
            }
        }
    }

    // ---- its settings, like the calendar's link ------------------------------------------------------------
    IslandPart {
        id: footer
        shown: v.shown; order: 3
        x: v.pad; y: list.y + list.height + 8; width: v.width - v.pad * 2; height: 30
        Pill {
            anchors.right: parent.right
            flat: true
            glyph: "\u{F0493}"
            label: "Notification settings"
            onClicked: { IslandState.close(); SettingsApp.show("notifications") }
        }
    }

    // a rounded island button with a glyph and a word; `on`: lit in the accent
    component Pill: Rectangle {
        id: p
        property string glyph
        property string label
        property bool on: false
        property bool small: false
        property bool flat: false
        property bool toggle: false      // a switch: screen readers hear on / off
        signal clicked()
        implicitWidth: row.implicitWidth + (small ? 16 : 22)
        implicitHeight: small ? 24 : 30
        width: implicitWidth; height: implicitHeight
        radius: height / 2
        color: on ? Theme.islandAccent : pArea.pressed ? Theme.islandFillStrong : pArea.containsMouse ? Theme.islandFill : flat ? "transparent" : Theme.islandFill
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
        scale: pArea.pressed && Theme.moves ? 0.95 : 1
        Behavior on scale { NumberAnimation { duration: pArea.pressed ? Theme.islandPressIn : Theme.islandPressOut; easing.type: Theme.easing } }
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.checkable: toggle
        Accessible.checked: on
        Accessible.onPressAction: clicked()
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6
            Text {
                visible: p.glyph !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: p.glyph
                color: p.on ? Theme.islandAccentText : Theme.islandInk
                font { family: Theme.iconFont; pixelSize: p.small ? Theme.islandLabel : Theme.islandEmph }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: p.label
                color: p.on ? Theme.islandAccentText : p.small ? Theme.islandDim : Theme.islandInk
                font { family: Theme.font; pixelSize: p.small ? Theme.islandSmall : Theme.islandLabel; weight: Font.DemiBold }
            }
        }
        MouseArea { id: pArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.clicked() }
    }
}
