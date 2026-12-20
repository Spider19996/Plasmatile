// SPDX-License-Identifier: GPL-3.0-or-later
// Reachable devices and their battery; own file so that Plasmatile still loads without KDE Connect
import QtQuick
import QtQml.Models
import org.kde.kdeconnect as KDEConnect

QtObject {
    id: root
    property var list: []   // [{ id, name, charge (-1 = unknown), charging }]
    readonly property int count: makers.count

    function collect() {
        const l = []
        for (let i = 0; i < makers.count; i++) {
            const o = makers.objectAt(i)
            if (o) l.push({ id: o.model.deviceId, name: o.model.name, charge: o.battery.available ? o.battery.charge : -1, charging: o.battery.charging })
        }
        list = l
    }

    readonly property Instantiator makers: Instantiator {
        model: KDEConnect.DevicesModel { displayFilter: KDEConnect.DevicesModel.Paired | KDEConnect.DevicesModel.Reachable }
        delegate: QtObject {
            id: entry
            required property var model
            readonly property var device: KDEConnect.DeviceDbusInterfaceFactory.create(model.deviceId)
            readonly property Battery battery: Battery {
                device: entry.device
                onAvailableChanged: Qt.callLater(root.collect)
                onChargeChanged: Qt.callLater(root.collect)
                onChargingChanged: Qt.callLater(root.collect)
            }
        }
        onObjectAdded: Qt.callLater(root.collect)
        onObjectRemoved: Qt.callLater(root.collect)
    }
}
