// SPDX-License-Identifier: GPL-3.0-or-later
// Settings shared by all Plasmatile panels: all instances run in the same plasmashell
// and register here; a change is copied into the others.
pragma Singleton
import QtQuick
import QtCore
import org.kde.plasma.plasma5support as P5Support

QtObject {
    id: shared
    readonly property var keys: ["order", "iconsHidden", "barHidden", "hiddenSections", "hiddenTiles", "mediaShowArt", "sectionBeside",
        "autoItems", "autoCapable", "scaleIcons", "hiddenAudioDevices", "audioOrder", "iconSize", "iconRows", "iconLabels", "mirrorTop", "panelClear", "panelClearFree", "panelClearLines", "panelClearFlip", "panelOutline", "panelOutlineColor", "panelOutlineWidth", "monoIcons", "monoOff", "sessionButtons", "sessionOrder", "sessionHidden", "sessionView", "sessionTileLeft", "sessionTileRight", "toggleAt", "percentBelow", "percentSide", "comboIds", "newBefore", "newAfter", "newRight", "toggleHidden", "customIcons", "customTiles", "timerSeconds", "timerSound", "kdeBattery", "badgeOff", "zeroOn", "clockAnalog", "clockLarge", "clockOctagon", "clockFrame", "clockDatePlace", "clockDateBold", "clockAlign", "clockClick", "clockHold", "dateClick", "dateHold", "clockTimer", "clockHoldTime", "clockShowDate", "clockSeconds", "clockWeekNumbers", "clockPlugins", "clockTimeZones", "invertList", "orangeList", "stripList", "stripStyle", "showClaudeUsage", "claudeLoginHint", "tileList", "sectionList", "selfCheck", "toastPlace", "toastSlide", "toastSlideTime", "toastSlideCurve"]
    property var members: []
    // Timers running on any panel: the clocks of all panels show them
    property var timers: []
    function setTimer(timer, on) {
        const l = timers.filter(t => t && t !== timer)
        timers = on ? l.concat([timer]) : l
    }
    property bool loginHinted: false   // Claude sign-in notification: once per session, not per panel

    // While copying, the targets report every change back: without a guard they would
    // write their half-copied state back to the source
    property bool copying: false

    function copy(from, to) {
        const was = copying
        copying = true
        for (const k of keys)
            if (String(to[k]) !== String(from[k])) to[k] = from[k]
        copying = was
    }
    // New panel: if settings are already shared it adopts the common state
    // screen() and window() tell the Clear Panel widget (clearpanel/) where this panel is
    function join(config, name, screen, window) {
        names = names.concat([{ config: config, name: name, screen: screen, window: window }])
        const other = members.find(m => m.shareSettings)
        members = members.concat([config])
        if (other) { config.shareSettings = true; copy(other, config) }
    }
    function leave(config) {
        members = members.filter(m => m !== config)
        names = names.filter(n => n.config !== config)
    }
    function changed(config) {
        if (!copying && config.shareSettings)
            for (const m of members) if (m !== config) copy(config, m)
    }
    // Switch for all panels; when turned on, the state of the panel where it was pressed wins
    function setShared(config, on) {
        for (const m of members) m.shareSettings = on
        config.shareSettings = on
        changed(config)
    }

    // ---- Before sharing replaces the settings of other panels: ask, and save every panel
    property var names: []   // { config, name(), screen(), window() } of each panel; name() is for the file names
    // true if switching on would change the settings of another panel
    function differs(config) {
        return members.some(m => m !== config && keys.some(k => String(m[k]) !== String(config[k])))
    }

    function quote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    function path(url) { return decodeURIComponent(url.toString().replace(/^file:\/\//, "")) }
    property int runs: 0
    property var waiting: ({})
    function run(command, done) {
        const src = command + " # backup " + (++runs)
        waiting[src] = done
        shell.connectSource(src)
    }
    readonly property P5Support.DataSource shell: P5Support.DataSource {
        engine: "executable"
        onNewData: (src, data) => {
            const done = shared.waiting[src]
            delete shared.waiting[src]
            disconnectSource(src)
            if (done) done(data["exit code"] === 0, data.stdout || "", (data.stderr || "").trim())
        }
    }

    // One file per panel, in the format of the Backup settings page, so each can be restored there.
    // done(ok, folder or error text)
    function backup(version, done) {
        const folder = path(StandardPaths.writableLocation(StandardPaths.DocumentsLocation)) + "/plasmatile-backups"
        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd-HHmmss")
        const tool = "sh " + quote(path(Qt.resolvedUrl("../../tools/notification-effect.sh"))) + " save"
        run(tool, (ok, out, err) => {
            if (!ok) return done(false, err)
            const effects = out.split("\n").filter(l => l)
            const commands = names.map((panel, i) => {
                const c = panel.config, settings = {}
                for (const k of c.keys()) {
                    if (k.endsWith("Default") || !((k + "Default") in c) || k === "timerEnd" || k === "shareSettings") continue
                    const v = c[k]
                    settings[k] = v !== null && typeof v === "object" ? Array.from(v, String) : v
                }
                const b = { format: "plasmatile-backup", formatVersion: 1, plasmatile: version, date: new Date().toISOString(),
                            settings: settings, effects: effects }
                const file = folder + "/" + stamp + "-panel" + (i + 1) + "-" + panel.name() + ".json"
                return "printf '%s\\n' " + quote(JSON.stringify(b, null, 2)) + " > " + quote(file)
            })
            run(["mkdir -p " + quote(folder)].concat(commands).join(" && "), (saved, o, e) => done(saved, saved ? folder : e))
        })
    }
}
