import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "Nmcli.js" as Nmcli

// The connected Wi-Fi network's password and the code phones scan to join it. NetworkManager is asked only once
// this is on screen, and the password is dropped when it is hidden.
Item {
    id: share
    property string device
    property var got: null     // { password, code }
    property bool failed: false
    readonly property var code: got?.code ?? []
    readonly property int cell: 5

    Layout.fillWidth: true
    Layout.leftMargin: 16
    Layout.rightMargin: 16
    Layout.topMargin: 6
    Layout.bottomMargin: 6
    implicitHeight: Math.max(paper.visible ? paper.height : 0, side.implicitHeight)
    onVisibleChanged: { got = null; failed = false; reader.running = visible }
    Component.onCompleted: reader.running = visible

    Process {
        id: reader
        // colours on: nmcli prints the code only then
        command: ["nmcli", "--colors", "yes", "device", "wifi", "show-password", "ifname", share.device]
        environment: ({ LC_ALL: "C.UTF-8", LANGUAGE: "", TERM: "xterm" })
        stdout: StdioCollector {
            onStreamFinished: {
                if (!share.visible) return
                const r = Nmcli.share(text)
                share.failed = r.code.length === 0 && !r.password
                share.got = r
                canvas.requestPaint()
            }
        }
    }

    Rectangle {
        id: paper
        visible: share.code.length > 0
        width: share.code.length * share.cell; height: width
        color: "white"   // scanners need dark on white, whatever the theme
        Canvas {
            id: canvas
            anchors.fill: parent
            Accessible.role: Accessible.Graphic
            Accessible.name: "Code to join this network with a phone's camera"
            onPaint: {
                const c = getContext("2d")
                c.fillStyle = "white"; c.fillRect(0, 0, width, height)
                c.fillStyle = "black"
                share.code.forEach((r, y) => r.forEach((dark, x) => { if (dark) c.fillRect(x * share.cell, y * share.cell, share.cell, share.cell) }))
            }
        }
    }
    Column {
        id: side
        anchors { left: paper.visible ? paper.right : parent.left; leftMargin: paper.visible ? 20 : 0; right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 10
        Text {
            width: parent.width
            text: share.failed ? "NetworkManager didn't give the password. It may belong to another user of this computer."
                : share.got && !share.code.length ? "The password:"
                : share.got ? "Point a phone's camera at the code to join" + (share.got.password ? ", or type the password:" : ".") : "Reading the password…"
            wrapMode: Text.Wrap
            color: share.failed ? Theme.warning : Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontCaption }
        }
        TextEdit {
            visible: text !== ""
            width: parent.width
            text: share.got?.password ?? ""
            textFormat: TextEdit.PlainText
            readOnly: true
            selectByMouse: true
            wrapMode: TextEdit.WrapAnywhere
            color: Theme.text
            selectionColor: Theme.accent
            selectedTextColor: Theme.accentText
            font { family: Theme.monoFont; pixelSize: Theme.fontTitle }
        }
        // --sensitive: clipboard history leaves it out
        PillButton { visible: !!share.got?.password; text: "Copy password"; onClicked: Quickshell.execDetached(["wl-copy", "--sensitive", "--", share.got.password]) }
    }
}
