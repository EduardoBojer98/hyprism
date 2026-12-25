import QtQuick
import QtQuick.Layouts

// One session in the Claude panel (a row of its MenuList). Picking it brings the session up.
//   needs you          a card: the name and since when, the whole question, the project and a button
//   working, finished  a mark, the name over what it does or said last; since when over the project at the right
//   idle               one quiet line: the name and since when
Rectangle {
    id: row
    required property string modelData       // ClaudeCode.byId's key
    readonly property var s: ClaudeCode.byId[modelData] ?? ({ name: "", project: "", text: "", need: "", mood: "sleep", since: 0 })
    readonly property bool menuRow: true     // MenuList finds its rows by this
    readonly property bool lit: area.containsMouse || activeFocus
    readonly property bool alert: s.mood === "alert"
    readonly property bool idle: s.mood === "sleep"
    readonly property int pad: alert ? Theme.spaceM : Theme.spaceS
    readonly property var ask: s.ask ?? null // a permission request that can be answered right here
    readonly property var rules: ask?.rules ?? []
    // a button that appears under a moving pointer must not take the click: Allow wakes up a moment after its request
    readonly property string askKey: ask?.key ?? ""
    property bool armed: false
    onAskKeyChanged: { armed = false; if (askKey) arm.restart() }
    Component.onCompleted: if (askKey) arm.restart()
    Timer { id: arm; interval: 800; onTriggered: row.armed = true }
    readonly property string detail: (s.need === "maybe" ? "May be waiting: " : "") + s.text || ({ alert: "Waiting for your answer", work: "Thinking", happy: "Finished" })[s.mood] || ""
    property bool indented: false            // an idle one under the line that folds them: its name under that line's text
    signal clicked()

    Layout.fillWidth: true
    implicitHeight: (alert ? card.implicitHeight : idle ? name.implicitHeight : lines.implicitHeight) + (idle ? Theme.spaceXs : pad) * 2
    radius: alert ? Theme.radius : Theme.radiusSmall
    color: alert ? Qt.alpha(Theme.warning, lit ? 0.22 : 0.13) : lit ? Theme.fillHover : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.animFast } }
    scale: area.pressed ? Theme.pressScale : 1
    Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }

    activeFocusOnTab: true
    Keys.onReturnPressed: row.clicked()
    Keys.onEnterPressed: row.clicked()
    Keys.onSpacePressed: row.clicked()
    Accessible.role: Accessible.MenuItem
    Accessible.name: ({ alert: "Needs you", work: "Working", happy: "Finished", sleep: "Idle" })[s.mood] + ": " + s.name + ", " + s.project + ". " + detail
    Accessible.focusable: true
    Accessible.onPressAction: row.clicked()

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }

    component Words: Text {
        textFormat: Text.PlainText           // names and messages are data, never markup
        elide: Text.ElideRight
        color: Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } }
    }

    component Tag: Rectangle {   // who it is, when it isn't Claude Code on Claude
        visible: (row.s.agent ?? "") !== ""
        implicitWidth: who.implicitWidth + 12; implicitHeight: who.implicitHeight + 2
        radius: Theme.radius === 0 ? 0 : height / 2
        color: Theme.fillActive
        Words { id: who; anchors.centerIn: parent; text: row.s.agent ?? ""; color: Theme.text }
    }

    ColumnLayout {   // needs you
        id: card
        visible: row.alert
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: row.pad }
        spacing: Theme.spaceXs
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceS
            Words { Layout.fillWidth: true; text: row.s.name; color: Theme.text; font.weight: Font.DemiBold }
            Tag {}
            Words { text: ClaudeCode.age(row.s.since) }
        }
        Words {
            Layout.fillWidth: true
            text: row.detail
            wrapMode: Text.Wrap
            maximumLineCount: 4
            color: Theme.text
            font.pixelSize: Theme.fontTitle
        }
        Rectangle {   // what will run, in full: Allow works once all of it has been in view
            visible: row.ask !== null
            Layout.fillWidth: true
            implicitHeight: Math.min(full.implicitHeight, Theme.fontCaption * 9) + Theme.spaceS * 2
            radius: Theme.radiusSmall
            color: Theme.fill
            Flickable {
                id: view
                property bool read: false
                function check() { if (row.ask && height > 0 && (contentHeight <= height + 1 || atYEnd)) read = true }
                onContentHeightChanged: check()
                onHeightChanged: check()
                onAtYEndChanged: check()
                Connections { target: row; function onAskKeyChanged() { view.read = false; view.contentY = 0; Qt.callLater(view.check) } }
                anchors { fill: parent; margins: Theme.spaceS }
                clip: true
                contentHeight: full.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                Text {
                    id: full
                    width: view.width
                    text: row.ask?.full ?? ""
                    textFormat: Text.PlainText
                    wrapMode: Text.WrapAnywhere
                    color: Theme.text
                    font { family: Theme.monoFont; pixelSize: Theme.fontCaption }
                }
            }
        }
        Words { visible: row.ask !== null && !view.read; text: "Scroll to the end to allow it" }
        Words {
            visible: row.ask !== null
            Layout.fillWidth: true
            wrapMode: Text.WrapAnywhere
            elide: Text.ElideNone            // what a whole session would be allowed is never cut short
            text: "In " + row.s.project + (row.rules.length ? "\nFor the session: " + row.rules.join(", ") : "")
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spaceXs
            spacing: Theme.spaceS
            Words { Layout.fillWidth: true; text: row.ask ? "" : row.s.project }
            PillButton { visible: row.ask !== null; text: "Deny"; onClicked: ClaudeCode.answer(row.askKey, "deny") }
            PillButton { visible: row.ask !== null && row.rules.length > 0; enabled: row.armed && view.read; text: "Allow for session"; onClicked: ClaudeCode.answer(row.askKey, "session") }
            PillButton { visible: row.ask !== null; primary: true; enabled: row.armed && view.read; text: "Allow once"; onClicked: ClaudeCode.answer(row.askKey, "allow") }
            PillButton {
                visible: row.ask === null
                primary: true
                activeFocusOnTab: false      // the card itself takes the keyboard
                text: ({ permission: "Allow or deny", question: "Answer", plan: "Read the plan" })[row.s.need] ?? "Open"
                onClicked: row.clicked()
            }
        }
    }

    Item {           // working (a dot that breathes) or finished (a check)
        id: mark
        visible: !row.alert && !row.idle
        anchors { left: parent.left; leftMargin: Theme.spaceS }
        y: lines.y + (name.height - height) / 2
        width: Theme.iconSmall; height: width
        Rectangle {
            anchors.centerIn: parent
            visible: row.s.mood === "work"
            width: 8; height: 8; radius: Theme.radius === 0 ? 0 : 4
            color: "#d97757"   // palette: Clawd's own colour
            SequentialAnimation on opacity {
                running: row.visible && row.s.mood === "work" && Theme.animate
                loops: Animation.Infinite
                NumberAnimation { to: 0.35; duration: Theme.pulse; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: Theme.pulse; easing.type: Easing.InOutSine }
            }
        }
        Text {
            anchors.centerIn: parent
            visible: row.s.mood === "happy"
            text: "\u{F05E0}"
            color: Theme.success
            font { family: Theme.iconFont; pixelSize: Theme.fontTitle }
        }
    }
    Column {
        id: lines
        visible: !row.alert
        anchors { left: row.idle && !row.indented ? parent.left : mark.right; right: aside.left; leftMargin: Theme.spaceS; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
        spacing: 2
        Row {
            width: parent.width
            spacing: Theme.spaceS
            Words {
                id: name
                width: Math.min(implicitWidth, parent.width - (tag.visible ? tag.width + parent.spacing : 0))
                text: row.s.name
                color: row.idle && !row.lit ? Theme.subtext : Theme.text
                font { pixelSize: Theme.fontSize; weight: row.idle ? Font.Normal : Font.DemiBold }
            }
            Tag { id: tag; anchors.verticalCenter: parent.verticalCenter }
        }
        Words { visible: !row.idle; width: parent.width; text: row.detail; wrapMode: Text.Wrap; maximumLineCount: row.s.mood === "happy" ? 2 : 1 }
        Item {   // how full its context is
            readonly property real part: row.s.full ?? 0
            visible: !row.idle && part > 0
            width: parent.width; height: 14
            Accessible.role: Accessible.StaticText
            Accessible.name: "Context " + note.text
            ClaudeMeter { id: meter; width: 96; anchors.verticalCenter: parent.verticalCenter; part: parent.part }
            Words {
                id: note
                anchors { left: meter.right; leftMargin: Theme.spaceS; right: parent.right; verticalCenter: parent.verticalCenter }
                text: Math.round(parent.part * 100) + (parent.part >= 0.85 ? "%, nearly full" : "% full")
            }
        }
    }
    Column {
        id: aside
        visible: !row.alert
        anchors { right: parent.right; rightMargin: Theme.spaceS; top: lines.top }
        width: Math.min(row.width * 0.3, Math.max(when.implicitWidth, row.idle ? 0 : where.implicitWidth))
        spacing: 2
        Words { id: when; width: parent.width; height: name.height; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignRight; text: ClaudeCode.age(row.s.since) }
        Words { id: where; visible: !row.idle; width: parent.width; horizontalAlignment: Text.AlignRight; text: row.s.project }
    }
}
