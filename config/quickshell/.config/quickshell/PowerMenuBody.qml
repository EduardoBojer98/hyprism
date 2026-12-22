import QtQuick

// The power menu, drawn over a whole screen in one of three designs (Config.powerMenu.style):
//   horizon  the chosen action's name in huge type, the actions in a line under it
//   tiles    a tile per action, the first one large
//   column   a panel down the left with a row per action
// PowerMenu shows it for real; Settings > Power Menu draws it scaled down over the wallpaper with a stand-in `menu`.
// `menu` gives actions, selected, confirming, confirmTime, host, uptime, details, note(a), pick(i), activate(i), hide().
Item {
    id: body
    property var menu
    property string style: Config.powerMenu.style
    property bool shown: true                 // false while closed: the panels wait a little out of place
    readonly property int count: menu.actions.length
    readonly property var current: menu.actions[Math.min(menu.selected, count - 1)]
    readonly property bool asking: menu.confirming === current.id
    readonly property string about: asking ? "Press again to " + current.label.toLowerCase() : menu.note(current)
    readonly property string upFor: menu.details && menu.uptime ? "Up " + menu.uptime : ""
    readonly property int edge: Math.max(Theme.spaceL, Math.min(width, height) * 0.04)

    // where each action sits: [column, row, columns wide, rows tall]
    readonly property var cells: style === "horizon" ? menu.actions.map((a, i) => [i, 0, 1, 1])
        : style === "column" ? menu.actions.map((a, i) => [0, i, 1, 1])
        : [[[0, 0, 2, 2]],
           [[0, 0, 2, 2], [2, 0, 2, 2]],
           [[0, 0, 2, 2], [2, 0, 2, 1], [2, 1, 2, 1]],
           [[0, 0, 2, 2], [2, 0, 2, 1], [2, 1, 1, 1], [3, 1, 1, 1]],
           [[0, 0, 2, 2], [2, 0, 1, 1], [3, 0, 1, 1], [2, 1, 1, 1], [3, 1, 1, 1]],
           [[0, 0, 2, 2], [2, 0, 1, 1], [2, 1, 1, 1], [0, 2, 1, 1], [1, 2, 1, 1], [2, 2, 1, 1]]][count - 1]

    // the action an arrow key leads to: the nearest one that way, else the next or previous one (wraps)
    function step(dx, dy) {
        const mid = c => [c[0] + c[2] / 2, c[1] + c[3] / 2]
        const from = mid(cells[menu.selected])
        let best = -1, least = Infinity
        cells.forEach((c, i) => {
            const m = mid(c), ahead = (m[0] - from[0]) * dx + (m[1] - from[1]) * dy
            const aside = Math.abs((m[0] - from[0]) * dy) + Math.abs((m[1] - from[1]) * dx)
            if (ahead > 0 && aside < ahead * 2 && ahead + aside < least) { least = ahead + aside; best = i }
        })
        return best >= 0 ? best : (menu.selected + dx + dy + count) % count
    }

    // Horizon's text sits straight on the desktop, so it is dimmed further; past 0.5 Hyprland also blurs it (rules.lua)
    Rectangle { anchors.fill: parent; color: body.style === "horizon" ? Qt.alpha(Theme.base, 0.76) : Theme.backdrop }

    component Label: Text {
        color: Theme.text
        elide: Text.ElideRight
        font { family: Theme.font; pixelSize: Theme.fontLabel }
    }
    component Glyph: Text { font { family: Theme.iconFont; pixelSize: Theme.glyphL } }

    // what every action shares: the pointer, its name for screen readers and its colours
    component Action: Item {
        id: act
        required property var modelData
        required property int index
        readonly property bool lit: body.menu.selected === index
        readonly property bool asks: body.menu.confirming === modelData.id
        readonly property bool down: area.pressed
        // the chosen one is filled: accent, or the error colour for Shut down and while it asks
        readonly property bool red: asks || (lit && !!modelData.danger)
        readonly property color fill: red ? Theme.error : Theme.accent
        readonly property color ink: red ? Theme.errorText : Theme.accentText
        Accessible.role: Accessible.Button
        Accessible.name: modelData.label
        Accessible.description: body.menu.note(modelData)
        Accessible.onPressAction: body.menu.activate(index)
        scale: down ? Theme.pressScale : 1
        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }
        MouseArea {
            id: area
            anchors.fill: parent
            z: 1
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: body.menu.pick(act.index)   // not onEntered: a pointer that was already there picks nothing
            onClicked: body.menu.activate(act.index)
        }
    }

    // the time left for the second press, running out
    component Countdown: Rectangle {
        id: left
        property bool running: false
        property real full: 0
        visible: running
        height: 3
        radius: Theme.radius === 0 ? 0 : 1.5
        width: full
        NumberAnimation on width { running: left.running; from: left.full; to: 0; duration: body.menu.confirmTime }
    }

    component CloseButton: Rectangle {
        width: Math.max(36, Theme.hit); height: width
        radius: Theme.radius === 0 ? 0 : width / 2
        color: closeArea.containsMouse ? Theme.fillHover : Theme.fill
        Glyph { anchors.centerIn: parent; text: "\u{F0156}"; color: Theme.subtext; font.pixelSize: Theme.glyph }
        MouseArea {
            id: closeArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button
            Accessible.name: "Close"
            Accessible.onPressAction: body.menu.hide()
            onClicked: body.menu.hide()
        }
    }

    // ---- horizon ---------------------------------------------------------------------------------
    Loader {
        anchors.fill: parent
        active: body.style === "horizon"
        sourceComponent: Item {
            Column {
                id: stack
                anchors.centerIn: parent
                scale: Math.min(1, (body.width - 2 * body.edge) / width, (body.height - 2 * (body.edge + foot.height + Theme.spaceS)) / height)   // small screens
                Text {
                    id: word
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: body.current.label
                    color: body.asking || body.current.danger ? Theme.error : Theme.text
                    font { family: Theme.displayFont; pixelSize: Math.round(Theme.fontHero * 2.4); weight: Theme.displayWeight; letterSpacing: -2 }
                    transform: Translate { id: slide }
                    onTextChanged: if (Theme.moves) land.restart()
                    ParallelAnimation {
                        id: land
                        NumberAnimation { target: slide; property: "y"; from: Theme.travel; to: 0; duration: Theme.anim; easing.type: Theme.easing }
                        NumberAnimation { target: word; property: "opacity"; from: 0.3; to: 1; duration: Theme.anim; easing.type: Theme.easing }
                    }
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: body.about
                    color: body.asking ? Theme.text : Theme.subtext
                    font.pixelSize: Theme.fontTitle
                }
                Item {   // the space before the line of actions holds the countdown
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 200; height: 72
                    Countdown { anchors.horizontalCenter: parent.horizontalCenter; y: Theme.spaceL; full: parent.width; running: body.asking; color: Theme.error }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Theme.spaceS
                    Repeater {
                        model: body.menu.actions
                        Action {
                            id: dot
                            width: 104
                            height: disc.height + Theme.spaceM + name.height + 2 + letter.height
                            Rectangle {
                                id: disc
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 72; height: 72
                                radius: Theme.radius === 0 ? 0 : 36
                                color: dot.lit ? dot.fill : Theme.fill
                                border { width: dot.lit ? 0 : 1; color: Theme.stroke }
                                Behavior on color { ColorAnimation { duration: Theme.animFast } }
                                Glyph { anchors.centerIn: parent; text: dot.modelData.icon; color: dot.lit ? dot.ink : dot.modelData.danger ? Theme.error : Theme.text; font.pixelSize: Theme.glyphL + 8 }
                            }
                            Label {
                                id: name
                                anchors { top: disc.bottom; topMargin: Theme.spaceM; horizontalCenter: parent.horizontalCenter }
                                text: dot.modelData.label
                                color: dot.lit ? Theme.text : Theme.subtext
                                font.weight: Font.Medium
                            }
                            Label {
                                id: letter
                                anchors { top: name.bottom; topMargin: 2; horizontalCenter: parent.horizontalCenter }
                                text: dot.modelData.key
                                color: Theme.muted
                                font.pixelSize: Theme.fontCaption
                            }
                        }
                    }
                }
            }
            Label {
                id: foot
                visible: body.menu.details
                anchors { bottom: parent.bottom; bottomMargin: body.edge; horizontalCenter: parent.horizontalCenter }
                text: [body.menu.host, body.upFor].filter(t => t).join("  ·  ")
                color: Theme.subtext
            }
            CloseButton { anchors { top: parent.top; right: parent.right; margins: body.edge } }
        }
    }

    // ---- tiles -----------------------------------------------------------------------------------
    Loader {
        anchors.centerIn: parent
        active: body.style === "tiles"
        scale: body.shown ? 1 : Theme.startScale
        Behavior on scale { NumberAnimation { duration: body.shown ? Theme.enter : Theme.exit; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        sourceComponent: Item {
            id: grid
            readonly property int unit: 156
            readonly property int gap: Theme.spaceM
            readonly property int columns: Math.max(...body.cells.map(c => c[0] + c[2]))
            readonly property int rows: Math.max(...body.cells.map(c => c[1] + c[3]))
            function span(n) { return n * unit + (n - 1) * gap }
            readonly property int footer: 52
            implicitWidth: span(columns)
            implicitHeight: span(rows) + gap + footer
            scale: Math.min(1, (body.width - 2 * body.edge) / width, (body.height - 2 * body.edge) / height)
            MouseArea { anchors.fill: parent; Accessible.ignored: true }   // a click between two tiles doesn't close it
            Repeater {
                model: body.menu.actions
                Action {
                    id: tile
                    readonly property var cell: body.cells[index]
                    readonly property bool big: cell[2] * cell[3] === 4
                    x: cell[0] * (grid.unit + grid.gap)
                    y: cell[1] * (grid.unit + grid.gap)
                    width: grid.span(cell[2])
                    height: grid.span(cell[3])
                    Glass { anchors.fill: parent; strong: true; radius: Theme.radius }
                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.radius
                        color: tile.fill
                        opacity: tile.lit ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                    }
                    Glyph {
                        anchors { left: parent.left; top: parent.top; margins: tile.big ? Theme.spaceXl : Theme.spaceL }
                        text: tile.modelData.icon
                        color: tile.lit ? tile.ink : tile.modelData.danger ? Theme.error : Theme.text
                        font.pixelSize: tile.big ? Theme.iconLarge * 2 : Theme.iconLarge
                    }
                    Label {
                        anchors { right: parent.right; top: parent.top; margins: tile.big ? Theme.spaceXl : Theme.spaceL }
                        text: tile.modelData.key
                        color: tile.lit ? tile.ink : Theme.muted
                        font.weight: Font.DemiBold
                    }
                    Label {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: tile.big ? Theme.spaceXl : Theme.spaceL }
                        text: tile.modelData.label
                        color: tile.lit ? tile.ink : Theme.text
                        font { family: tile.big ? Theme.displayFont : Theme.font; pixelSize: tile.big ? Theme.fontHero : Theme.fontTitle; weight: tile.big ? Theme.displayWeight : Font.DemiBold }
                    }
                }
            }
            Glass {   // what the chosen one does, and which computer this is
                y: grid.span(grid.rows) + grid.gap
                width: grid.width
                height: grid.footer
                strong: true
                radius: Theme.radius
                Label {
                    id: aboutText
                    anchors { left: parent.left; right: upText.left; margins: Theme.spaceL; verticalCenter: parent.verticalCenter }
                    text: body.about
                    font.weight: body.asking ? Font.DemiBold : Font.Medium
                }
                Label {
                    id: upText
                    anchors { right: parent.right; rightMargin: Theme.spaceL; verticalCenter: parent.verticalCenter }
                    text: body.menu.details && !body.asking ? body.menu.host : ""
                    elide: Text.ElideNone
                    color: Theme.subtext
                }
                Countdown {
                    anchors { right: parent.right; rightMargin: Theme.spaceL; verticalCenter: parent.verticalCenter }
                    full: 96; running: body.asking; color: Theme.error
                }
            }
        }
    }

    // ---- column ----------------------------------------------------------------------------------
    Loader {
        active: body.style === "column"
        height: parent.height
        width: Math.min(400, parent.width)
        x: body.shown ? 0 : -Theme.travel * 3
        Behavior on x { NumberAnimation { duration: body.shown ? Theme.enter : Theme.exit; easing.type: Theme.easing } }
        sourceComponent: Rectangle {
            id: panel
            color: Theme.glassStrong
            readonly property int pad: Math.min(Theme.spaceXl + Theme.spaceS, body.edge)
            MouseArea { anchors.fill: parent; Accessible.ignored: true }
            Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                        width: Theme.line; color: Theme.stroke }
            Column {
                id: head
                anchors { left: parent.left; right: shut.left; top: parent.top; margins: panel.pad }
                spacing: Theme.spaceXs
                Label {
                    width: parent.width
                    text: body.menu.details && body.menu.host ? body.menu.host : "Power"
                    font { family: Theme.displayFont; pixelSize: Theme.fontDisplay; weight: Theme.displayWeight }
                }
                Label { width: parent.width; visible: text !== ""; text: body.upFor; color: Theme.subtext }
            }
            CloseButton { id: shut; anchors { right: parent.right; top: parent.top; margins: panel.pad } }
            Column {
                id: list
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: panel.pad }
                spacing: Theme.spaceXs
                // short screens: lower rows, then without the line that says what each does
                readonly property int rowRoom: (panel.height - head.height - 3 * panel.pad) / body.count - spacing
                Repeater {
                    model: body.menu.actions
                    Action {
                        id: line
                        width: list.width
                        height: Math.max(36, Math.min(76, list.rowRoom))
                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.radius
                            color: line.fill
                            opacity: line.lit ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                        }
                        Glyph {
                            id: lineIcon
                            anchors { left: parent.left; leftMargin: Theme.spaceL; verticalCenter: parent.verticalCenter }
                            width: Theme.iconLarge
                            horizontalAlignment: Text.AlignHCenter
                            text: line.modelData.icon
                            color: line.lit ? line.ink : line.modelData.danger ? Theme.error : Theme.text
                            font.pixelSize: Theme.glyphL + 6
                        }
                        Column {
                            anchors { left: lineIcon.right; leftMargin: Theme.spaceL; right: lineKey.left; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
                            spacing: 2
                            Label { width: parent.width; text: line.asks && line.height < 56 ? body.about : line.modelData.label; color: line.lit ? line.ink : Theme.text
                                    font { pixelSize: Theme.fontTitle; weight: Font.DemiBold } }
                            Label { width: parent.width; visible: line.height >= 56; text: line.asks ? body.about : body.menu.note(line.modelData)
                                    color: line.lit ? line.ink : Theme.subtext }
                        }
                        Label {
                            id: lineKey
                            anchors { right: parent.right; rightMargin: Theme.spaceL; verticalCenter: parent.verticalCenter }
                            text: line.modelData.key
                            color: line.lit ? line.ink : Theme.muted
                            font.weight: Font.DemiBold
                        }
                        Countdown {
                            anchors { left: parent.left; leftMargin: Theme.spaceL; bottom: parent.bottom; bottomMargin: Theme.spaceXs + 2 }
                            full: line.width - 2 * Theme.spaceL; running: line.asks; color: line.ink
                        }
                    }
                }
            }
        }
    }
}
