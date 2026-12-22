#!/usr/bin/env bash
# Self-check for reading nmcli's output (config/quickshell/.config/quickshell/Nmcli.js): runs it in Qt's own
# JavaScript engine (the `qml` tool from qt6-declarative, no display needed) against fixed answers. Run by tests/lint.sh.
#   tests/nmcli.sh
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
qml=""
for c in /usr/lib/qt6/bin/qml qml6 qml; do
    command -v "$c" >/dev/null && {
        qml=$c
        break
    }
done
[[ -n $qml ]] || {
    echo "xx the Qt 6 qml tool is missing (Arch: qt6-declarative)"
    exit 1
}
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
cat >"$dir/check.qml" <<QML
import QtQuick
import "file://$PWD/config/quickshell/.config/quickshell/Nmcli.js" as C
QtObject {
    Component.onCompleted: {
        let bad = 0
        const is = (what, got, want) => { if (JSON.stringify(got) !== JSON.stringify(want)) { bad++; console.log("xx " + what + " -> " + JSON.stringify(got) + " (want " + JSON.stringify(want) + ")") } }
        const ap = C.accessPoints([" :Home:AA\\\\:01:5:2432 MHz:130 Mbit/s:80:20 MHz:WPA2", "*:Home:AA\\\\:02:48:5240 MHz:270 Mbit/s:61:80 MHz:WPA2",
            " :Home:AA\\\\:03:37:6135 MHz:270 Mbit/s:99:80 MHz:WPA3", " :a\\\\:b\\\\\\\\c:AA\\\\:04:1:2412 MHz:65 Mbit/s:30:20 MHz:",
            " :a\\\\:b\\\\\\\\c:AA\\\\:05:37:6135 MHz:65 Mbit/s:40:20 MHz:", " ::AA\\\\:06:1:2412 MHz:65 Mbit/s:30:20 MHz:", ""].join("\\n"))
        is("names", Object.keys(ap), ["Home", "a:b\\\\c"])   // the hidden one is left out
        is("the one in use", [ap.Home.bssid, ap.Home.band], ["AA:02", "5 GHz"])
        is("else the strongest", [ap["a:b\\\\c"].bssid, ap["a:b\\\\c"].band, ap["a:b\\\\c"].security], ["AA:05", "6 GHz", ""])
        is("blocks", C.blocks("GENERAL.DEVICE:wlan0\\nGENERAL.HWADDR:AA:BB\\nIP4.DNS[1]:1.1.1.1\\nIP4.DNS[2]:9.9.9.9\\nIP4.GATEWAY:\\n\\nGENERAL.DEVICE:lo\\n"),
            [{ "GENERAL.DEVICE": "wlan0", "GENERAL.HWADDR": "AA:BB", "IP4.DNS": "1.1.1.1, 9.9.9.9" }, { "GENERAL.DEVICE": "lo" }])
        // a made-up 21x21 code drawn the way nmcli draws it (nm-client-utils.c), read back
        const n = 21, on = (x, y) => x >= 0 && y >= 0 && x < n && y < n && (x * 7 + y * 3 + x * y) % 3 === 0
        let text = "SSID: Home\\nSecurity: WPA\\nPassword: a: b \\n\\n"
        for (let y = -2; y < n + 2; y += 2) {
            text += "  \\x1b[37;40m"
            for (let x = -2; x < n + 2; x++) text += on(x, y) ? (on(x, y + 1) ? " " : "\\u2584") : y > n ? "\\x1b[0;37m\\u2580" : on(x, y + 1) ? "\\u2580" : "\\u2588"
            text += "\\x1b[0m\\n"
        }
        const s = C.share(text), want = []
        for (let y = -2; y < n + 2; y++) want.push(Array.from({ length: n + 4 }, (_, x) => on(x - 2, y)))
        is("password", s.password, "a: b ")
        is("code", s.code, want)
        is("no code", C.share("Error: no Wi-Fi device\\n"), { password: "", code: [] })
        console.log(bad ? "xx nmcli: " + bad + " wrong" : "ok: nmcli")
        Qt.exit(bad ? 1 : 0)
    }
}
QML
out=$(QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen timeout 30 "$qml" "$dir/check.qml" 2>&1)
code=$?
grep -E '(ok|xx)' <<<"$out" | sed 's/^qml: //'
((code == 0)) || { grep -qE 'xx' <<<"$out" || echo "xx nmcli: qml failed: $(head -3 <<<"$out")"; }
exit "$code"
