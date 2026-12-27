import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

// Which microphone records. In the Control Center's Microphone list and the bar's sound flyout.
ColumnLayout {
    Layout.fillWidth: true
    spacing: 2

    ControlCenterSectionLabel { text: "Record from" }
    Repeater {
        model: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioSource)
        ControlCenterDeviceRow {
            required property var modelData
            glyph: modelData.name.startsWith("bluez") ? "\u{F02CE}" : "\u{F036C}"
            title: Sys.nodeName(modelData)
            subtitle: Sys.audioKind(modelData)
            selected: modelData === Sys.source
            onClicked: Pipewire.preferredDefaultAudioSource = modelData
        }
    }
}
