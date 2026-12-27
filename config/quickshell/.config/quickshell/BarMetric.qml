import QtQuick

// One system reading in the bar (Metrics.registry): its glyph, its short text, its warn / critical levels and a
// tooltip with the longer line and the recent trend. While it exists it asks Metrics to measure that reading.
BarIndicator {
    id: m
    property string metric: ""
    property bool sparkline: true            // the recent trend in the tooltip
    readonly property var entry: Metrics.registry[metric] ?? null

    property string asked: ""
    property int askedSecs: 2
    property bool built: false               // `bar` and `metric` are both set only once the item is complete
    function ask() {
        if (!built) return
        if (asked !== "") Metrics.unwant([asked], askedSecs)
        asked = entry ? metric : ""
        askedSecs = Number(cfg.interval) || 2
        if (asked !== "") Metrics.want([asked], askedSecs)
    }
    Component.onCompleted: { built = true; ask() }
    onMetricChanged: ask()
    onCfgChanged: if ((Number(cfg.interval) || 2) !== askedSecs) ask()
    Component.onDestruction: if (asked !== "") Metrics.unwant([asked], askedSecs)

    shown: entry !== null && Metrics.has(metric)     // a computer without this reading shows nothing
    textual: true
    showValue: true
    drawn: ({ cpu: "chip", cpu_core_max: "chip", cpu_temp: "chip", gpu: "card", gpu_temp: "card", gpu_vram: "card", dgpu: "card", dgpu_temp: "card", dgpu_vram: "card", ram: "ram" })[metric] ?? ""
    part: Metrics.value(metric) / (entry?.top ?? 100)
    glyph: entry?.glyph ?? ""
    word: entry?.word ?? ""
    value: Metrics.text(metric)
    level: Metrics.value(metric)
    warnAt: cfg.warn ?? entry?.warn
    criticalAt: cfg.critical ?? entry?.critical
    tip: Metrics.detail(metric) + (sparkline && Metrics.spark(metric) !== "" ? "\n" + Metrics.spark(metric) : "")
}
