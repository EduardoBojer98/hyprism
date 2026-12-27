import QtQuick
import QtQuick.Layouts

// A flyout's sliders (Flyouts.qml), as `parts` says: "display" (brightness and the other screens), "sound" and "mic", each
// headed by its device name, which opens the devices.
ControlCenterTile {
    id: mod
    Layout.fillWidth: true
    Layout.preferredHeight: rows.implicitHeight + Theme.ccInset * 2
    property var host: null   // the panel it sits in (PanelState)
    property var parts: ["display", "sound", "mic"]
    readonly property bool hasDisplay: parts.includes("display") && Sys.brightness >= 0
    readonly property bool hasSound: parts.includes("sound")
    readonly property bool hasMic: parts.includes("mic")
    // counts the monitors that answered, never `visible` (false while this card is hidden)
    readonly property bool hasAny: hasDisplay || (screens.item?.hasAny ?? false) || hasSound || hasMic
    visible: hasAny

    ColumnLayout {
        id: rows
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.ccInset }
        spacing: Theme.spaceS

        ControlCenterSliderHead { visible: mod.hasDisplay || (screens.item?.hasAny ?? false); title: "Screen" }
        ControlCenterBar {
            visible: mod.hasDisplay
            host: mod.host
            icon: "\u{F00DF}"
            label: (screens.item?.answered ?? 0) > 0 ? "Built-in screen" : "Brightness"
            value: Sys.brightness / 100
            onMoved: v => Sys.setBrightness(v * 100)
        }
        Loader {
            id: screens
            Layout.fillWidth: true
            active: mod.parts.includes("display")
            visible: item?.hasAny ?? false
            sourceComponent: ControlCenterScreens { host: mod.host }
        }

        Repeater {
            model: ["sound", "mic"].filter(p => mod.parts.includes(p))
            ColumnLayout {
                id: part
                required property string modelData
                readonly property bool mic: modelData === "mic"
                readonly property string list: mic ? "in" : "out"
                readonly property var node: mic ? Sys.source : Sys.sink
                readonly property bool off: node?.audio?.muted ?? false
                Layout.fillWidth: true
                spacing: Theme.spaceS
                ControlCenterSliderHead {
                    title: part.mic ? "Microphone" : "Sound"
                    detail: Sys.nodeName(part.node) || (part.mic ? "No input" : "No output")
                    isExpanded: mod.host.expanded === part.list
                    onClicked: mod.host.toggleExpanded(part.list)
                }
                ControlCenterBar {
                    host: mod.host
                    icon: ControlCenter.items[part.modelData].glyph
                    hint: part.off ? "Unmute" : "Mute"
                    value: ControlCenter.levelOf(part.modelData)
                    onMoved: v => ControlCenter.setLevel(part.modelData, v)
                    onIconClicked: ControlCenter.mute(part.modelData)
                }
                ControlCenterReveal {
                    open: mod.host.expanded === part.list
                    Loader { Layout.fillWidth: true; sourceComponent: part.mic ? inputs : outputs }
                }
            }
        }
    }
    Component { id: outputs; ControlCenterOutputs { host: mod.host } }
    Component { id: inputs; ControlCenterInputs {} }
}
