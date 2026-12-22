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
    implicitWidth: vertical ? 0 : row.implicitWidth + 2 + (arrow.joins || arrow.placed || openBtnOff ? 0 : (row.implicitWidth > 0 ? row.columnSpacing : 0) + row.cell)
    implicitHeight: !vertical ? 0 : row.implicitHeight + 2 + (arrow.joins || arrow.placed || openBtnOff ? 0 : (row.implicitHeight > 0 ? row.rowSpacing : 0) + row.cell)
    anchors.fill: parent

    // Share settings with the other Plasmatile panels (switch next to the move handle)
    readonly property var settings_: Plasmoid.configuration
    Connections {
        target: root.settings_
        function onValueChanged(key, value) { if (SharedSettings.keys.indexOf(key) >= 0) SharedSettings.changed(root.settings_) }
    }
    Component.onDestruction: { NotifGlobals.Globals.removeHost(root); SharedSettings.leave(settings_) }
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
        NotifGlobals.Globals.addHost(Plasmoid, root); SharedSettings.join(Plasmoid.configuration); introduce()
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
    readonly property real maxPopupHeight: (Screen.desktopAvailableHeight || Screen.height) * 0.9 - Kirigami.Units.gridUnit * 3
    // Unlocked: everything in the popup can be reordered by drag and drop (sections, tiles, icons, panel)
    property bool unlocked: false
    property bool iconOptions: false    // unlocked: "appearance" box open
    property bool choosingIcon: false   // Selection dialog open: do not close the popup
    function customIcon(id) { return Plasmoid.configuration.customIcons.some(x => x.startsWith(id + "=")) }
    function setCustomIcon(id, value) {
        const l = Plasmoid.configuration.customIcons.filter(x => !x.startsWith(id + "="))
        if (value) l.push(id + "=" + value)
        Plasmoid.configuration.customIcons = l
    }
    property string selectedIcon: ""    // unlocked: tapped icon whose options are shown below
    onUnlockedChanged: { iconOptions = false; selectedIcon = "" }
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
            || (!c.clockAnalog && c.clockShowDate && thickness >= 30 && (c.dateClick === "popup" || c.dateHold === "popup"))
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
    function isWide(id) { return (id === "org.kde.plasma.digitalclock" && (!Plasmoid.configuration.clockAnalog || !!clockTimer))
        || (id === "org.kde.plasma.lock_logout" && Plasmoid.configuration.sessionButtons.length > 0) }
    readonly property var tailIds: shownIds.slice(shownIds.reduce((last, id, i) => isWide(id) ? i : last, -1) + 1)
    function rebuildEntries() {
        // not while dragging: new lists recreate the icons, also the one being dragged
        if (dnd.plan || dnd.barDrop) { entriesTimer.restart(); return }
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
        area: overviewCol
        sections: sectionRep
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
        if (selectedIcon === id) selectedIcon = ""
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
    // Test hook for tools/nested-test.sh: opens the panel if /tmp/plasmatile-open exists
    Timer { interval: 9000; running: true; repeat: false; onTriggered: backend.run("cat /tmp/plasmatile-open 2>/dev/null", o => { if (o === "overview") { root.popupOpen = true } else if (o === "menu") { for (const k in root.sniMap) { root.showSniMenu(root.sniMap[k].source, root); break } } else if (o.startsWith("mv:")) { const q = o.split(":"); root.popupOpen = true; if (q[1] === "bar") root.moveBarItem(q[2], parseInt(q[3])); else if (q[1] === "sec") Plasmoid.configuration.sectionList = root.moved(root.sectionIds, q[2], parseInt(q[3])); else if (q[1] === "tile") Plasmoid.configuration.tileList = root.moved(root.tileIds, q[2], parseInt(q[3])) } else if (o === "power") { root.popupOpen = true; root.activeApplet = null; root.detail = "profile" } else if (o === "inhibit") { root.popupOpen = true; root.activeApplet = null; root.detail = "inhibit" } else if (o === "edit") { root.popupOpen = true; root.unlocked = true } else if (o) { root.openByPlugin(o) } }) }
    // ---- Context menu of a tray icon (dbusmenu) as a native menu: gets the Qt style like the original ----
    property var menuRef: null
    // Plasma's own QMenu wrapper. A fresh menu for every opening; every entry is owned by its menu,
    // otherwise the garbage collector may remove entries while the menu is shown
    property var trayMenu: null
    Component { id: menuComp; PlasmaExtras.Menu {} }
    Component { id: menuItemComp; PlasmaExtras.MenuItem {} }
    function fillMenu(menu, items) {
        for (const it of items) {
            if (it.separator) { menu.addMenuItem(menuItemComp.createObject(menu, { separator: true })); continue }
            const mi = menuItemComp.createObject(menu, { text: it.label, enabled: it.enabled,
                checkable: it.checkType !== "", checked: it.checked, icon: it.icon || "" })
            if (it.children.length > 0) {
                fillMenu(menuComp.createObject(mi, { visualParent: mi.action }), it.children)
            } else {
                const id = it.id
                mi.clicked.connect(() => backend.menuEvent(root.menuRef, id))
            }
            menu.addMenuItem(mi)
        }
    }
    function showSniMenu(source, visualItem) {
        backend.fetchMenu(source, (items, ref) => {
            if (!items || items.length === 0) {   // app without dbusmenu: request its own ContextMenu
                const p = visualItem.mapToGlobal(0, 0); backend.sniAct(source, "ContextMenu", p.x, p.y); return
            }
            root.menuRef = ref
            if (trayMenu) trayMenu.destroy()
            trayMenu = menuComp.createObject(root, { visualParent: visualItem,
                placement: Plasmoid.location === PlasmaCore.Types.TopEdge ? PlasmaExtras.Menu.BottomPosedLeftAlignedPopup
                         : PlasmaExtras.Menu.TopPosedLeftAlignedPopup })
            fillMenu(trayMenu, items)
            trayMenu.openRelative()
        })
    }
    // Left click on a tray icon. Some programs (Steam) offer no Activate at all: then start the
    // program through its desktop entry, and show the menu if there is none
    function sniActivate(entry, visualItem) {
        const p = visualItem.mapToGlobal(0, 0)
        backend.sniActivate(entry.source, entry.id, p.x, p.y, () => showSniMenu(entry.source, visualItem))
    }
    function appletById(id) {
        for (const a of appletList) if (a.pluginName === id) return a
        return null
    }
    // ---- Panel: pinned icons in the configured order ----------------------
    MouseArea {
        anchors.fill: parent
        onClicked: root.togglePopup()

        // Like the original system tray: several rows depending on panel height and icon size.
        // Icons fill one column from top to bottom first, then the next one.
        GridLayout {
            id: row
            // fitted to the panel height, chosen by hand (iconSize) or small (0)
            readonly property real cell: root.iconCell
            // rows (horizontal) or columns (vertical)
            readonly property int rowCount: Plasmoid.configuration.iconRows > 0 ? Plasmoid.configuration.iconRows : Math.max(1, Math.floor((root.thickness + columnSpacing) / (cell + rowSpacing)))
            x: root.vertical ? (root.width - width) / 2 : 1
            y: root.vertical ? 1 : (root.height - height) / 2
            rows: root.vertical ? -1 : rowCount
            columns: root.vertical ? rowCount : -1
            flow: root.vertical ? GridLayout.LeftToRight : GridLayout.TopToBottom
            columnSpacing: Kirigami.Units.smallSpacing
            rowSpacing: Kirigami.Units.smallSpacing
            Repeater {
                id: barRep
                model: root.barIds
                delegate: Item {
                    id: slot
                    required property string modelData
                    required property int index
                    readonly property var applet: root.appletById(modelData)
                    readonly property var sni: root.sniMap[modelData]
                    readonly property bool isToggle: modelData === root.toggleId
                    readonly property bool isClock: !!applet && applet.pluginName === "org.kde.plasma.digitalclock"
                    readonly property bool isCombo: root.comboMembers.indexOf(modelData) >= 0
                    readonly property bool comboHost: isCombo && root.comboHost() === modelData
                    readonly property var parts: comboHost ? root.comboParts : []
                    readonly property bool shown: ((isToggle && !root.openBtnOff) || (applet && !root.isHidden(applet)) || !!sni) && (!isCombo || comboHost)
                    // mic and camera keep half a cell each; screen sharing gets its own half-cell column beside them
                    // in a horizontal panel the combined icon takes all rows: microphone above, camera below, each as large as it fits
                    readonly property bool tall: comboHost && !root.vertical
                    readonly property real comboSize: slot.below ? iconArea.height / 2 : tall ? Math.min(row.cell, root.thickness / 2) : row.cell / 2
                    visible: shown
                    // In the last, incomplete column one cell lower: the arrow sits at the top right
                    readonly property bool belowArrow: !root.vertical && !arrow.placed && arrow.joins && root.tailIds.indexOf(modelData) >= 0 && root.tailIds.indexOf(modelData) >= root.tailIds.length - root.tailIds.length % row.rowCount
                    readonly property real lift: belowArrow ? row.cell + row.rowSpacing : 0
                    readonly property var faceItem: faceLoader.item
                    readonly property bool wide: !!faceItem && faceItem.wide    // takes all rows
                    // numbers below the icons: all icons (except the clock and other faces) are smaller and leave room for them
                    readonly property bool below: Plasmoid.configuration.percentBelow && !faceItem && !comboHost   // the combined icon has no number: it uses the full height
                    // numbers outside the icon: below, above, or in turns (percentSide)
                    readonly property bool above: {
                        const side = Plasmoid.configuration.percentSide
                        if (!below || side !== "alternate") return below && side === "above"
                        let n = 0
                        for (let i = 0; i < Math.min(index, barRep.count); i++) { const o = barRep.itemAt(i); if (o && o.shown && o.below) n++ }
                        return n % 2 === 1
                    }
                    Item { id: iconArea; anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: slot.below ? Math.round(row.cell * (slot.above ? 0.36 : 0.02)) : 0 }
                        height: slot.below ? Math.round(row.cell * 0.64) : parent.height }
                    Layout.rowSpan: !root.vertical && (wide || tall) ? row.rowCount : 1
                    Layout.columnSpan: root.vertical && wide ? row.rowCount : 1
                    Layout.preferredHeight: tall ? root.thickness : !faceItem ? row.cell : root.vertical ? faceItem.implicitHeight : wide ? root.thickness : row.cell
                    Layout.preferredWidth: !shown ? 0 : comboHost ? Math.round(comboSize * (parts.length >= 3 ? 2 : 1)) : !faceItem ? row.cell : root.vertical ? (wide ? root.thickness : row.cell) : faceItem.implicitWidth
                    // Claude: 5-hour and weekly usage on the faded icon, one below the other
                    readonly property int usage: root.isClaude(modelData) ? root.claudeUsage.percent : -1
                    readonly property int week: usage < 0 ? -1 : root.claudeUsage.week
                    // KDE Connect: battery of the phone, shown the same way
                    readonly property int charge: applet && applet.battery !== undefined ? applet.battery : root.isHeadset(modelData) && root.badgeOn(modelData) ? root.headsetCharge : -1
                    // headset without a battery value: "OFF", but only below the icon, never on top of it
                    readonly property string badge: applet && applet.badge ? applet.badge
                        : !below || !root.badgeOn(modelData) ? ""
                        : modelData === "otter-pkg" ? root.otterCount
                        : modelData === "steam" ? (steam.item ? steam.item.progress || steam.item.count || (root.steamPlugin === "ok" ? root.zero(modelData) : "") : "")
                        : root.isVesktop(modelData) ? (vesktop.item ? vesktop.item.count || root.zero(modelData) : "")
                        : root.headsetSilent && root.isHeadset(modelData) ? i18nc("headset without battery value", "OFF") : ""
                    PlasmaComponents.Label {
                        id: usageLabel
                        visible: slot.usage >= 0 || slot.charge >= 0 || slot.badge !== ""
                        width: row.cell; height: slot.below ? Math.round(row.cell * 0.34) : row.cell
                        y: slot.below && !slot.above ? row.cell - height : 0
                        z: 2
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        textFormat: Text.StyledText
                        // every number gets its own colour: yellow from 70 %, red from 90 %
                        function tint(v) { return v >= 90 ? Kirigami.Theme.negativeTextColor : v >= 70 ? "#f5c400" : Kirigami.Theme.textColor }
                        function part(v) { return "<font color=\"" + tint(v) + "\">" + v + "%</font>" }
                        function num(v) { return "<font color=\"" + tint(v) + "\">" + v + "</font>" }
                        // below the icon on one line: "31/81%"
                        text: slot.badge !== "" ? slot.badge : slot.charge >= 0 ? slot.charge + "%"
                              : slot.below ? num(slot.usage) + (slot.week < 0 ? "" : "/" + num(slot.week)) + "%"
                              : part(slot.usage) + (slot.week < 0 ? "" : "<br>" + part(slot.week))
                        lineHeight: 0.85
                        color: slot.charge >= 0 ? (slot.applet && slot.applet.charging ? Kirigami.Theme.positiveTextColor : slot.charge <= 15 ? Kirigami.Theme.negativeTextColor
                                                  : slot.charge <= 30 ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.textColor)
                             : Kirigami.Theme.textColor
                        font.pixelSize: slot.below ? Math.round(Math.max(8, row.cell * 0.28)) : Math.round(Math.max(8, row.cell * 0.33))
                        font.weight: Font.Black
                        font.features: ({ "tnum": 1 })
                        style: slot.below ? Text.Normal : Text.Outline; styleColor: Kirigami.Theme.backgroundColor
                    }

                    Rectangle { // active (e.g. Peek at Desktop)
                        anchors.fill: parent
                        visible: !!slot.applet && slot.applet.highlight === true
                        radius: 3
                        color: Qt.alpha(Kirigami.Theme.highlightColor, 0.35)
                    }
                    DropArea { // drag something over the icon to bring it to the desktop
                        anchors.fill: parent
                        enabled: !!slot.applet && slot.applet.activateOnDrag === true
                        onEntered: dragOpen.start()
                        onExited: dragOpen.stop()
                        Timer { id: dragOpen; interval: 250; onTriggered: slot.applet.activate() }
                    }
                    TileGlyph { anchors.fill: iconArea; visible: slot.isToggle; open: root.popupOpen }
                    Loader {
                        id: faceLoader
                        anchors.fill: parent
                        z: 1    // the face's own buttons lie above the click area
                        Component.onCompleted: if (slot.applet && slot.applet.face) setSource(Qt.resolvedUrl(slot.applet.face),
                            Object.assign(slot.applet.pluginName === "org.kde.plasma.lock_logout" ? { openMenu: () => root.open(slot.applet) } : slot.applet.pluginName === "org.kde.plasma.digitalclock" ? { open: Qt.binding(() => root.popupOpen), timer: Qt.binding(() => root.clockTimer), pointer: Qt.binding(() => clockHover.hovered ? clockHover.point.position : null) } : {}, { cell: Qt.binding(() => row.cell), across: Qt.binding(() => root.thickness), vertical: Qt.binding(() => root.vertical) }))
                    }
                    // a) Tray module (taken from the original): icon live from the module
                    TrayIcon {
                        anchors.fill: iconArea
                        opacity: slot.below || (slot.charge < 0 && slot.badge === "") ? 1 : 0.5
                        keepColor: !slot.below && (slot.charge >= 0 || slot.badge !== "")
                        visible: !!slot.applet && !slot.faceItem && !slot.comboHost
                        shell: root
                        iconId: slot.modelData
                        original: slot.applet ? slot.applet.icon : ""
                        tint: slot.applet && slot.applet.tint ? slot.applet.tint : ""
                        iconName: slot.applet ? String(slot.applet.icon) : ""
                    }
                    // joint icon: two parts one above the other, a third beside them
                    Repeater {
                        model: slot.parts
                        delegate: TrayIcon {
                            required property string modelData
                            required property int index
                            readonly property var ap: root.appletById(modelData)
                            readonly property var sn: root.sniMap[modelData]
                            readonly property bool side: slot.parts.length >= 3 && index === 2
                            x: side ? slot.comboSize : 0
                            y: iconArea.y + (side || slot.parts.length === 1 ? (iconArea.height - height) / 2 : index === 0 ? 0 : iconArea.height - height)
                            width: slot.comboSize; height: width
                            shell: root
                            iconId: modelData
                            original: ap ? ap.icon : sn ? sn.icon : "media-record-symbolic"
                            tint: ap && ap.tint ? ap.tint : modelData === root.shareId ? (sn ? "negative" : "text") : ""
                            iconName: ap ? String(ap.icon) : sn ? sn.iconName : "media-record-symbolic"
                        }
                    }
                    // b) StatusNotifierItem of an app
                    TrayIcon {
                        anchors.fill: iconArea
                        opacity: slot.below || (slot.usage < 0 && slot.charge < 0) ? 1 : 0.5
                        keepColor: !slot.below && (slot.usage >= 0 || slot.charge >= 0)
                        visible: !slot.applet && !!slot.sni && !slot.comboHost
                        shell: root
                        iconId: slot.modelData
                        original: slot.sni ? slot.sni.icon : ""
                        iconName: slot.sni ? slot.sni.iconName : ""
                    }
                    PlasmaCore.ToolTipArea { // Claude: usage, modules: their own text
                        anchors.fill: parent
                        // it lies on top and takes the hover events: the clock gets the pointer from here
                        HoverHandler { id: clockHover; enabled: slot.isClock }
                        z: 2
                        readonly property string moduleTip: slot.comboHost ? slot.parts.map(id => { const x = root.appletById(id); return x ? x.title + ": " + (x.tip || (x.status === PlasmaCore.Types.ActiveStatus ? i18n("active") : i18n("not in use"))) : (id === root.shareId ? root.comboTitle([id]) + ": " + (root.sniMap[id] ? i18n("active") : i18n("not in use")) : id) }).join("
")
                                                          : slot.applet && slot.applet.tip ? slot.applet.tip : ""
                        // not while the popup is open: the tooltip would cover it
                        active: !root.popupOpen && (slot.isClock || moduleTip !== "" || root.isClaude(slot.modelData) && root.claudeUsage.lines.length > 0)
                        mainText: slot.comboHost ? root.comboTitle(slot.parts) : slot.applet ? slot.applet.title : slot.sni ? slot.sni.title || "Claude" : ""
                        subText: slot.isClock && slot.faceItem ? slot.faceItem.tip : slot.applet ? moduleTip : root.claudeUsage.lines.join("\n")
                        // the clock's tooltip gets out of the way quickly
                        timeout: slot.isClock ? 1500 : -1
                        onContainsMouseChanged: {
                            if (containsMouse && active) root.claudeUsage.read()
                            else if (!containsMouse && slot.isClock) hideImmediately()
                        }
                    }
                    // Icons can be dragged to another position directly in the panel at any time
                    DragHandler {
                        id: dh
                        enabled: true
                        target: null
                        grabPermissions: PointerHandler.CanTakeOverFromAnything
                        onActiveTranslationChanged: if (active) root.dnd.dragBar(slot.modelData, slot, activeTranslation, row, barRep, arrow)
                        onActiveChanged: if (!active) root.dnd.dropBar()
                    }
                    // first the dragged item follows the pointer, then the others (and the dropped one) slide smoothly
                    transform: [
                        Translate { x: dh.active ? dh.activeTranslation.x : 0; y: (dh.active ? dh.activeTranslation.y : 0) + slot.lift },
                        Translate {
                            x: root.dnd.shiftX("bar:" + slot.modelData); y: root.dnd.shiftY("bar:" + slot.modelData)
                            Behavior on x { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            Behavior on y { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        }
                    ]
                    z: dh.active ? 100 : 0
                    opacity: dh.active ? 0.7 : 1
                    MouseArea {
                        anchors.fill: parent
                        enabled: !root.editMode
                        // Only handle right click for app icons; otherwise it belongs to the widget menu (unlock arrangement)
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | (slot.sni && !slot.applet || slot.comboHost ? Qt.RightButton : Qt.NoButton)
                        onWheel: wheel => { if (slot.applet) slot.applet.wheel(wheel.angleDelta.y); else if (slot.sni) backend.sniScroll(slot.sni.source, wheel.angleDelta.y); else wheel.accepted = false }
                        pressAndHoldInterval: slot.isClock ? Plasmoid.configuration.clockHoldTime : Qt.styleHints.mousePressAndHoldInterval
                        // Clock: time and date have an action each for clicking and for holding (choosable)
                        onPressAndHold: mouse => {
                            const id = mouse.button === Qt.LeftButton && slot.isClock ? root.clockAction(slot.faceItem, slot, mouse, "Hold") : "none"
                            if (id !== "none") root.clockActions.run(id)
                            else mouse.accepted = false   // everything else: holding still counts as a click
                        }
                        onClicked: mouse => {
                            if (slot.isToggle) { if (mouse.button === Qt.LeftButton) root.togglePopup(); return }
                            if (slot.isClock) {
                                if (mouse.button === Qt.LeftButton) root.clockActions.run(root.clockAction(slot.faceItem, slot, mouse, "Click"))
                                return
                            }
                            if (slot.comboHost) {   // joint icon: the part under the pointer
                                const ps = slot.parts, n = ps.length
                                const pid = n >= 3 && mouse.x > width / 2 ? ps[2] : n === 1 ? ps[0] : mouse.y > height / 2 ? ps[1] : ps[0]
                                const ap = root.appletById(pid), sn = root.sniMap[pid]
                                if (ap) {
                                    if (mouse.button === Qt.MiddleButton) ap.middle()
                                    else if (mouse.button === Qt.LeftButton) { if (root.popupOpen && root.activeApplet === ap) root.popupOpen = false; else root.open(ap) }
                                } else if (sn) {
                                    if (mouse.button === Qt.RightButton) root.showSniMenu(sn.source, slot)
                                    else if (mouse.button === Qt.LeftButton) root.sniActivate(sn, slot)
                                }
                                return
                            }
                            if (slot.applet) {
                                // shared microphone/camera icon: the upper half is the microphone, the lower one the camera
                                const ap = slot.applet
                                if (mouse.button === Qt.MiddleButton) ap.middle()
                                else if (mouse.button === Qt.LeftButton) { if (root.popupOpen && root.activeApplet === ap) root.popupOpen = false; else root.open(ap) }
                                return
                            }
                            if (!slot.sni) return
                            if (mouse.button === Qt.RightButton) { root.showSniMenu(slot.sni.source, slot); return }
                            if (mouse.button === Qt.LeftButton) { root.sniActivate(slot.sni, slot); return }
                            const pos = mapToGlobal(0, 0)
                            backend.sniAct(slot.sni.source, "SecondaryActivate", pos.x, pos.y)
                        }
                    }
                }
            }
        }   // end of GridLayout

        // target slot while dragging an icon
        Rectangle {
            visible: !!root.dnd.barDrop
            x: root.dnd.barDrop ? row.x + root.dnd.barDrop.x : 0
            y: root.dnd.barDrop ? row.y + root.dnd.barDrop.y : 0
            width: row.cell; height: row.cell
            radius: 3
            color: Qt.alpha(Kirigami.Theme.highlightColor, 0.4)
            border.width: 1; border.color: Kirigami.Theme.highlightColor
        }

        // Always present switch: opens/closes the overview (quick settings).
        // Deliberately outside the grid (no layout feedback flicker). If the last column
        // is incomplete (with two rows: odd number of icons) the arrow sits at its top right,
        // otherwise centred to the right of the icons.
        Item {
            id: arrow
            readonly property bool placed: Plasmoid.configuration.toggleAt >= 0
            visible: !placed && !root.openBtnOff
            DragHandler {
                id: arrowDrag
                target: null
                grabPermissions: PointerHandler.CanTakeOverFromAnything
                onActiveTranslationChanged: if (active) root.dnd.dragBar(root.toggleId, arrow, activeTranslation, row, barRep, arrow)
                onActiveChanged: if (!active) root.dnd.dropBar()
            }
            transform: [
                Translate { x: arrowDrag.active ? arrowDrag.activeTranslation.x : 0; y: arrowDrag.active ? arrowDrag.activeTranslation.y : 0 },
                Translate {
                    x: root.dnd.shiftX("bar:" + root.toggleId); y: root.dnd.shiftY("bar:" + root.toggleId)
                    Behavior on x { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Behavior on y { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                }
            ]
            z: arrowDrag.active ? 100 : 0
            opacity: arrowDrag.active ? 0.7 : 1
            readonly property bool joins: row.rowCount > 1 && root.shownCount > row.rowCount && root.tailIds.length % row.rowCount !== 0
            width: row.cell; height: row.cell
            // vertical: to the right in the incomplete last row, otherwise centred below
            x: root.vertical ? (joins ? row.x + row.width - width : (root.width - width) / 2)
                             : (joins ? row.x + row.width - width : row.x + row.width + (row.width > 0 ? row.columnSpacing : 0))
            y: root.vertical ? (joins ? row.y + row.height - height : row.y + row.height + (row.height > 0 ? row.rowSpacing : 0))
                             : (joins ? row.y : (root.height - height) / 2)
            TileGlyph { anchors.fill: parent; open: root.popupOpen }
            MouseArea {
                anchors.fill: parent
                onClicked: root.togglePopup()
            }
        }
    }

    // ---- Popup: Android-like panel --------------------------------------
    PlasmaCore.Dialog {
        id: popup
        // Window type like the original tray popup: KWin window rules for normal windows do not apply
        type: PlasmaCore.Dialog.AppletPopup
        visible: root.popupOpen
        visualParent: root
        backgroundHints: PlasmaCore.Dialog.SolidBackground
        // The applet may report Floating (0); then derive the edge from the screen position
        // so the popup opens at the edge of the panel instead of lying above/below it.
        location: {
            if (Plasmoid.location !== PlasmaCore.Types.Floating) return Plasmoid.location
            const p = root.mapToGlobal(0, 0)
            if (root.vertical) return p.x - Screen.virtualX > Screen.width / 2 ? PlasmaCore.Types.RightEdge : PlasmaCore.Types.LeftEdge
            const h = Screen.desktopAvailableHeight || Screen.height
            return p.y > h / 2 ? PlasmaCore.Types.BottomEdge : PlasmaCore.Types.TopEdge
        }
        hideOnWindowDeactivate: !root.pinned && !root.choosingIcon
        onVisibleChanged: if (!visible) { root.popupOpen = false; root.unlocked = false }

        mainItem: ColumnLayout {
            readonly property var view: root.activeApplet !== null ? appletView.item : null
            Layout.minimumWidth: view && view.popupWidth ? view.popupWidth : Kirigami.Units.gridUnit * 25 * root.popupColumns
            Layout.preferredWidth: Layout.minimumWidth
            Layout.maximumWidth: Layout.minimumWidth
            // Only the detail view of an applet needs a minimum height; the overview follows its content
            // The dialog window only grows via the minimum and only shrinks via the maximum height: set both
            readonly property real wanted: root.detail !== "" && root.detail !== "none" ? (powerDetail.implicitHeight > Kirigami.Units.gridUnit * 4 ? Math.min(powerDetail.implicitHeight, root.maxPopupHeight) : root.powerDetailHeight) : root.inDetail ? (view && view.popupHeight ? view.popupHeight : Kirigami.Units.gridUnit * 24) : Math.min(overviewCol.implicitHeight, root.maxPopupHeight)
            Layout.minimumHeight: wanted
            Layout.preferredHeight: wanted
            Layout.maximumHeight: wanted
            spacing: Kirigami.Units.largeSpacing

            // detail view of an applet (full original functionality)
            ColumnLayout {
                visible: root.activeApplet !== null
                Layout.fillWidth: true; Layout.fillHeight: true
                Loader {
                    id: appletView
                    Layout.fillWidth: true; Layout.fillHeight: true
                    readonly property string file: root.activeApplet !== null ? root.activeApplet.popup || root.activeApplet.view : ""
                    active: file !== ""
                    source: active ? Qt.resolvedUrl(file) : ""
                    onLoaded: if (item.module !== undefined) item.module = Qt.binding(() => root.activeApplet)
                }
            }

            // Power detail view (code from KDE's battery applet)
            ColumnLayout {
                id: powerDetail
                visible: root.detail !== "" && root.detail !== "none"
                Layout.fillWidth: true; Layout.fillHeight: true
                Loader {
                    Layout.fillWidth: true
                    active: root.detail !== "" && root.detail !== "none"
                    source: Qt.resolvedUrl("applets/power/PowerSection.qml")
                    onLoaded: item.mode = Qt.binding(() => root.detail)
                }
                Item { Layout.fillHeight: true }
            }

            // Overview (scrolls if it gets higher than the screen)
            QQC2.ScrollView {
                id: ovScroll
                visible: root.activeApplet === null && root.detail === ""
                Layout.fillWidth: true; Layout.fillHeight: true
                contentWidth: availableWidth
                QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff
            Item {
                width: ovScroll.availableWidth
                implicitHeight: overviewCol.implicitHeight
            ColumnLayout {
                id: overviewCol
                width: ovScroll.availableWidth
                spacing: Kirigami.Units.largeSpacing

                // Header (unlocked only): general setting for all panels and "Done"
                RowLayout {
                    visible: root.unlocked
                    Layout.fillWidth: true
                    ColumnLayout {
                    PlasmaComponents.Switch {
                        text: i18n("Same settings for all panels")
                        checked: Plasmoid.configuration.shareSettings
                        QQC2.ToolTip.text: i18n("All Plasmatile panels share arrangement and options. When switched on, the state of this panel applies.")
                        QQC2.ToolTip.visible: hovered
                        onToggled: SharedSettings.setShared(Plasmoid.configuration, checked)
                    }
                    PlasmaComponents.Switch {
                        text: i18n("Reverse order on top panels")
                        checked: Plasmoid.configuration.mirrorTop
                        onToggled: Plasmoid.configuration.mirrorTop = checked
                    }
                    }
                    Item { Layout.fillWidth: true }
                    PlasmaComponents.ToolButton {
                        visible: root.unlocked
                        icon.name: "object-locked"
                        text: i18n("Done")
                        highlighted: true
                        onClicked: root.unlocked = false
                    }
                }

                // Sections in changeable order
                GridLayout {
                    id: secGrid
                    Layout.fillWidth: true
                    columns: root.popupColumns
                    uniformCellWidths: true
                    columnSpacing: Kirigami.Units.largeSpacing
                    rowSpacing: Kirigami.Units.largeSpacing
                Repeater {
                    id: sectionRep
                    model: root.sectionIds
                    delegate: Item {
                        id: sec
                        required property int index
                        required property string modelData
                        Layout.fillWidth: true
                        readonly property bool off: root.itemOff(modelData)
                        visible: !off
                        readonly property int gridRow: Math.max(0, root.sectionRows.findIndex(r => r.indexOf(modelData) >= 0))
                        readonly property var mates: root.sectionRows[gridRow] || []
                        Layout.row: root.mirrored ? Math.max(0, root.sectionRows.length - 1 - gridRow) : gridRow
                        Layout.column: Math.max(0, mates.indexOf(modelData))
                        Layout.columnSpan: mates.length > 1 ? 1 : root.popupColumns
                        Layout.alignment: Qt.AlignTop
                        // When unlocked the sections shrink to buttons so they are easy to move
                        property bool opened: false // Volume: expanded in order to hide devices
                        readonly property bool collapsed: root.unlocked && !opened && modelData !== "tiles" && modelData !== "icons"
                        readonly property var drag: secDrag.active ? secDrag : boxDrag.active ? boxDrag : null
                        implicitHeight: collapsed ? Math.max(box.implicitHeight, side.implicitHeight)
                                                  : Math.max(secLoader.item ? secLoader.item.implicitHeight : 0, root.unlocked ? side.implicitHeight : 0)
                        transform: [
                            Translate { x: sec.drag ? sec.drag.activeTranslation.x : 0; y: sec.drag ? sec.drag.activeTranslation.y : 0 },
                            Translate {
                                x: root.dnd.shiftX("sec:" + sec.modelData); y: root.dnd.shiftY("sec:" + sec.modelData)
                                Behavior on x { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                Behavior on y { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            }
                        ]
                        z: drag ? 50 : 0
                        opacity: drag ? (root.dnd.plan && root.dnd.plan.form !== "bar" ? 0.3 : 0.6) : 1
                        Component { id: compMod; Loader { Component.onCompleted: setSource(Qt.resolvedUrl("sections/ModuleSection.qml"), { root: root, module: root.moduleById(sec.modelData) }) } }
                        PlasmaComponents.ToolButton {
                            id: box
                            visible: sec.collapsed
                            padding: Kirigami.Units.smallSpacing
                            background: SoftBackground { button: box }
                            anchors { left: parent.left; right: side.left; rightMargin: Kirigami.Units.smallSpacing; top: parent.top; bottom: parent.bottom }
                            icon.name: root.sectionIcon(sec.modelData)
                            text: root.itemNames[sec.modelData] || sec.modelData
                            DragHandler {
                                id: boxDrag
                                target: null
                                grabPermissions: PointerHandler.CanTakeOverFromAnything
                                onActiveTranslationChanged: if (active) root.dnd.dragSection(sec, activeTranslation)
                                onActiveChanged: if (!active) root.dnd.drop()
                            }
                        }
                        Loader {
                            id: secLoader
                            visible: !sec.collapsed
                            Binding { target: secLoader.item ? secLoader.item.item : null; property: "editing"; value: root.unlocked && sec.opened; when: sec.modelData === "audio" && !!secLoader.item && !!secLoader.item.item }
                            Binding { target: secLoader.item ? secLoader.item.item : null; property: "flexible"; value: !root.unlocked && root.bottomRow.length === 1 && root.bottomRow[0] === "audio"; when: sec.modelData === "audio" && !!secLoader.item && !!secLoader.item.item }
                            Binding { target: secLoader.item ? secLoader.item.item : null; property: "editing"; value: root.unlocked && sec.opened; when: sec.modelData === "m:org.kde.plasma.lock_logout" && !!secLoader.item && !!secLoader.item.item }
                            anchors { left: parent.left; right: side.visible ? side.left : parent.right; rightMargin: side.visible ? Kirigami.Units.smallSpacing : 0; top: parent.top }
                            sourceComponent: sec.modelData === "tiles" ? compTiles : sec.modelData === "brightness" ? compBrightness
                                           : sec.modelData === "audio" ? compAudio : sec.modelData === "profile" ? compProfile : sec.modelData === "awake" ? compAwake
                                           : sec.modelData === "icons" ? compIcons : compMod
                        }
                        // dashed frame + handle while unlocked
                        Rectangle {
                            anchors.fill: parent; anchors.margins: -Kirigami.Units.smallSpacing
                            z: -1
                            visible: root.unlocked
                            color: Qt.alpha(Kirigami.Theme.textColor, 0.04); radius: Kirigami.Units.largeSpacing
                        }
                        Column {
                            id: side
                            visible: root.unlocked
                            anchors { right: parent.right; top: parent.top }
                            spacing: Kirigami.Units.smallSpacing
                            PlasmaComponents.ToolButton {
                                visible: sec.modelData === "m:org.kde.plasma.mediacontroller"
                                icon.name: Plasmoid.configuration.mediaShowArt ? "view-visible" : "view-hidden"
                                QQC2.ToolTip.text: Plasmoid.configuration.mediaShowArt ? i18n("Hide cover art") : i18n("Show cover art")
                                QQC2.ToolTip.visible: hovered
                                onClicked: Plasmoid.configuration.mediaShowArt = !Plasmoid.configuration.mediaShowArt
                            }
                            PlasmaComponents.ToolButton {
                                visible: sec.modelData === "m:org.kde.plasma.lock_logout"
                                icon.name: "configure"
                                checkable: true
                                checked: sec.opened
                                QQC2.ToolTip.text: i18n("Customize")
                                QQC2.ToolTip.visible: hovered
                                onClicked: sec.opened = !sec.opened
                            }
                            PlasmaComponents.ToolButton {
                                visible: sec.modelData === "audio"
                                icon.name: "view-visible"
                                checkable: true
                                checked: sec.opened
                                QQC2.ToolTip.text: i18n("Show/hide devices")
                                QQC2.ToolTip.visible: hovered
                                onClicked: sec.opened = !sec.opened
                            }
                            PlasmaComponents.ToolButton { // all icon options, labelled, in one box
                                visible: sec.modelData === "icons"
                                icon.name: "configure"
                                checkable: true
                                checked: root.iconOptions
                                QQC2.ToolTip.text: i18n("Icon appearance")
                                QQC2.ToolTip.visible: hovered
                                onClicked: root.iconOptions = !root.iconOptions
                            }
                            Kirigami.Icon {
                                source: "handle-sort"
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Kirigami.Units.iconSizes.smallMedium; height: width
                            DragHandler {
                                id: secDrag
                                yAxis.enabled: true; xAxis.enabled: true
                                grabPermissions: PointerHandler.CanTakeOverFromAnything
                                target: null
                                onActiveTranslationChanged: if (active) root.dnd.dragSection(sec, activeTranslation)
                                onActiveChanged: if (!active) root.dnd.drop()
                            }
                            }
                        }
                    }
                }

                }

            }
            DropPreview { root: dndLogic.root; dnd: dndLogic }
            }
            }
        }
    }

    // Right-click menu (arrow/panel): unlock the arrangement
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: root.unlocked ? i18n("Lock arrangement") : i18n("Unlock arrangement")
            icon.name: root.unlocked ? "object-locked" : "object-unlocked"
            onTriggered: { root.unlocked = !root.unlocked; if (root.unlocked) { root.activeApplet = null; root.popupOpen = true } }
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

    // Sections from their own files (sections/)
    Component { id: compTiles; Loader { Component.onCompleted: setSource(Qt.resolvedUrl("sections/TilesSection.qml"), { root: root }) } }
    Component { id: compIcons; Loader { Component.onCompleted: setSource(Qt.resolvedUrl("sections/IconsSection.qml"), { root: root }) } }
    // Brightness & colour: code from KDE's brightness applet (applets/brightness)
    Component {
        id: compBrightness
        Loader { source: Qt.resolvedUrl("applets/brightness/BrightnessSection.qml") }
    }

    // Volume: code from KDE's volume applet (applets/volume), connected to PulseAudio directly
    Component {
        id: compAudio
        Loader {
            Component.onCompleted: setSource(Qt.resolvedUrl("applets/volume/VolumeSection.qml"))
        }
    }
    // Power profile / keep awake as own section (code from KDE's battery applet, see power/)
    Component {
        id: compProfile
        Loader { source: Qt.resolvedUrl("applets/power/PowerSection.qml"); onLoaded: item.mode = "profile" }
    }
    Component {
        id: compAwake
        Loader { source: Qt.resolvedUrl("applets/power/PowerSection.qml"); onLoaded: item.mode = "inhibit" }
    }

    // Icons: locked = only those in the popup; unlocked = three zones (panel / popup / hidden), drag icons between them

    function openByPlugin(id) {
        for (const a of appletList) if (a.pluginName === id) { open(a); return }
    }
}
