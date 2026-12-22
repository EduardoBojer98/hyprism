import QtQuick
import QtQuick.Layouts

// Night Light: a warmer picture in the evening (NightLight.qml, Config.nightLight).
ColumnLayout {
    id: page
    spacing: Theme.spaceXl

    SettingGroup {
        title: "When"
        SettingRow {
            label: "Turn on"
            hint: NightLight.sun ? `Sunset ${NightLight.clock(NightLight.sun.set)}, sunrise ${NightLight.clock(NightLight.sun.rise)}` + (NightLight.place?.name ? ` in ${NightLight.place.name}` : "") : ""
            ConfigChoice { section: "nightLight"; key: "mode"; values: ["off", "on", "sun", "schedule"]; labels: ["Off", "Always", "Sunset to sunrise", "Custom hours"] }
        }
        SettingRow {   // sunset and sunrise come from the first weather place
            label: "Place"
            hint: NightLight.place ? `${NightLight.place.name}: the first place in Weather` : "Sunset to sunrise needs a place: add one in Weather"
            PillButton { text: "Open Weather"; onClicked: SettingsApp.show("weather") }
        }
        SettingRow {
            saves: ["nightLight.temperature"]
            label: "Warmth"
            hint: `${Config.nightLight.temperature} K` + (NightLight.active ? "" : " (applies when Night Light is on)")
            Slider {
                width: 220
                // 6000 K (neutral) at the left, 2500 K (warmest) at the right
                value: (6000 - Config.nightLight.temperature) / 3500
                onMoved: v => Config.set("nightLight", "temperature", Math.round((6000 - v * 3500) / 100) * 100)
            }
        }
        SettingRow {
            visible: Config.nightLight.mode === "schedule"
            label: "From – to"
            hint: "24-hour time, e.g. 21:00 – 07:00"
            RowLayout {
                spacing: Theme.spaceS
                Repeater {
                    model: ["from", "to"]
                    TextField {
                        required property string modelData
                        Layout.preferredWidth: 72
                        text: Config.nightLight[modelData]
                        invalid: !/^([01]?\d|2[0-3]):[0-5]\d$/.test(text)
                        onAccepted: if (!invalid) Config.set("nightLight", modelData, text.length === 4 ? "0" + text : text)
                        // typing breaks the text binding: show the saved value again after any change
                        Connections {
                            target: Config
                            function onNightLightChanged() { parent.text = Config.nightLight[parent.modelData] }
                        }
                    }
                }
            }
        }
    }

    ResetGroup { sections: ["nightLight"] }
}
