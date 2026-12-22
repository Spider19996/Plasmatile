// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.bluezqt as BluezQt
import org.kde.plasma.core as PlasmaCore
TrayModule {
    pluginName: "org.kde.plasma.bluetooth"; title: "Bluetooth"
    popup: "applets/bluetooth/BluetoothPopup.qml"
    canAuto: true
    status: BluezQt.Manager.bluetoothOperational ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
    icon: BluezQt.Manager.connectedDevices.length > 0 ? "network-bluetooth-activated-symbolic"
        : !BluezQt.Manager.bluetoothOperational ? "network-bluetooth-inactive-symbolic" : "network-bluetooth-symbolic"
    function middle() {
        const on = !BluezQt.Manager.bluetoothOperational
        BluezQt.Manager.bluetoothBlocked = !on
        BluezQt.Manager.adapters.forEach(a => { a.powered = on })
    }
}
