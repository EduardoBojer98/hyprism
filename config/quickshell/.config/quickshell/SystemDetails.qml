import QtQuick
import QtQuick.Layouts

// The system dropdown's second page: every other reading this computer has, a card per part. A figure past its warn /
// critical level gets "!" / "!!" and the colour. Each figure sits on a line of its own, name left and value right.
ColumnLayout {
    id: page
    property bool shown: false
    readonly property var d: Sensors.d
    spacing: Theme.spaceS

    function fig(id, k, v) { return Metrics.has(id) ? { k, v: v ?? Metrics.text(id), f: Sensors.flag(id) } : null }
    function mhz(n) { return n >= 1000 ? (n / 1000).toFixed(1) + " GHz" : n + " MHz" }
    function watts(id) { return Metrics.text(id).replace("W", " W") }

    Card_ {
        id: cpu
        order: 1
        visible: Metrics.has("cpu") || Metrics.has("load")
        title: "Processor"
        value: cores.length ? cores.length + " threads" : ""
        readonly property var cores: page.d.cpu?.cores ?? []
        Row {   // one bar per thread
            id: bars
            visible: cpu.cores.length > 0
            Layout.fillWidth: true
            height: 26
            spacing: 2
            Repeater {
                model: cpu.cores.length
                Rectangle {
                    required property int index
                    readonly property real load: cpu.cores[index] ?? 0
                    width: Math.max(2, (bars.width - (cpu.cores.length - 1) * 2) / cpu.cores.length); height: bars.height
                    radius: Math.min(2, Theme.radiusSmall); color: Theme.fillHover
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(2, parent.height * Math.min(1, parent.load / 100)); radius: parent.radius; color: Sensors.fillTone(Sensors.flagAt("cpu_core_max", parent.load)) }
                }
            }
        }
        Figures_ {
            items: [page.fig("cpu_core_max", "Busiest thread"), page.fig("cpu_temp", "Temperature", Sensors.temp("cpu_temp")),
                    page.fig("cpu_freq", "Speed", Metrics.text("cpu_freq").replace("GHz", " GHz")),
                    page.fig("load", "Tasks waiting or running", (page.d.load ?? []).map(l => l.toFixed(1)).join(" · "))]
        }
        Text { visible: Metrics.has("load"); Layout.fillWidth: true; wrapMode: Text.Wrap; text: "Average over 1, 5 and 15 minutes. Above " + cpu.cores.length + ", tasks have to wait."; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
    }

    Card_ {
        order: 2
        visible: Metrics.has("ram")
        title: "Memory"
        value: Sensors.gb(page.d.ram?.used ?? 0) + " of " + Sensors.gb(page.d.ram?.total ?? 0) + " GB"; flag: Sensors.flag("ram")
        SystemMeter { part: Metrics.value("ram") / 100; flag: Sensors.flag("ram") }
        Figures_ { items: [(page.d.swap?.total ?? 0) > 0 ? page.fig("swap", "Swap (memory moved aside)", Sensors.gb(page.d.swap.used) + " of " + Sensors.gb(page.d.swap.total) + " GB") : null] }
        SystemApps { apps: Sensors.apps.mem }
    }

    Card_ {   // the built-in card: its memory is shared system memory, a use and never a percentage
        order: 3
        visible: Metrics.has("gpu") || Metrics.has("gpu_temp")
        title: page.d.gpu?.name ?? "Built-in graphics"
        value: page.d.gpu?.mhz ? page.mhz(page.d.gpu.mhz) : ""
        Figures_ { items: [page.fig("gpu", "Load"), page.fig("gpu_temp", "Temperature", Sensors.temp("gpu_temp")), page.fig("gpu_power", "Power", page.watts("gpu_power")),
                           page.fig("gpu_vram", "Memory it borrows", Metrics.text("gpu_vram").replace("G", " GB")), page.chip(page.d.gpu)] }
    }
    function chip(g) { const t = [g?.chip, g?.driver].filter(x => x).join(" · "); return t ? { k: "Chip and driver", v: t } : null }

    Card_ {   // the second card: only its name while it sleeps (asking for more would wake it)
        id: second
        order: 3
        visible: Metrics.has("dgpu")
        readonly property var live: page.d.dgpu_live ?? null
        title: page.d.dgpu?.name ?? "Second graphics card"
        value: live?.mhz ? page.mhz(live.mhz) : (({ suspended: "Asleep, saving power", suspending: "Falling asleep", resuming: "Waking up", active: "Awake" })[page.d.dgpu?.state] ?? page.d.dgpu?.state ?? "")
        Figures_ { items: !second.live ? [] : [page.fig("dgpu", "Load"), page.fig("dgpu_temp", "Temperature", Sensors.temp("dgpu_temp")), page.fig("dgpu_power", "Power", page.watts("dgpu_power")),
                           page.fig("dgpu_vram", "Memory", Sensors.gb(page.d.dgpu_live.vram_used) + " of " + Sensors.gb(page.d.dgpu_live.vram_total) + " GB"), page.chip(page.d.dgpu)] }
    }

    Card_ {
        order: 4
        visible: Metrics.has("disk") || Metrics.has("disk_io")
        title: "Storage"
        value: Metrics.has("disk_temp") ? Sensors.temp("disk_temp") : ""; flag: Sensors.flag("disk_temp")
        Repeater {
            model: page.d.disk ?? []
            ColumnLayout {
                id: disk
                required property var modelData
                readonly property string level: Sensors.flagAt("disk", modelData.pct)
                Layout.fillWidth: true
                spacing: Theme.spaceXs
                Figures_ { items: [{ k: disk.modelData.mount === "/" ? "This computer (/)" : disk.modelData.mount, v: `${disk.modelData.used.toFixed(1)} of ${disk.modelData.total.toFixed(1)} GB`, f: disk.level }] }
                SystemMeter { part: disk.modelData.pct / 100; flag: disk.level }
            }
        }
        Figures_ { items: !Metrics.has("disk_io") ? [] : [{ k: "Reading", v: Sensors.rate(page.d.diskio?.read ?? 0) }, { k: "Writing", v: Sensors.rate(page.d.diskio?.write ?? 0) }] }
    }

    Card_ {
        order: 5
        visible: Metrics.has("net")
        title: "Network"
        value: [Sys.networkName, page.d.net?.iface ?? ""].filter(x => x).join(" · ")
        SystemGraph { Layout.fillWidth: true; implicitHeight: 28; values: Metrics.history["net_down"] ?? [] }
        Figures_ { items: [{ k: "Download (the graph)", v: Sensors.rate(page.d.net?.down ?? 0) }, { k: "Upload", v: Sensors.rate(page.d.net?.up ?? 0) }] }
    }

    Card_ {
        order: 5
        visible: Metrics.has("battery")
        title: "Battery"
        value: Metrics.text("battery")
        Figures_ { items: [{ k: "State", v: page.d.battery?.state ?? "" }, Metrics.value("battery_power") >= 1 ? page.fig("battery_power", "Power", page.watts("battery_power")) : null,
                           page.fig("battery_time", page.d.battery?.state === "charging" ? "Full in" : "Lasts another")] }
    }

    // a card of the page: SystemSection on a tile's ground, arriving in turn
    component Card_: PanelPart {
        id: card
        property alias title: sec.title
        property alias value: sec.value
        property alias flag: sec.flag
        default property alias content: sec.content
        shown: page.shown
        Rectangle {
            width: card.width
            implicitHeight: sec.implicitHeight + 2 * (Theme.spaceS + 2)
            height: implicitHeight
            radius: Theme.radius; color: Theme.fill
            SystemSection { id: sec; anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceS + 2 } }
        }
    }

    // name left, value right, a line each; null entries (readings this computer lacks) are skipped
    component Figures_: ColumnLayout {
        id: figs
        property var items: []
        readonly property var list: items.filter(x => x)
        visible: list.length > 0
        Layout.fillWidth: true
        spacing: 3
        Repeater {
            model: figs.list.length
            RowLayout {
                id: fig
                required property int index
                readonly property var it: figs.list[index] ?? ({ k: "", v: "" })
                Layout.fillWidth: true
                spacing: Theme.spaceS
                Accessible.role: Accessible.StaticText
                Accessible.name: it.k + ", " + it.v
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: fig.it.k; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                Text { text: fig.it.v + (fig.it.f ?? ""); color: Sensors.flagTone(fig.it.f ?? ""); font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.Medium; features: { "tnum": 1 } } }
            }
        }
    }
}
