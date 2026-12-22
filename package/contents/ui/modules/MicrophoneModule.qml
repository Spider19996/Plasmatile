// SPDX-License-Identifier: GPL-3.0-or-later
// Microphone indicator: "active" while a program is recording
import QtQuick
import QtQml.Models
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.volume

TrayModule {
    id: m
    pluginName: "plasmatile.microphone"; title: i18n("Microphone indicator")
    readonly property var source: PreferredDevice.source
    readonly property bool muted: !!source && source.muted
    // own icons: theme microphones are partly off-centre (Slot-Icons) or carry extras
    icon: Qt.resolvedUrl(muted ? "../icons/mic-muted-symbolic.svg" : "../icons/mic-symbolic.svg")
    canAuto: true
    status: users.count > 0 ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
    tint: muted ? "negative" : users.count > 0 ? "positive" : ""
    // Left and middle click mute; hovering lists the recording programs
    function activate() { if (source) source.muted = !source.muted }
    function middle() { activate() }
    property var names: []
    tip: names.length ? names.join("\n") : i18n("No program is recording.")
    function collect() {
        const all = []
        for (let i = 0; i < users.count; i++) { const o = users.objectAt(i); if (o && all.indexOf(o.name) < 0) all.push(o.name) }
        names = all
    }
    // Recordings of real programs (without virtual and paused streams)
    readonly property Instantiator users: Instantiator {
        model: PulseObjectFilterModel {
            filters: [ { role: "VirtualStream", value: false }, { role: "Corked", value: false } ]
            sourceModel: SourceOutputModel {}
        }
        delegate: QtObject {
            required property var model
            readonly property string name: (model.Client ? model.Client.name : model.Name) || ""
            onNameChanged: m.collect()
        }
        onObjectAdded: m.collect()
        onObjectRemoved: m.collect()
    }
}
