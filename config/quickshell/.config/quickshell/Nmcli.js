.pragma library
// Reads what nmcli prints (run with LC_ALL=C.UTF-8), for Settings > Wi-Fi & Network. Checked by tests/nmcli.sh.

// one line of `nmcli -t` table output: fields split at ":", with "\:" and "\\" inside a field unescaped
function fields(line) {
    const out = [""]
    for (let i = 0; i < line.length; i++) {
        if (line[i] === "\\" && i + 1 < line.length) out[out.length - 1] += line[++i]
        else if (line[i] === ":") out.push("")
        else out[out.length - 1] += line[i]
    }
    return out
}
function band(freq) { const f = parseInt(freq); return f < 3000 ? "2.4 GHz" : f < 5925 ? "5 GHz" : "6 GHz" }

// `-f IN-USE,SSID,BSSID,CHAN,FREQ,RATE,SIGNAL,BANDWIDTH,SECURITY dev wifi list` -> { ssid: its access point }:
// the one in use, else the strongest
function accessPoints(text) {
    const out = {}
    for (const line of text.split("\n")) {
        const f = fields(line)
        if (f.length < 9 || !f[1]) continue
        const ap = { used: f[0] === "*", bssid: f[2], channel: f[3], band: band(f[4]), rate: f[5], signal: Number(f[6]), width: f[7], security: f[8] }
        const had = out[f[1]]
        if (!had || ap.used || (!had.used && ap.signal > had.signal)) out[f[1]] = ap
    }
    return out
}

// `nmcli -t … show` blocks ("KEY:value" or "KEY[1]:value" lines, an empty line between) -> [{ KEY: "value, value" }]
function blocks(text) {
    const out = []
    for (const part of text.split(/\n\s*\n/)) {
        const o = {}
        for (const line of part.split("\n")) {
            const at = line.indexOf(":")
            if (at < 1 || at === line.length - 1) continue
            const key = line.slice(0, at).replace(/\[\d+\]$/, ""), value = line.slice(at + 1)
            o[key] = o[key] ? o[key] + ", " + value : value
        }
        if (Object.keys(o).length) out.push(o)
    }
    return out
}

// `-f NAME,UUID,TYPE,ACTIVE,DEVICE connection show`
function connections(text) {
    return text.split("\n").map(fields).filter(f => f.length === 5).map(f => ({ name: f[0], uuid: f[1], type: f[2], active: f[3] === "yes", device: f[4] }))
}
function words(s) { return String(s ?? "").trim().split(/[\s,]+/).filter(w => w).join(" ") }   // "a, b" -> "a b"
function ipv4(s) { const p = String(s).trim().split("."); return p.length === 4 && p.every(n => /^\d{1,3}$/.test(n) && Number(n) < 256) }
function cidr(s) { const [a, n, more] = String(s).trim().split("/"); return more === undefined && ipv4(a) && /^\d{1,2}$/.test(n ?? "") && Number(n) >= 1 && Number(n) <= 32 }

// `nmcli --colors yes dev wifi show-password` -> { password, code: rows of booleans, true = a dark module }.
// It draws two rows per line with half blocks, light on dark; the last line's lower half is outside the code.
function share(text) {
    const lines = text.replace(/\x1b\[[0-9;]*m/g, "").split("\n")
    const code = []
    for (const line of lines) {
        if (!/^ {2}[ \u2580\u2584\u2588]{20,}$/.test(line)) continue
        const c = line.slice(2).split("")
        code.push(c.map(x => x === " " || x === "\u2584"), c.map(x => x === " " || x === "\u2580"))
    }
    code.pop()
    return { password: (lines.find(l => l.startsWith("Password: ")) ?? "").slice(10), code: code }
}
