#!/usr/bin/env bash
# Self-check for reading nmcli's and pactl's output (Nmcli.js and Audio.js in config/quickshell/.config/quickshell): runs it in Qt's own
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
import "file://$PWD/config/quickshell/.config/quickshell/Audio.js" as A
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
        is("connections", C.connections("Work\\\\: x:u-1:vpn:no:\nHome:u-2:802-11-wireless:yes:wlan0\n"), [{ name: "Work: x", uuid: "u-1", type: "vpn", active: false, device: "" },
            { name: "Home", uuid: "u-2", type: "802-11-wireless", active: true, device: "wlan0" }])
        is("addresses", ["192.168.1.5", "1.2.3", "1.2.3.256", "a.b.c.d", ""].map(C.ipv4), [true, false, false, false, false])
        is("with a mask", ["192.168.1.5/24", "192.168.1.5", "192.168.1.5/33", "1.2.3/8", "192.168.1.5/24/1"].map(C.cidr), [true, false, false, false, false])
        is("words", C.words(" 1.1.1.1,  1.0.0.1 "), "1.1.1.1 1.0.0.1")
        const card = JSON.stringify([{ name: "alsa_card.x", active_profile: "off", profiles: {} }, { name: "bluez_card.AA_BB", active_profile: "a2dp-sink", profiles: {
            "off": { description: "Off", priority: 0, available: true }, "headset-head-unit": { description: "Headset Head Unit (HSP/HFP, codec mSBC)", priority: 2, available: true },
            "a2dp-sink-sbc": { description: "High Fidelity Playback (A2DP Sink, codec SBC)", priority: 1, available: true },
            "a2dp-sink": { description: "High Fidelity Playback (A2DP Sink, codec AAC)", priority: 3, available: true } } }])
        is("sound modes", A.modes(card, "AA:BB").map(m => [m.id, m.name, m.on]), [["a2dp-sink", "Best sound (AAC)", true], ["a2dp-sink-sbc", "Best sound (SBC)", false], ["headset-head-unit", "With microphone (mSBC)", false]])
        is("no such card", [A.modes(card, "CC:DD"), A.modes("oops", "AA:BB")], [[], []])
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
        console.log(bad ? "xx nmcli: " + bad + " wrong" : "ok: nmcli and pactl")
        Qt.exit(bad ? 1 : 0)
    }
}
QML
out=$(QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen timeout 30 "$qml" "$dir/check.qml" 2>&1)
code=$?
grep -E '(ok|xx)' <<<"$out" | sed 's/^qml: //'
((code == 0)) || { grep -qE 'xx' <<<"$out" || echo "xx nmcli: qml failed: $(head -3 <<<"$out")"; }
exit "$code"
