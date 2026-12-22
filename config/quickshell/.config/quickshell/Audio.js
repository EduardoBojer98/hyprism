.pragma library
// Reads `pactl -f json list cards` and `list sink-inputs`, for Settings > Sound and Bluetooth. Checked by tests/audio.sh.

// a Bluetooth device's sound modes: [{ id, name, on }], best first. Its card is bluez_card.AA_BB_…; "" codec when it doesn't say
function modes(text, address) {
    let cards
    try { cards = JSON.parse(text) } catch (e) { return [] }
    const card = cards.find(c => c.name === "bluez_card." + String(address).replace(/:/g, "_"))
    if (!card) return []
    const seen = {}
    return Object.entries(card.profiles).filter(([id, p]) => id !== "off" && p.available !== false).map(([id, p]) => {
        const codec = (/codec ([^)]+)\)/i.exec(p.description) ?? ["", ""])[1]
        const talk = /headset|hfp|hsp/i.test(id)
        return { id: id, talk: talk, priority: p.priority, on: id === card.active_profile, name: (talk ? "With microphone" : "Best sound") + (codec ? " (" + codec + ")" : "") }
    }).sort((a, b) => a.talk - b.talk || b.on - a.on || b.priority - a.priority).filter(m => !seen[m.name] && (seen[m.name] = true))
}
function card(address) { return "bluez_card." + String(address).replace(/:/g, "_") }
