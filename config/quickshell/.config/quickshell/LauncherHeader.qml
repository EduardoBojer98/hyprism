import Quickshell
import Quickshell.Widgets
import QtQuick

// Launcher part: the search pill (lens, text field, key handling) and the round mode buttons.
// Used by Launcher.qml; reads the panel's state from the Launcher singleton.
Item {
    property alias input: field
    height: Launcher.look.field
    z: 1   // above the panel, so the mode buttons' tooltips show over it

    Glass {
        id: searchBox
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: buttons.left; rightMargin: Launcher.unified || !buttons.visible ? 0 : Theme.spaceS }
        strong: true
        flat: Launcher.unified
        color: Launcher.unified ? "transparent" : Launcher.surface
        border.width: Launcher.unified ? 0 : 1
        radius: Launcher.look.corners === "round" ? height / 2 : Launcher.corner

        Text {
            id: lens
            anchors { left: parent.left; leftMargin: Theme.spaceL + Theme.spaceXs; verticalCenter: parent.verticalCenter }
            visible: Launcher.layout !== "sheet" || Launcher.mode !== "search"   // the sheet: the query alone is the header
            readonly property bool typed: Launcher.prompt !== "" && Launcher.mode === "search"
            text: typed ? Launcher.prompt : Launcher.mode === "search" ? "\u{F0349}" : Launcher.modes.find(m => m.id === Launcher.mode)?.glyph ?? ""
            color: typed || Launcher.spot ? Theme.accent : Theme.subtext
            font { family: typed ? Theme.monoFont : Theme.iconFont; pixelSize: typed ? field.font.pixelSize : Theme.iconMedium; weight: Font.Bold }
        }
        // the mode you're in, named after the lens (Backspace on an empty field goes back to Search)
        Rectangle {
            id: token
            visible: Launcher.mode !== "search" && !Launcher.spot   // Spotlight: the segmented row below names it
            anchors { left: lens.visible ? lens.right : parent.left; leftMargin: lens.visible ? Theme.spaceS : Theme.spaceL; verticalCenter: parent.verticalCenter }
            width: visible ? tokenText.implicitWidth + Theme.spaceM * 2 : 0
            height: tokenText.implicitHeight + Theme.spaceXs * 2
            radius: Launcher.corner === 0 ? 0 : Launcher.look.corners === "round" ? height / 2 : Theme.radiusSmall
            color: Theme.accentWash
            border { width: 1; color: Qt.alpha(Theme.accent, 0.35) }
            Text {
                id: tokenText
                anchors.centerIn: parent
                text: Launcher.modes.find(m => m.id === Launcher.mode)?.name ?? ""
                color: Theme.accent
                font { family: Launcher.rowFont; pixelSize: Theme.fontLabel; weight: Font.DemiBold }
            }
        }
        TextInput {
            id: field
            anchors { left: token.visible ? token.right : lens.visible ? lens.right : parent.left; leftMargin: token.visible || lens.visible ? Theme.spaceM : Theme.spaceL + 2; right: parent.right; rightMargin: Theme.spaceL; verticalCenter: parent.verticalCenter }
            color: Theme.text
            selectionColor: Theme.accent
            selectedTextColor: Theme.accentText
            // behind a typed prompt (Monolith) a terminal's block caret in the accent; otherwise a thin line
            cursorDelegate: Rectangle {
                width: Launcher.prompt !== "" ? Math.round(field.font.pixelSize * 0.6) : 1
                height: field.cursorRectangle.height
                color: Launcher.prompt !== "" ? Qt.alpha(Theme.accent, 0.75) : Theme.text
                visible: field.activeFocus
                SequentialAnimation on opacity {
                    running: field.activeFocus && Theme.animate
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) parent.opacity = 1
                    PropertyAction { value: 1 }
                    PauseAnimation { duration: Theme.blink }
                    PropertyAction { value: 0 }
                    PauseAnimation { duration: Theme.blink }
                }
            }
            font {
                family: Launcher.preset?.mono ? Theme.monoFont : Launcher.bigQuery ? Theme.displayFont : Theme.font
                pixelSize: Launcher.layout === "sheet" ? Math.round(Theme.fontHero * 1.15 * Math.sqrt(Launcher.size)) : Math.round(Launcher.look.field * (Launcher.bigQuery ? 0.5 : Launcher.rl.queryLight ? 0.42 : 0.38))
                weight: Launcher.bigQuery ? Theme.displayWeight : Launcher.rl.queryLight ? Font.Light : Font.Normal
            }
            onTextChanged: {
                if (Launcher.mode === "clip") { Clipboard.filter = text; Launcher.clipView.reset(); return }
                Search.query = text; Launcher.expanded = []; Launcher.browsed = false; Launcher.results.currentIndex = 0; Launcher.grid.currentIndex = 0; Launcher.homeIndex = 0; Launcher.confirmFor = null
            }
            Text {
                visible: !field.text
                x: Launcher.prompt !== "" ? Math.round(field.font.pixelSize * 0.6) + Theme.spaceS : 0   // after the block caret
                width: parent.width - x
                elide: Text.ElideRight
                anchors.verticalCenter: parent.verticalCenter
                text: Launcher.mode === "search" ? Launcher.rl.placeholder || (Launcher.bigQuery || Launcher.look.width < 560 ? "Search" : "Search apps, files, settings and more") : Launcher.modes.find(m => m.id === Launcher.mode)?.hint ?? ""
                color: Theme.muted
                font: field.font
            }

            Keys.onPressed: event => {
                const inGrid = Launcher.view === "apps"
                // Quick Look over the launcher: ↑↓ move and it follows, Enter opens, Space or Esc close, typing goes on searching
                if (QuickLook.inLauncher) {
                    if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
                        if (Launcher.view === "home") Launcher.homeIndex = Math.max(0, Math.min(Launcher.homeItems.length - 1, Launcher.homeIndex + (event.key === Qt.Key_Down ? 1 : -1)))
                        else if (event.key === Qt.Key_Down) Launcher.results.incrementCurrentIndex(); else Launcher.results.decrementCurrentIndex()
                        const p = Launcher.selectedPath()
                        if (p) QuickLook.open(p, true); else QuickLook.close()
                        event.accepted = true
                        return
                    }
                    QuickLook.close()
                    if (event.key === Qt.Key_Space || event.key === Qt.Key_Escape) { event.accepted = true; return }
                } else if (!inGrid && Launcher.view !== "clip" && Launcher.selectedPath()
                           && ((event.key === Qt.Key_Space && Launcher.browsed && !event.modifiers) || (event.key === Qt.Key_Y && (event.modifiers & Qt.ControlModifier)))) {
                    // Space once you've moved onto a file with the arrows (so Space still types while you search); Ctrl+Y always
                    QuickLook.open(Launcher.selectedPath(), true)
                    event.accepted = true
                    return
                }
                if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) Launcher.browsed = true
                if (event.key === Qt.Key_Backspace && field.text === "" && Launcher.mode !== "search") { Launcher.enter("search"); event.accepted = true; return }
                // Menu key or Shift+F10: the selected app's menu
                if ((event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))) && Launcher.view !== "clip") {
                    if (Launcher.view === "home") Launcher.menuFor(Launcher.homeItems[Launcher.homeIndex])
                    else if (inGrid) Launcher.menuFor(Launcher.bare ? Launcher.grid.currentEntry : Launcher.appGrid[Launcher.grid.currentIndex], Launcher.grid.currentItem)
                    else Launcher.menuFor(Launcher.listModel[Launcher.results.currentIndex], Launcher.results.currentItem)
                    event.accepted = true
                    return
                }
                if (Launcher.view === "clip") {
                    if (event.key === Qt.Key_Down) Launcher.clipView.down()
                    else if (event.key === Qt.Key_Up) Launcher.clipView.up()
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) Launcher.clipView.paste()
                    else if (event.key === Qt.Key_Delete) Launcher.clipView.remove()
                    else if (event.key === Qt.Key_P && (event.modifiers & Qt.ControlModifier)) Launcher.clipView.pin()
                    else if (event.key === Qt.Key_Space && !field.text) Launcher.clipView.expand()
                    else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) Launcher.cycleMode()
                    else if (event.key === Qt.Key_Escape) Launcher.close()
                    else return
                    event.accepted = true
                    return
                }
                if (Launcher.view === "home" && !Launcher.confirmFor) {
                    const n = Launcher.homeItems.length, i = Launcher.homeIndex
                    if (event.key === Qt.Key_Right) Launcher.homeIndex = Math.min(n - 1, i + 1)
                    else if (event.key === Qt.Key_Left) Launcher.homeIndex = Math.max(0, i - 1)
                    else if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) Launcher.homeIndex = Launcher.homeStep(i, event.key === Qt.Key_Down)
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) Launcher.activate(Launcher.homeItems[i])
                    else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) Launcher.cycleMode()
                    else if (event.key === Qt.Key_Escape) Launcher.close()
                    else return
                    event.accepted = true
                    return
                }
                if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) { Launcher.cycleMode() }
                else if (!inGrid && (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) && !Launcher.bare) { Launcher.results.jump(event.key === Qt.Key_PageDown) }
                else if (event.key === Qt.Key_Down) { inGrid ? Launcher.grid.moveCurrentIndexDown() : Launcher.results.incrementCurrentIndex() }
                else if (event.key === Qt.Key_Up) { inGrid ? Launcher.grid.moveCurrentIndexUp() : Launcher.results.decrementCurrentIndex() }
                else if (inGrid && event.key === Qt.Key_Right && field.cursorPosition === field.text.length) { Launcher.grid.moveCurrentIndexRight() }
                else if (inGrid && event.key === Qt.Key_Left && field.cursorPosition === 0) { Launcher.grid.moveCurrentIndexLeft() }
                else if (Launcher.bare && (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp)) { Launcher.grid.turn(event.key === Qt.Key_PageDown ? 1 : -1) }
                else if (Launcher.bare && event.key === Qt.Key_Escape && Launcher.grid.folder) { Launcher.grid.closeFolder() }
                else if (Launcher.bare && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !Launcher.confirmFor) { Launcher.grid.activate() }
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    if (Launcher.confirmFor) { const r = Launcher.confirmFor; Launcher.confirmFor = null; Launcher.close(); Search.activate(r) }
                    else if (inGrid) { const e = Launcher.appGrid[Launcher.grid.currentIndex]; if (e) { Launcher.close(); Search.remember("app:" + e.id); e.execute() } }
                    else Launcher.activate(Launcher.listModel[Launcher.results.currentIndex])
                }
                else if (event.key === Qt.Key_Escape) { if (Launcher.confirmFor) Launcher.confirmFor = null; else Launcher.close() }
                else return
                event.accepted = true
            }
        }
    }

    Glass {
        id: buttons
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        visible: !Launcher.pad   // Launchpad: just the search field
        width: visible ? modeRow.implicitWidth + 12 : 0
        radius: Launcher.corner === 0 ? 0 : height / 2
        strong: true
        flat: Launcher.unified
        color: Launcher.unified ? "transparent" : Launcher.surface
        border.width: Launcher.unified ? 0 : 1
        Row {
            id: modeRow
            anchors.centerIn: parent
            spacing: 2
        Repeater {
            model: Launcher.modes
            Rectangle {
                required property var modelData
                readonly property bool current: Launcher.mode === modelData.id
                // Spotlight: a labelled segmented row (glyph and name); the others: round glyph buttons
                width: Launcher.spot ? segRow.implicitWidth + Theme.spaceL : 36; height: Launcher.spot ? 34 : 36
                radius: Launcher.corner === 0 ? 0 : height / 2
                color: current ? Theme.fillActive : buttonArea.containsMouse ? Theme.fillHover : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.animFast } }
                Row {
                    id: segRow
                    anchors.centerIn: parent
                    spacing: Theme.spaceXs + 2
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.glyph
                        color: current ? Theme.accent : Theme.subtext
                        font { family: Theme.iconFont; pixelSize: Theme.iconMedium - 4 }
                    }
                    Text {
                        visible: Launcher.spot
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.short
                        color: current ? Theme.text : Theme.subtext
                        font { family: Theme.font; pixelSize: Theme.fontLabel; weight: current ? Font.DemiBold : Font.Normal }
                    }
                }
                MouseArea {
                    id: buttonArea
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.name
                    Accessible.onPressAction: Launcher.setMode(modelData.id)
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Launcher.setMode(modelData.id)
                }
                ToolTipText { shown: buttonArea.containsMouse && !Launcher.spot; text: modelData.name }
            }
        }
        }
    }
}
