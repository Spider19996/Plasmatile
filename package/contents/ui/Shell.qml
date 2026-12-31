// SPDX-License-Identifier: GPL-3.0-or-later
// Plasmatile: the user interface (loaded by main.qml).
// Like the original system tray it is a "containment" that can hold Plasma applets
// (volume, network, battery, Bluetooth, notifications, clipboard, ...)
// so their functionality is preserved. On top of that sits
// an Android-like quick settings panel.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Window
import QtQml.Models
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.systemtray as SystemTray
import "modules"
import "sections"
import "applets/notifications/global" as NotifGlobals
import "applets/clock"
import "shared"

Item {
    id: root
    readonly property Item self: root
    // On vertical panels the width is given ("thickness") and the icons grow downwards
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property real thickness: vertical ? width : height
    implicitWidth: vertical ? 0 : bar.grid.implicitWidth + 2 + (bar.arrow.joins || bar.arrow.placed || openBtnOff ? 0 : (bar.grid.implicitWidth > 0 ? bar.grid.columnSpacing : 0) + bar.grid.cell)
    implicitHeight: !vertical ? 0 : bar.grid.implicitHeight + 2 + (bar.arrow.joins || bar.arrow.placed || openBtnOff ? 0 : (bar.grid.implicitHeight > 0 ? bar.grid.rowSpacing : 0) + bar.grid.cell)
    anchors.fill: parent

    // Share settings with the other Plasmatile panels (switch next to the move handle)
    readonly property var settings_: Plasmoid.configuration
    Connections {
        target: root.settings_
        function onValueChanged(key, value) { if (SharedSettings.keys.indexOf(key) >= 0) SharedSettings.changed(root.settings_) }
    }
    Component.onDestruction: { NotifGlobals.Globals.removeHost(root); SharedSettings.leave(settings_); Monitor.leave(root) }
    // Uniform icons: path of the small panel variant per icon name ("" = none)
    property var monoPaths: ({})
    function findMono(name) {
        // The name comes from an application: only pass harmless characters to the shell
        if (!/^[A-Za-z0-9._-]+$/.test(name) || monoPaths[name] !== undefined || !backend) return
        monoPaths[name] = ""
        const base = name.replace(/-symbolic$/, "")   // Some programs report the name with a suffix
        backend.run("t=$(kreadconfig6 --group Icons --key Theme); for th in \"${t:-breeze}\" breeze-dark breeze; do for b in \"$HOME/.local/share/icons\" /usr/share/icons; do "
            + "f=$(find -L \"$b/$th\" \\( -path '*/22/*' -o -path '*/22x22/*' -o -path '*symbolic*' \\) \\( -name '" + base + ".svg' -o -name '" + base + "-symbolic.svg' \\) 2>/dev/null "
            + "| sort -r | grep -m1 .); [ -n \"$f\" ] && { echo \"$f\"; exit; }; done; done", o => {
                const m = Object.assign({}, monoPaths); m[name] = o.trim(); monoPaths = m
            })
    }
    // Is the original notifications widget still set up anywhere (also inside the original system tray)?
    Timer {
        interval: 15000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: backend.run("grep -qx plugin=org.kde.plasma.notifications \"${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc\" && echo 1 || echo 0",
                                 o => NotifGlobals.Globals.externalPopups = o.trim() === "1")
    }
    // Toast popups: the Globals logic (taken from the original) places them relative to our panel
    Component.onCompleted: {
        NotifGlobals.Globals.addHost(Plasmoid, root); SharedSettings.join(Plasmoid.configuration, () => {
            const edge = popup.location === PlasmaCore.Types.TopEdge ? "top" : popup.location === PlasmaCore.Types.LeftEdge ? "left"
                : popup.location === PlasmaCore.Types.RightEdge ? "right" : "bottom"
            return (edge + "-" + root.Screen.name).replace(/[^A-Za-z0-9_-]/g, "").replace(/-$/, "")
        }, () => root.Screen.name, () => root.Window.window); introduce(); Monitor.join(root)
    }
    // Modules added later only appear as an icon, not as tile and section as well
    function introduce() {
        for (const id of ["m:org.kde.plasma.digitalclock", "m:plasmatile.week", "m:org.kde.plasma.lock_logout", "m:plasmatile.microphone", "m:org.kde.kdeconnect"]) {
            if (isOff(Plasmoid.configuration.seenModules, id)) continue
            if (!isOff(Plasmoid.configuration.hiddenSections, id)) toggleOff("hiddenSections", id)
            if (!isOff(Plasmoid.configuration.hiddenTiles, id)) toggleOff("hiddenTiles", id)
            // by default the microphone indicator is in the panel only while in use
            if (id === "m:plasmatile.microphone" && !isAuto("plasmatile.microphone")) toggleAuto("plasmatile.microphone")
            // KDE Connect too is in the panel only while a device is connected
            if (id === "m:org.kde.kdeconnect" && !isAuto("org.kde.kdeconnect")) toggleAuto("org.kde.kdeconnect")
            toggleOff("seenModules", id)
        }
        // The timer: tile visible, in the panel only while it runs (it has no section of its own)
        if (!isOff(Plasmoid.configuration.seenModules, "timer")) {
            for (const key of ["hiddenSections", "hiddenTiles"])
                if (isOff(Plasmoid.configuration[key], "m:plasmatile.timer")) toggleOff(key, "m:plasmatile.timer")
            if (!isAuto("plasmatile.timer")) toggleAuto("plasmatile.timer")
            toggleOff("seenModules", "timer")
        }
        // The camera indicator behaves like the microphone: in the panel, but only while in use
        const cam = "org.kde.plasma.cameraindicator"
        if (!isOff(Plasmoid.configuration.seenModules, "auto:" + cam)) {
            if (isOff(Plasmoid.configuration.barHidden, cam)) toggleOff("barHidden", cam)
            if (!isAuto(cam)) toggleAuto(cam)
            const order = Array.from(Plasmoid.configuration.order).filter(id => id !== cam)
            order.splice(order.indexOf("plasmatile.microphone") + 1 || order.length, 0, cam)
            Plasmoid.configuration.order = order
            toggleOff("seenModules", "auto:" + cam)
        }
    }
    // Own tray modules (taken from the original applets, nothing is hosted)
    Modules { id: modules }
    // Visibility (status) of a module changes -> rebuild the list
    readonly property string statusKey: modules.list.map(m => m.status).join(",")
    onStatusKeyChanged: entriesTimer.restart()
    readonly property var appletList: modules.list.concat(customModules)
    // One module per own tile; recreated only when tiles are added or removed, not while one is edited
    readonly property string customKey: customTiles.map(t => t.id).join("\n")
    property var customModules: []
    function collectCustom() {
        const l = []
        for (let i = 0; i < customMaker.count; i++) { const o = customMaker.objectAt(i); if (o) l.push(o) }
        customModules = l
        entriesTimer.restart()
    }
    onCustomTilesChanged: entriesTimer.restart()
    Instantiator {
        id: customMaker
        model: root.customKey ? root.customKey.split("\n") : []
        delegate: CustomModule { shell: root }
        onObjectAdded: Qt.callLater(root.collectCustom)
        onObjectRemoved: Qt.callLater(root.collectCustom)
    }
    property string detail: ""        // "profile" | "inhibit" = power details
    readonly property bool inDetail: activeApplet !== null || detail !== ""
    property var activeApplet: null  // Applet whose full view is open (null = overview)
    property bool popupOpen: false
    // Calendar pinned: the popup stays open even if another window takes focus
    readonly property bool pinned: Plasmoid.configuration.clockPin && activeApplet !== null
        && (activeApplet.pluginName === "org.kde.plasma.digitalclock" || activeApplet.pluginName === "plasmatile.week")
    // Fixed minimum height of the power details: the window should not move again after opening
    readonly property real powerDetailHeight: Kirigami.Units.gridUnit * (detail === "inhibit" ? 14 : 11)
    // Room for the popup: this panel's own screen without the panels. (Screen.desktopAvailable* covers
    // all screens together, which is far too much with several monitors.)
    readonly property size room: {
        const c = Plasmoid.containment, r = c ? c.availableScreenRect : null
        return r && r.width > 0 && r.height > 0 ? Qt.size(r.width, r.height)
            : Qt.size(Screen.width - (vertical ? thickness : 0), Screen.height - (vertical ? 0 : thickness))
    }
    readonly property real maxPopupHeight: room.height - popup.margins.top - popup.margins.bottom - Kirigami.Units.gridUnit
    readonly property real maxPopupWidth: room.width - popup.margins.left - popup.margins.right - Kirigami.Units.gridUnit
    // Unlocked: everything in the popup can be reordered by drag and drop (sections, tiles, icons, panel)
    property bool unlocked: false
    // Unlocked: settings in the column beside the overview: "" = none, "icon:<id>", "options" (appearance of all
    // icons), "tiles" (own tiles) or "session" (power tile). One at a time.
    property string side: ""
    function toggleSide(what) { side = side === what ? "" : what }
    property bool choosingIcon: false   // Icon dialog or screen color picker open: do not close the popup
    function customIcon(id) { return Plasmoid.configuration.customIcons.some(x => x.startsWith(id + "=")) }
    function setCustomIcon(id, value) {
        const l = Plasmoid.configuration.customIcons.filter(x => !x.startsWith(id + "="))
        if (value) l.push(id + "=" + value)
        Plasmoid.configuration.customIcons = l
    }
    readonly property string selectedIcon: side.startsWith("icon:") ? side.slice(5) : ""
    onUnlockedChanged: side = ""
    readonly property bool editMode: unlocked
    // Tile background (off), slightly set apart from the window background of the current KDE colour scheme
    readonly property color tileOff: Qt.tint(Kirigami.Theme.backgroundColor, Qt.alpha(Kirigami.Theme.textColor, 0.09))

    // All icons (applets + app icons) in the stored order
    property var entries: []
    property var barIds: []
    readonly property string toggleId: "plasmatile.toggle"
    // The open button: from a single view back to the overview, otherwise open or close
    function togglePopup() {
        const single = popupOpen && (activeApplet !== null || detail !== "")
        activeApplet = null; detail = ""
        if (!single) popupOpen = !popupOpen
        if (popupOpen) claudeUsage.read()
    }
    // Icons actually visible in the panel (for the arrow position)
    // The open button can be hidden while the clock is in the panel and one of its clicks opens the popup;
    // while unlocked it sits in the "Hidden" zone
    readonly property bool clockOpensPopup: {
        const c = Plasmoid.configuration
        return c.clockClick === "popup" || c.clockHold === "popup"
            || ((!c.clockAnalog || c.clockLarge) && c.clockShowDate && thickness >= 30 && (c.dateClick === "popup" || c.dateHold === "popup"))
    }
    readonly property bool openBtnOff: Plasmoid.configuration.toggleHidden && clockOpensPopup
        && !!appletById("org.kde.plasma.digitalclock") && shownLoc("org.kde.plasma.digitalclock") === "bar"
    onOpenBtnOffChanged: entriesTimer.restart()
    readonly property ClockActions clockActions: ClockActions { shell: root }
    // kind: "Click" or "Hold"
    function clockAction(face, item, mouse, kind) {
        return Plasmoid.configuration[(face ? face.partAt(item, mouse.x, mouse.y) : "clock") + kind]
    }
    // Running timer: the own one, otherwise one of another panel
    readonly property var activeTimer: SharedSettings.timers.find(t => appletList.indexOf(t) >= 0) || SharedSettings.timers[0] || null
    // The clock shows it instead of the time; the timer icon is not needed next to it then
    readonly property var clockTimer: Plasmoid.configuration.clockTimer && !!appletById("org.kde.plasma.digitalclock")
        && shownLoc("org.kde.plasma.digitalclock") === "bar" ? activeTimer : null
    onClockTimerChanged: entriesTimer.restart()
    // Microphone and camera share one half-wide icon (microphone above, camera below) while both are in the panel zone
    readonly property string micId: "plasmatile.microphone"
    readonly property string camId: "org.kde.plasma.cameraindicator"
    // screen sharing (portal tray icon, only there while something is shared)
    readonly property string shareId: "xdg-desktop-portal-kde"
    readonly property var comboKinds: [micId, camId, shareId]
    function inCombo(id) { return Plasmoid.configuration.comboIds.indexOf(id) >= 0 }
    // Icons joined into one (any of microphone, camera, screen sharing): the ones that exist and are in the panel zone
    readonly property var comboMembers: {
        const l = comboKinds.filter(id => inCombo(id) && locOf(id) === "bar" && (!!appletById(id) || entries.some(e => e.id === id)))
        return l.length >= 2 ? l : []
    }
    // the member that carries the joint icon: the first one currently in the panel
    function comboHost() { return comboMembers.find(id => barIds.indexOf(id) >= 0) || "" }
    // what is drawn in it (screen sharing: white while nothing is shared, red while the portal icon exists)
    readonly property var comboParts: comboMembers
    function comboTitle(parts) { return parts.map(id => id === micId ? i18n("Microphone") : id === camId ? i18n("Camera") : i18n("Screen sharing")).join(" + ") }
    // dragging icons onto each other joins them, dragging one out of the joint icon separates it again
    // There is one joint icon: joining something to it adds to it; joining two single icons makes a new one
    // (parts of an older joint icon that are not involved become single again)
    function mergeCombo(id, target) {
        const g = comboMembers
        let l = (g.indexOf(id) >= 0 || g.indexOf(target) >= 0) ? Plasmoid.configuration.comboIds.slice() : []
        for (const x of [id, target]) if (comboKinds.indexOf(x) >= 0 && l.indexOf(x) < 0) l.push(x)
        Plasmoid.configuration.comboIds = l
        entriesTimer.restart()
    }
    function splitCombo(id) {
        Plasmoid.configuration.comboIds = Plasmoid.configuration.comboIds.filter(x => x !== id)
        entriesTimer.restart()
    }
    readonly property var shownIds: barIds.filter(id => { if (comboMembers.indexOf(id) >= 0 && id !== comboHost()) return false; const a = appletById(id); return (id === toggleId && !openBtnOff) || (id !== toggleId && a && !isHidden(a)) || !!sniMap[id] })
    readonly property int shownCount: shownIds.length
    function isWide(id) { return (id === "org.kde.plasma.digitalclock" && (!Plasmoid.configuration.clockAnalog || Plasmoid.configuration.clockLarge || !!clockTimer))
        || (id === "org.kde.plasma.lock_logout" && Plasmoid.configuration.sessionButtons.length > 0) || isStrip(id) }
    // Icons that can be a thin line in the panel, like "Show desktop" in Windows
    function canStrip(id) { return id === "org.kde.plasma.minimizeall" || id === "org.kde.plasma.showdesktop" }
    function isStrip(id) { return canStrip(id) && Plasmoid.configuration.stripList.indexOf(id) >= 0 }
    readonly property var tailIds: shownIds.slice(shownIds.reduce((last, id, i) => isWide(id) ? i : last, -1) + 1)
    function rebuildEntries() {
        // not while dragging: new lists recreate the icons, also the one being dragged
        if (dnd.plan || dnd.barDrop) { entriesTimer.restart(); return }
        Monitor.rebuilt()
        const order = Plasmoid.configuration.order
        const all = []
        for (const a of appletList) if (!isHidden(a)) all.push({ id: a.pluginName, title: a.title, icon: a.icon, applet: a })
        for (const k in sniMap) if (k) all.push({ id: k, title: sniMap[k].title || k, icon: sniMap[k].icon, sni: sniMap[k] })
        // Programs seen once stay in the arrangement, also while they are not running (only in the options)
        for (const raw of Plasmoid.configuration.knownTray) {
            let k; try { k = JSON.parse(raw) } catch (e) { continue }
            if (k.id && !all.some(e => e.id === k.id)) all.push({ id: k.id, title: k.title || k.id, icon: k.icon || "application-x-executable", offline: true })
        }
        const known = order.map(id => all.find(e => e.id === id)).filter(e => e)
        entries = known.concat(all.filter(e => order.indexOf(e.id) < 0))
        barIds = fullBar().filter(x => x === toggleId ? Plasmoid.configuration.toggleAt >= 0 && !openBtnOff : shownLoc(x) === "bar" && !(clockTimer && x === "plasmatile.timer"))
    }
    // All icons of the panel zone (also those that only appear when needed) with the open button at its place.
    // toggleAt counts in this complete list, so the position stays unambiguous.
    function fullBar() {
        const bar = entries.filter(e => locOf(e.id) === "bar").map(e => e.id)
        const at = Plasmoid.configuration.toggleAt   // position of the open button chosen by the user, -1 = end
        if (at >= 0) bar.splice(Math.min(at, bar.length), 0, toggleId)
        else bar.push(toggleId)
        return bar
    }
    // The open button stands in front of the element that follows it in bar (-1 = at the end)
    function setToggleFrom(bar) {
        const t = bar.indexOf(toggleId)
        const rest = bar.filter(x => x !== toggleId)
        Plasmoid.configuration.toggleAt = t >= 0 && t < bar.length - 1 ? rest.indexOf(bar[t + 1]) : -1
    }
    // Location of an icon: "bar" (default, also for new programs), "popup" or "hidden"
    function locOf(id) {
        if (Plasmoid.configuration.iconsHidden.indexOf(id) >= 0) return "hidden"
        if (Plasmoid.configuration.barHidden.indexOf(id) >= 0) return "popup"
        return "bar"
    }
    // ---- "Show in panel only when needed" (like "Auto" in the original tray) -----
    function isAuto(id) { return Plasmoid.configuration.autoItems.indexOf(id) >= 0 }
    function toggleAuto(id) { toggleOff("autoItems", id) }
    // Otter also reports updates that apt holds back. Count what an upgrade would really install (-1 = unknown)
    property int installable: -1
    readonly property string otterState: { const s = sniMap["otter-pkg"]; return s ? s.title + s.iconName : "" }
    function countUpdates() {
        if (otterState && backend) backend.run("command -v apt-get >/dev/null && apt-get -s --with-new-pkgs upgrade 2>/dev/null | grep -c '^Inst '",
            o => root.installable = o === "" ? -1 : parseInt(o))
    }
    onOtterStateChanged: countUpdates()
    // Under the icons: Otter's own number (title of its tray icon, "3 updates available"), a tick when there is nothing
    readonly property string otterCount: { const s = sniMap["otter-pkg"], m = s ? /\d+/.exec(s.title) : null; return !m ? "" : installable === 0 || m[0] === "0" ? "\u2713" : m[0] }
    // Vesktop: unread mentions and messages
    function isVesktop(id) { return String(id).startsWith("vesktop") }
    Loader { id: vesktop; source: "shared/LauncherCount.qml"; onLoaded: item.url = "applications:dev.vencord.Vesktop.desktop" }
    readonly property var vesktopCounter: vesktop.item
    readonly property var steamCounter: steam.item
    // Steam: download progress, otherwise pending updates (sent by the Millennium plugin in steam-plugin/)
    // Is the plugin there? "ok", "off" (installed, not enabled in Steam), "missing", "" = not checked yet
    property string steamPlugin: ""
    function checkSteamPlugin() {
        if (backend && sniMap["steam"]) backend.run("grep -qs '\"plasmatile-downloads\"' \"$HOME\"/.local/share/millennium/plugins/*/plugin.json || { echo missing; exit; }; "
            + "tr -d ' \\n\\t' < \"$HOME\"/.config/millennium/config.json | grep -o '\"enabledPlugins\":\\[[^]]*' | grep -q '\"plasmatile-downloads\"' && echo ok || echo off",
            o => root.steamPlugin = o.trim())
    }
    readonly property bool steamSeen: !!sniMap["steam"]
    onSteamSeenChanged: checkSteamPlugin()
    Loader { id: steam; source: "shared/LauncherCount.qml"; onLoaded: item.url = "applications:steam.desktop" }
    // each of these numbers can be switched off in the settings of its icon
    function zero(id) { return Plasmoid.configuration.zeroOn.indexOf(id) >= 0 ? "0" : "" }   // "0" instead of nothing
    function badgeOn(id) { return Plasmoid.configuration.badgeOff.indexOf(id) < 0 }
    onBackendChanged: { countUpdates(); checkSteamPlugin() }
    Timer { interval: 600000; repeat: true; running: root.otterState !== ""; onTriggered: root.countUpdates() }
    // Is there anything to see right now? Programs report it via status; some (Pikman) stay
    // "active" forever and only show on the icon ("update-none") that nothing is pending.
    function relevant(id) {
        if (id === "otter-pkg" && installable === 0) return false
        const a = appletById(id)
        if (a) return a.status !== PlasmaCore.Types.PassiveStatus
        const s = sniMap[id]
        if (!s || s.status === PlasmaCore.Types.NeedsAttentionStatus || s.status === "NeedsAttention") return true
        return s.status !== PlasmaCore.Types.PassiveStatus && s.status !== "Passive" && !/update-none|no-?updates?/i.test(s.iconName || "")
    }
    // Offer the option only where it does something. Programs cannot be asked: remember those
    // that have been without need at least once
    function canAuto(id) {
        const a = appletById(id)
        return a ? a.canAuto : isAuto(id) || Plasmoid.configuration.autoCapable.indexOf(id) >= 0
    }
    readonly property string idleApps: Object.keys(sniMap).filter(k => k && !relevant(k)).join("\n")
    onIdleAppsChanged: {
        const known = Array.from(Plasmoid.configuration.autoCapable)
        const added = idleApps.split("\n").filter(k => k && known.indexOf(k) < 0)
        if (added.length) Plasmoid.configuration.autoCapable = known.concat(added)
    }
    // Where the icon currently is: without need it moves to the popup
    function shownLoc(id) {
        const l = locOf(id)
        return l === "bar" && isAuto(id) && !relevant(id) ? "popup" : l
    }
    readonly property string relevanceKey: Plasmoid.configuration.autoItems.map(id => id + ":" + relevant(id)).join()
    onRelevanceKeyChanged: entriesTimer.restart()
    function entriesAt(key) {
        const list = entries.filter(e => (unlocked ? locOf(e.id) : shownLoc(e.id)) === key && (unlocked || !e.offline))
        // joint icon in the panel: its parts are not listed in the popup as well
        if (!unlocked && key === "popup" && comboHost() !== "") {
            for (let i = list.length - 1; i >= 0; i--) if (comboMembers.indexOf(list[i].id) >= 0) list.splice(i, 1)
        }
        // when unlocked the open button is also in the panel zone; it can only be moved there
        // (or in the "Hidden" zone when it is hidden)
        // the joint icon is one entry (the first part's), the other parts are left out
        const parts = comboMembers.filter(id => list.some(e => e.id === id))
        if (parts.length >= 2) {
            const hi = list.findIndex(e => e.id === parts[0])
            list[hi] = Object.assign({}, list[hi], { combo: true, parts: parts, title: comboTitle(parts) })
            for (const id of parts.slice(1)) list.splice(list.findIndex(e => e.id === id), 1)
        }
        const hiddenToggle = Plasmoid.configuration.toggleHidden
        if (unlocked && (hiddenToggle ? key === "hidden" : key === "bar")) {
            const at = Plasmoid.configuration.toggleAt
            list.splice(hiddenToggle ? list.length : at >= 0 ? Math.min(at, list.length) : list.length, 0, { id: toggleId, title: i18n("Open popup"), toggle: true })
        }
        // the marker for new icons (a place in the panel, not a real icon)
        if (unlocked && key === "bar") {
            const cfg = Plasmoid.configuration
            // left of the marker: it stands in front of the remembered icon; right: it stands behind the remembered icon
            const nb = cfg.newRight ? cfg.newAfter : cfg.newBefore
            const found = nb ? list.findIndex(e => e.id === nb) : -1
            // "^" = the marker stands at the very beginning
            const at = nb === "^" && cfg.newRight ? 0 : found >= 0 ? found + (cfg.newRight ? 1 : 0) : list.length
            list.splice(at, 0, { id: newId, title: i18n("New icons"), marker: true })
        }
        return list
    }
    readonly property var popupEntries: entriesAt("popup")
    // Move an icon into a zone and insert it at position idx
    // idx counts the entries of the zone as shown (with the open button, the marker and the merged microphone/camera icon):
    // convert it to the position among the real icons of the zone
    function realIndex(id, key, idx) {
        const shown = entriesAt(key).map(e => e.id).filter(x => x !== id)
        const rest = (key === "bar" ? fullBar() : entries.filter(e => locOf(e.id) === key).map(e => e.id)).filter(x => x !== id)
        for (let i = idx; i < shown.length; i++) { const p = rest.indexOf(shown[i]); if (p >= 0) return p }
        return rest.length
    }
    function moveToZone(id, key, idx) {
        if (id === newId) {    // the marker only moves within the panel: new icons appear in front of the icon that follows it
            if (key === "bar") {
                const shown = entriesAt("bar").map(e => e.id).filter(x => x !== id)
                let nb = "", na = ""
                for (let i = idx; i < shown.length; i++) if (shown[i] !== toggleId) { nb = shown[i]; break }
                for (let i = Math.min(idx, shown.length) - 1; i >= 0; i--) if (shown[i] !== toggleId) { na = shown[i]; break }
                Plasmoid.configuration.newBefore = nb
                Plasmoid.configuration.newAfter = na || "^"
            }
            entriesTimer.restart()
            return
        }
        idx = realIndex(id, key, idx)
        if (id === toggleId) {    // the open button: in the panel or hidden (the clock then opens the popup)
            Plasmoid.configuration.toggleHidden = key !== "bar"
            if (key !== "bar") { entriesTimer.restart(); return }
        }
        const ih = Plasmoid.configuration.iconsHidden.filter(x => x !== id)
        const bh = Plasmoid.configuration.barHidden.filter(x => x !== id)
        if (key === "hidden") ih.push(id)
        if (key === "popup") bh.push(id)
        // new order of the panel zone including the open button
        const before = fullBar()
        const bar = before.filter(x => x !== id)
        if (key === "bar") bar.splice(Math.max(0, Math.min(idx, bar.length)), 0, id)
        const zl = key === "bar" ? bar.filter(x => x !== toggleId) : entries.filter(e => e.id !== id && locOf(e.id) === key).map(e => e.id)
        if (key !== "bar") zl.splice(Math.max(0, Math.min(idx, zl.length)), 0, id)
        if (id !== toggleId) {
            const full = entries.map(e => e.id).filter(x => x !== id)
            const i = zl.indexOf(id)
            let at = full.length
            if (i + 1 < zl.length) at = full.indexOf(zl[i + 1])
            else if (i > 0) at = full.indexOf(zl[i - 1]) + 1
            full.splice(at, 0, id)
            Plasmoid.configuration.order = full
        }
        Plasmoid.configuration.iconsHidden = ih
        Plasmoid.configuration.barHidden = bh
        // the others already count with the new location of the moved icon
        setToggleFrom(bar)
        entriesTimer.restart()
    }
    function isOff(cfgList, id) { return cfgList.indexOf(id) >= 0 }
    // An element counts as switched off, whether shown as tile or as section
    function itemOff(id) { return Plasmoid.configuration.hiddenSections.indexOf(id) >= 0 || Plasmoid.configuration.hiddenTiles.indexOf(id) >= 0 }
    function toggleOff(key, id) {
        const l = Plasmoid.configuration[key].slice()
        const i = l.indexOf(id)
        if (i >= 0) l.splice(i, 1); else l.push(id)
        Plasmoid.configuration[key] = l
    }
    readonly property var itemNames: {
        const n = { tiles: i18n("Tiles"), brightness: i18n("Brightness & color"), audio: i18n("Volume"), icons: i18n("Icons"),
            wifi: "WLAN", bluetooth: "Bluetooth", dnd: i18n("Do not disturb"), profile: i18n("Power profile"), awake: i18n("Keep awake") }
        for (const m of genericMods) n["m:" + m.pluginName] = m.title
        return n
    }
    // Spread buttons evenly over rows, every row uses the full width (e.g. 7 with 5 per row: 4 + 3)
    function spread(n, max) {
        const rows = Math.max(1, Math.ceil(n / Math.max(1, max)))
        const base = Math.max(1, Math.floor(n / rows)), longer = n % rows
        return { perRow: longer ? base + 1 : base, inRow: i => i < longer * (base + 1) ? base + 1 : base }
    }
    // Width of a button in a row with "count" items
    function cellWidth(width, count, gap) { return Math.max(0, Math.floor((width - (count - 1) * gap) / count)) }
    // ---- Sections side by side ---------------------------------------------
    // Up to two per row; ids in sectionBeside sit to the right of their predecessor
    readonly property var sectionRows: rowsOf(sectionIds.filter(id => !itemOff(id)))
    // Optionally mirrored on top panels: what is next to a bottom panel is then next to a top panel too
    readonly property bool mirrored: Plasmoid.configuration.mirrorTop && popup.location === PlasmaCore.Types.TopEdge
    // lowest visible row (the icon row only counts if it shows something)
    readonly property var bottomRow: {
        const seen = sectionRows.filter(r => unlocked || popupEntries.length > 0 || r.some(x => x !== "icons"))
        return seen[mirrored ? 0 : seen.length - 1] || []
    }
    readonly property int popupColumns: sectionRows.some(r => r.length > 1) ? 2 : 1
    function rowsOf(ids) {
        const rows = []
        for (const id of ids) {
            const last = rows[rows.length - 1]
            if (last && last.length < 2 && isOff(Plasmoid.configuration.sectionBeside, id)) last.push(id)
            else rows.push([id])
        }
        return rows
    }
    function saveRows(rows) {
        const flat = [].concat(...rows)
        Plasmoid.configuration.sectionBeside = rows.filter(r => r.length > 1).map(r => r[1])
        Plasmoid.configuration.sectionList = flat.concat(sectionIds.filter(x => flat.indexOf(x) < 0))
    }

    // ---- One element, one place ---------------------------------------
    // Every module exists only once: as icon, as tile or as section.
    readonly property var barPartner: ({ wifi: "m:org.kde.plasma.networkmanagement",
        bluetooth: "m:org.kde.plasma.bluetooth", dnd: "m:org.kde.plasma.notifications" })
    function moduleOf(id) { return appletList.find(a => formIds(a).indexOf(id) >= 0) || null }
    // Tile or section form of an element ("" = does not exist)
    function barIdFor(id) { return barPartner[id] || (convertible.indexOf(id) >= 0 && (!id.startsWith("m:") || genericSectionIds.indexOf(id) >= 0) ? id : "") }
    function tileIdFor(id) {
        for (const t in barPartner) if (barPartner[t] === id) return t
        return convertible.indexOf(id) >= 0 && tileDefs[id] ? id : ""
    }
    // Hide completely: the icon goes to the "hidden" zone
    function hideItem(id) {
        if (id === "tiles" || id === "icons") return
        const a = moduleOf(id)
        const ids = a ? formIds(a) : [id]
        for (const f of ids) if (!itemOff(f)) toggleOff(tileIds.indexOf(f) >= 0 ? "hiddenTiles" : "hiddenSections", f)
        if (a && !formShown(a) && !isOff(Plasmoid.configuration.iconsHidden, a.pluginName))
            Plasmoid.configuration.iconsHidden = Plasmoid.configuration.iconsHidden.concat([a.pluginName])
    }
    // Tile or section becomes an icon: all other forms of the module disappear
    function showIcon(pluginName) {
        const a = appletById(pluginName)
        if (!a) return
        for (const f of formIds(a)) if (!itemOff(f)) toggleOff(tileIds.indexOf(f) >= 0 ? "hiddenTiles" : "hiddenSections", f)
        Plasmoid.configuration.iconsHidden = Plasmoid.configuration.iconsHidden.filter(x => x !== pluginName)
    }
    // Size of the panel icons; when set by hand at most as high as the panel
    // with a forced second row both share the height, if need be below the smallest standard size
    readonly property real maxIconCell: Plasmoid.configuration.iconRows === 2 ? Math.max(8, Math.floor((thickness - Kirigami.Units.smallSpacing) / 2))
                                                                     : Math.max(Kirigami.Units.iconSizes.small, thickness - 2)
    readonly property real iconCell: {
        const small_ = Kirigami.Units.iconSizes.smallMedium, own = Plasmoid.configuration.iconSize
        if (Plasmoid.configuration.scaleIcons) return Plasmoid.configuration.iconRows === 2 ? maxIconCell : Math.max(small_, thickness - 2)
        return Math.min(own > 0 ? own : small_, maxIconCell)
    }
    function resizeIcons(step) {
        const size = Math.round(Math.max(Kirigami.Units.iconSizes.small, Math.min(maxIconCell, iconCell + step)))
        Plasmoid.configuration.scaleIcons = false
        Plasmoid.configuration.iconSize = size
    }
    function sectionIcon(id) {
        const own = { audio: "audio-volume-high", brightness: "brightness-high", profile: "speedometer", awake: "system-suspend-inhibited" }
        const m = id.startsWith("m:") ? moduleById(id) : null
        return own[id] || (m && m.icon) || "view-list-icons"
    }
    // Show the element in exactly this form, all other forms of the module disappear
    function showForm(id) {
        const a = moduleOf(id)
        if (a)
            for (const f of formIds(a)) if (f !== id && !itemOff(f)) toggleOff(tileIds.indexOf(f) >= 0 ? "hiddenTiles" : "hiddenSections", f)
        Plasmoid.configuration.hiddenSections = Plasmoid.configuration.hiddenSections.filter(x => x !== id)
        Plasmoid.configuration.hiddenTiles = Plasmoid.configuration.hiddenTiles.filter(x => x !== id)
        if (a) Plasmoid.configuration.iconsHidden = Plasmoid.configuration.iconsHidden.filter(x => x !== a.pluginName)
    }
    readonly property DragLogic dnd: DragLogic {
        id: dndLogic
        root: root.self
        area: popup.overviewCol
        sections: popup.sectionRep
    }
    // List with the moved element
    function moved(list, id, newIndex) {
        const l = list.filter(x => x !== id)
        l.splice(Math.max(0, Math.min(l.length, newIndex)), 0, id)
        return l
    }
    function moveEntry(id, newIndex) { Plasmoid.configuration.order = moved(entries.map(e => e.id), id, newIndex) }
    // Moving within the panel: to the place of the icon that currently sits there
    function moveBarItem(id, newIndex) {
        const all = barIds.indexOf(toggleId) < 0 ? barIds.concat([toggleId]) : barIds
        const bar = all.filter(x => x !== id)
        bar.splice(Math.max(0, Math.min(newIndex, bar.length)), 0, id)
        // the open button counts in front of the next visible icon (the hidden ones keep their place)
        const t = bar.indexOf(toggleId)
        const nxt = t >= 0 && t < bar.length - 1 ? bar[t + 1] : ""
        let newBar = fullBar().filter(x => x !== toggleId)
        if (id !== toggleId) {
            const others = bar.filter(x => x !== id && x !== toggleId)
            const full = entries.map(e => e.id).filter(x => x !== id)
            const i = bar.filter(x => x !== toggleId).indexOf(id)
            let pos = full.length
            if (i < others.length) pos = full.indexOf(others[i])
            else if (others.length > 0) pos = full.indexOf(others[others.length - 1]) + 1
            full.splice(pos, 0, id)
            Plasmoid.configuration.order = full
            newBar = full.filter(x => locOf(x) === "bar")
        }
        Plasmoid.configuration.toggleAt = nxt ? newBar.indexOf(nxt) : -1
        entriesTimer.restart()
    }
    // Recalculate when applets, app icons or the selection change (debounced)
    Timer { id: entriesTimer; interval: 60; onTriggered: root.rebuildEntries() }
    onAppletListChanged: entriesTimer.restart()
    // An animated icon (screen recording) changes the data many times a second: the icon itself follows at once, but the
    // list is only rebuilt when something structural changes (programs, names; in the editor also the icon names)
    readonly property string sniStruct: Object.keys(sniMap).map(k => k + "|" + sniMap[k].title + (unlocked ? "|" + sniMap[k].iconName : "")).join("\n")
    onSniStructChanged: { entriesTimer.restart(); rememberTray() }
    readonly property bool headsetPresent: Object.keys(sniMap).some(k => isHeadset(k))
    onHeadsetPresentChanged: readHeadset()
    // Remove a remembered program that is not running (it comes back by itself if it appears again)
    function forgetTray(id) {
        const without = l => l.filter(x => x !== id)
        Plasmoid.configuration.knownTray = Plasmoid.configuration.knownTray.filter(r => { try { return JSON.parse(r).id !== id } catch (e) { return true } })
        Plasmoid.configuration.order = without(Plasmoid.configuration.order)
        Plasmoid.configuration.iconsHidden = without(Plasmoid.configuration.iconsHidden)
        Plasmoid.configuration.barHidden = without(Plasmoid.configuration.barHidden)
        Plasmoid.configuration.autoItems = without(Plasmoid.configuration.autoItems)
        if (selectedIcon === id) side = ""
        entriesTimer.restart()
    }
    // A program that was never there before appears in the panel where the "New icons" marker sits
    readonly property string newId: "plasmatile.new"
    function placeNew(id) {
        const cfg = Plasmoid.configuration
        const rest = cfg.order.filter(x => x !== id)
        let at = -1
        if (cfg.newRight) { const a = cfg.newAfter === "^" ? -2 : cfg.newAfter ? rest.indexOf(cfg.newAfter) : -1; at = a === -2 ? 0 : a >= 0 ? a + 1 : -1 }
        else at = cfg.newBefore ? rest.indexOf(cfg.newBefore) : -1
        rest.splice(at >= 0 ? at : rest.length, 0, id)
        cfg.order = rest
    }
    // Remember every tray program once seen (id, name, icon) so it can be arranged without running
    function rememberTray() {
        const known = Plasmoid.configuration.knownTray.slice()
        let changed = false
        for (const k in sniMap) {
            const m = sniMap[k]
            if (!k || !m.title) continue
            const icon = m.iconName || (typeof m.icon === "string" ? m.icon : "")
            const raw = JSON.stringify({ id: k, title: m.title, icon: icon })
            const i = known.findIndex(r => { try { return JSON.parse(r).id === k } catch (e) { return false } })
            if (i < 0) { known.push(raw); changed = true; placeNew(k) }
            // already known: no write on every title or icon change (a recording changes them all the time)
        }
        if (changed) Plasmoid.configuration.knownTray = known
    }
    Connections {
        target: Plasmoid.configuration
        function onOrderChanged() { entriesTimer.restart() }
        function onHiddenSectionsChanged() { entriesTimer.restart() }
        function onHiddenTilesChanged() { entriesTimer.restart() }
        function onBarHiddenChanged() { entriesTimer.restart() }
        function onIconsHiddenChanged() { entriesTimer.restart() }
        function onToggleAtChanged() { entriesTimer.restart() }
        function onKnownTrayChanged() { entriesTimer.restart() }
    }

    Loader {
        id: backendLoader
        source: Qt.resolvedUrl("Backend.qml")
    }
    readonly property var backend: backendLoader.item
    readonly property ClaudeUsage claudeUsage: ClaudeUsage {
        backend: root.backend
        sni: { if (!Plasmoid.configuration.showClaudeUsage) return null; const k = Object.keys(root.sniMap).find(k => root.isClaude(k)); return k ? root.sniMap[k] : null }
    }
    // Logitech headset program (g733-tray): its menu starts with "G733: 58 % (...)": that number goes on the icon.
    // Without a number there ("powered off", ...) the headset has no battery value right now
    function isHeadset(id) { return String(id).startsWith("g733-tray") }
    property int headsetCharge: -1
    property bool headsetSilent: false
    function readHeadset() {
        const k = Object.keys(sniMap).find(k => isHeadset(k))
        if (!k || !backend) { headsetCharge = -1; headsetSilent = false; return }
        backend.fetchMenu(sniMap[k].source, items => {
            const line = (items || []).find(i => /^G\d+:/.test(i.label || ""))
            const m = line ? /(\d{1,3})\s*%/.exec(line.label) : null
            headsetCharge = m ? Math.min(100, parseInt(m[1])) : -1
            headsetSilent = !!line && !m
        })
    }
    // the program changes its icon when the headset goes on or off: read right away
    readonly property string headsetState: { const k = Object.keys(sniMap).find(k => isHeadset(k)); return k ? sniMap[k].title + sniMap[k].iconName + sniMap[k].icon : "" }
    onHeadsetStateChanged: headsetRead.restart()
    Timer { id: headsetRead; interval: 500; onTriggered: root.readHeadset() }
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.readHeadset() }
    function isClaude(id) { return String(id).startsWith("Claude_status_icon") }
    SystemTray.StatusNotifierModel { id: trayModel }

    // ---- Tray modules ------------------------------------------------------
    // An applet is visible as long as it is not hidden (Passive: in the panel only)
    // Every element exists only once: if visible as section or tile there is no icon for it (and vice versa)
    function formIds(a) {
        switch (a.pluginName) {
        case "org.kde.plasma.volume": return ["audio"]
        case "org.kde.plasma.brightness": return ["brightness"]
        case "plasmatile.profile": return ["profile"]
        case "plasmatile.awake": return ["awake"]
        case "org.kde.plasma.networkmanagement": return ["wifi", "m:" + a.pluginName]
        case "org.kde.plasma.bluetooth": return ["bluetooth", "m:" + a.pluginName]
        case "org.kde.plasma.notifications": return ["dnd", "m:" + a.pluginName]
        default: return ["m:" + a.pluginName]
        }
    }
    function formShown(a) { return formIds(a).some(id => !itemOff(id)) }
    // Chosen power buttons are in the panel even if the menu is also a tile or section
    function hasPanelButtons(a) { return a.pluginName === "org.kde.plasma.lock_logout" && Plasmoid.configuration.sessionButtons.length > 0 }
    function isHidden(a) { return a.status === PlasmaCore.Types.HiddenStatus || (formShown(a) && !hasPanelButtons(a)) }
    readonly property string panelButtonsKey: Plasmoid.configuration.sessionButtons.join()
    onPanelButtonsKeyChanged: entriesTimer.restart()
    function isPassive(a) { return a.status === PlasmaCore.Types.PassiveStatus }
    function appletKey(a) { return a.pluginName }
    function open(a) {
        if (a.pluginName === "plasmatile.profile" || a.pluginName === "plasmatile.awake") {
            activeApplet = null; detail = a.pluginName === "plasmatile.profile" ? "profile" : "inhibit"; popupOpen = true
            return
        }
        if (a.popup === "" && !a.opensView) {
            // without own popup: volume/brightness live in the overview, otherwise the original click action
            if (a.pluginName === "org.kde.plasma.volume" || a.pluginName === "org.kde.plasma.brightness") { activeApplet = null; popupOpen = true }
            else a.activate()
            return
        }
        detail = ""; activeApplet = a; popupOpen = true
    }

    // ---- Tray icons of the apps as lookup table {itemId: {icon, source}} ----
    property var sniMap: ({})
    Repeater {
        model: trayModel
        delegate: Item {
            required property var model
            // Id, icon and name sometimes arrive only after creation: store again on every change
            readonly property var data_: [model.itemId, model.decoration, model.Title, model.DataEngineSource, model.status, model.IconName]
            property string key: ""
            function drop(m) { if (key) delete m[key] }
            function reg() {
                const m = Object.assign({}, root.sniMap)
                drop(m)
                key = data_[0] || ""
                if (key) m[key] = { id: key, icon: data_[1], title: data_[2], source: data_[3], status: data_[4] || "", iconName: data_[5] || "" }
                root.sniMap = m
            }
            onData_Changed: reg()
            Component.onCompleted: reg()
            Component.onDestruction: { const m = Object.assign({}, root.sniMap); drop(m); root.sniMap = m }
        }
    }
    readonly property TrayMenu trayMenus: TrayMenu { root: root.self }
    function showSniMenu(source, visualItem) { trayMenus.show(source, visualItem) }
    // Left click on a tray icon. Some programs (Steam) offer no Activate at all: then start the
    // program through its desktop entry, and show the menu if there is none
    function sniActivate(entry, visualItem) {
        const p = visualItem.mapToGlobal(0, 0)
        backend.sniActivate(entry.source, entry.id, p.x, p.y, () => showSniMenu(entry.source, visualItem),
            Plasmoid.configuration.trayLaunch && Plasmoid.configuration.trayLaunchOff.indexOf(entry.id) < 0)
    }
    function appletById(id) {
        for (const a of appletList) if (a.pluginName === id) return a
        return null
    }
    // ---- Panel: pinned icons in the configured order ----------------------
    BarView { id: bar; anchors.fill: parent; root: root.self }

    PopupView { id: popup; root: root.self }

    // Right-click menu (arrow/panel): unlock the arrangement, place the notification popups
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: root.unlocked ? i18n("Lock arrangement") : i18n("Unlock arrangement")
            icon.name: root.unlocked ? "object-locked" : "object-unlocked"
            onTriggered: { root.unlocked = !root.unlocked; if (root.unlocked) { root.activeApplet = null; root.popupOpen = true } }
        },
        PlasmaCore.Action {
            text: i18n("Position of the notifications …")
            icon.name: "preferences-desktop-notification"
            onTriggered: { root.popupOpen = false; NotifGlobals.Globals.startPlacing(Plasmoid.containment.screenGeometry) }
        }
    ]

    // ---- Sections -----------------------------------------------------------
    // Convertible: shown as a tile or as its own section
    // All other modules are convertible too: tile (quick action/open popup) or own section (embedded popup content)
    readonly property var genericMods: appletList.filter(m => ["org.kde.plasma.volume", "org.kde.plasma.brightness", "plasmatile.profile", "plasmatile.awake"].indexOf(m.pluginName) < 0)
    readonly property var genericSectionIds: genericMods.filter(m => m.popup !== "").map(m => "m:" + m.pluginName)
    readonly property var genericTileOnlyIds: genericMods.filter(m => m.popup === "").map(m => "m:" + m.pluginName)
    readonly property var convertible: ["brightness", "audio", "profile", "awake"].concat(genericMods.map(m => "m:" + m.pluginName))
    function moduleById(id) { return appletList.find(m => "m:" + m.pluginName === id) }
    readonly property var sectionIds: {
        const fixed = ["tiles", "icons"]
        const known = fixed.concat(["brightness", "audio", "profile", "awake"], genericSectionIds)
        const t = tileIds
        const o = (Plasmoid.configuration.sectionList || []).filter(x => known.indexOf(x) >= 0 && t.indexOf(x) < 0)
        return o.concat(known.filter(x => o.indexOf(x) < 0 && t.indexOf(x) < 0))
    }
    // Tile of a module: click = quick action of the module or open its popup
    function genericTileDefs() {
        const d = {}
        // Wi-Fi, Bluetooth and do not disturb already are the tiles of networks, Bluetooth and notifications
        const own = ["org.kde.plasma.networkmanagement", "org.kde.plasma.bluetooth", "org.kde.plasma.notifications"]
        for (const m of genericMods) if (own.indexOf(m.pluginName) < 0) d["m:" + m.pluginName] = { name: m.title, icon: m.icon, applet: m.pluginName,
            isOn: () => m.tileOn, label: () => m.tileLabel || m.title, iconName: () => m.icon || "application-x-executable", set: v => m.tileAction ? m.tileAction() : root.open(m), alt: m.tileAlt }
        return d
    }
    readonly property var tileDefs: Object.assign({}, baseTileDefs, genericTileDefs())

    // Own tiles: modules like the others (tile or icon) with name, icon and a command; stored as one JSON text per tile
    readonly property var customTiles: (Plasmoid.configuration.customTiles || []).map(t => {
        try { return JSON.parse(t) } catch (e) { return null }
    }).filter(t => t && t.id)
    function saveCustomTiles(list) { Plasmoid.configuration.customTiles = list.map(t => JSON.stringify(t)) }
    readonly property var baseTileDefs: ({
        wifi: { name: "WLAN", icon: "network-wireless", prop: "wifi", set: v => backend.setWifi(v), applet: "org.kde.plasma.networkmanagement" },
        bluetooth: { name: "Bluetooth", icon: "preferences-system-bluetooth", prop: "bluetooth", set: v => backend.setBluetooth(v), applet: "org.kde.plasma.bluetooth" },
        dnd: { name: i18n("Do not disturb"), icon: "notifications-disabled", prop: "dnd", set: v => backend.setDnd(v), applet: "org.kde.plasma.notifications" },
        profile: { name: i18n("Power profile"), icon: "speedometer", prop: "profileOn", set: v => backend.cycleProfile(), detail: "profile",
                   label: () => backend.profile === "performance" ? i18n("Performance") : backend.profile === "power-saver" ? i18n("Power save") : i18n("Balanced"),
                   iconName: () => backend.profile === "performance" ? "battery-profile-performance" : backend.profile === "power-saver" ? "battery-profile-powersave" : "speedometer" },
        awake: { name: i18n("Keep awake"), icon: "system-suspend-inhibited", prop: "awake", set: v => backend.setAwake(v), detail: "inhibit" },
        brightness: { name: i18n("Brightness"), icon: "brightness-high", isOn: () => false, set: v => backend.setBrightness(backend.brightness >= 0.99 ? 0.25 : Math.min(1, Math.floor(backend.brightness * 4 + 1.01) / 4)),
                      label: () => i18n("Brightness %1 %", Math.round(backend.brightness * 100)) },
        audio: { name: i18n("Volume"), icon: "audio-volume-high", isOn: () => !backend.muted, set: v => backend.toggleMute(),
                 label: () => backend.muted ? i18n("Muted") : i18n("Volume %1 %", Math.round(backend.volume * 100)),
                 iconName: () => backend.muted ? "audio-volume-muted" : "audio-volume-high" }
    })
    readonly property var tileIds: {
        const base = Object.keys(tileDefs)
        const o = (Plasmoid.configuration.tileList || []).filter(x => base.indexOf(x) >= 0)
        return o.concat(["wifi", "bluetooth", "dnd"].concat(genericTileOnlyIds).filter(x => o.indexOf(x) < 0))
    }

    // Tiles: equally sized buttons drawn by the Plasma style

    // Icons: locked = only those in the popup; unlocked = three zones (panel / popup / hidden), drag icons between them

    function openByPlugin(id) {
        for (const a of appletList) if (a.pluginName === id) { open(a); return }
    }
}
