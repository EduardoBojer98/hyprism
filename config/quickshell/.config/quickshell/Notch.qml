import QtQuick
import QtQuick.Shapes

// The island's shape (redesign D12): flush with the top edge, joined to it by two concave ears that reach out past
// the box's sides, rounded below. The island, its pills and every panel that drops from the top edge draw it.
//   Item { Notch {} }                      fills its parent
//   Notch { h: shown; r: 22 }              a panel growing down: only `h` of it
Shape {
    id: notch
    property real r: Theme.islandNotchRadius   // bottom corners
    property real w: parent.width
    property real h: parent.height
    property color fill: Theme.islandGround
    readonly property real e: Theme.islandEar
    readonly property real rr: Math.max(0, Math.min(r, h / 2, w / 2))
    x: -e
    width: w + 2 * e; height: h
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: -1
        fillColor: notch.fill
        startX: 0; startY: 0
        PathLine { x: notch.w + 2 * notch.e; y: 0 }
        PathArc { x: notch.w + notch.e; y: notch.e; radiusX: notch.e; radiusY: notch.e; direction: PathArc.Counterclockwise }
        PathLine { x: notch.w + notch.e; y: Math.max(notch.e, notch.h - notch.rr) }
        PathArc { x: notch.w + notch.e - notch.rr; y: notch.h; radiusX: notch.rr; radiusY: notch.rr }
        PathLine { x: notch.e + notch.rr; y: notch.h }
        PathArc { x: notch.e; y: Math.max(notch.e, notch.h - notch.rr); radiusX: notch.rr; radiusY: notch.rr }
        PathLine { x: notch.e; y: notch.e }
        PathArc { x: 0; y: 0; radiusX: notch.e; radiusY: notch.e; direction: PathArc.Counterclockwise }
    }
}
