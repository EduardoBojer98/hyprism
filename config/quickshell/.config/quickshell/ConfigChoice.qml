// A segmented choice bound to one Config option: Config.set validates and saves on pick.
Choice {
    property string section
    property string key
    property var values: []
    property var labels: values.map(String)
    // what an unset option ("theme" or "style", its default) comes down to: that choice shows as the picked one
    property var own
    readonly property var stored: Config[section]?.[key]
    readonly property var effective: own !== undefined && (stored === "theme" || stored === "style") ? own : stored

    options: labels
    index: values.indexOf(effective)
    extra: index < 0 && effective !== undefined ? effective + " (custom)" : ""
    onPicked: i => Config.set(section, key, values[i])
}
