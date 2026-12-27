import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

// Where sound plays: the speakers and headphones to choose from, then each app's own volume. In the Control Center's Volume
// list and the bar's sound flyout.
ColumnLayout {
    id: mod
    property var host: null   // the panel it sits in (PanelState)
    Layout.fillWidth: true
    spacing: 2

    ControlCenterSectionLabel { text: "Play sound through" }
    Repeater {
        model: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioSink)
        ControlCenterDeviceRow {
            required property var modelData
            glyph: Sys.audioGlyph(modelData)
            title: Sys.nodeName(modelData)
            subtitle: Sys.audioKind(modelData)
            selected: modelData === Sys.sink
            onClicked: Pipewire.preferredDefaultAudioSink = modelData
        }
    }
    ControlCenterSectionLabel { visible: Sys.streams.length > 0; text: "Apps" }
    Repeater {
        model: Sys.streams
        ColumnLayout {
            id: app
            required property var modelData
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            Layout.bottomMargin: 4
            spacing: 4
            ControlCenterBar {
                host: mod.host
                label: app.modelData.properties["application.name"] || app.modelData.description || app.modelData.name
                icon: app.modelData.audio?.muted ? "\u{F075F}" : "\u{F057E}"
                hint: app.modelData.audio?.muted ? "Unmute" : "Mute"
                value: app.modelData.audio?.muted ? 0 : (app.modelData.audio?.volume ?? 0)
                onMoved: v => { if (app.modelData.audio) { app.modelData.audio.muted = false; app.modelData.audio.volume = v } }
                onIconClicked: if (app.modelData.audio) app.modelData.audio.muted = !app.modelData.audio.muted
            }
        }
    }
}
