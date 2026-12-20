// SPDX-License-Identifier: GPL-3.0-or-later
// Plan usage of Claude. Asked from the Claude CLI ("/usage": no model call, the CLI handles the login
// itself), which is up to date. Without a signed-in CLI: the tray menu of the desktop app
// ("...: 29 % · ..."), which the app renews only every 15 minutes. A CLI that is not signed in is
// mentioned once per session in a notification, which can be switched off.
import QtQuick
import org.kde.plasma.plasmoid
import "shared"

QtObject {
    id: usage
    required property var backend
    property var sni: null        // tray entry of the app, null while it is not running
    property var lines: []        // one line per limit, for the tooltip
    property int percent: -1      // first one: the 5-hour limit
    property int week: -1         // second one: the weekly limit (all models)
    readonly property string source: sni ? sni.source : ""
    property bool busy: false

    // CLI from the PATH, else the newest one the desktop app brought along
    readonly property string findCli: 'c=$(command -v claude || { [ -x "$HOME/.local/bin/claude" ] && echo "$HOME/.local/bin/claude"; } || ls -d "$HOME"/.config/Claude/claude-code/*/*/claude 2>/dev/null | sort -V | tail -n 1); '
    // No hooks or MCP servers, this runs every minute
    readonly property string command: findCli + '[ -x "$c" ] && cd "${XDG_RUNTIME_DIR:-/tmp}" && timeout 30 "$c" -p /usage --no-session-persistence --strict-mcp-config '
        + "--settings '{\"disableAllHooks\":true}' </dev/null 2>/dev/null"

    function read() {
        if (!source || !backend || busy) return
        busy = true
        backend.run(command, out => {
            busy = false
            const session = out.match(/Current session: (\d+)% used(?:.*resets ([^(\n]+))?/)
            const all = out.match(/Current week \(all models\): (\d+)% used(?:.*resets ([^(\n]+))?/)
            if (!session) { readMenu(); hintLogin(); return }
            usage.lines = [i18n("5-hour limit: %1 %", session[1]) + reset(session[2])]
                .concat(all ? [i18n("Weekly, all models: %1 %", all[1]) + reset(all[2])] : [])
            usage.percent = parseInt(session[1])
            usage.week = all ? parseInt(all[1]) : -1
        })
    }

    function hintLogin() {
        if (!Plasmoid.configuration.claudeLoginHint || SharedSettings.loginHinted) return
        backend.run(findCli + '[ -x "$c" ] && echo "cli=$c" && "$c" auth status 2>/dev/null', out => {
            const cli = out.match(/^cli=(.+)$/m)
            if (!cli || !/"loggedIn":\s*false/.test(out) || SharedSettings.loginHinted) return
            SharedSettings.loginHinted = true
            const q = s => "'" + String(s).replace(/'/g, "'\\''") + "'"
            backend.run("notify-send -a Plasmatile -i dialog-information -A " + q("off=" + i18n("Do not show again")) + " -- "
                + q(i18n("Claude CLI is not signed in")) + " "
                + q(i18n("The usage shown can be up to 15 minutes old. For current values, sign in in a terminal:") + "\n" + cli[1] + " auth login"),
                answer => { if (answer === "off") Plasmoid.configuration.claudeLoginHint = false })
        })
    }

    // "Dec 21, 12:40am" -> " · resets 21 Dec, 00:40" in the user's language
    function reset(text) {
        if (!text) return ""
        const m = text.trim().match(/^(?:([A-Z][a-z]{2}) (\d+)(?:, | at ))?(\d+)(?::(\d+))?\s*([ap]m)$/)
        if (!m) return " · " + i18n("resets %1", text.trim())
        const d = new Date()
        if (m[1]) d.setMonth("JanFebMarAprMayJunJulAugSepOctNovDec".indexOf(m[1]) / 3, Number(m[2]))
        d.setHours(Number(m[3]) % 12 + (m[5] === "pm" ? 12 : 0), Number(m[4] || 0))
        return " · " + i18n("resets %1", d.toLocaleString(Qt.locale(), m[1] ? "d. MMM, HH:mm" : "HH:mm"))
    }

    function readMenu() {
        if (!source) return
        backend.fetchMenu(source, items => {
            const found = (items || []).map(e => e.label).filter(l => /\d\s*%/.test(l))
            usage.lines = found
            const value = i => found.length > i ? parseInt(found[i].match(/(\d+)\s*%/)[1]) : -1
            usage.percent = value(0)
            usage.week = value(1)
        })
    }
    onSourceChanged: { lines = []; percent = -1; week = -1; busy = false; read() }
    readonly property Timer timer: Timer { interval: 60000; repeat: true; running: usage.source !== ""; onTriggered: usage.read() }
}
