// SPDX-License-Identifier: GPL-3.0-or-later
// Microphone indicator: "active" while a program is recording
import QtQuick
import QtQml.Models
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.volume

TrayModule {
    id: m
    pluginName: "plasmatile.microphone"; title: i18n("Microphone indicator")
    popup: "applets/microphone/MicrophonePopup.qml"
    readonly property var source: PreferredDevice.source
    readonly property bool muted: !!source && source.muted
    // own icons: theme microphones are partly off-centre (Slot-Icons) or carry extras
    icon: Qt.resolvedUrl(muted ? "../icons/mic-muted-symbolic.svg" : "../icons/mic-symbolic.svg")
    status: users.count > 0 ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
    highlight: users.count > 0 && !muted
    function middle() { if (source) source.muted = !source.muted }
    // Recordings of real programs (without virtual and paused streams)
    readonly property Instantiator users: Instantiator {
        model: PulseObjectFilterModel {
            filters: [ { role: "VirtualStream", value: false }, { role: "Corked", value: false } ]
            sourceModel: SourceOutputModel {}
        }
        delegate: QtObject {}
    }
}
