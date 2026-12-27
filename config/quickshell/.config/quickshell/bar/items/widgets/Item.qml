import QtQuick
import qs

// Opens the widget panel at the side of this screen.
BarItem {
    id: item
    required property var bar
    actions: bar.cfg
    vertical: bar.vertical
    active: Widgets.open
    tip: "Widgets"
    onPressed: Widgets.toggle(bar.monitor?.name ?? "")
    Text {
        text: "\u{F056E}"
        color: Theme.text
        font { family: Theme.iconFont; pixelSize: Theme.glyphL }
    }
}
