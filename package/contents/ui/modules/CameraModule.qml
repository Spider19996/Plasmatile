// SPDX-License-Identifier: GPL-3.0-or-later
// Camera indicator: "active" while a camera is recording
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.pipewire.monitor as Monitor
TrayModule {
    id: m
    pluginName: "org.kde.plasma.cameraindicator"; title: "Kameraanzeige"
    popup: "applets/cameraindicator/CameraPopup.qml"
    readonly property var mon: Monitor.MediaMonitor { role: Monitor.MediaRole.Camera }
    // Many programs (browsers, Discord) read the camera directly, which PipeWire does not see.
    // A streaming USB camera switches its video interface (class 0e) to an alternate setting > 0.
    property bool direct: false
    readonly property bool inUse: direct || mon.runningCount > 0
    readonly property P5Support.DataSource usb: P5Support.DataSource {
        engine: "executable"; interval: 2000
        connectedSources: ["for i in /sys/class/video4linux/video*/device/../*:*; do grep -qs 0e $i/bInterfaceClass && grep -qsv '^ *0$' $i/bAlternateSetting && echo 1 && break; done"]
        onNewData: (source, data) => m.direct = data.stdout.trim() === "1"
    }
    icon: inUse ? "camera-on-symbolic" : !mon.detectionAvailable ? "network-disconnect-symbolic"
        : mon.idleCount > 0 ? "camera-ready-symbolic" : "camera-off-symbolic"
    status: inUse ? PlasmaCore.Types.ActiveStatus : mon.idleCount > 0 ? PlasmaCore.Types.PassiveStatus : PlasmaCore.Types.HiddenStatus
    highlight: inUse
}
