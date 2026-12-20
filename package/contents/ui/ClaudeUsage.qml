// SPDX-License-Identifier: GPL-3.0-or-later
// Plan usage of the Claude desktop app. The app lists it in its tray menu ("...: 29 % · ..."),
// so it is read from there: no login data, no network request.
import QtQuick

QtObject {
    id: usage
    required property var backend
    property var sni: null        // tray entry of the app, null while it is not running
    property var lines: []        // menu lines that contain a percentage
    property int percent: -1      // first one: the 5-hour limit
    property int week: -1         // second one: the weekly limit (all models)
    readonly property string source: sni ? sni.source : ""
    function read() {
        if (!source || !backend) return
        backend.fetchMenu(source, items => {
            const found = (items || []).map(e => e.label).filter(l => /\d\s*%/.test(l))
            usage.lines = found
            const value = i => found.length > i ? parseInt(found[i].match(/(\d+)\s*%/)[1]) : -1
            usage.percent = value(0)
            usage.week = value(1)
        })
    }
    onSourceChanged: { lines = []; percent = -1; week = -1; read() }
    readonly property Timer timer: Timer { interval: 60000; repeat: true; running: usage.source !== ""; onTriggered: usage.read() }
}
