// SPDX-License-Identifier: GPL-3.0-or-later
// Settings page: switch for the self-check and what it has measured (see ui/shared/Monitor.qml)
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5Support

KCM.SimpleKCM {
    id: page
    property alias cfg_selfCheck: check.checked
    property var values: ({})
    property var events: []
    property var errors: []

    // errors come from the system journal, which cannot be emptied: clearing remembers the time and hides older ones
    readonly property string dir: "d=\"${XDG_STATE_HOME:-$HOME/.local/state}/plasmatile\"; "
    readonly property string command: dir + "cat \"$d/status\" 2>/dev/null; echo ---; "
        + "tail -n 8 \"$d/events\" 2>/dev/null; echo ---; s=$(($(date +%s)-3600)); c=$(cat \"$d/cleared\" 2>/dev/null); [ \"${c:-0}\" -gt $s ] && s=$c; journalctl --user -u plasma-plasmashell -b --since @$s -o cat 2>/dev/null "
        + "| grep -F io.github.spider.plasmatile | grep -E 'Error|Binding loop|is not ' | sort -u | tail -n 5"
    function read() { source.connectSource(command) }
    function clearLog() { source.connectSource(dir + "mkdir -p \"$d\"; rm -f \"$d/events\"; date +%s > \"$d/cleared\"; " + command) }
    function copyLog() {
        clipboard.text = [i18n("Last minute"), last.text, "", i18n("Recorded problems"), problems.text, "",
                          i18n("Plasmatile errors in the last hour"), failures.text].join("\n")
        clipboard.selectAll(); clipboard.copy()
    }
    TextEdit { id: clipboard; visible: false }
    P5Support.DataSource {
        id: source
        engine: "executable"
        onNewData: (src, data) => {
            disconnectSource(src)
            const parts = ((data.stdout || "") + "\n").split("---\n"), v = {}
            for (const line of parts[0].split("\n")) { const i = line.indexOf("="); if (i > 0) v[line.slice(0, i)] = Number(line.slice(i + 1)) }
            page.values = v
            page.events = (parts[1] || "").split("\n").filter(l => l).reverse()
            page.errors = (parts[2] || "").split("\n").filter(l => l)
        }
    }
    Component.onCompleted: read()
    Timer { interval: 10000; repeat: true; running: true; onTriggered: page.read() }

    function time(seconds) { return new Date(seconds * 1000).toLocaleString(Qt.locale(), Locale.ShortFormat) }
    function event(line) {
        const p = line.split(" "), n = p[2]
        const text = p[1] === "stall" ? i18n("Plasma froze for %1 ms", n)
            : p[1] === "rebuilds" ? i18n("Icon list rebuilt %1 times in one minute", n)
            : p[1] === "commands" ? i18n("%1 commands run in one minute", n)
            : i18n("A command took %1 ms: %2", n, p.slice(3).join(" "))
        return time(Number(p[0])) + "  " + text
    }

    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing
        QQC2.CheckBox { id: check; text: i18n("Measure in the background and record problems") }
        QQC2.Label {
            Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.7
            text: i18n("Checks once per second whether Plasma is stuck and once per minute how much processor time it uses. Nothing leaves this computer.")
        }
        Kirigami.Heading { level: 4; text: i18n("Last minute"); Layout.topMargin: Kirigami.Units.largeSpacing }
        Kirigami.SelectableLabel {
            id: last
            Layout.fillWidth: true; wrapMode: Text.Wrap
            readonly property var v: page.values
            text: v.updated === undefined ? i18n("No values yet: the first ones appear after about a minute.")
                : [i18n("Measured at %1", page.time(v.updated)),
                   i18n("Plasma processor load, wallpapers included: %1 % (highest %2 %)", v.cpu, v.cpuMax),
                   i18n("Freezes since the start: %1 (longest %2 ms)", v.stalls, v.stallMax),
                   i18n("Plasmatile: %1 rebuilds, %2 commands, slowest %3 ms", v.rebuilds, v.commands, v.slowest)].join("\n")
        }
        Kirigami.Heading { level: 4; text: i18n("Recorded problems"); Layout.topMargin: Kirigami.Units.largeSpacing }
        QQC2.TextArea {
            id: problems
            Layout.fillWidth: true; readOnly: true; selectByMouse: true; wrapMode: TextEdit.Wrap
            text: page.events.length ? page.events.map(page.event).join("\n") : i18n("None")
        }
        Kirigami.Heading { level: 4; text: i18n("Plasmatile errors in the last hour"); Layout.topMargin: Kirigami.Units.largeSpacing }
        QQC2.TextArea {
            id: failures
            Layout.fillWidth: true; readOnly: true; selectByMouse: true; wrapMode: TextEdit.Wrap
            text: page.errors.length ? page.errors.join("\n") : i18n("None")
        }
        RowLayout {
            Layout.topMargin: Kirigami.Units.largeSpacing
            QQC2.Button { icon.name: "edit-copy"; text: i18n("Copy log"); onClicked: page.copyLog() }
            QQC2.Button { icon.name: "edit-clear-history"; text: i18n("Clear log"); onClicked: page.clearLog() }
        }
    }
}
