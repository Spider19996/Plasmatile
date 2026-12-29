// SPDX-License-Identifier: GPL-3.0-or-later
// Small shell/D-Bus glue for tiles and sliders (deliberately simple,
// can be replaced by native Plasma modules later).
import QtQuick
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.volume
import org.kde.plasma.private.batterymonitor
import org.kde.plasma.private.battery
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.bluezqt as BluezQt
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.private.brightnesscontrolplugin
import QtQml.Models
import "shared"

Item {
    id: be

    // Volume live from PulseAudio (like the original applet), no timer polling
    readonly property real volume: PreferredDevice.sink ? PreferredDevice.sink.volume / PulseAudio.NormalVolume : 0
    readonly property bool muted: PreferredDevice.sink ? PreferredDevice.sink.muted : false
    // All states come from the Plasma modules, which report changes themselves (no polling)
    readonly property bool wifi: networks.wirelessEnabled
    readonly property bool bluetooth: BluezQt.Manager.bluetoothOperational
    property bool dnd: false
    PlasmaNM.EnabledConnections { id: networks }
    PlasmaNM.Handler { id: network }

    // Brightness of the first display (the brightness section has all of them)
    property var screen: null
    readonly property real brightness: screen && screen.maxBrightness > 0 ? screen.brightness / screen.maxBrightness : 0
    ScreenBrightnessControl { id: screens; isSilent: true }
    Instantiator {
        model: screens.displays
        delegate: QtObject {
            required property int index
            required property string displayName
            required property int brightness
            required property int maxBrightness
        }
        onObjectAdded: (i, o) => { if (i === 0) be.screen = o }
        onObjectRemoved: (i, o) => { if (be.screen === o) be.screen = null }
    }

    // "Do not disturb" ends by itself: a timer switches the tile off at that moment
    NotificationManager.Settings { id: notify; onSettingsChanged: be.checkDnd() }
    Timer { id: dndEnd; onTriggered: be.checkDnd() }
    function checkDnd() {
        const left = notify.notificationsInhibitedUntil.getTime() - Date.now()
        dnd = left > 0
        if (left > 0) { dndEnd.interval = Math.min(left, 3600000); dndEnd.restart() }
        else dndEnd.stop()
    }
    Component.onCompleted: checkDnd()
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
    P5Support.DataSource {
        id: sh
        engine: "executable"
        connectedSources: []
        onNewData: (src, data) => {
            const out = (data.stdout || "").trim()
            disconnectSource(src)
            const cb = be._cb[src]; delete be._cb[src]
            const t = be._at[src]; delete be._at[src]
            if (t) Monitor.command(Date.now() - t, src)
            if (cb) cb(out, data["exit code"])
        }
    }
    property var _cb: ({})
    property var _at: ({})      // start times, for the self-check
    property int _n: 0
    function run(cmd, cb) {
        // Unique source per call (sh ignores ": #n")
        const key = cmd + " # " + (_n++)
        if (cb) _cb[key] = cb
        _at[key] = Date.now()
        sh.connectSource(key)
    }


    function setVolume(v) { if (PreferredDevice.sink) PreferredDevice.sink.volume = v * PulseAudio.NormalVolume }
    function toggleMute() { if (PreferredDevice.sink) PreferredDevice.sink.muted = !PreferredDevice.sink.muted }
    function setBrightness(v) {
        if (screen) screens.setBrightness(screen.displayName, Math.max(1, Math.round(v * screen.maxBrightness)))
    }
    function setWifi(on) { network.enableWireless(on) }
    function setBluetooth(on) {
        BluezQt.Manager.bluetoothBlocked = !on
        BluezQt.Manager.adapters.forEach(a => { a.powered = on })
    }
    function setDnd(on) {
        notify.notificationsInhibitedUntil = on ? new Date(Date.now() + 24 * 3600 * 1000) : undefined
        notify.save()
        checkDnd()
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
    function sniActivate(source, id, x, y, onNone, launch) {
        const t = _split(source)
        const call = "busctl --user call " + t.svc + " " + t.path + " org.kde.StatusNotifierItem Activate ii "
            + Math.round(x) + " " + Math.round(y)
        const start = /^[A-Za-z0-9._][A-Za-z0-9._-]*$/.test(id || "") ? "ls ~/.local/share/applications/" + id + ".desktop /usr/share/applications/" + id + ".desktop 2>/dev/null | grep -q . && kstart --application " + id + " >/dev/null 2>&1" : "false"
        const script = decodeURIComponent(Qt.resolvedUrl("../tools/tray-launch.sh").toString().replace("file://", ""))
        const quote = s => "'" + String(s).replace(/'/g, "'\\''") + "'"
        const anew = launch ? "sh " + quote(script) + " " + quote(t.svc) + " " + quote(id || "") + " || " : ""
        run(anew + call + " >/dev/null 2>&1 || " + start + " || echo none", o => { if (o.trim() === "none") onNone() })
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
}
