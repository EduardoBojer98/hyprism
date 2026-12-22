import QtQuick

// How a layout places three windows, drawn with the options picked for it (Settings > Window Behaviour).
// The numbers are the order they opened in; the newest is in the accent.
DeskPicture {
    id: pic
    property string layout: "dwindle"
    readonly property var w: Config.windows
    readonly property real gap: 5
    // [x, y, width, height] of the first, second and third window, as shares of the screen
    readonly property var boxes: {
        const m = w.masterSize, c = w.columnWidth
        if (layout === "scrolling") return [[0, 0, c, 1], [c, 0, c, 1], [2 * c, 0, c, 1]]
        if (layout === "master") {
            const main = { left: [0, 0, m, 1], right: [1 - m, 0, m, 1], top: [0, 0, 1, m], center: [(1 - m) / 2, 0, m, 1] }[w.masterSide]
            const stack = { left: [[m, 0, 1 - m, 0.5], [m, 0.5, 1 - m, 0.5]], right: [[0, 0, 1 - m, 0.5], [0, 0.5, 1 - m, 0.5]],
                            top: [[0, m, 0.5, 1 - m], [0.5, m, 0.5, 1 - m]], center: [[(1 + m) / 2, 0, (1 - m) / 2, 1], [0, 0, (1 - m) / 2, 1]] }[w.masterSide]
            return w.masterNew === "master" ? [stack[1], stack[0], main] : [main, stack[0], stack[1]]
        }
        return w.newSplit === 1 ? [[0.5, 0, 0.5, 1], [0, 0.5, 0.5, 0.5], [0, 0, 0.5, 0.5]] : [[0, 0, 0.5, 1], [0.5, 0, 0.5, 0.5], [0.5, 0.5, 0.5, 0.5]]
    }
    component Glide: NumberAnimation { duration: Theme.anim; easing.type: Theme.easing }
    Item {
        anchors { fill: parent; margins: pic.gap }
        Repeater {
            model: 3
            Rectangle {
                required property int index
                readonly property var b: pic.boxes[index]
                readonly property bool newest: index === 2
                x: b[0] * parent.width + pic.gap / 2; y: b[1] * parent.height + pic.gap / 2
                width: b[2] * parent.width - pic.gap; height: b[3] * parent.height - pic.gap
                Behavior on x { enabled: Theme.moves; Glide {} }
                Behavior on y { enabled: Theme.moves; Glide {} }
                Behavior on width { enabled: Theme.moves; Glide {} }
                Behavior on height { enabled: Theme.moves; Glide {} }
                radius: Theme.radiusSmall / 2
                color: Qt.alpha(newest ? Qt.tint(Theme.surfaceColor, Qt.alpha(Theme.accent, 0.3)) : Theme.surfaceColor, 0.94)
                border { width: 1; color: newest ? Theme.accent : Theme.strokeStrong }
                Text {
                    anchors.centerIn: parent
                    text: index + 1
                    color: parent.newest ? Theme.accent : Theme.subtext
                    font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold }
                }
            }
        }
    }
}
