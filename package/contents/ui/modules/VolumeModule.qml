// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.private.volume
import org.kde.plasma.core as PlasmaCore
TrayModule {
    id: m
    pluginName: "org.kde.plasma.volume"; title: i18n("Volume")
    popup: ""   // permanently part of the overview
    readonly property var sink: PreferredDevice.sink
    icon: sink && sink.name !== "auto_null" ? AudioIcon.forVolume(Math.round(sink.volume / PulseAudio.NormalVolume * 100), sink.muted, "") : AudioIcon.forVolume(0, true, "")
    function middle() { GlobalService.globalMuteSinks() }
    function wheel(delta) { if (delta > 0) GlobalService.volumeUp(); else if (delta < 0) GlobalService.volumeDown() }
}
