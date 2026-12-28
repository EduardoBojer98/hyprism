import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC

// A card in the middle of the Settings window, over a dimmed page, to edit one thing without scrolling to it. Edits
// apply at once (the bar, dock … follow); Cancel (Esc, a click outside) puts back what `section.key` was when the sheet
// opened, Save (Enter outside a text field) keeps it. Put the editor in it; call show().
//   SettingsSheet { id: sheet; section: "bar"; key: "items"; title: "Clock"; SettingsBarItem { … } }
Item {
    id: sh

    property string title
    property string glyph
    property string section      // the Config value to put back on Cancel (a whole object: one Config.set)
    property string key
    property var keys: []        // more values of that section the body also edits; Cancel puts each back
    property Item returnTo       // gets the focus back when it closes
    property bool shown: false
    property bool closeOnSave: true   // false: the page checks the form first and calls close() itself when it is fine
    property string saveText: "Save"
    property var snapshot
    onShownChanged: SettingsApp.sheetOpen = shown
    // Settings keeps its page while closed: closing it with a sheet open cancels the sheet, so it isn't there on reopen
    Connections { target: SettingsApp; function onOpenChanged() { if (!SettingsApp.open && sh.shown) sh.cancel() } }   // the page and sidebar stop taking clicks and Tab while it is open
    Component.onDestruction: if (shown) SettingsApp.sheetOpen = false
    default property alias content: body.data

    signal saved()
    signal cancelled()

    parent: SettingsApp.sheetHost
    anchors.fill: parent
    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: sh.shown ? Theme.enter : Theme.exit; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }

    function show() {
        snapshot = {}   // one entry per key; a key that was absent stays out (nothing to put back)
        for (const k of [key].concat(keys)) if (Config[section]?.[k] !== undefined) snapshot[k] = JSON.parse(JSON.stringify(Config[section][k]))
        returnTo = Window.window?.activeFocusItem ?? null
        shown = true
        card.forceActiveFocus()
    }
    function close() { shown = false; if (returnTo) returnTo.forceActiveFocus() }
    function save() { saved(); if (closeOnSave) close() }
    function cancel() {
        if (!shown) return   // already closing (a click on the fading backdrop after Save)
        if (section !== "") for (const k of Object.keys(snapshot)) Config.set(section, k, snapshot[k])
        cancelled(); close()
    }

    MouseArea {   // the dimmed page: a click on it is Cancel, and nothing reaches the page under it
        anchors.fill: parent
        enabled: sh.shown
        acceptedButtons: Qt.AllButtons
        onClicked: sh.cancel()
        onWheel: wheel => wheel.accepted = true
        Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.base, 0.6) }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(560, sh.width - Theme.spaceXl * 2)
        height: Math.min(sh.height - Theme.spaceXl * 2, col.implicitHeight + Theme.spaceL * 2)
        radius: Theme.radius
        color: Theme.surfaceColor
        border { color: Theme.stroke; width: Theme.line }
        clip: true
        // a few pixels up and small, settling as it fades in (reduced motion: no scale or rise)
        scale: sh.shown || !Theme.moves ? 1 : 0.97
        transform: Translate { y: sh.shown || !Theme.moves ? 0 : Theme.spaceS; Behavior on y { NumberAnimation { duration: Theme.enter; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } } }
        Behavior on scale { NumberAnimation { duration: sh.shown ? Theme.enter : Theme.exit; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        Accessible.role: Accessible.Dialog
        Accessible.name: Tr.t(sh.title)

        MouseArea { anchors.fill: parent }   // a click on the card isn't a click outside
        Keys.onEscapePressed: sh.cancel()
        Keys.onPressed: e => {
            if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !(Window.window?.activeFocusItem?.cursorPosition >= 0)) { sh.save(); e.accepted = true }
        }

        ColumnLayout {
            id: col
            anchors { fill: parent; margins: Theme.spaceL }
            spacing: Theme.spaceM

            RowLayout {
                spacing: Theme.spaceS
                Text {
                    visible: sh.glyph !== ""
                    text: sh.glyph
                    color: Theme.accent
                    font { family: Theme.iconFont; pixelSize: Theme.glyphS }
                }
                Text {
                    Layout.fillWidth: true
                    text: Tr.t(sh.title)
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.displayFont; pixelSize: Theme.fontHeading; weight: Font.DemiBold }
                }
            }

            Flickable {
                id: flick
                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitHeight: body.implicitHeight
                contentHeight: body.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                QQC.ScrollBar.vertical: GlassScrollBar {}
                ColumnLayout { id: body; width: flick.width; spacing: Theme.spaceM }
            }

            RowLayout {
                spacing: Theme.spaceS
                Item { Layout.fillWidth: true }
                PillButton { text: "Cancel"; onClicked: sh.cancel() }
                PillButton { text: sh.saveText; primary: true; onClicked: sh.save() }
            }
        }
    }
}
