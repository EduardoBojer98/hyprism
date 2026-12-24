import QtQuick

// The app's buttons as pills.
Row {
    id: pills
    required property var of
    visible: of.buttons.length > 0
    spacing: Theme.spaceXs
    Repeater {
        model: pills.of.buttons
        PillButton { required property var modelData; text: modelData.text; onClicked: modelData.invoke() }
    }
}
