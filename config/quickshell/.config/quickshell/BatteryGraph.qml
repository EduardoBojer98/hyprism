import QtQuick

// The battery's charge over the last `hours`: an area under a line, brighter while it was charging (Settings > Battery & Power).
Item {
    id: graph
    property var points: []      // [ms, %], oldest first
    property int hours: 24
    implicitHeight: 150
    Accessible.role: Accessible.Graphic
    Accessible.name: "Battery charge over time"

    readonly property real gutter: 38
    readonly property real foot: 20
    onPointsChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    Connections { target: Theme; function onAccentChanged() { canvas.requestPaint() } function onTextChanged() { canvas.requestPaint() } }

    Repeater {
        model: [100, 50, 0]
        Text {
            required property int modelData
            y: (graph.height - graph.foot) * (1 - modelData / 100) - (modelData === 100 ? 0 : modelData === 0 ? height : height / 2)
            text: modelData + "%"
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } }
        }
    }
    Repeater {   // four times along the foot
        model: 4
        Text {
            required property int index
            readonly property date at: new Date(Date.now() - graph.hours * 3600000 * (1 - index / 4))
            x: graph.gutter + (graph.width - graph.gutter) * index / 4
            anchors.bottom: parent.bottom
            text: graph.hours > 24 ? Qt.formatDateTime(at, "ddd") : Sys.time(at)
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } }
        }
    }
    Text {
        visible: graph.points.length < 2
        anchors.centerIn: parent
        text: "No history yet"
        color: Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontLabel }
    }
    Canvas {
        id: canvas
        anchors { fill: parent; leftMargin: graph.gutter; bottomMargin: graph.foot }
        onPaint: {
            const c = getContext("2d"), w = width, h = height, span = graph.hours * 3600000, from = Date.now() - span
            c.reset()
            c.strokeStyle = Theme.stroke; c.lineWidth = 1
            for (const f of [0, 0.5, 1]) { const y = Math.min(h - 0.5, Math.max(0.5, h * f)); c.beginPath(); c.moveTo(0, y); c.lineTo(w, y); c.stroke() }
            const p = graph.points.filter(q => q[0] >= from)
            const x = t => (t - from) / span * w, y = v => 1 + (h - 2) * (1 - v / 100)
            // charging = the charge climbs over the hour around it: at the charge limit it flips on and off all day
            const climbs = i => {
                let a = i, b = i
                while (a > 0 && p[i][0] - p[a][0] < 1800000) a--
                while (b < p.length - 1 && p[b][0] - p[i][0] < 1800000) b++
                return p[b][1] - p[a][1] >= 2
            }
            const at = i => i < p.length ? [x(p[i][0]), y(p[i][1])] : [w, y(p[p.length - 1][1])]
            for (let i = 0; i < p.length;) {   // one area per stretch of charging or not
                const up = climbs(i), from = i
                c.beginPath(); c.moveTo(at(i)[0], h); c.lineTo(...at(i))
                while (i < p.length && (i === from || climbs(i) === up)) c.lineTo(...at(++i))
                c.lineTo(at(i)[0], h); c.closePath()
                c.fillStyle = Qt.alpha(Theme.accent, up ? 0.42 : 0.16); c.fill()
            }
            c.strokeStyle = Theme.accent; c.lineWidth = 2; c.lineJoin = "round"
            c.beginPath()
            for (let i = 0; i <= p.length && p.length; i++) i ? c.lineTo(...at(i)) : c.moveTo(...at(i))
            c.stroke()
        }
    }
}
