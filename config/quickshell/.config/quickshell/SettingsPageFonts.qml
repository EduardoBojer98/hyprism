import QtQuick
import QtQuick.Layouts

// Fonts: the one font of the whole desktop, shown as it is; your own fonts; text sizes.
// The choice is an adjustment of the theme (Themes.adjust "font"); ThemeSync carries it to GTK, Qt, Flatpak and other apps.
ColumnLayout {
    id: page
    spacing: 20

    readonly property string own: Themes.get(Config.appearance.theme).font.ui   // the theme's
    readonly property string chosen: Theme.font
    readonly property var good: ["Inter", "Outfit", "IBM Plex Sans", "Archivo", "Cantarell", "Adwaita Sans", "Noto Sans", "Martian Mono", "JetBrainsMono Nerd Font"]
    // yours first, then the ones made for screens, then the rest
    readonly property var families: {
        const rank = f => f.own ? 0 : good.includes(f.family) ? 1 : 2
        return Fonts.list.filter(f => f.latin && (f.own || good.includes(f.family) || !/Nerd Font|Emoji|Symbols/.test(f.family)))
            .sort((a, b) => rank(a) - rank(b) || (rank(a) === 1 ? good.indexOf(a.family) - good.indexOf(b.family) : 0))
    }
    readonly property var found: families.filter(f => f.family.toLowerCase().includes(find.text.trim().toLowerCase()))
    readonly property var mine: Fonts.list.filter(f => f.own)
    readonly property bool missing: Fonts.list.length > 0 && !Fonts.list.some(f => f.family === chosen)
    property int room: 9
    function use(family) { Themes.adjust("font", family === own ? undefined : family) }
    Component.onCompleted: Fonts.reload()

    // ---- the font in use, large
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: specimen.implicitHeight + 48
        radius: Theme.radius
        color: Theme.fill
        border { color: Theme.stroke; width: 1 }
        RowLayout {
            id: specimen
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 24 }
            spacing: 28
            Text { text: "Aa"; color: Theme.accent; font { family: page.chosen; pixelSize: Theme.fontHero * 2; weight: Font.DemiBold } }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: page.chosen; color: Theme.text; font { family: page.chosen; pixelSize: Theme.fontDisplay; weight: Font.DemiBold } }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: "The quick brown fox jumps over the lazy dog. Čč Šš Žž Đđ Éé Öö 0123456789 €"
                    color: Theme.text
                    font { family: page.chosen; pixelSize: Theme.fontSize }
                }
                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    wrapMode: Text.Wrap
                    text: page.missing ? "This font isn't installed any more, so apps use one of their own. Pick another below."
                                       : "Used by the desktop, its lock screen and every app that follows the system font. Open apps change when they restart."
                    color: page.missing ? Theme.warning : Theme.subtext
                    font { family: Theme.font; pixelSize: Theme.fontCaption }
                }
            }
        }
    }

    SettingGroup {
        title: "Choose a font"
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 12
            Layout.bottomMargin: 0
            TextField { id: find; Layout.fillWidth: true; placeholder: "Search " + page.families.length + " fonts"; accessibleName: "Search fonts" }
            PillButton { visible: page.chosen !== page.own; text: "Back to " + page.own; onClicked: page.use(page.own) }
        }
        GridLayout {
            Layout.fillWidth: true
            Layout.margins: 12
            columns: Math.max(2, Math.floor((width + columnSpacing) / (200 + columnSpacing)))
            columnSpacing: 10
            rowSpacing: 10
            Repeater {
                model: page.found.slice(0, page.room)
                Rectangle {
                    id: card
                    required property var modelData
                    readonly property bool on: modelData.family === page.chosen
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: 92
                    radius: Theme.radiusSmall
                    color: area.containsMouse ? Theme.fillHover : "transparent"
                    border { color: on ? Theme.accent : area.containsMouse ? Theme.strokeStrong : Theme.stroke; width: on ? 2 : 1 }
                    activeFocusOnTab: true
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.family
                    Accessible.checkable: true
                    Accessible.checked: on
                    Accessible.onPressAction: page.use(modelData.family)
                    Keys.onSpacePressed: page.use(modelData.family)
                    Keys.onReturnPressed: page.use(modelData.family)
                    FocusRing {}
                    Text {
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                        text: "Hello, 123"
                        elide: Text.ElideRight
                        color: Theme.text
                        height: 36
                        verticalAlignment: Text.AlignVCenter
                        font { family: card.modelData.family; pixelSize: Theme.fontHeading + 3 }
                    }
                    Text {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 }
                        text: card.modelData.family + (card.modelData.own ? "  ·  yours" : "")
                        elide: Text.ElideRight
                        color: card.on ? Theme.accent : Theme.subtext
                        font { family: Theme.font; pixelSize: Theme.fontCaption; weight: card.on ? Font.DemiBold : Font.Normal }
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.use(card.modelData.family) }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 12
            Layout.topMargin: 0
            Text {
                Layout.fillWidth: true
                text: page.found.length === 0 ? (Fonts.list.length ? "No font with that name" : "Looking for fonts…")
                    : page.found.length > page.room ? page.room + " of " + page.found.length : ""
                color: Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontCaption }
            }
            PillButton { visible: page.found.length > page.room; text: "Show more"; onClicked: page.room += 18 }
        }
    }

    SettingGroup {
        title: "Your fonts"
        SettingRow {
            label: "Add a font"
            hint: Fonts.status !== "" ? Fonts.status : "A .ttf, .otf or .ttc file, the .zip a font site gives you, or a folder. For you only"
            PillButton { text: "From file…"; enabled: !Fonts.busy; onClicked: Fonts.pick(false) }
            PillButton { text: "From folder…"; enabled: !Fonts.busy; onClicked: Fonts.pick(true) }
        }
        Repeater {
            model: page.mine
            SettingRow {
                id: line
                required property var modelData
                label: modelData.family
                hint: !modelData.latin ? "For documents only: it has no Latin letters, so the desktop can't use it"
                    : modelData.family === page.chosen ? "In use" : modelData.files === 1 ? "1 file" : modelData.files + " files"
                PillButton { visible: line.modelData.latin && line.modelData.family !== page.chosen; text: "Use"; Accessible.name: "Use " + line.modelData.family; onClicked: page.use(line.modelData.family) }
                ConfirmButton { label: "Remove"; ask: "Move to Trash?"; enabled: !Fonts.busy; Accessible.name: text + " " + line.modelData.family; onConfirmed: Fonts.remove(line.modelData.family) }
            }
        }
    }

    SettingGroup {
        title: "Size"
        AdjustSlider { label: "Text size"; hint: "Body text in the desktop; the rest scales from it"; key: "size"; value: Theme.current.font.size; from: 11; to: 18; unit: " px" }
        SettingRow {
            label: "Scale all text"
            hint: "On top of the text size, on every screen"
            ConfigSlider { section: "appearance"; key: "fontScale"; from: 0.85; to: 1.25; step: 0.05; format: v => Math.round(v * 100) + "%" }
        }
        SettingRow {
            label: "Text in apps"
            hint: "Apps that follow the system's text size; some need a restart"
            ConfigSlider { section: "access"; key: "appText"; from: 1; to: 2; step: 0.05; format: v => Math.round(v * 100) + "%" }
        }
    }

    Text {
        Layout.fillWidth: true
        text: "Apps and websites that bring a font of their own keep it. The terminal and code keep a font with fixed-width letters."
        wrapMode: Text.Wrap
        color: Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontCaption }
    }

    ResetGroup { sections: ["appearance"]; keys: ["fontScale"]; adjustments: ["font", "size"] }
}
