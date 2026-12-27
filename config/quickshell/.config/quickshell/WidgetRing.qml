import QtQuick
import QtQuick.Shapes

// A ring gauge on a widget: a faint full track and an arc from 12 o'clock for `value` (0..1). What sits in it is yours.
Item {
    id: ring
    property real value: 0
    property color tone: Theme.accent
    property real thick: Math.max(4, Math.round(width * 0.1))
    height: width
    Behavior on value { NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.alpha(ring.tone, 0.16); strokeWidth: ring.thick; fillColor: "transparent"
            PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: (ring.width - ring.thick) / 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {   // its glow
            strokeColor: ring.value > 0.005 ? Qt.alpha(ring.tone, 0.22) : "transparent"; strokeWidth: ring.thick * 1.7; fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: (ring.width - ring.thick) / 2; radiusY: radiusX; startAngle: -90; sweepAngle: 360 * Math.min(1, ring.value) }
        }
        ShapePath {
            strokeColor: ring.value > 0.005 ? ring.tone : "transparent"; strokeWidth: ring.thick; fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: (ring.width - ring.thick) / 2; radiusY: radiusX; startAngle: -90; sweepAngle: 360 * Math.min(1, ring.value) }
        }
    }
}
