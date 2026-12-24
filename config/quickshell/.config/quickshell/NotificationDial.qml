import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

// Notification design "dial": the app's icon inside a ring. The ring is how far along a copy or download is (with the
// percentage at the end), else the time the popup has left; the card's round end runs parallel to it.
Item {
    id: dial
    required property var of       // its NotificationCard
    readonly property bool measured: of.progress >= 0
    readonly property real value: measured ? of.progress : of.timeLeft   // -1: nothing to show, no ring
    readonly property int inset: Theme.spaceS
    implicitHeight: Math.max(ring.height, words.implicitHeight) + 2 * inset

    Item {
        id: ring
        readonly property int thick: 3
        x: dial.inset; y: dial.inset
        width: Notifications.iconSize + Theme.spaceL; height: width
        component Arc: ShapePath {
            property real turn: 1
            strokeWidth: ring.thick
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: (ring.width - ring.thick) / 2; radiusY: radiusX
                           startAngle: -90; sweepAngle: 360 * turn }
        }
        Rectangle { anchors { fill: parent; margins: ring.thick + 2 } radius: width / 2; color: dial.of.critical ? Theme.warning : Theme.accentWash }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            Arc { strokeColor: dial.of.critical ? Theme.warning : dial.value >= 0 ? Theme.fillActive : "transparent" }
            Arc { strokeColor: dial.of.critical || dial.value <= 0 ? "transparent" : Theme.accent; turn: Math.max(0, dial.value) }
        }
        Text { visible: dial.of.critical || dial.of.iconSrc === ""; anchors.centerIn: parent; text: dial.of.critical ? "\u{F0026}" : "\u{F009A}"
               color: dial.of.critical ? Themes.textOn(Theme.warning, Theme.c) : Theme.accent
               font { family: Theme.iconFont; pixelSize: Notifications.iconSmall } }
        ClippingRectangle {
            visible: !dial.of.critical && dial.of.iconSrc !== ""
            anchors.centerIn: parent
            width: dial.of.picture ? ring.width - 2 * (ring.thick + 2) : Notifications.iconSmall; height: width
            radius: dial.of.picture ? width / 2 : 0
            color: "transparent"
            IconImage { visible: !dial.of.picture; anchors.fill: parent; source: dial.of.picture ? "" : dial.of.iconSrc }
            Image { visible: dial.of.picture; anchors.fill: parent; source: dial.of.picture ? dial.of.iconSrc : ""; sourceSize.width: 256; fillMode: Image.PreserveAspectCrop; asynchronous: true }
        }
    }
    ColumnLayout {
        id: words
        anchors { left: ring.right; leftMargin: Theme.spaceM; right: percent.visible ? percent.left : parent.right; rightMargin: percent.visible ? Theme.spaceM : Theme.spaceL }
        y: Math.max(dial.inset, (dial.height - implicitHeight) / 2)
        spacing: 1
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceS
            NotificationTitle { of: dial.of; Layout.fillWidth: true }
            NotificationSender { of: dial.of; visible: dial.of.missed; named: false }
            NotificationAge { of: dial.of; visible: !dial.measured || dial.of.stacked > 0 }
        }
        NotificationBody { of: dial.of; Layout.fillWidth: true }
        NotificationPills { of: dial.of; Layout.topMargin: Theme.spaceXs + 2 }
        NotificationReply { of: dial.of; Layout.fillWidth: true; Layout.topMargin: Theme.spaceXs }
    }
    NotificationLine {
        id: percent
        visible: dial.measured
        opacity: dial.of.closeShown ? 0 : 1
        anchors { right: parent.right; rightMargin: Theme.spaceL; verticalCenter: parent.verticalCenter }
        text: Math.round(dial.of.progress * 100) + "%"
        Accessible.role: Accessible.ProgressBar
        Accessible.name: text
        font { family: Theme.displayFont; pixelSize: Notifications.fontHead + 4; weight: Theme.displayWeight; features: { "tnum": 1 } }
    }
}
