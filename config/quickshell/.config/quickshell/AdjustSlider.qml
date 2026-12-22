import QtQuick

// A row with a slider for one number of the theme (Themes.adjust): letting go on the theme's own value removes the
// adjustment. key: radius | gapsIn | gapsOut | border | size
SettingRow {
    id: as
    property string key
    property real value
    property real from: 0
    property real to: 10
    property string unit: ""
    readonly property var base: Themes.get(Config.appearance.theme)   // the theme as shipped
    saves: ["theme." + key]
    Row {
        spacing: 10
        Slider {
            width: 170; height: Math.max(22, Theme.hit)
            anchors.verticalCenter: parent.verticalCenter
            accessibleName: as.label
            value: (as.value - as.from) / (as.to - as.from)
            onMoved: v => {
                const n = Math.round(as.from + v * (as.to - as.from))
                const own = ({ radius: as.base.shape.radius, gapsIn: as.base.hypr.gapsIn, gapsOut: as.base.hypr.gapsOut,
                               border: as.base.hypr.border, size: as.base.font.size })[as.key]
                if (n !== as.value) Themes.adjust(as.key, n === own ? undefined : n)
            }
        }
        Text {
            width: 44
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(as.value) + as.unit
            color: Theme.subtext
            horizontalAlignment: Text.AlignRight
            font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } }
        }
    }
}
