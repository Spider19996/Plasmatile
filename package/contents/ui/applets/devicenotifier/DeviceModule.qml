// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.core as PlasmaCore
import "native"
import "../../modules"
TrayModule {
    pluginName: "org.kde.plasma.devicenotifier"; title: i18n("Disks & devices")
    popup: "applets/devicenotifier/DevicePopup.qml"
    readonly property var filter: DeviceFilterControl { filterType: DeviceFilterControl.Removable }
    icon: (filter.lastUdi !== "" && filter.lastIcon !== "kdeconnect" ? filter.lastIcon : "device-notifier") + "-symbolic"
    canAuto: true
    status: filter.deviceCount > 0 ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
}
