// SPDX-License-Identifier: GPL-3.0-or-later
// Countdown: freely set; at the end a notification that stays until acknowledged, ringing if wanted
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import "../shared"

TrayModule {
    id: timer
    pluginName: "plasmatile.timer"
    title: i18n("Timer")
    icon: "chronometer"
    view: "sections/TimerPopup.qml"
    opensView: true

    // end time in ms, kept in the settings so that a restart of the shell does not lose the timer
    readonly property real end: Number(Plasmoid.configuration.timerEnd) || 0
    property int left: 0        // seconds
    readonly property bool running: end > 0
    onRunningChanged: SharedSettings.setTimer(timer, running)
    Component.onCompleted: SharedSettings.setTimer(timer, running)
    Component.onDestruction: SharedSettings.setTimer(timer, false)

    canAuto: true
    status: running ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
    tileOn: running
    tileLabel: running ? clock(left) : title
    badge: !running ? "" : left < 3600 ? clock(left) : Math.floor(left / 3600) + "h"
    tip: running ? i18n("%1 left", clock(left)) : ""

    function two(n) { return (n < 10 ? "0" : "") + n }
    function clock(s) {
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60
        return h > 0 ? h + ":" + two(m) + ":" + two(s % 60) : m + ":" + two(s % 60)
    }

    function start(seconds) {
        if (seconds <= 0) return
        left = seconds
        Plasmoid.configuration.timerEnd = String(Date.now() + seconds * 1000)
    }
    function stop() { Plasmoid.configuration.timerEnd = "" }

    function tick() {
        if (!running) return
        left = Math.max(0, Math.ceil((end - Date.now()) / 1000))
        if (left === 0) { stop(); finish() }
    }

    function quote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }

    // Critical notifications stay until closed; notify-send waits for that, then the ringing ends
    // (at the latest after five minutes, should the shell go away in between)
    property int alarms: 0
    function finish() {
        const ring = Plasmoid.configuration.timerSound
            ? "( i=0; while [ $i -lt 100 ]; do pw-play /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga || break; sleep 1; i=$((i+1)); done ) & p=$!; " : ""
        alarm.connectSource(ring + "notify-send -a Plasmatile -i chronometer -u critical -A " + quote("ok=" + i18n("OK")) + " -- "
            + quote(i18n("Timer finished")) + " " + quote(i18n("The time is up.")) + (ring ? "; kill $p" : "") + " # " + (alarms++))
    }

    readonly property P5Support.DataSource alarm: P5Support.DataSource {
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }
    readonly property Timer ticker: Timer {
        interval: 500; repeat: true; triggeredOnStart: true
        running: timer.running
        onTriggered: timer.tick()
    }
}
