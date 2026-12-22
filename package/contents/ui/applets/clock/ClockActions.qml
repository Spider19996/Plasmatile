// SPDX-License-Identifier: GPL-3.0-or-later
// What a click on the clock or the date can do. Without a shell it is only the list for the settings.
import QtQuick
import org.kde.plasma.plasmoid

QtObject {
    id: actions
    property var shell: null

    // own tiles run their command, whatever was set up for them
    readonly property var own: Plasmoid.configuration.customTiles.map(t => { try { return JSON.parse(t) } catch (e) { return null } })
        .filter(t => t && t.id).map(t => ({ id: "own:" + t.id, text: i18n("Own tile: %1", t.name || i18n("Own tile")) }))
    readonly property var list: [
        { id: "none", text: i18n("Nothing") },
        { id: "popup", text: i18n("Open popup") },
        { id: "calendar", text: i18n("Open calendar"), applet: "org.kde.plasma.digitalclock" },
        { id: "timer", text: i18n("Open timer"), applet: "plasmatile.timer" },
        { id: "notifications", text: i18n("Open notifications"), applet: "org.kde.plasma.notifications" },
        { id: "clipboard", text: i18n("Open clipboard"), applet: "org.kde.plasma.clipboard" },
        { id: "media", text: i18n("Open media player"), applet: "org.kde.plasma.mediacontroller" },
        { id: "networks", text: i18n("Open networks"), applet: "org.kde.plasma.networkmanagement" },
        { id: "bluetooth", text: i18n("Open Bluetooth"), applet: "org.kde.plasma.bluetooth" },
        { id: "devices", text: i18n("Open devices"), applet: "org.kde.plasma.devicenotifier" },
        { id: "power", text: i18n("Open power options"), applet: "org.kde.plasma.lock_logout" },
        { id: "minimize", text: i18n("Minimize/restore windows"), run: () => shell.appletById("org.kde.plasma.minimizeall").activate() },
        { id: "desktop", text: i18n("Peek at desktop"), run: () => shell.appletById("org.kde.plasma.showdesktop").activate() },
        { id: "overview", text: i18n("Window overview"), run: () => shortcut("kwin", "Overview") },
        { id: "windows", text: i18n("Show all windows"), run: () => shortcut("kwin", "ExposeAll") },
        { id: "grid", text: i18n("Virtual desktop grid"), run: () => shortcut("kwin", "Grid View") },
        { id: "launcher", text: i18n("Application launcher"), run: () => shortcut("plasmashell", "activate application launcher") },
        { id: "krunner", text: i18n("Search (KRunner)"), run: () => shortcut("org_kde_krunner_desktop", "_launch") },
        { id: "region", text: i18n("Screenshot of a region"), run: () => shortcut("org_kde_spectacle_desktop", "RectangularRegionScreenShot") },
        { id: "screenshot", text: i18n("Screenshot of the whole screen"), run: () => shortcut("org_kde_spectacle_desktop", "FullScreenScreenShot") },
        { id: "copy", text: i18n("Copy date and time"), run: () => copyTime() },
        { id: "dnd", text: i18n("Toggle do not disturb"), run: () => shell.backend.setDnd(!shell.backend.dnd) },
        { id: "mute", text: i18n("Mute/unmute sound"), run: () => shell.backend.toggleMute() },
        { id: "micmute", text: i18n("Mute/unmute microphone"), run: () => shell.appletById("plasmatile.microphone").activate() },
        { id: "play", text: i18n("Play/pause media"), run: () => shell.appletById("org.kde.plasma.mediacontroller").middle() },
        { id: "night", text: i18n("Toggle night light"), run: () => shortcut("kwin", "Toggle Night Color") },
        { id: "wifi", text: i18n("Toggle Wi-Fi"), run: () => shell.backend.setWifi(!shell.backend.wifi) },
        { id: "bt", text: i18n("Toggle Bluetooth"), run: () => shell.backend.setBluetooth(!shell.backend.bluetooth) },
        { id: "awake", text: i18n("Toggle keep awake"), run: () => shell.backend.setAwake(!shell.backend.awake) },
        { id: "profile", text: i18n("Next power profile"), run: () => shell.backend.cycleProfile() },
        { id: "lock", text: i18n("Lock screen"), run: () => session("lock") },
        { id: "screenoff", text: i18n("Turn off screen"), run: () => shortcut("org_kde_powerdevil", "Turn Off Screen") },
        { id: "suspend", text: i18n("Sleep"), run: () => session("suspend") }
    ].concat(own)

    function run(id) {
        if (id === "popup") { shell.togglePopup(); return }
        const a = list.find(x => x.id === id)
        if (!a || id === "none") return
        if (a.applet) {
            // a timer started on another panel is shown here too
            const ap = id === "timer" && shell.activeTimer ? shell.activeTimer : shell.appletById(a.applet)
            if (!ap) return
            if (shell.popupOpen && shell.activeApplet === ap) shell.popupOpen = false
            else shell.open(ap)
            return
        }
        if (id.startsWith("own:")) {
            const tile = shell.appletById(id.slice(4))
            if (tile) tile.activate()
            return
        }
        shell.popupOpen = false
        a.run()
    }
    // the same as pressing the global shortcut, also if no key is assigned to it
    function shortcut(component, name) {
        shell.backend.run("busctl --user call org.kde.kglobalaccel /component/" + component
            + " org.kde.kglobalaccel.Component invokeShortcut s '" + name + "'")
    }
    function session(id) {
        const run = shell.appletById("org.kde.plasma.lock_logout").actionFor(id)
        if (run) run()
    }
    function copyTime() {
        const text = Qt.locale().toString(new Date(), Locale.ShortFormat)
        shell.backend.run("busctl --user call org.kde.klipper /klipper org.kde.klipper.klipper setClipboardContents s '" + text.replace(/'/g, "'\\''") + "'")
    }
}
