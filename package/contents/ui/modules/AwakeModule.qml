// SPDX-License-Identifier: GPL-3.0-or-later
// Keep awake as a standalone element (icon, tile or section)
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.batterymonitor
TrayModule {
    pluginName: "plasmatile.awake"; title: i18n("Keep awake")
    popup: ""   // Details like the tile
    readonly property var inh: InhibitionControl {}
    icon: "system-suspend-inhibited-symbolic"
    canAuto: true
    status: inh.isManuallyInhibited ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
}
