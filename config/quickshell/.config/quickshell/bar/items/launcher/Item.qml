import QtQuick
import qs

// The apps button: opens the launcher.
BarItem {
    required property var bar
    actions: bar.cfg
    vertical: bar.vertical
    tip: "Apps"
    panel: "launcher"
    active: Launcher.open
    onPressed: Launcher.toggle()
    BarIcon { kind: "apps"; lit: Launcher.open }
}
