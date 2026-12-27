import QtQuick
import QtQuick.Shapes

// An icon in the exact middle of its button. Drawn as a shape, not as text: text is placed by the box the font keeps for
// it and snaps to whole pixels, so icons of different widths end up a little to the left or right.
Shape {
    id: glyph
    property string text
    property color color: Theme.text
    property int size: Theme.glyphL
    // drawn in the middle, but with their weight on one side: moved by this part of their size
    readonly property var lean: ({ "\u{F0E5B}": -0.04 })
    width: drawn.width; height: drawn.height
    x: (parent.width - width) / 2 + (lean[text] ?? 0) * size
    y: (parent.height - height) / 2
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: "transparent"
        fillColor: glyph.color
        fillRule: ShapePath.WindingFill
        PathText {
            id: drawn
            x: 0; y: 0
            text: glyph.text
            font { family: Theme.iconFont; pixelSize: glyph.size }
        }
    }
}
