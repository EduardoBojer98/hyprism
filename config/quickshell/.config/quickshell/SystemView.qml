import QtQuick
import QtQuick.Layouts

// The system monitor, host-agnostic (Sensors.qml puts it in a popup; a pill or the island can show it the same way),
// built like IslandNotifications: the CPU load and what is hot, a pill for the task manager, a hairline, then the
// vitals and the detail sections (scrolling once taller than the surface), and a link to the settings.
// Every reading comes from the Metrics service through Sensors; a reading the computer lacks does not appear.
// Warn / critical levels come from Metrics.registry: a vital says it in words ("Hot", "Busy"), a detail figure
// gets "!" / "!!", so a warning never rests on colour alone.
//
//   23%  System                         (Task manager)
//        61°C · 18.2 GB free            ─────────────────
//   vitals · Processor · Graphics · Storage · Activity …   ⚙ System monitor settings
Item {
    id: v
    property bool shown: false          // the surface is open: its parts arrive in turn
    signal close()                      // an action asks the surface to go (the foot, the task manager)

    readonly property int pad: Theme.spaceM
    readonly property real maxHeight: 540   // the surface's room: the sections scroll beyond it
    // what is not the scrolling list: the hero, the pills, the foot and the gaps between
    readonly property real chrome: pad * 2 + head.implicitHeight + actions.implicitHeight + foot.implicitHeight + col.spacing * 3

    implicitWidth: Theme.panelWide
    implicitHeight: Math.min(maxHeight, chrome + body.implicitHeight)

    function key(event) { return false }   // nothing to walk: the pills and the fold take Tab

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: v.pad }
        spacing: Theme.spaceM

        // ---- CPU load, what is hot, what is free ----------------------------------------------------------
        PanelPart {
            id: head
            shown: v.shown; order: 0
            PanelHead {
                width: parent.width
                big: Metrics.has("cpu") ? Metrics.text("cpu") : ""; glyph: "\u{F061A}"; title: "System"
                sub: [Sensors.temp("cpu_temp"), Metrics.has("ram") ? Sensors.gb((Sensors.d.ram?.total ?? 0) - (Sensors.d.ram?.used ?? 0)) + " GB free" : ""].filter(x => x).join(" \u00B7 ")
            }
        }

        // ---- the task manager ------------------------------------------------------------------------------
        PanelPart {
            id: actions
            shown: v.shown; order: 1
            ColumnLayout {
                width: parent.width
                spacing: Theme.spaceM
                Row {
                    visible: !!Sensors.taskManager
                    spacing: Theme.spaceS
                    PillButton { text: "Open " + (Sensors.taskManager?.name ?? ""); onClicked: { Sensors.openTaskManager(); v.close() } }
                }
                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.stroke }
            }
        }

        // ---- the vitals, then the detail sections; scroll once they are taller than the surface's room ------
        Item {
            id: list
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(body.implicitHeight, v.maxHeight - v.chrome)
            clip: true
            Flickable {
                id: flick
                anchors.fill: parent
                contentHeight: body.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height
                ColumnLayout {
                    id: body
                    width: flick.width
                    spacing: Theme.spaceM

                    // ---- vitals: the numbers that matter, big and first
                    PanelPart {
                        shown: v.shown; order: 2
                        GridLayout {
                    width: parent.width
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: Theme.spaceL
                    rowSpacing: Theme.spaceM

                    Vital_ {
                        visible: Metrics.has("cpu") || Metrics.has("cpu_temp")
                        title: "CPU"
                        state_: Sensors.says([["cpu_temp", "Hot", "Too hot"], ["cpu", "Busy", "Maxed out"]])
                        big: Metrics.text("cpu"); bigTone: Sensors.flagTone(Sensors.flag("cpu"))
                        second: Sensors.temp("cpu_temp"); secondTone: Sensors.flagTone(Sensors.flag("cpu_temp"))
                        fill: Metrics.has("cpu") ? Metrics.value("cpu") / 100 : -1; fillFlag: Sensors.flag("cpu")
                        note: Metrics.has("cpu_freq") ? "Clock " + Metrics.text("cpu_freq").replace("GHz", " GHz") : ""
                    }
                    Vital_ {
                        visible: Metrics.has("ram")
                        title: "Memory"
                        state_: Sensors.says([["ram", "Nearly full", "Full"]])
                        big: Sensors.gb(Sensors.d.ram?.used ?? 0); bigTone: Sensors.flagTone(Sensors.flag("ram"))
                        second: "of " + Sensors.gb(Sensors.d.ram?.total ?? 0) + " GB"; secondTone: Theme.subtext
                        fill: Metrics.value("ram") / 100; fillFlag: Sensors.flag("ram")
                        note: Metrics.has("swap") && (Sensors.d.swap?.total ?? 0) > 0 ? `Swap ${Sensors.gb(Sensors.d.swap.used)} of ${Sensors.gb(Sensors.d.swap.total)} GB` + Sensors.flag("swap") : ""
                        noteTone: Sensors.flag("swap") ? Sensors.flagTone(Sensors.flag("swap")) : Theme.subtext
                    }
                    Vital_ {
                        visible: Metrics.has(Sensors.g)
                        title: "Graphics"
                        state_: Sensors.says([[Sensors.g + "_temp", "Hot", "Too hot"], [Sensors.g, "Busy", "Maxed out"]])
                        big: Metrics.text(Sensors.g); bigTone: Sensors.flagTone(Sensors.flag(Sensors.g))
                        second: Sensors.temp(Sensors.g + "_temp"); secondTone: Sensors.flagTone(Sensors.flag(Sensors.g + "_temp"))
                        fill: Metrics.value(Sensors.g) / 100; fillFlag: Sensors.flag(Sensors.g)
                        note: (Sensors.g === "dgpu" ? Sensors.d.dgpu?.name : Sensors.d.gpu?.name) ?? ""
                    }
                    Vital_ {
                        visible: Metrics.has("battery")
                        readonly property string st: Sensors.d.battery?.state ?? ""
                        title: "Battery"
                        state_: ({ word: st.charAt(0).toUpperCase() + st.slice(1), tone: Theme.subtext })   // its state, not a warning
                        big: Metrics.text("battery")
                        second: Metrics.has("battery_power") && Metrics.value("battery_power") >= 1 ? Metrics.text("battery_power").replace("W", " W") : ""
                        secondTone: Theme.subtext
                        fill: Metrics.value("battery") / 100
                        note: Metrics.has("battery_time") ? Metrics.text("battery_time") + (st === "charging" ? " to full" : " left") : ""
                    }
                    }
                    }

                    PanelPart {
                        shown: v.shown; order: 3
                        ColumnLayout { width: parent.width; spacing: Theme.spaceM
                // ---- CPU: one bar per core, then the busiest core and the load averages
                Section_ {
                    visible: (Sensors.d.cpu?.cores?.length ?? 0) > 0 || Metrics.has("load")
                    title: "Processor"
                    value: (Sensors.d.cpu?.cores?.length ?? 0) > 0 ? Sensors.d.cpu.cores.length + " threads" : ""
                    Row {
                        visible: cores.length > 0
                        readonly property var cores: Sensors.d.cpu?.cores ?? []
                        Layout.fillWidth: true
                        height: 18
                        spacing: 2
                        Repeater {
                            model: parent.cores
                            Item {
                                required property real modelData
                                width: Math.max(2, (body.width - (parent.cores.length - 1) * 2) / parent.cores.length); height: 18
                                Rectangle { anchors.fill: parent; radius: Math.min(2, Theme.radiusSmall); color: Theme.fill }
                                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(2, parent.height * Math.min(1, parent.modelData / 100)); radius: Math.min(2, Theme.radiusSmall); color: Sensors.fillTone(Sensors.flagAt("cpu_core_max", parent.modelData)) }
                            }
                        }
                    }
                    Stats_ {
                        items: [
                            Metrics.has("cpu_core_max") ? { k: "Busiest core", v: Metrics.text("cpu_core_max") + Sensors.flag("cpu_core_max"), f: Sensors.flag("cpu_core_max") } : null,
                            Metrics.has("load") ? { k: "Load, 1 min", v: Sensors.d.load[0].toFixed(2) } : null,
                            Metrics.has("load") ? { k: "5 min", v: (Sensors.d.load[1] ?? 0).toFixed(2) } : null,
                            Metrics.has("load") ? { k: "15 min", v: (Sensors.d.load[2] ?? 0).toFixed(2) } : null
                        ]
                    }
                }

                // ---- graphics: each card by its real name (PCI ids), chip and driver, then its numbers;
                // shared memory is a use, never a percentage. The second card shows only its name while asleep.
                Section_ {
                    visible: Metrics.has("gpu") || Metrics.has("gpu_temp") || Metrics.has("dgpu")
                    title: "Graphics"
                    Card_ {
                        visible: Metrics.has("gpu") || Metrics.has("gpu_temp")
                        info: Sensors.d.gpu ?? ({})
                        fallback: "Built-in graphics"
                        status: Sensors.d.gpu?.mhz ? Sensors.d.gpu.mhz + " MHz" : ""
                        items: [{ k: "Load", v: Metrics.has("gpu") ? Metrics.text("gpu") + Sensors.flag("gpu") : "–", f: Sensors.flag("gpu") },
                                { k: "Temperature", v: Metrics.has("gpu_temp") ? Sensors.temp("gpu_temp") + Sensors.flag("gpu_temp") : "–", f: Sensors.flag("gpu_temp") },
                                { k: "Power", v: Metrics.has("gpu_power") ? Metrics.text("gpu_power").replace("W", " W") : "–" },
                                { k: "Shared mem", v: Metrics.has("gpu_vram") ? Metrics.text("gpu_vram").replace("G", " GB") : "–" }]
                    }
                    Card_ {
                        visible: Metrics.has("dgpu")
                        info: Sensors.d.dgpu ?? ({})
                        fallback: "Second graphics card"
                        status: Sensors.d.dgpu_live?.mhz ? Sensors.d.dgpu_live.mhz + " MHz"
                            : (({ suspended: "Sleeping", suspending: "Sleeping", resuming: "Waking", active: "Awake" })[Sensors.d.dgpu?.state] ?? (Sensors.d.dgpu?.state ?? ""))
                        items: !Sensors.d.dgpu_live ? [] : [{ k: "Load", v: Metrics.text("dgpu") + Sensors.flag("dgpu"), f: Sensors.flag("dgpu") },
                                { k: "Temperature", v: Metrics.has("dgpu_temp") ? Sensors.temp("dgpu_temp") + Sensors.flag("dgpu_temp") : "–", f: Sensors.flag("dgpu_temp") },
                                { k: "Power", v: Metrics.has("dgpu_power") ? Metrics.text("dgpu_power").replace("W", " W") : "–" },
                                { k: "Video mem", v: Sensors.gb(Sensors.d.dgpu_live.vram_used) + " / " + (Sensors.d.dgpu_live.vram_total / 1024).toFixed(0) + " GB" + Sensors.flag("dgpu_vram"), f: Sensors.flag("dgpu_vram") }]
                    }
                }
                }
                    }

                    PanelPart {
                        shown: v.shown; order: 4
                        ColumnLayout { width: parent.width; spacing: Theme.spaceM
                // ---- storage: one meter per mount, the drive's temperature in the heading
                Section_ {
                    visible: Metrics.has("disk")
                    title: "Storage"
                    value: Metrics.has("disk_temp") ? "Drive " + Sensors.temp("disk_temp") + Sensors.flag("disk_temp") : ""
                    tone: Sensors.flagTone(Sensors.flag("disk_temp"))
                    Repeater {
                        model: Metrics.has("disk") ? Sensors.d.disk : []
                        Meter_ { required property var modelData; label: modelData.mount; rid: "disk"; used: modelData.used; total: modelData.total }
                    }
                }

                // ---- activity: network and disk transfer side by side, the download history under them
                Section_ {
                    visible: Metrics.has("net") || Metrics.has("disk_io")
                    title: "Activity"
                    value: [Sensors.d.net?.iface ?? "", Sys.netName ?? ""].filter(x => x).join(" · ")
                    Stats_ {
                        items: [
                            Metrics.has("net") ? { k: "Download", v: Sensors.rate(Sensors.d.net?.down ?? 0) } : null,
                            Metrics.has("net") ? { k: "Upload", v: Sensors.rate(Sensors.d.net?.up ?? 0) } : null,
                            Metrics.has("disk_io") ? { k: "Disk read", v: Sensors.rate(Sensors.d.diskio?.read ?? 0) } : null,
                            Metrics.has("disk_io") ? { k: "Disk write", v: Sensors.rate(Sensors.d.diskio?.write ?? 0) } : null
                        ]
                    }
                    RowLayout {   // the last readings of the download rate, scaled to the busiest of them
                        visible: Metrics.has("net") && spark.h.length >= 20
                        Layout.fillWidth: true
                        spacing: Theme.spaceS
                        Text { text: "Download, last " + Metrics.keep * Metrics.interval + " s"; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                        Row {
                            id: spark
                            readonly property var h: Metrics.history["net_down"] ?? []
                            Layout.fillWidth: true
                            height: 14
                            spacing: 2
                            Repeater {
                                model: spark.h
                                Item {
                                    required property real modelData
                                    width: Math.max(2, (spark.width - (Metrics.keep - 1) * 2) / Metrics.keep); height: 14
                                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(2, parent.height * parent.modelData / Math.max(1, ...spark.h)); radius: 1; color: Theme.subtext }
                                }
                            }
                        }
                    }
                }

                // ---- the rest of the machine
                Section_ {
                    visible: Metrics.has("profile") || Metrics.has("fans") || Metrics.has("uptime")
                    title: "System"
                    value: Metrics.has("uptime") ? "Uptime " + Metrics.text("uptime") : ""
                    Stats_ {
                        items: [
                            Metrics.has("profile") ? { k: "Power mode", v: ({ "low-power": "Silent", quiet: "Silent", balanced: "Balanced", performance: "Performance" })[Metrics.text("profile")] ?? Metrics.text("profile"), span: 2 } : null,
                            Metrics.has("fans") ? { k: (Sensors.d.fans ?? []).length > 1 ? "Fans, rpm" : "Fan, rpm", v: (Sensors.d.fans ?? []).map(f => f > 0 ? f : "off").join(" · "), span: 2 } : null
                        ]
                    }
                }
                                // ---- problems with the desktop itself; absent while there are none
                Section_ {
                    visible: Sensors.problems.length > 0
                    title: "Desktop health"
                    value: "Details"
                    tone: Theme.accentLikeError ? Theme.text : Theme.accent
                    linkValue: true
                    onValueClicked: Sensors.healthDetails()
                    Repeater {
                        model: Sensors.problems
                        Text {
                            required property string modelData
                            Layout.fillWidth: true
                            text: "! " + modelData; wrapMode: Text.Wrap; color: Theme.warning
                            font { family: Theme.font; pixelSize: Theme.fontLabel }
                        }
                    }
                }

                // ---- top processes, folded by default; the task manager link stays in the heading
                Section_ {
                    title: "Top processes"
                    value: Sensors.taskManager ? "Open " + Sensors.taskManager.name : ""
                    tone: Theme.accentLikeError ? Theme.text : Theme.accent
                    linkValue: true
                    onValueClicked: Sensors.openTaskManager()
                    foldable: true
                    unfolded: Sensors.procsShown
                    onFoldClicked: Sensors.procsShown = !Sensors.procsShown
                    visible: Sensors.procs.length > 0
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spaceS
                        Text { Layout.fillWidth: true; text: "Process"; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                        Text { Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight; text: "CPU"; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                        Text { Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight; text: "Memory"; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                    }
                    Repeater {
                        model: Sensors.procs
                        RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: Theme.spaceS
                            Text { Layout.fillWidth: true; text: modelData.name; elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel } }
                            Text { Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight; text: modelData.cpu.toFixed(1) + "%"; color: modelData.cpu >= 50 ? Theme.warning : Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } } }
                            Text { Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight; text: modelData.mem.toFixed(1) + "%"; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } } }
                        }
                    }
                }
                }
                    }
                }
            }
            Rectangle {   // the list goes on below: a fade at its foot
                visible: flick.contentY + flick.height < flick.contentHeight - 1
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: Theme.spaceXl
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(Theme.glassStrong, 0) }
                    GradientStop { position: 1; color: Theme.glassStrong }
                }
            }
        }

        PanelPart {
            id: foot
            shown: v.shown; order: 5
            PanelFoot { width: parent.width; page: "sysmonitor"; label: "System monitor settings"; onActivated: v.close() }
        }
    }

    // ---- building blocks -------------------------------------------------------------------------
    component Caption_: Text { color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold; capitalization: Font.AllUppercase; letterSpacing: 0.6 } }

    // one vital: its name and, at a warning, the word for it; the big figure and a second one; a meter; one line of context
    component Vital_: ColumnLayout {
        id: vit
        property string title
        property var state_: ({ word: "", tone: Theme.text })
        property string big
        property color bigTone: Theme.text
        property string second
        property color secondTone: Theme.subtext
        property real fill: -1                 // 0..1; below 0 there is no meter
        property string fillFlag
        property string note
        property color noteTone: Theme.subtext
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.alignment: Qt.AlignTop
        spacing: Theme.spaceXs
        RowLayout {
            Layout.fillWidth: true
            Caption_ { Layout.fillWidth: true; text: vit.title }
            Text { visible: text !== ""; text: vit.state_.word; color: vit.state_.tone; font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold } }
        }
        Item {   // the number and its unit shrink together to fit the column (wide mono display fonts)
            Layout.fillWidth: true
            implicitHeight: bigRow.height * bigRow.scale
            Row {
                id: bigRow
                spacing: Theme.spaceS
                scale: Math.min(1, parent.width / Math.max(1, implicitWidth))
                transformOrigin: Item.TopLeft
                Text {
                    id: bigText
                    text: vit.big || "–"; color: vit.bigTone
                    font { family: Theme.displayFont; pixelSize: Theme.fontDisplay; weight: Theme.displayWeight; features: { "tnum": 1 } }
                }
                Text {
                    visible: vit.second !== ""
                    anchors.baseline: bigText.baseline
                    text: vit.second; color: vit.secondTone
                    font { family: Theme.displayFont; pixelSize: Theme.fontTitle; weight: Theme.displayWeight; features: { "tnum": 1 } }
                }
            }
        }
        Bar_ { visible: vit.fill >= 0; f: vit.fill; tone: Sensors.fillTone(vit.fillFlag) }
        Text {
            visible: text !== ""; Layout.fillWidth: true; elide: Text.ElideRight
            text: vit.note; color: vit.noteTone
            font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } }
        }
    }

    // a meter's track and fill
    component Bar_: Rectangle {
        property real f: 0
        property color tone: Theme.accent
        Layout.fillWidth: true
        implicitHeight: 5; radius: Math.min(height / 2, Theme.radiusSmall)
        color: Theme.fill
        Rectangle { width: Math.max(height, parent.width * Math.min(1, Math.max(0, parent.f))); height: parent.height; radius: parent.radius; color: parent.tone; Behavior on width { NumberAnimation { duration: Theme.anim } } }
    }

    // a titled block: caption on the left, its headline figure (or link) on the right, then its content.
    // foldable: the caption toggles the content and carries a chevron
    component Section_: ColumnLayout {
        id: sec
        property string title
        property string value
        property color tone: Theme.text
        signal valueClicked()
        signal foldClicked()
        property bool linkValue: false
        property bool foldable: false
        property bool unfolded: true
        default property alias content: inner.data
        Layout.fillWidth: true
        spacing: Theme.spaceS
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.stroke }   // the rule that opens every detail section
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceXs
            Caption_ {
                text: sec.title
                color: foldArea.containsMouse ? Theme.text : Theme.subtext
                MouseArea {
                    id: foldArea
                    anchors.fill: parent; anchors.margins: -4
                    enabled: sec.foldable; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.Button; Accessible.name: (sec.unfolded ? "Hide " : "Show ") + sec.title; Accessible.onPressAction: sec.foldClicked()
                    onClicked: sec.foldClicked()
                }
            }
            Chevron { visible: sec.foldable; open: sec.unfolded; size: Theme.fontLabel }
            Item { Layout.fillWidth: true }
            Text {
                visible: sec.value !== ""; text: sec.value; color: sec.tone
                font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold; features: { "tnum": 1 } }
                MouseArea { Accessible.role: Accessible.Button; Accessible.name: sec.value; Accessible.onPressAction: sec.valueClicked(); anchors.fill: parent; enabled: sec.linkValue; cursorShape: Qt.PointingHandCursor; onClicked: sec.valueClicked() }
            }
        }
        ColumnLayout { id: inner; visible: sec.unfolded; Layout.fillWidth: true; spacing: Theme.spaceS }
    }

    // figures in the panel's one four-column grid: a label over each value; null entries (readings this computer
    // lacks) are skipped, `span` widens a cell, `f` (a flag) colours the value
    component Stats_: GridLayout {
        id: st
        property var items: []
        // four to a row when the longest label and value fit a quarter, else two (mono fonts are wide)
        readonly property real widest: Math.max(0, ...items.filter(x => x).map(x => Math.max(capM.advanceWidth(x.k), valM.advanceWidth(String(x.v)))))
        readonly property int cols: widest + Theme.spaceS <= (body.width - 3 * columnSpacing) / 4 ? 4 : 2
        readonly property real cell: (body.width - (cols - 1) * columnSpacing) / cols
        FontMetrics { id: capM; font { family: Theme.font; pixelSize: Theme.fontCaption } }
        FontMetrics { id: valM; font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium } }
        Layout.fillWidth: true
        columns: cols
        columnSpacing: Theme.spaceS
        rowSpacing: Theme.spaceS
        Repeater {
            model: st.items.filter(x => x)
            ColumnLayout {
                required property var modelData
                readonly property int span: Math.min(st.cols, modelData.span ?? 1)
                Layout.columnSpan: span
                Layout.preferredWidth: st.cell * span + (span - 1) * st.columnSpacing
                Layout.maximumWidth: Layout.preferredWidth
                spacing: 1
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.k; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.v; color: Sensors.flagTone(modelData.f ?? ""); font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium; features: { "tnum": 1 } } }
            }
        }
    }

    // a usage bar with "used / total GB"; rid is the Metrics id whose warn / critical levels it follows
    component Meter_: ColumnLayout {
        id: meter
        property string label
        property string rid
        property real used: 0
        property real total: 1
        readonly property real f: total > 0 ? Math.min(1, used / total) : 0
        readonly property string level: Sensors.flagAt(rid, f * 100)
        Layout.fillWidth: true
        spacing: Theme.spaceXs
        RowLayout {
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: meter.label; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel } }
            Text { text: `${meter.used.toFixed(1)} of ${meter.total.toFixed(1)} GB` + meter.level; color: meter.level ? Sensors.flagTone(meter.level) : Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } } }
        }
        Bar_ { f: meter.f; tone: Sensors.fillTone(meter.level) }
    }

    // one graphics card: real name and its state on one line, chip and driver under it, then its numbers (id: not `gc`, a JavaScript global)
    component Card_: ColumnLayout {
        id: gcard
        property var info: ({})
        property string fallback
        property string status
        property var items: []
        Layout.fillWidth: true
        spacing: 2
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceS
            Text { Layout.fillWidth: true; text: gcard.info.name ?? gcard.fallback; elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium } }
            Text { text: gcard.status; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } } }
        }
        Text {
            visible: text !== ""
            text: [gcard.info.chip, gcard.info.driver].filter(x => x).join(" · ")
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontCaption }
        }
        Stats_ { visible: gcard.items.length > 0; Layout.topMargin: Theme.spaceXs; items: gcard.items }
    }
}
