import QtQuick
import QtQuick.Layouts

// Small heading inside a list ("Known networks", "Apps")
Text {
    Layout.fillWidth: true
    Layout.leftMargin: 6
    Layout.topMargin: 6
    Layout.bottomMargin: 2
    color: Theme.muted
    font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold }
}
