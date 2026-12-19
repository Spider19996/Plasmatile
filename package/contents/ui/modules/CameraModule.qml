// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.pipewire.monitor as Monitor
TrayModule {
    pluginName: "org.kde.plasma.cameraindicator"; title: "Kameraanzeige"
    popup: "applets/cameraindicator/CameraPopup.qml"
    icon: !mon.detectionAvailable ? "network-disconnect-symbolic" : mon.idleCount > 0 && mon.runningCount === 0 ? "camera-ready-symbolic"
        : mon.runningCount > 0 ? "camera-on-symbolic" : "camera-off-symbolic"
    // "active" only while in use, so that "show only when needed" works
    status: mon.runningCount > 0 ? PlasmaCore.Types.ActiveStatus : mon.idleCount > 0 ? PlasmaCore.Types.PassiveStatus : PlasmaCore.Types.HiddenStatus
    readonly property var mon: Monitor.MediaMonitor { role: Monitor.MediaRole.Camera }
}
