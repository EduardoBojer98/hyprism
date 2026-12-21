import QtQuick
import qs

// This screen's workspaces, with the apps on each; click goes there, scroll steps through them (BarWs).
BarWs {
    required property var bar
    cfg: bar.cfg
    monitor: bar.monitor; vertical: bar.vertical; thickness: bar.thickness; tone: bar.tone; dim: bar.dim
}
