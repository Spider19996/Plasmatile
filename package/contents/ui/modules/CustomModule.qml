// SPDX-License-Identifier: GPL-3.0-or-later
// Own tile: runs a command; output, root rights, status mark and repetition are chosen per tile
import QtQuick

TrayModule {
    id: tile
    required property string modelData
    required property var shell
    readonly property var own: shell.customTiles.find(t => t.id === modelData) || ({})

    readonly property string command: own.command || ""
    readonly property string output: own.output || "none"   // none | terminal | popup | notify
    readonly property bool asRoot: own.root === true
    readonly property bool mark: own.mark === true
    // Repeating shows the result on the tile; not with a terminal or a password prompt each time
    readonly property int every: output === "terminal" || asRoot ? 0 : own.every || 0

    property bool running: false
    property string result: ""
    property int exitCode: -1     // -1 = not run yet

    pluginName: modelData
    title: own.name || i18n("Own tile")
    icon: own.icon || "system-run"
    view: output === "popup" ? "sections/CommandOutput.qml" : ""

    readonly property string lastLine: result.split("\n").pop().slice(0, 40)
    readonly property string sign: !mark || exitCode < 0 ? "" : exitCode === 0 ? "✓" : "✗"
    tileLabel: (sign ? sign + " " : "") + (every > 0 && lastLine ? lastLine : title)
    badge: every > 0 && lastLine && lastLine.length <= 5 ? lastLine : sign
    tip: exitCode < 0 || !lastLine ? title : lastLine
    tileAlt: function() {}   // a right click must not run the command

    function quote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }

    function activate() {
        if (!command) return
        if (output === "popup") {
            shell.detail = ""; shell.activeApplet = tile; shell.popupOpen = true
        } else shell.popupOpen = false
        run(false)
    }

    // repeated = by the timer: no notification
    function run(repeated) {
        if (!command || !shell.backend || running) return
        if (output === "terminal") {
            shell.backend.run("konsole --hold -e " + (asRoot ? "sudo " : "") + "sh -c " + quote(command))
            return
        }
        running = true
        const started = command
        shell.backend.run((asRoot ? "pkexec " : "") + "sh -c " + quote(command) + " 2>&1", (out, code) => {
            running = false
            if (started !== command) return
            result = out.replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "").slice(-20000)
            exitCode = code
            if (output === "notify" && !repeated) notify()
        })
    }

    function notify() {
        const body = result.split("\n").slice(-5).join("\n").replace(/&/g, "&amp;").replace(/</g, "&lt;")
        const head = exitCode === 0 ? i18n("%1: done", title) : i18n("%1: failed", title)
        shell.backend.run("notify-send -a Plasmatile -i " + quote(icon) + " -- " + quote(head) + " " + quote(body))
    }

    onCommandChanged: { result = ""; exitCode = -1 }

    readonly property Timer timer: Timer {
        interval: Math.max(1, tile.every) * 1000
        running: tile.every > 0 && tile.command !== "" && !!tile.shell.backend
        repeat: true
        triggeredOnStart: true
        onTriggered: tile.run(true)
    }
}
