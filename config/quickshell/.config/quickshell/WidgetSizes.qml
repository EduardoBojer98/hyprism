import QtQuick

// The sizes a widget comes in, drawn: each a button with its shape on the four columns. A click takes it.
Flow {
    id: sizes
    property string widget
    readonly property string now: Widgets.sizeOf(widget)
    readonly property int unit: 9
    spacing: Theme.spaceS
    Repeater {
        model: Widgets.bySize(sizes.widget)
        Rectangle {
            id: one
            required property string modelData
            readonly property bool on: modelData === sizes.now
            readonly property int w: Number(modelData[0])
            readonly property int h: Number(modelData[2])
            width: sizes.unit * 4 + 9 + Theme.spaceM * 2; height: sizes.unit * 6 + 15 + said.implicitHeight + Theme.spaceS * 2 + Theme.spaceXs
            radius: Theme.radius
            color: on ? Theme.accentWash : area.containsMouse ? Theme.fillHover : Theme.fill
            border { width: on ? 2 : 1; color: on ? Theme.accent : Theme.stroke }
            activeFocusOnTab: true
            Keys.onSpacePressed: Widgets.resize(sizes.widget, modelData)
            Keys.onReturnPressed: Widgets.resize(sizes.widget, modelData)
            FocusRing {}
            Accessible.role: Accessible.RadioButton
            Accessible.name: w + " by " + h + " cells"
            Accessible.checkable: true
            Accessible.checked: on
            Accessible.focusable: true
            Accessible.onPressAction: Widgets.resize(sizes.widget, modelData)
            Grid {
                id: cells
                x: Theme.spaceM; y: Theme.spaceS
                columns: 4; spacing: 3
                Repeater {
                    model: 24
                    Rectangle {
                        required property int index
                        width: sizes.unit; height: width; radius: Theme.radius === 0 ? 0 : 2
                        color: index % 4 < one.w && Math.floor(index / 4) < one.h ? (one.on ? Theme.accent : Theme.subtext) : Theme.fillActive
                    }
                }
            }
            WidgetLabel { id: said; anchors { horizontalCenter: parent.horizontalCenter; top: cells.bottom; topMargin: Theme.spaceXs } look: "caption"; text: Widgets.sizeName(one.modelData); color: one.on ? Theme.text : Theme.subtext; font.weight: one.on ? Font.DemiBold : Font.Normal }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Widgets.resize(sizes.widget, one.modelData) }
        }
    }
}
