import Quickshell
import Quickshell.Widgets
import QtQuick

// Launcher part: the search field (lens, text, key handling) and, under it, the scopes as a row of tabs.
// Used by Launcher.qml; reads the panel's state from the Launcher singleton.
Item {
    property alias input: field
    height: Launcher.look.field + Launcher.scopeHeight

    Glass {
        id: searchBox
        anchors { left: parent.left; top: parent.top; right: parent.right }
        height: Launcher.look.field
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
            color: typed ? Theme.accent : Theme.subtext
            font { family: typed ? Theme.monoFont : Theme.iconFont; pixelSize: typed ? field.font.pixelSize : Theme.iconMedium; weight: Font.Bold }
        }
        // the mode you're in, named after the lens (Backspace on an empty field goes back to Search)
        Rectangle {
            id: token
            visible: Launcher.mode !== "search" && !Launcher.spot   // the tabs below name it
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
                    // Alt and a row's number opens it
                    const nth = event.modifiers & Qt.AltModifier ? event.key - Qt.Key_1 : -1
                    if (nth >= 0 && nth < Launcher.homeOffset("quick")) Launcher.activate(Launcher.homeItems[nth])
                    else if (event.key === Qt.Key_Right) Launcher.homeIndex = Launcher.homeStep(1, 0)
                    else if (event.key === Qt.Key_Left) Launcher.homeIndex = Launcher.homeStep(-1, 0)
                    else if (event.key === Qt.Key_Down) Launcher.homeIndex = Launcher.homeStep(0, 1)
                    else if (event.key === Qt.Key_Up) Launcher.homeIndex = Launcher.homeStep(0, -1)
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) Launcher.activate(Launcher.homeItems[Launcher.homeIndex])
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
                    if (Launcher.confirmFor) { if (!event.isAutoRepeat) Launcher.confirm() }   // Enter held down asks, it never answers
                    else if (inGrid) { const e = Launcher.appGrid[Launcher.grid.currentIndex]; if (e) { Launcher.close(); Search.remember("app:" + e.id); e.execute() } }
                    else Launcher.activate(Launcher.listModel[Launcher.results.currentIndex])
                }
                else if (event.key === Qt.Key_Escape) { if (Launcher.confirmFor) Launcher.confirmFor = null; else Launcher.close() }
                else return
                event.accepted = true
            }
        }
    }

    // Everything and the four scopes; one plate slides to the tab you're on (Tab moves on, a click picks)
    Item {
        id: tabs
        visible: Launcher.spot
        anchors { left: parent.left; leftMargin: Theme.spaceS; top: searchBox.bottom }
        height: Launcher.scopeHeight - Theme.spaceM
        readonly property Item on: { row.children.length; return repeater.count ? repeater.itemAt(Math.max(0, Launcher.modes.findIndex(m => m.id === Launcher.mode) + 1)) : null }
        Rectangle {
            x: tabs.on?.x ?? 0
            width: tabs.on?.width ?? 0
            height: parent.height
            radius: Launcher.corner === 0 ? 0 : height / 2
            color: Theme.fillActive
            Behavior on x { enabled: Launcher.open && Theme.moves; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
            Behavior on width { enabled: Launcher.open && Theme.moves; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
        }
        Row {
            id: row
            height: parent.height
            Repeater {
                id: repeater
                model: [{ id: "search", name: "Everything", short: "All" }].concat(Launcher.modes)
                Item {
                    id: tab
                    required property var modelData
                    readonly property bool current: Launcher.mode === modelData.id
                    width: name.implicitWidth + Theme.spaceM * 2; height: row.height
                    Text {
                        id: name
                        anchors.centerIn: parent
                        text: tab.modelData.short
                        color: tab.current || tabArea.containsMouse ? Theme.text : Theme.subtext
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium }
                    }
                    MouseArea {
                        id: tabArea
                        Accessible.role: Accessible.PageTab
                        Accessible.name: tab.modelData.name
                        Accessible.onPressAction: clicked(null)
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (!tab.current) Launcher.setMode(tab.modelData.id)
                    }
                }
            }
        }
    }
}
