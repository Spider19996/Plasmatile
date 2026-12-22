// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

TrayModule {
    pluginName: "org.kde.kdeconnect"; title: "KDE Connect"
    popup: "applets/kdeconnect/KdeConnectPopup.qml"
    readonly property Loader devices: Loader { source: "../applets/kdeconnect/KdeConnectDevices.qml" }
    icon: "kdeconnect-tray-symbolic"
    // Battery on the icon: of the chosen device, else of the first one that reports it
    readonly property var found: devices.item ? devices.item.list : []
    readonly property var shown: {
        const want = Plasmoid.configuration.kdeBattery
        return want === "off" ? null : found.find(d => d.charge >= 0 && (want === "" || d.id === want)) || null
    }
    readonly property int battery: shown ? shown.charge : -1
    readonly property bool charging: !!shown && shown.charging
    tip: found.filter(d => d.charge >= 0).map(d => d.name + ": " + d.charge + " %").join("\n")
    // hidden without KDE Connect, "passive" while no device is reachable
    canAuto: true
    status: devices.status === Loader.Error ? PlasmaCore.Types.HiddenStatus
          : devices.item && devices.item.count > 0 ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
}
