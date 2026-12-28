import QtQuick
import QtQuick.Layouts

// One setting: label and hint on the left, its control on the right. When the window is too
// narrow for both side by side, the control moves under the text.
Item {
    id: row

    property string label
    property string hint
    default property alias control: slot.data
    // The options this row sets, as "section.key" ("theme.key" for an adjustment of the theme). Bound controls
    // (ConfigToggle, ConfigChoice, ConfigSlider, ThemeChoice) are found by themselves; a row with its own control names them.
    // One that is away from its default shows a dot after the label, and a click on it puts the default back.
    property var saves: []
    property var bound: []
    readonly property var options: bound.concat(saves)
    readonly property bool changed: options.some(o => SettingsApp.optionChanged(o))
    // under the text when they don't fit side by side, or when a long hint would be squeezed into 3+ lines
    readonly property real textRoom: width - slot.implicitWidth - 48
    readonly property bool stacked: width > 0 && (textRoom < 200 || (hint.length > 60 && textRoom < 300))

    // controls that take an accessibleName and have none are named by this row's label
    Component.onCompleted: {
        const found = []
        for (const c of slot.children) {
            if (c.accessibleName === "") c.accessibleName = Tr.t(row.label)
            c.y = Qt.binding(() => (slot.height - c.height) / 2)   // a field beside a taller button stays level with it
            if (c.maxWidth !== undefined) c.maxWidth = Qt.binding(() => row.width > 0 ? Array.from(slot.children).reduce((w, o) => o === c || !o.visible ? w : w - o.width - slot.spacing, row.width - 32) : Infinity)
            if (c.key && (c.section || c.adjusts)) found.push((c.adjusts ? "theme" : c.section) + "." + c.key)
        }
        if (found.length) bound = found
    }
    HoverHandler { id: over }

    Layout.fillWidth: true

    // Settings search lands here: the row lights up in the accent wash, then fades back
    function flash() { glow.restart() }
    Rectangle {
        id: mark
        anchors { fill: parent; margins: 3 }
        radius: Math.max(0, Theme.radius - 3)
        color: Theme.accentWash
        border { color: Theme.accent; width: 1 }
        opacity: 0
        SequentialAnimation {
            id: glow
            NumberAnimation { target: mark; property: "opacity"; to: 1; duration: Theme.animFast }
            PauseAnimation { duration: Theme.pulse }
            NumberAnimation { target: mark; property: "opacity"; to: 0; duration: Theme.pulse }
        }
    }
    // tall controls (a wrapped swatch grid, a list) make the row taller, never spill over its border
    implicitHeight: stacked ? texts.implicitHeight + slot.implicitHeight + 34 : Math.max(48, texts.implicitHeight + 20, slot.implicitHeight + 24)

    Column {
        id: texts
        anchors { left: parent.left; leftMargin: 16; right: row.stacked ? parent.right : slot.left; rightMargin: 16 }
        y: row.stacked ? 12 : (row.height - height) / 2
        Text {
            id: name
            width: parent.width - (row.changed ? 26 : 0)
            text: Tr.t(row.label)
            color: Theme.text
            elide: Text.ElideRight
            font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium }
            Item {   // changed: a dot; an arrow back while the pointer or the keyboard is here
                visible: row.changed
                x: Math.min(name.implicitWidth, name.width) + 4
                anchors.verticalCenter: parent.verticalCenter
                width: 22; height: 22
                activeFocusOnTab: row.changed
                Accessible.role: Accessible.Button
                Accessible.name: "Put " + row.label + " back to its default"
                Accessible.onPressAction: SettingsApp.resetOptions(row.options)
                Keys.onSpacePressed: SettingsApp.resetOptions(row.options)
                Keys.onReturnPressed: SettingsApp.resetOptions(row.options)
                FocusRing { radius: 11 }
                Rectangle {
                    visible: !back.visible
                    anchors.centerIn: parent
                    width: 6; height: 6; radius: 3
                    color: Theme.accent
                }
                Text {
                    id: back
                    visible: over.hovered || parent.activeFocus
                    anchors.centerIn: parent
                    text: "\u{F099B}"
                    color: backArea.containsMouse ? Theme.accent : Theme.subtext
                    font { family: Theme.iconFont; pixelSize: Theme.glyphS }
                }
                MouseArea { id: backArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: SettingsApp.resetOptions(row.options) }
                ToolTipText { shown: backArea.containsMouse; text: "Back to the default" }
            }
        }
        Text {
            visible: row.hint !== ""
            width: parent.width
            text: Tr.t(row.hint)
            color: Theme.subtext   // readable copy: secondary text (4.5:1+), not the faint tone
            wrapMode: Text.Wrap
            font { family: Theme.font; pixelSize: Theme.fontCaption }
        }
    }

    Row {
        id: slot
        x: row.stacked ? 16 : row.width - width - 16
        y: row.stacked ? texts.y + texts.height + 10 : (row.height - height) / 2
        spacing: 8
    }
}
