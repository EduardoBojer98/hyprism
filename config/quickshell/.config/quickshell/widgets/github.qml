import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "../WidgetSums.js" as Sums

// GitHub activity: your contributions day by day, read with the `gh` command you are signed in with. Read again after half
// an hour, only while the tile can be seen.
WidgetBody {
    id: b
    property var weeks: []                 // [[count, …seven days], …], the oldest first
    property int total: 0
    property string login: ""
    property string trouble: ""
    property double readAt: 0
    readonly property int fits: Math.floor((width - pad * 2 + 3) / (cell + 3))
    readonly property real cell: (height - pad * 2 - head.height - foot.height - Theme.spaceM * 2 + 3) / 7 - 3
    readonly property var shown: weeks.slice(-fits)
    readonly property int most: Math.max(1, ...shown.map(w => Math.max(0, ...w)))
    readonly property int today: weeks.length ? weeks[weeks.length - 1].slice(-1)[0] ?? 0 : 0
    opens: login ? "Open your GitHub profile" : ""
    function go() { Widgets.close(); Quickshell.execDetached(["xdg-open", "https://github.com/" + login]) }
    function look() { if (live && Date.now() - readAt > 30 * 60 * 1000) reader.running = true }
    onLiveChanged: look()
    Component.onCompleted: look()
    Timer { running: b.live; interval: 31 * 60 * 1000; repeat: true; onTriggered: b.look() }
    Process {
        id: reader
        command: ["sh", "-c", 'command -v gh >/dev/null || { echo "Install the gh command to see it."; exit 0; }; gh auth status >/dev/null 2>&1 || { echo "Sign in with: gh auth login"; exit 0; }; '
            + 'timeout 20 gh api graphql -f query="query{viewer{login contributionsCollection{contributionCalendar{totalContributions weeks{contributionDays{contributionCount}}}}}}" 2>/dev/null || echo "GitHub did not answer."']
        stdout: StdioCollector {
            onStreamFinished: {
                b.readAt = Date.now()
                try {
                    const v = JSON.parse(text).data.viewer, c = v.contributionsCollection.contributionCalendar
                    b.weeks = c.weeks.map(w => w.contributionDays.map(d => d.contributionCount))
                    b.total = c.totalContributions; b.login = v.login; b.trouble = ""
                } catch (e) { b.trouble = text.trim().slice(0, 80) || "GitHub did not answer."; b.readAt = Date.now() - 25 * 60 * 1000 }   // again in five minutes
            }
        }
    }
    WidgetHead { id: head; anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.pad } glyph: "\u{F02A4}"; title: b.wide ? b.login || "GitHub" : "GitHub"; note: b.wide && b.login ? b.today + " today" : ""; tone: b.tone }
    WidgetLabel { visible: b.weeks.length === 0; anchors { left: head.left; right: head.right; top: head.bottom; topMargin: Theme.spaceS } look: "caption"; wrapMode: Text.Wrap; text: b.trouble || "Reading your contributions\u2026" }
    Row {
        anchors { right: head.right; top: head.bottom; topMargin: Theme.spaceM }
        spacing: 3
        Repeater {
            model: b.shown
            Column {
                id: week
                required property var modelData
                spacing: 3
                Repeater {
                    model: week.modelData
                    Rectangle {
                        required property int modelData
                        width: b.cell; height: b.cell; radius: Theme.radius === 0 ? 0 : 3
                        color: Qt.alpha(b.tone, [0.12, 0.35, 0.55, 0.78, 1][Sums.heat(modelData, b.most)])
                    }
                }
            }
        }
    }
    WidgetLabel { id: foot; anchors { left: head.left; right: head.right; bottom: parent.bottom; bottomMargin: b.pad - 2 } look: "caption"; text: b.login ? b.total.toLocaleString(Qt.locale("en_GB"), "f", 0) + (b.wide ? " contributions in the last year" : " this year") : " " }
}
