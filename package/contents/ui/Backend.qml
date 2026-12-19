// SPDX-License-Identifier: GPL-3.0-or-later
// Small shell/D-Bus glue for tiles and sliders (deliberately simple,
// can be replaced by native Plasma modules later).
import QtQuick
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.volume
import org.kde.plasma.private.batterymonitor
import org.kde.plasma.private.battery

Item {
    id: be

    // Volume live from PulseAudio (like the original applet), no timer polling
    readonly property real volume: PreferredDevice.sink ? PreferredDevice.sink.volume / PulseAudio.NormalVolume : 0
    readonly property bool muted: PreferredDevice.sink ? PreferredDevice.sink.muted : false
    property real brightness: 0      // 0..1
    property int brightnessMax: 10000
    property bool wifi: false
    property bool bluetooth: false
    property bool dnd: false
    // "Keep awake": blocks suspend and screen locking (like the battery applet)
    readonly property bool awake: inhibitionControl.isManuallyInhibited
    InhibitionControl { id: inhibitionControl }
    // Power profile (power-saver | balanced | performance), tapping cycles through
    PowerProfilesControl { id: profilesControl }
    readonly property string profile: profilesControl.activeProfile
    readonly property bool profileOn: profile !== "balanced" && profile !== ""
    function cycleProfile() {
        const l = ["power-saver", "balanced", "performance"]
        profilesControl.isSilent = true
        profilesControl.setProfile(l[(l.indexOf(profile) + 1) % 3])
    }
    function setAwake(on) {
        inhibitionControl.isSilent = true
        if (on) inhibitionControl.inhibit(i18n("Plasmatile is blocking sleep and screen locking"))
        else inhibitionControl.uninhibit()
    }
    readonly property string display: "/org/kde/ScreenBrightness/display1"

    P5Support.DataSource {
        id: sh
        engine: "executable"
        connectedSources: []
        onNewData: (src, data) => {
            const out = (data.stdout || "").trim()
            disconnectSource(src)
            const cb = be._cb[src]; delete be._cb[src]
            if (cb) cb(out)
        }
    }
    property var _cb: ({})
    property int _n: 0
    function run(cmd, cb) {
        // Unique source per call (sh ignores ": #n")
        const key = cmd + " # " + (_n++)
        if (cb) _cb[key] = cb
        sh.connectSource(key)
    }


    // Fast (only while the popup is open, a few cheap queries): volume and brightness
    function refreshFast() {
        run("busctl --user get-property org.kde.ScreenBrightness " + display + " org.kde.ScreenBrightness.Display MaxBrightness", o => {
            const m = o.match(/(\d+)/); if (m) be.brightnessMax = parseInt(m[1])
            run("busctl --user get-property org.kde.ScreenBrightness " + display + " org.kde.ScreenBrightness.Display Brightness", b => {
                const n = b.match(/(\d+)/); if (n) be.brightness = parseInt(n[1]) / be.brightnessMax
            })
        })
    }
    // Slow (every 5 s): radios, Bluetooth, do not disturb
    function refresh() {
        run("nmcli radio wifi", o => be.wifi = (o === "enabled"))
        run("bluetoothctl show", o => be.bluetooth = /Powered: yes/.test(o))
        run("kreadconfig6 --file plasmanotifyrc --group DoNotDisturb --key Until", o => {
            const t = Date.parse(o); be.dnd = !isNaN(t) && t > Date.now()
        })
    }

    function setVolume(v) { if (PreferredDevice.sink) PreferredDevice.sink.volume = v * PulseAudio.NormalVolume }
    function toggleMute() { if (PreferredDevice.sink) PreferredDevice.sink.muted = !PreferredDevice.sink.muted }
    function setBrightness(v) {
        brightness = v
        run("busctl --user call org.kde.ScreenBrightness " + display
            + " org.kde.ScreenBrightness.Display SetBrightness iu "
            + Math.max(1, Math.round(v * brightnessMax)) + " 0")
    }
    function setWifi(on) { wifi = on; run("nmcli radio wifi " + (on ? "on" : "off")) }
    function setBluetooth(on) { bluetooth = on; run("bluetoothctl power " + (on ? "on" : "off")) }
    function setDnd(on) {
        dnd = on
        const until = on ? new Date(Date.now() + 24 * 3600 * 1000).toISOString() : ""
        run("kwriteconfig6 --file plasmanotifyrc --group DoNotDisturb --key Until '" + until + "'")
    }

    // StatusNotifierItem action via D-Bus (source: "service/path" or just the service name)
    function sniAct(source, op, x, y) {
        const i = source.indexOf("/")
        const svc = i < 0 ? source : source.slice(0, i)
        const path = i < 0 ? "/StatusNotifierItem" : source.slice(i)
        run("busctl --user call " + svc + " " + path + " org.kde.StatusNotifierItem "
            + op + " ii " + Math.round(x) + " " + Math.round(y))
    }

    // Activate; if the program answers with an error, launch its desktop entry instead (the id comes from the program,
    // so only harmless characters reach the shell). "none" = neither worked
    function sniActivate(source, id, x, y, onNone) {
        const t = _split(source)
        const call = "busctl --user call " + t.svc + " " + t.path + " org.kde.StatusNotifierItem Activate ii "
            + Math.round(x) + " " + Math.round(y)
        const start = /^[A-Za-z0-9._][A-Za-z0-9._-]*$/.test(id || "") ? "ls ~/.local/share/applications/" + id + ".desktop /usr/share/applications/" + id + ".desktop 2>/dev/null | grep -q . && kstart --application " + id + " >/dev/null 2>&1" : "false"
        run(call + " >/dev/null 2>&1 || " + start + " || echo none", o => { if (o.trim() === "none") onNone() })
    }

    // Mouse wheel on a tray icon (e.g. player volume)
    function sniScroll(source, delta) {
        const i = source.indexOf("/")
        const svc = i < 0 ? source : source.slice(0, i)
        const path = i < 0 ? "/StatusNotifierItem" : source.slice(i)
        run("busctl --user call " + svc + " " + path + " org.kde.StatusNotifierItem Scroll is "
            + Math.round(delta) + " vertical")
    }

    // ---- dbusmenu (context menu of tray icons) --------------------------------
    // Most apps only offer their menu as com.canonical.dbusmenu; the host has to
    // draw it itself. We read the layout with busctl (JSON) and call Event() on click.
    function _split(source) {
        const i = source.indexOf("/")
        return { svc: i < 0 ? source : source.slice(0, i), path: i < 0 ? "/StatusNotifierItem" : source.slice(i) }
    }
    function _unwrap(v) { return (v && typeof v === "object" && "data" in v && "type" in v) ? _unwrap(v.data) : v }
    function _node(n) {   // n = [id, {props}, [children variants]]
        const id = n[0], pr = n[1] || {}, ch = n[2] || []
        const g = k => (k in pr) ? _unwrap(pr[k]) : undefined
        return {
            id: id,
            label: (g("label") || "").replace(/_(.)/g, "$1"),   // "_" = Mnemonic
            enabled: g("enabled") !== false,
            visible: g("visible") !== false,
            separator: g("type") === "separator",
            checkType: g("toggle-type") || "",
            checked: g("toggle-state") === 1,
            icon: g("icon-name") || "",
            children: ch.map(c => _node(_unwrap(c))).filter(c => c.visible)
        }
    }
    function fetchMenu(source, cb) {
        const t = _split(source)
        const base = "busctl --user "
        run(base + "get-property " + t.svc + " " + t.path + " org.kde.StatusNotifierItem Menu", o => {
            const m = o.match(/"([^"]+)"/)
            if (!m) { cb(null, null); return }
            const mp = m[1]
            run(base + "call " + t.svc + " " + mp + " com.canonical.dbusmenu AboutToShow i 0", () => {
                run(base + "--json=short call " + t.svc + " " + mp + " com.canonical.dbusmenu GetLayout iias 0 -- -1 0", j => {
                    try { const d = JSON.parse(j).data; cb(_node(_unwrap(d[1])).children, { svc: t.svc, path: mp }) }
                    catch (e) { cb(null, null) }
                })
            })
        })
    }
    function menuEvent(ref, id) {
        run("busctl --user call " + ref.svc + " " + ref.path + " com.canonical.dbusmenu Event isvu "
            + id + " clicked s '' " + Math.floor(Date.now() / 1000))
    }

    property bool fast: false
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { be.refresh(); be.refreshFast() } }
    Timer { interval: 1500; running: be.fast; repeat: true; onTriggered: be.refreshFast() }
}
