// SPDX-License-Identifier: GPL-3.0-or-later
// Camera indicator: "active" while a camera is recording
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.pipewire.monitor as Monitor
TrayModule {
    id: m
    pluginName: "org.kde.plasma.cameraindicator"; title: i18n("Camera indicator")
    // Nothing to show in a popup: the tooltip says whether a camera is in use
    tip: inUse ? i18n("A camera is in use") : i18n("No camera is in use")
    readonly property var mon: Monitor.MediaMonitor { role: Monitor.MediaRole.Camera }
    // Many programs (browsers, Discord) read the camera directly, which PipeWire does not see.
    // Capturing programs map the video buffers into their memory; libcamera programs (plasma-camera) instead also hold /dev/media.
    property bool direct: false
    property bool present: false     // is there a camera at all
    readonly property bool inUse: direct || mon.runningCount > 0
    readonly property P5Support.DataSource probe: P5Support.DataSource {
        engine: "executable"; interval: 2000
        // only the maps of processes that have a camera open are read: scanning all maps is expensive
        connectedSources: ["ls /dev/video* >/dev/null 2>&1 && echo found; for p in $(find /proc/[0-9]*/fd -lname '/dev/video*' 2>/dev/null | cut -d/ -f3 | sort -u); do if grep -qs ' /dev/video' /proc/$p/maps || find /proc/$p/fd -lname '/dev/media*' 2>/dev/null | grep -q .; then echo 1; break; fi; done"]
        onNewData: (source, data) => {
            const out = data.stdout.split("\n")
            m.present = out.indexOf("found") >= 0
            m.direct = out.indexOf("1") >= 0
        }
    }
    icon: inUse ? "camera-on-symbolic" : !mon.detectionAvailable ? "network-disconnect-symbolic"
        : mon.idleCount > 0 ? "camera-ready-symbolic" : "camera-off-symbolic"
    canAuto: true
    status: inUse ? PlasmaCore.Types.ActiveStatus : present || mon.idleCount > 0 ? PlasmaCore.Types.PassiveStatus : PlasmaCore.Types.HiddenStatus
    tint: inUse ? "positive" : ""
}
