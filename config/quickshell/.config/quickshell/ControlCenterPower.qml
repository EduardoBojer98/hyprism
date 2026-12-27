import QtQuick
import QtQuick.Layouts

// The power mode choice, with the processor's temperature, in the battery's flyout (ControlCenterBattery.qml).
ColumnLayout {
    id: pw
    property var host: null   // the panel it sits in (PanelState)
    Layout.fillWidth: true
    spacing: ControlCenter.gap

    ControlCenterModule {
        title: "Power mode"
        detail: Config.controlCenter.showHardware && !isNaN(Sensors.cpu) ? `CPU ${Math.round(Sensors.cpu)}°` : ""
        warn: Sensors.cpu >= 90
        onDetailClicked: { pw.host.hide(); SettingsApp.show(Machine.asus ? "asus" : "power") }
        ControlCenterModes {   // the asusctl / power-profiles id stays "quiet"; people read Silent
            options: [{ glyph: "\u{F0F86}", name: "Silent" }, { glyph: "\u{F0F85}", name: "Balanced" }, { glyph: "\u{F04C5}", name: "Performance" }]
            current: PowerMode.profile
            accessibleName: "Power mode"
            onPicked: i => PowerMode.set(i)
        }
    }
}
