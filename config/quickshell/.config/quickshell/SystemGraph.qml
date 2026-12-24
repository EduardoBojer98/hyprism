import QtQuick

// The last readings of one figure (Metrics.history) as a line over a soft area, the newest at the right edge.
Canvas {
    id: graph
    property var values: []
    property real ceiling: 0       // the value at the upper edge; 0: the highest of those shown
    property string flag: ""
    readonly property color tone: Sensors.fillTone(flag)
    onValuesChanged: requestPaint()
    onToneChanged: requestPaint()
    onWidthChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"), w = width, h = height, n = values.length
        c.reset()
        const max = ceiling || Math.max(1, ...values), step = w / (Metrics.keep - 1)
        const x = i => w - (n - 1 - i) * step, y = i => h - 1 - (h - 2) * Math.min(1, values[i] / max)
        if (n < 2) { c.fillStyle = Qt.alpha(tone, 0.35); c.fillRect(0, h - 1.5, w, 1.5); return }   // nothing to draw yet: the ground line
        c.beginPath(); c.moveTo(x(0), h)
        for (let i = 0; i < n; i++) c.lineTo(x(i), y(i))
        c.lineTo(w, h); c.closePath()
        c.fillStyle = Qt.alpha(tone, 0.2); c.fill()
        c.beginPath(); c.moveTo(x(0), y(0))
        for (let i = 1; i < n; i++) c.lineTo(x(i), y(i))
        c.strokeStyle = tone; c.lineWidth = 1.5; c.lineJoin = "round"; c.stroke()
    }
}
