import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects

// Dock part: window previews for one app (combined mode), beside the island.
// Used by Dock.qml, which passes itself in as `dock`.
// Window previews for one app (combined mode): a picture of each of its windows, beside the island
Glass {
    required property var dock
    id: preview
    readonly property var wins: dock.previewOn ? (dock.previewFor?.windows ?? []) : []
    readonly property int tileW: 220
    readonly property point at: dock.previewFor ? dock.beside(width, height, dock.middleOf(dock.previewFor), Theme.spaceS) : Qt.point(0, 0)
    visible: wins.length > 0 && dock.menuBox.entry === null && dock.dragId === ""
    x: at.x; y: at.y
    strong: true
    radius: Theme.radiusLarge
    width: tiles.implicitWidth + 16
    height: tiles.implicitHeight + 16
    property bool open: false   // set a tick after showing, so the tiles arrive instead of appearing
    onVisibleChanged: {
        open = false
        if (visible) { Qt.callLater(() => open = visible); Popups.claim(preview) } else Popups.release(preview)
    }
    function dismiss() { dock.previewOn = false }
    HoverHandler { id: previewHover; onHoveredChanged: dock.previewLeave(hovered) }
    Grid {
        id: tiles
        anchors.centerIn: parent
        columns: dock.vertical ? 1 : Math.max(1, Math.min(preview.wins.length, 4))
        spacing: 8
        Repeater {
            model: preview.wins.slice(0, 8)
            PanelPart {
              id: slot
              required property var modelData
              required property int index
              shown: preview.open; order: Math.min(index, 4)
              width: preview.tileW; height: preview.tileW * 0.62 + 26
            Rectangle {
                id: pv
                readonly property var modelData: slot.modelData
                anchors.fill: parent
                radius: Theme.radius
                color: pvArea.containsMouse || pv.activeFocus ? Theme.fillHover : "transparent"
                // keys (when the dock has them): Left / Right (Up / Down on a vertical dock) between tiles, Enter brings one up, Esc closes
                activeFocusOnTab: true
                Keys.onPressed: e => {
                    const next = dock.vertical ? Qt.Key_Down : Qt.Key_Right, prev = dock.vertical ? Qt.Key_Up : Qt.Key_Left
                    if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { dock.focus(pv.modelData); dock.previewOn = false }
                    else if (e.key === Qt.Key_Escape) dock.previewOn = false
                    else if (e.key === next) pv.nextItemInFocusChain(true).forceActiveFocus()
                    else if (e.key === prev) pv.nextItemInFocusChain(false).forceActiveFocus()
                    else return
                    e.accepted = true
                }
                border { color: pv.modelData.activated ? Theme.accent : "transparent"; width: 2 }
                Text {
                    anchors { left: parent.left; right: closeBtn.left; top: parent.top; margins: 6 }
                    text: pv.modelData.title || ""
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.Medium }
                }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6; topMargin: 24 }
                    height: preview.tileW * 0.62 - 6
                    radius: Theme.radiusSmall
                    color: Theme.fill
                    clip: true
                    ScreencopyView {
                        anchors.fill: parent
                        readonly property QtObject target: preview.visible && dock.captureReady && !dock.isMinimised(pv.modelData) ? pv.modelData.wayland : null   // typed: only a real change restarts the picture (see DockWindow)
                        captureSource: target
                        live: true
                    }
                }
                MouseArea {
                    id: pvArea
                    Accessible.role: Accessible.Button
                    Accessible.name: pv.modelData.title || "Window"
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: mouse => { if (mouse.button === Qt.MiddleButton) dock.close(pv.modelData); else { dock.focus(pv.modelData); dock.previewOn = false } }
                }
                Rectangle {
                    id: closeBtn
                    anchors { right: parent.right; top: parent.top; margins: 4 }
                    width: 18; height: 18; radius: Theme.radius === 0 ? 0 : 9
                    visible: pvArea.containsMouse || closeArea.containsMouse
                    color: closeArea.containsMouse ? Theme.error : Theme.fillActive
                    Text { anchors.centerIn: parent; text: "\u{F0156}"; color: Theme.text; font { family: Theme.iconFont; pixelSize: Theme.glyphXs } }
                    MouseArea { id: closeArea; Accessible.role: Accessible.Button; Accessible.name: "Close window"; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dock.close(pv.modelData) }
                }
            }
            }
        }
    }
}
