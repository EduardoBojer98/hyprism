import QtQuick

// The usual bar item: a glyph and/or a value, in the bar's voice (icons, mixed, words, caps); vertical bars
// stack them. It also applies the settings every item shares (BarItems.settings): your icon, your format,
// your click / right-click / scroll actions, the tooltip, and the warn / critical levels.
BarItem {
    id: ind
    required property var bar         // the BarWidget it sits in: tone, voice, family, vertical, cfg, say()
    property string glyph: ""
    property string drawn: ""         // drawn instead of the glyph (BarIcon kinds, "caps num" = two); your own icon still wins
    property real part: 1             // how much of it is lit, 0..1
    property bool on: true            // off: its faint track
    property bool lit: active         // its coloured mark shows
    property color mark: Theme.accent
    property string word: ""          // words/caps voice: "vol"
    property string value: ""         // "45", "72%"
    property bool showValue: false    // icons voice: the value beside the glyph
    property bool textual: false      // a readout: in the mixed voice it reads as words ("cpu 5%"), no glyph
    property real level: -1           // what warn / critical compare against (e.g. a percentage); -1 = nothing to judge

    readonly property var cfg: bar.cfg
    // these come from your settings for the item; an item that shows several readings sets them per reading
    property var icon: cfg.icon
    property var format: cfg.format
    property var warnAt: cfg.warn
    property var criticalAt: cfg.critical
    // 0 fine, 1 warn, 2 critical. Shown by colour and by "!" marks, so it never rests on colour alone.
    readonly property int alarm: level < 0 ? 0 : (typeof criticalAt === "number" && level >= criticalAt) ? 2
                                                : (typeof warnAt === "number" && level >= warnAt) ? 1 : 0
    readonly property string shownGlyph: typeof icon === "string" && icon !== "" ? icon : glyph
    readonly property bool labelled: typeof format === "string" && format !== ""   // your label shows wherever a value could
    readonly property string shownValue: (labelled
                                          ? format.replace("{value}", value).replace("{word}", word) : value)
                                         + (alarm === 2 ? " !!" : alarm === 1 ? " !" : "")
    property bool asWords: bar.words || (bar.mixed && textual && !bar.vertical)
    property color ink: alarm === 2 ? Theme.error : alarm === 1 ? Theme.warning : bar.tone
    // theme bar.dimLabels: the word or glyph in front of a value reads as its label, dimmed ("cpu 7%")
    readonly property bool dimLabel: Theme.barStyle.dimLabels === true && valueText.visible && shownValue !== ""

    actions: cfg
    Accessible.name: ((word !== "" ? word + " " : "") + value).trim() !== "" ? ((word !== "" ? word + " " : "") + value).trim() : tip
    vertical: bar.vertical
    spacing: 4
    readonly property bool draws: !ind.asWords && drawn !== "" && !(typeof icon === "string" && icon !== "")
    Repeater {
        model: ind.draws ? ind.drawn.split(" ") : []
        BarIcon {
            required property string modelData
            kind: modelData; level: ind.part; on: ind.on; lit: ind.lit; mark: ind.mark
            tone: ind.dimLabel && ind.alarm === 0 ? ind.bar.dim : ind.ink
        }
    }
    Text {
        visible: !ind.asWords && !ind.draws && ind.shownGlyph !== ""
        text: ind.shownGlyph
        color: ind.dimLabel && ind.alarm === 0 ? ind.bar.dim : ind.ink
        font { family: Theme.iconFont; pixelSize: Theme.glyph }
    }
    Text {   // dimLabels: the word on its own, one mono cell before the value
        visible: ind.dimLabel && ind.asWords && ind.word !== ""
        text: ind.bar.say(ind.word)
        rightPadding: ind.bar.vertical ? 0 : 3
        color: ind.bar.dim
        font { family: ind.bar.family; pixelSize: Theme.fontLabel; letterSpacing: ind.bar.voice === "caps" ? 1 : 0 }
    }
    Text {
        id: valueText
        visible: ind.asWords || ((ind.showValue || ind.labelled || ind.bar.mixed || ind.alarm > 0) && ind.shownValue !== "" && !(ind.bar.mixed && ind.bar.vertical))
        text: !ind.asWords ? ind.shownValue
              : ind.dimLabel && ind.word !== "" ? ind.bar.say(ind.shownValue)
              : ind.bar.say(ind.word + (ind.shownValue !== "" ? (ind.bar.vertical ? "\n" : " ") + ind.shownValue : ""))
        horizontalAlignment: Text.AlignHCenter
        color: ind.ink
        font { family: ind.bar.family; pixelSize: Theme.fontLabel; letterSpacing: ind.bar.voice === "caps" ? 1 : 0; features: { "tnum": 1 } }
    }
}
