// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.networkmanagement as PlasmaNM
TrayModule {
    pluginName: "org.kde.plasma.networkmanagement"; title: i18n("Networks")
    popup: "applets/networkmanagement/NetworkPopup.qml"
    readonly property var netStatus: PlasmaNM.NetworkStatus {}
    readonly property var devs: PlasmaNM.AvailableDevices {}
    readonly property var handler: PlasmaNM.Handler {}
    readonly property var iconProvider: PlasmaNM.ConnectionIcon { connectivity: netStatus.connectivity }
    icon: iconProvider.connectionIcon + "-symbolic"
    function middle() {
        if (!(devs.modemDeviceAvailable || devs.wirelessDeviceAvailable)) return
        const on = !PlasmaNM.Configuration.airplaneModeEnabled
        handler.enableAirplaneMode(on); PlasmaNM.Configuration.airplaneModeEnabled = on
    }
}
