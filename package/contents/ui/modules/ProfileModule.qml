// SPDX-License-Identifier: GPL-3.0-or-later
// Power profile as a standalone element (icon, tile or section)
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.battery
import org.kde.plasma.private.batterymonitor
TrayModule {
    pluginName: "plasmatile.profile"; title: i18n("Power profile")
    popup: ""   // Details like the tile
    readonly property var batt: BatteryControlModel {}
    readonly property var prof: PowerProfilesControl {}
    // on devices with a battery this icon also shows the battery
    icon: (batt.hasBatteries ? "battery-full" : "speedometer") + "-symbolic"
    canAuto: true
    status: (!prof.isInDefaultPowerProfile
             || (batt.hasCumulative && (batt.state === BatteryControlModel.Discharging || batt.state === BatteryControlModel.Charging)))
            ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
}
