import QtQuick
import qs

// Date: today's page of a tear-off calendar, the whole tile. Click opens the calendar.
DockBody {
    id: b
    tip: Qt.formatDate(Sys.now, "dddd d MMMM yyyy")
    function primary() { w.beside(); Calendar.toggle() }
    Rectangle {
        id: page
        anchors.fill: parent
        color: b.ink
        transform: Rotation {   // hover: the page flips over
            origin { x: page.width / 2; y: 0 }
            axis { x: 1; y: 0; z: 0 }
            angle: b.w.kick < 1 ? b.w.kick * 360 : 0
        }
        Rectangle {
            id: band
            width: parent.width; height: Math.round(b.s * 0.32)
            color: Theme.accent
            Text {
                anchors.centerIn: parent
                text: Qt.formatDate(Sys.now, b.w.opt("top") === "month" ? "MMM" : "ddd")
                color: Theme.accentText
                font { family: Theme.font; pixelSize: Math.max(9, Math.round(b.s * 0.23)); weight: Font.Bold }
            }
        }
        DockBody.Figure {
            anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: band.height / 2 }
            text: Sys.now.getDate()
            color: b.paper
            font.pixelSize: Math.round(b.s * 0.54)
        }
    }
}
