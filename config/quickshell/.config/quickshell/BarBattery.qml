import QtQuick
import QtQuick.Shapes

// The battery in the bar. Its fill is the charge; its frame says whether the charger is connected:
//   on battery   plain frame with its nub, fill in the bar's ink (error when low, with a "!")
//   charging     green frame and fill, a bolt, and a glint that passes with every percent gained
//   holding      green frame, fill in the ink, a plug: connected, but full or at the charge limit
// The percentage goes where Settings > Menu Bar > Battery percentage puts it: inside the cell, beside it, or off.
// Used by the quick-settings item (BarStatus) and the Battery item (BarWidget).
Grid {
    id: bat
    property color tone: Theme.text
    property string family: Theme.font
    property bool vertical: false
    property int pct: Sys.batteryPct
    property bool charging: Sys.charging
    property bool holding: Sys.holding
    property bool low: Sys.batteryLow
    property string where: Config.bar.batteryPercent   // inside | beside | off
    readonly property bool inside: where === "inside"
    readonly property bool connected: charging || holding
    readonly property color fillTone: low ? Theme.error : charging ? Theme.success : tone
    readonly property color frameTone: low ? Theme.error : connected ? Theme.success : Qt.alpha(tone, 0.5)

    visible: Sys.hasBattery
    columns: vertical ? 1 : 2
    spacing: vertical ? 2 : 5
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter

    // plugging in: the charge runs up from empty and the sign pops in, once
    onConnectedChanged: if (connected && Theme.moves) greet.restart()
    NumberAnimation { id: greet; target: bat; property: "sweep"; from: 0; to: 1; duration: Theme.pop * 2; easing.type: Theme.easing }
    property real sweep: 1

    // a bolt or a plug on a 10-unit grid, cut out of the fill by a rim in the bar's ground
    component Sign: Shape {
        property real unit: 1
        property bool cut: true
        width: 10; height: 10
        scale: unit
        preferredRendererType: Shape.CurveRenderer
        readonly property string d: bat.charging ? "M6 0.2L2 5.6H4.6L4 9.8L8 4.4H5.4Z" : "M3.4 0.6V2.8H2.2V5.2A2.8 2.8 0 0 0 4.4 7.9V9.6H5.6V7.9A2.8 2.8 0 0 0 7.8 5.2V2.8H6.6V0.6H5.6V2.8H4.4V0.6Z"
        ShapePath { strokeColor: cut ? Qt.alpha(Theme.islandGround, 1) : "transparent"; strokeWidth: 3; joinStyle: ShapePath.RoundJoin; fillColor: "transparent"; PathSvg { path: d } }
        ShapePath { strokeColor: "transparent"; strokeWidth: -1; fillColor: bat.tone; PathSvg { path: d } }
    }

    Item {
        implicitWidth: cell.width + 3
        implicitHeight: cell.height
        Rectangle {
            id: cell
            width: bat.inside ? inner.implicitWidth + 12 : 25
            height: bat.inside ? 16 : 13
            radius: Math.min(4, Theme.radiusSmall)
            color: "transparent"
            border { color: bat.frameTone; width: 1 }
            Behavior on border.color { ColorAnimation { duration: Theme.anim } }
            Rectangle {   // the charge
                id: charge
                x: 2; y: 2
                width: Math.max(2, (parent.width - 4) * Math.min(1, bat.pct / 100) * bat.sweep); height: parent.height - 4
                radius: Math.max(0, parent.radius - 1.5)
                color: bat.fillTone
                opacity: bat.inside ? 0.38 : 1   // a tint under the number, so it stays readable
                clip: true
                Behavior on color { ColorAnimation { duration: Theme.anim } }
                Rectangle {   // the glint
                    id: glint
                    visible: glide.running
                    width: 5; height: parent.height
                    color: Qt.alpha("white", 0.55)
                }
            }
            Sign {
                visible: bat.connected && !bat.inside
                anchors.centerIn: parent
                unit: 1.15 * (0.4 + 0.6 * bat.sweep)
            }
            Row {
                id: inner
                visible: bat.inside
                anchors.centerIn: parent
                spacing: 1
                Text {
                    text: bat.pct
                    color: bat.low ? Theme.error : bat.tone
                    font { family: bat.family; pixelSize: Theme.fontBadge + 1; weight: Font.Bold; features: { "tnum": 1 } }
                }
                Item { visible: bat.connected; width: 8; height: parent.height; Sign { anchors.centerIn: parent; unit: 0.8; cut: false } }
            }
            Text {   // low, said without colour too
                visible: bat.low && !bat.inside
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                text: "!"
                color: Theme.error
                font { family: bat.family; pixelSize: Theme.fontBadge + 1; weight: Font.Black }
            }
        }
        Rectangle { anchors { left: cell.right; leftMargin: 1; verticalCenter: cell.verticalCenter } width: 2; height: 5; radius: 1; color: bat.frameTone }
    }
    // one pass per percent gained and on plugging in: a glint every few seconds redrew the bar on every screen all along
    onPctChanged: if (charging && visible && Theme.moves) glide.restart()
    onChargingChanged: if (charging && visible && Theme.moves) glide.restart()
    NumberAnimation { id: glide; target: glint; property: "x"; from: -glint.width; to: charge.width; duration: Theme.pulse; easing.type: Easing.InOutQuad }

    Text {
        visible: bat.where === "beside"
        text: bat.pct + "%"
        color: bat.low ? Theme.error : bat.tone
        font { family: bat.family; pixelSize: bat.vertical ? Theme.fontCaption : Theme.fontLabel; features: { "tnum": 1 } }
    }
}
