import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

// Power Menu: a live preview you can try (nothing runs), the three designs as pictures of themselves, then its
// actions and their order by dragging chips. Saved in Config.powerMenu (style, actions, confirm, details).
ColumnLayout {
    id: page
    spacing: 20

    readonly property var shown: PowerMenu.actions.map(a => a.id)
    readonly property var all: PowerMenu.allActions

    readonly property var designs: [
        { id: "horizon", name: "Horizon", hint: "The action's name, huge, across the screen" },
        { id: "tiles",   name: "Tiles",   hint: "A tile for each, the first one large" },
        { id: "column",  name: "Column",  hint: "A panel down the left that says what each does" },
    ]

    // `id` goes right before or after `target` (target "": at the end)
    function place(id, target, after) {
        if (id === target) return
        const list = shown.filter(x => x !== id)
        const i = target === "" ? list.length : list.indexOf(target)
        if (i < 0) return
        list.splice(i + (after ? 1 : 0), 0, id)
        Config.set("powerMenu", "actions", list)
    }
    function setShown(id, on) {
        if (!on && shown.length <= 1) return   // the menu keeps at least one action
        Config.set("powerMenu", "actions", on ? shown.concat([id]) : shown.filter(x => x !== id))
    }

    // the real menu over the wallpaper on a 1600x1000 screen, scaled to this item, with a stand-in for PowerMenu:
    // it picks and asks like the real one but never runs anything
    component Shot: ClippingRectangle {
        id: shot
        property alias style: drawn.style
        color: Theme.base
        Image {
            anchors.fill: parent
            source: Wallpapers.current ? "file://" + Wallpapers.still(Wallpapers.current) : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 1280   // one size, so the previews share one decoded picture
            asynchronous: true
        }
        QtObject {
            id: stub
            property var actions: PowerMenu.actions
            property int selected: 0
            property string confirming: ""
            property int confirmTime: PowerMenu.confirmTime
            property string host: PowerMenu.host || "This computer"
            property string uptime: PowerMenu.uptime
            property bool details: Config.powerMenu.details
            onActionsChanged: { selected = 0; confirming = "" }
            function note(a) { return PowerMenu.note(a) }
            function pick(i) { if (i !== selected) { selected = i; confirming = "" } }
            function activate(i) {
                pick(i)
                const a = actions[i]
                const ask = a.confirm && Config.powerMenu.confirm && confirming !== a.id
                confirming = ask ? a.id : ""
                if (ask) calm.restart()
            }
            function hide() { confirming = "" }
        }
        Timer { id: calm; interval: stub.confirmTime; onTriggered: stub.confirming = "" }
        PowerMenuBody {
            id: drawn
            width: 1600; height: 1000
            scale: shot.width / width
            transformOrigin: Item.TopLeft
            menu: stub
        }
    }

    // ---- preview and designs --------------------------------------------------------------------
    Shot {
        Layout.fillWidth: true
        Layout.maximumWidth: 620   // the designs below stay in view with it
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredHeight: width * 10 / 16
        radius: Theme.radiusLarge
        style: Config.powerMenu.style
        Rectangle { anchors.fill: parent; radius: Theme.radiusLarge; color: "transparent"; border { color: Theme.stroke; width: 1 } }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceL
        Repeater {
            model: page.designs
            DesignCard {
                id: card
                chosen: Config.powerMenu.style === modelData.id
                onPicked: Config.set("powerMenu", "style", modelData.id)
                Shot { anchors.fill: parent; radius: Theme.radiusSmall; style: card.modelData.id; enabled: false }
            }
        }
    }
    SettingGroup {
        SettingRow {
            label: "See it full size"
            hint: "The picture above can be tried too: nothing runs there"
            PillButton { text: "Open the menu"; onClicked: PowerMenu.show() }
        }
    }

    SettingGroup {
        title: "Actions"
        SettingRow {
            label: "In the menu"
            hint: "Drag to change the order; click one to take it out, or a + to bring it back" + (Config.powerMenu.style === "tiles" ? ". The first one gets the large tile" : "")
        }
        Flow {
            Layout.fillWidth: true
            Layout.margins: 12
            Layout.topMargin: 0
            spacing: 6
            Repeater {
                // shown ones in their order, then the rest
                model: page.shown.concat(page.all.map(a => a.id).filter(x => !page.shown.includes(x)))
                DragItem {
                    id: chip
                    required property string modelData
                    readonly property var inf: page.all.find(a => a.id === modelData)
                    readonly property bool on: page.shown.includes(modelData)
                    readonly property bool here: modelData !== "hibernate" || Machine.canHibernate
                    width: chipRow.implicitWidth + 18
                    height: 30
                    key: "power"
                    payload: modelData
                    floatOn: page.parent
                    draggable: on
                    radius: Theme.radius === 0 ? 0 : 15
                    onClicked: page.setShown(modelData, !on)
                    Accessible.role: Accessible.CheckBox
                    Accessible.name: (on ? "" : "Add ") + inf.label
                    Accessible.description: on ? "Click to take out, drag to move" : ""
                    Accessible.checked: on
                    Accessible.onPressAction: page.setShown(modelData, !on)
                    Rectangle {
                        anchors.fill: parent
                        radius: chip.radius
                        color: chip.hovered ? Theme.fillHover : chip.on ? Theme.fill : "transparent"
                        border { color: chip.hovered ? Theme.strokeStrong : Theme.stroke; width: 1 }
                        Row {
                            id: chipRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text { anchors.verticalCenter: parent.verticalCenter; text: chip.on ? chip.inf.icon : "\u{F0415}"
                                   color: chip.on && chip.here ? (chip.inf.danger ? Theme.error : Theme.accent) : Theme.muted
                                   font { family: Theme.iconFont; pixelSize: Theme.glyphS } }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: chip.inf.label; color: chip.on && chip.here ? Theme.text : Theme.subtext
                                   font { family: Theme.font; pixelSize: Theme.fontLabel } }
                            Text {   // chosen, but this computer can't hibernate, so the menu leaves it out
                                visible: !chip.here
                                anchors.verticalCenter: parent.verticalCenter
                                text: "not here"
                                color: Theme.muted
                                font { family: Theme.font; pixelSize: Theme.fontCaption }
                            }
                        }
                    }
                    DropSpot { enabled: chip.on && !chip.dragging; anchors.fill: parent; key: "power"; owner: chip; onPlaced: (id, after) => page.place(id, chip.modelData, after) }
                }
            }
        }
    }

    SettingGroup {
        title: "Behaviour"
        SettingRow {
            label: "Ask before Log out, Restart and Shut down"
            hint: Config.powerMenu.confirm ? "A second press (or click) within 4 seconds runs it" : "They run on the first press"
            ConfigToggle { section: "powerMenu"; key: "confirm" }
        }
        SettingRow {
            label: "Computer name and uptime"
            hint: "Which computer this is, and how long it has been on"
            ConfigToggle { section: "powerMenu"; key: "details" }
        }
    }

    Text {
        Layout.fillWidth: true
        text: "It opens from the Control Center's power button, the utility menu or the Power key. Arrows pick an action and Enter runs it, or press its letter or number. Escape closes."
        color: Theme.subtext
        wrapMode: Text.Wrap
        font { family: Theme.font; pixelSize: Theme.fontCaption }
    }

    ResetGroup { sections: ["powerMenu"] }
}
