import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

// Your Account: picture, name and password. The picture is ~/.face (the login and lock screens read it); name and
// picture also go to AccountsService. The password is changed by `passwd` in a terminal: this page never sees it.
ColumnLayout {
    id: page
    spacing: Theme.spaceXl

    readonly property string face: Quickshell.env("HOME") + "/.face"
    property var who: ({})          // login, name, admin, picture
    property int seen: 0            // counts up so a new picture is read again
    property string error: ""

    Process {
        id: read
        running: true
        command: ["sh", "-c", 'echo "login=$(id -un)"; echo "name=$(getent passwd "$(id -u)" | cut -d: -f5 | cut -d, -f1)"; id -nG | grep -qwE "wheel|sudo" && echo "admin=1"; [ -s "$HOME/.face" ] && echo "picture=1"']
        stdout: StdioCollector { onStreamFinished: { const o = {}; for (const l of text.trim().split("\n")) { const i = l.indexOf("="); o[l.slice(0, i)] = l.slice(i + 1) } page.who = o; page.seen++ } }
    }
    Process {
        id: picker
        command: ["zenity", "--file-selection", "--title=Your picture", "--filename=" + Quickshell.env("HOME") + "/Pictures/", "--file-filter=Pictures | *.png *.jpg *.jpeg *.webp"]
        stdout: StdioCollector { onStreamFinished: if (text.trim().startsWith("/")) { change.command = ["sh", "-c", page.pictureScript, "sh", text.trim()]; change.running = true } }
    }
    // a square of 512 px; written beside it first, so a bad file never costs you the picture you have
    readonly property string account: 'a() { busctl call org.freedesktop.Accounts "/org/freedesktop/Accounts/User$(id -u)" org.freedesktop.Accounts.User "$@" >/dev/null 2>&1; }; '
    readonly property string pictureScript: account + 'magick "$1[0]" -auto-orient -resize 512x512^ -gravity center -extent 512x512 "png:$HOME/.face.new" && mv -f "$HOME/.face.new" "$HOME/.face" || { rm -f "$HOME/.face.new"; echo "That picture can\'t be read" >&2; exit 1; }; a SetIconFile s "$HOME/.face"; true'
    Process {
        id: change
        stderr: StdioCollector { id: changeErr }
        onExited: code => { page.error = code === 0 ? "" : changeErr.text.trim().split("\n").pop() || "Not changed"; read.running = true
            // the lock screen keeps a copy made from the path: the same path again makes a new one
            if (code === 0 && Config.lockscreen.avatar === "~/.face") { Config.set("lockscreen", "avatar", ""); Config.set("lockscreen", "avatar", "~/.face") }
        }
    }

    SettingGroup {
        RowLayout {
            Layout.margins: Theme.spaceL
            spacing: Theme.spaceL
            Rectangle {
                implicitWidth: 84; implicitHeight: 84
                radius: 42
                color: Theme.fillActive
                Text { anchors.centerIn: parent; visible: !page.who.picture; text: (page.who.name || page.who.login || "?").charAt(0).toUpperCase(); color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontDisplay; weight: Font.DemiBold } }
                ClippingRectangle {
                    anchors.fill: parent
                    visible: !!page.who.picture
                    radius: 42
                    Image { anchors.fill: parent; source: page.who.picture ? "file://" + page.face + "?" + page.seen : ""; cache: false; fillMode: Image.PreserveAspectCrop; sourceSize.width: 168 }
                }
            }
            Column {
                Layout.fillWidth: true
                spacing: 2
                Text { width: parent.width; text: page.who.name || page.who.login || ""; elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontTitle; weight: Font.DemiBold } }
                Text { width: parent.width; text: [page.who.login, page.who.admin ? "Administrator" : "Standard account"].filter(x => x).join(" · "); color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontLabel } }
                Text { width: parent.width; visible: page.error !== ""; text: page.error; wrapMode: Text.Wrap; color: Theme.warning; font { family: Theme.font; pixelSize: Theme.fontLabel } }
            }
        }
    }

    SettingGroup {
        SettingRow {
            label: "Picture"
            hint: "Login screen, lock screen and here"
            PillButton { text: "Choose…"; enabled: !change.running; onClicked: picker.running = true }
        }
        SettingRow {
            label: "Use it on the lock screen"
            saves: ["lockscreen.avatar"]
            Toggle { anchors.verticalCenter: parent.verticalCenter; enabled: !!page.who.picture; accessibleName: "Picture on the lock screen"; checked: Config.lockscreen.avatar !== ""; onToggled: on => Config.set("lockscreen", "avatar", on ? "~/.face" : "") }
        }
        SettingRow {
            label: "Name"
            hint: "How the login screen greets you; your login stays " + (page.who.login ?? "the same")
            TextField { id: nameField; width: 200; accessibleName: "Name"; text: page.who.name ?? ""; invalid: /[:,\x00-\x1f]/.test(text) || text.length > 60; onAccepted: rename.clicked() }
            PillButton {
                id: rename
                text: "Save"
                enabled: !change.running && nameField.text.trim() !== "" && !nameField.invalid && nameField.text.trim() !== page.who.name
                onClicked: if (enabled) { change.command = ["busctl", "call", "org.freedesktop.Accounts", "/org/freedesktop/Accounts/User" + page.uid, "org.freedesktop.Accounts.User", "SetRealName", "s", nameField.text.trim()]; change.running = true }
            }
        }
        SettingRow {
            label: "Password"
            hint: "Opens a terminal that asks for the old one, then the new one"
            PillButton { text: "Change…"; onClicked: Quickshell.execDetached(["ghostty", "+new-window", "-e", "sh", "-c", 'passwd; echo; printf "Press Enter to close"; read -r _']) }
        }
        SettingRow { label: "What the lock screen shows"; PillButton { text: "Lock Screen"; onClicked: SettingsApp.show("lockscreen") } }
    }
    property string uid: ""
    Process { running: true; command: ["id", "-u"]; stdout: StdioCollector { onStreamFinished: page.uid = text.trim() } }
}
