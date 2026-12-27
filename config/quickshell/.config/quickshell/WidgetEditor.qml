import QtQuick
import QtQuick.Controls

// The popup beside the widget panel behind a widget's pencil: that widget's size and settings (WidgetOptions), and Remove.
// Changes show on the tile at once. In Settings the same options open in a SettingsSheet.
Glass {
    id: ed
    property var board                            // the WidgetBoard it edits
    readonly property string pick: board.picked
    property string widget: "weather"             // kept while it fades out
    readonly property var info: Widgets.all[widget]
    readonly property int pad: Theme.spaceL
    signal leave(string to)
    onPickChanged: if (pick !== "") { widget = pick; flick.contentY = 0; done.forceActiveFocus() }
    strong: true
    radius: Theme.radiusPanel
    implicitHeight: head.height + options.implicitHeight + foot.height + pad * 2 + Theme.spaceM * 2
    visible: opacity > 0
    enabled: pick !== ""
    opacity: pick !== "" ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: ed.pick !== "" ? Theme.enter : Theme.exit; easing.type: Theme.easing } }
    Accessible.role: Accessible.Dialog
    Accessible.name: info.name

    MouseArea { anchors.fill: parent; Accessible.ignored: true }   // a click on the card isn't a click beside it
    Row {
        id: head
        x: ed.pad; y: ed.pad; width: parent.width - ed.pad * 2
        spacing: Theme.spaceM
        Text { id: sign; anchors.verticalCenter: parent.verticalCenter; text: ed.info.glyph; color: ed.info.tone; font { family: Theme.iconFont; pixelSize: Theme.iconMedium } }
        Column {
            width: parent.width - sign.width - parent.spacing
            WidgetLabel { width: parent.width; look: "title"; text: ed.info.name }
            WidgetLabel { width: parent.width; look: "caption"; text: ed.info.about; wrapMode: Text.Wrap }
        }
    }
    Flickable {
        id: flick
        anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: foot.top; leftMargin: ed.pad; rightMargin: ed.pad; topMargin: Theme.spaceM; bottomMargin: Theme.spaceM }
        contentHeight: options.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        ScrollBar.vertical: GlassScrollBar {}
        WidgetOptions { id: options; width: flick.width; widget: ed.widget; onLeave: to => ed.leave(to) }
    }
    Item {
        id: foot
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: ed.pad }
        height: done.height
        PillButton { text: "Remove"; onClicked: { ed.board.picked = ""; Widgets.remove(ed.widget) } }
        PillButton { id: done; anchors.right: parent.right; text: "Done"; primary: true; onClicked: ed.board.picked = "" }
    }
}
