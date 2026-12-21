// SPDX-License-Identifier: GPL-3.0-or-later
// Settings shared by all Plasmatile panels: all instances run in the same plasmashell
// and register here; a change is copied into the others.
pragma Singleton
import QtQuick

QtObject {
    id: shared
    readonly property var keys: ["order", "iconsHidden", "barHidden", "hiddenSections", "hiddenTiles", "mediaShowArt", "sectionBeside",
        "autoItems", "scaleIcons", "hiddenAudioDevices", "audioOrder", "iconSize", "iconRows", "iconLabels", "mirrorTop", "monoIcons", "monoOff", "sessionButtons", "sessionOrder", "sessionHidden", "sessionView", "sessionTileLeft", "sessionTileRight", "toggleAt", "percentBelow", "comboIds", "newBefore", "newAfter", "newRight", "toggleHidden", "customIcons", "customTiles", "timerSeconds", "timerSound", "kdeBattery", "clockAnalog", "clockAlign", "clockShowDate", "clockSeconds", "clockWeekNumbers", "clockPlugins", "clockTimeZones", "invertList", "orangeList", "showClaudeUsage", "claudeLoginHint", "tileList", "sectionList"]
    property var members: []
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
    function join(config) {
        const other = members.find(m => m.shareSettings)
        members = members.concat([config])
        if (other) { config.shareSettings = true; copy(other, config) }
    }
    function leave(config) { members = members.filter(m => m !== config) }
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
}
