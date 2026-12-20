// SPDX-License-Identifier: GPL-3.0-or-later
// Popup of the KDE Connect module: the list of connected devices from KDE's plasmoid
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kdeconnect as KDEConnect

Item {
    // only as high as the devices need; without one, room for the hint
    readonly property real popupHeight: full.listHeight > 0 ? Math.min(full.listHeight + Kirigami.Units.smallSpacing * 2, Kirigami.Units.gridUnit * 32)
                                                            : Kirigami.Units.gridUnit * 12
    implicitHeight: popupHeight
    FullRepresentation {
        id: full
        anchors.fill: parent
        devicesModel: KDEConnect.DevicesModel { displayFilter: KDEConnect.DevicesModel.Paired }
    }
}
