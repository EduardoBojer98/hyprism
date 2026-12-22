// A choice saved as an adjustment of the active theme (Config.appearance.custom, Themes.adjust).
// `own` is the value in effect, your pick or the theme's.
Choice {
    property string key
    readonly property bool adjusts: true   // SettingRow: this is a "theme.key"
    property var values: []
    property var labels: []
    property var own
    options: labels
    index: values.indexOf(own)
    onPicked: i => Themes.adjust(key, values[i])
}
