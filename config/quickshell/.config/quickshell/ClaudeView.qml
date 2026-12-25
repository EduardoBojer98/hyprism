import Quickshell
import QtQuick
import QtQuick.Layouts

// The Claude panel (the island grows it out of the pill of the Claude item). The scene is the head: Clawd on its floor,
// lit in the colour of how things stand. Under it the sessions that need you as cards, then the ones working or
// finished, then the idle ones behind one line. Click Clawd for a somersault, a session to go to it.
// Up / Down move over the sessions, Enter goes to one, Escape closes.
//
//   2 sessions need you              !
//   Psst! Over here.            [Clawd]
//   ________________________________________   <- the floor, edge to edge
//   ( name                             now )
//   ( the whole question                   )
//   ( project                     [Answer] )
//   • name                          12 min
//     what it does                 project
//   7 idle sessions                      v
//   New session                          v
//   5 hours 86% used      Week 16% used
Item {
    id: v
    property bool shown: false          // the surface is open: its parts arrive in turn
    signal close()                      // a session was picked
    readonly property int pad: Theme.spaceM
    property bool choosing: false       // the folders for a new session are listed
    readonly property var limits: ClaudeCode.limits.concat(ClaudeCode.all.find(s => (s.limits ?? []).length > 0)?.limits ?? [])
    property bool unfolded: false       // the idle sessions are listed
    readonly property bool listIdle: unfolded || mood === "sleep"   // nothing else to show: list them at once

    implicitWidth: Theme.panelWide
    implicitHeight: scene.height + pad + menu.implicitHeight + pad

    readonly property string mood: ClaudeCode.mood
    readonly property int many: mood === "alert" ? ClaudeCode.waiting : mood === "work" ? ClaudeCode.working : ClaudeCode.finished
    readonly property string headline: mood === "alert" ? (many === 1 ? "1 session needs you" : many + " sessions need you")
                                     : mood === "work" ? (many === 1 ? "Working on 1 thing" : "Working on " + many + " things")
                                     : mood === "happy" ? "All done, have a look" : ClaudeCode.all.length === 0 && ClaudeCode.models.length > 0 ? "A local model is ready" : "Nothing to do"
    readonly property var lines: ({
        alert: ["Psst! Over here.", "Tap tap. Anyone home?", "I can't go on without you.", "One tiny question…"],
        work: ["Typing very fast.", "Four legs, zero breaks.", "Look busy, they opened the panel.", "It compiles in my dreams."],
        happy: ["Ta-da!", "Applause is welcome.", "And the crowd goes wild."],
        sleep: ["Dreaming of green tests.", "Five more minutes…", "Wake me with a prompt."]
    })
    readonly property var fed: ["HELLO?! Over here!", "I have aged a year.", "Five minutes. FIVE."]   // after a long wait
    property int line: 0
    function another() { line += 1 + Math.floor(Math.random() * 2) }

    onShownChanged: if (shown) { unfolded = choosing = false; another(); drop.restart() }

    // returns true when the key was used (MenuList moves between the rows itself once a row has the focus)
    function key(event) {
        const step = event.key === Qt.Key_Down ? 1 : event.key === Qt.Key_Up ? -1 : 0
        if (step) { menu.move(step); return true }
        if (event.key === Qt.Key_Escape) { close(); return true }
        return false
    }

    PanelPart {
        id: scene
        shown: v.shown; order: 0
        width: v.width; height: implicitHeight
        Item {
            width: v.width; height: 21 * clawd.u
            Rectangle {   // the light, strongest at the floor; nothing at the top, where the panel meets the screen's edge
                id: light
                readonly property color tone: ({ alert: Theme.warning, work: clawd.clay, happy: Theme.success, sleep: Theme.subtext })[v.mood]
                property color lit: tone
                Behavior on lit { ColorAnimation { duration: Theme.anim } }
                anchors { fill: parent; bottomMargin: floor.height }
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(light.lit, 0) }
                    GradientStop { position: 1; color: Qt.alpha(light.lit, 0.2) }
                }
            }
            Rectangle {
                id: floor
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 2 * clawd.u
                color: Qt.alpha(light.lit, 0.34)
            }
            Column {
                anchors { left: parent.left; leftMargin: v.pad + Theme.spaceXs; right: clawd.left; rightMargin: Theme.spaceM; bottom: floor.top; bottomMargin: Theme.spaceM }
                spacing: 2
                Text {
                    width: parent.width
                    text: v.headline
                    wrapMode: Text.Wrap
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.fontHeading; weight: Font.DemiBold }
                }
                Text {
                    width: parent.width
                    text: ClaudeCode.frantic ? v.fed[v.line % v.fed.length] : v.lines[v.mood][v.line % v.lines[v.mood].length]
                    wrapMode: Text.Wrap
                    color: Theme.subtext
                    font { family: Theme.font; pixelSize: Theme.fontSize }
                }
            }
            ClaudeMascot {
                id: clawd
                property real fall: 0
                x: parent.width - width - 5 * u; y: floor.y + u - height - fall   // its feet on the floor
                mood: v.mood
                frantic: ClaudeCode.frantic
                size: 5
                props: true
                NumberAnimation on fall { id: drop; running: false; from: Theme.moves ? scene.height : 0; to: 0; duration: Theme.pop * 2; easing.type: Easing.OutBounce }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.Button
                    Accessible.name: "Poke Clawd"
                    Accessible.onPressAction: clicked(null)
                    onClicked: { clawd.poke(); v.another() }
                }
            }
        }
    }
    component Session: ClaudeRow { onClicked: { ClaudeCode.show(modelData); v.close() } }
    PanelPart {
        shown: v.shown; order: 1
        anchors { left: parent.left; right: parent.right; top: scene.bottom; margins: v.pad }
        MenuList {
            id: menu
            width: parent.width
            spacing: Theme.spaceXs
            Repeater { model: ScriptModel { values: ClaudeCode.ids.filter(i => ClaudeCode.byId[i].mood !== "sleep") } Session {} }
            Repeater {   // a local model in memory: something uses it, or did a moment ago
                model: ClaudeCode.models
                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.leftMargin: Theme.spaceS; Layout.rightMargin: Theme.spaceS
                    Layout.topMargin: Theme.spaceXs; Layout.bottomMargin: Theme.spaceXs
                    spacing: Theme.spaceS
                    Text { Layout.preferredWidth: Theme.iconSmall; horizontalAlignment: Text.AlignHCenter; text: "\u{F035B}"; color: Theme.subtext; font { family: Theme.iconFont; pixelSize: Theme.fontTitle } }
                    Text { Layout.fillWidth: true; text: modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontSize } }
                    Text { text: "local, " + modelData.gb + " GB in memory"; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } } }
                }
            }
            Fold {
                visible: v.mood !== "sleep" && ClaudeCode.idle > 0
                label: ClaudeCode.idle === 1 ? "1 idle session" : ClaudeCode.idle + " idle sessions"
                open: v.unfolded
                onFlipped: v.unfolded = !v.unfolded
            }
            Repeater { model: ScriptModel { values: v.listIdle ? ClaudeCode.ids.filter(i => ClaudeCode.byId[i].mood === "sleep") : [] } Session { indented: v.mood !== "sleep" } }
            Fold {
                visible: ClaudeCode.projects.length > 0
                label: "New session"
                open: v.choosing
                onFlipped: v.choosing = !v.choosing
            }
            Repeater {
                model: v.choosing ? ClaudeCode.projects : []
                Fold {
                    required property var modelData
                    label: modelData.name
                    leaf: true
                    onFlipped: { ClaudeCode.begin(modelData.path); v.close() }
                }
            }
            Text {   // opened from a shortcut while nothing runs
                visible: ClaudeCode.all.length === 0 && ClaudeCode.models.length === 0
                Layout.fillWidth: true
                text: "No coding agent is running"
                color: Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontSize }
            }
            RowLayout {   // your plan, and Codex's while one runs
                visible: v.limits.length > 0
                Layout.fillWidth: true
                Layout.margins: Theme.spaceS
                spacing: Theme.spaceL
                Repeater {
                    model: v.limits
                    ColumnLayout {
                        id: limit
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1   // equal shares
                        Layout.alignment: Qt.AlignTop
                        spacing: Theme.spaceXs
                        RowLayout {
                            Text { Layout.fillWidth: true; text: limit.modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold } }
                            Text { text: limit.modelData.used + "% used"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } } }
                        }
                        ClaudeMeter { Layout.fillWidth: true; part: limit.modelData.used / 100 }
                        Text { Layout.fillWidth: true; visible: limit.modelData.resets !== ""; text: "Resets " + limit.modelData.resets; textFormat: Text.PlainText; elide: Text.ElideRight; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                    }
                }
            }
        }
    }

    // a quiet line of the list that opens what is under it, or (leaf) one thing under it
    component Fold: Rectangle {
        id: fold
        property string label
        property bool open: false
        property bool leaf: false
        signal flipped()
        readonly property bool menuRow: true       // MenuList finds its rows by this
        Layout.fillWidth: true
        implicitHeight: Theme.controlHeight
        radius: Theme.radiusSmall
        color: foldArea.containsMouse || activeFocus ? Theme.fillHover : "transparent"
        activeFocusOnTab: true
        Keys.onReturnPressed: flipped()
        Keys.onEnterPressed: flipped()
        Keys.onSpacePressed: flipped()
        Accessible.role: Accessible.Button
        Accessible.name: leaf ? "New session in " + label : label
        Accessible.focusable: true
        Accessible.onPressAction: flipped()
        Chevron { visible: !fold.leaf; x: Theme.spaceS + (Theme.iconSmall - width) / 2; anchors.verticalCenter: parent.verticalCenter; open: fold.open }
        Text {
            anchors { left: parent.left; leftMargin: Theme.spaceS * 2 + Theme.iconSmall; right: parent.right; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
            text: fold.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontSize }
        }
        MouseArea { id: foldArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: fold.flipped() }
    }
}
