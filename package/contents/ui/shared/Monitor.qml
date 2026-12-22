// SPDX-License-Identifier: GPL-3.0-or-later
// Self-check: notices when Plasma stalls or Plasmatile does far more than usual. One for all panels.
// Writes numbers only; ui/config/ConfigDiagnostics.qml shows them. Switched off only in the widget's settings.
pragma Singleton
import QtQuick

QtObject {
    id: monitor
    property var shells: []
    function join(shell) { shells = shells.concat([shell]) }
    function leave(shell) { shells = shells.filter(s => s !== shell) }
    // off as soon as one panel has it switched off (the panels normally share the setting anyway)
    readonly property bool active: shells.length > 0 && shells.every(s => s.settings_.selfCheck) && !!shells[0].backend

    readonly property string dir: "\"${XDG_STATE_HOME:-$HOME/.local/state}/plasmatile\""
    // counters of the running minute
    property int rebuilds: 0
    property int commands: 0
    property int slowest: 0
    property string slowestName: ""
    property int stall: 0       // longest freeze of the minute, ms
    // since the start
    property int stalls: 0
    property int stallMax: 0
    property real cpu: -1       // of the whole plasmashell process, percent of one core
    property real cpuMax: 0
    property var last: null     // previous CPU sample
    property real beatAt: 0
    readonly property real since: Date.now()

    function rebuilt() { rebuilds++ }
    function command(ms, cmd) {
        commands++
        if (ms > slowest) { slowest = ms; slowestName = cmd.replace(/ # \d+$/, "").replace(/\s+/g, " ").slice(0, 80) }
    }

    // a timer that comes late means the interface was blocked for that long
    readonly property Timer beat: Timer {
        interval: 1000; repeat: true; running: monitor.active
        onRunningChanged: monitor.beatAt = 0
        onTriggered: {
            const now = Date.now(), late = monitor.beatAt ? now - monitor.beatAt - interval : 0
            monitor.beatAt = now
            if (late < 500 || late > 30000) return     // more than that: the computer was asleep
            monitor.stalls++
            monitor.stall = Math.max(monitor.stall, late)
            monitor.stallMax = Math.max(monitor.stallMax, late)
        }
    }
    readonly property Timer minute: Timer {
        interval: 60000; repeat: true; running: monitor.active; triggeredOnStart: true
        onRunningChanged: monitor.last = null
        onTriggered: monitor.sample()
    }
    function quote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    function sample() {
        // the shell of the command is a child of plasmashell
        shells[0].backend.run("awk '{print $14+$15}' /proc/$PPID/stat; getconf CLK_TCK", o => {
            const v = o.split("\n").map(Number), now = Date.now()
            if (last && v[1] > 0) {
                cpu = Math.round((v[0] - last.ticks) / v[1] / ((now - last.at) / 1000) * 1000) / 10
                cpuMax = Math.max(cpuMax, cpu)
                write()
            }
            last = { ticks: v[0], at: now }
        })
    }
    function write() {
        const t = Math.round(Date.now() / 1000), events = []
        if (stall > 0) events.push(t + " stall " + stall)
        if (rebuilds > 120) events.push(t + " rebuilds " + rebuilds)
        if (commands > 120) events.push(t + " commands " + commands)
        if (slowest > 5000) events.push(t + " slow " + slowest + " " + slowestName)
        const status = ["since=" + Math.round(since / 1000), "updated=" + t, "cpu=" + cpu, "cpuMax=" + cpuMax,
            "stalls=" + stalls, "stallMax=" + stallMax, "rebuilds=" + rebuilds, "commands=" + commands, "slowest=" + slowest]
        let cmd = "d=" + dir + "; mkdir -p \"$d\"; printf '%s\\n' " + status.map(quote).join(" ") + " > \"$d/status\""
        if (events.length) cmd += "; printf '%s\\n' " + events.map(quote).join(" ") + " >> \"$d/events\"; "
            + "tail -n 100 \"$d/events\" > \"$d/events.new\" && mv \"$d/events.new\" \"$d/events\""
        rebuilds = 0; commands = 0; slowest = 0; slowestName = ""; stall = 0
        shells[0].backend.run(cmd)
    }
}
