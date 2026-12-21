// Modified for Plasmatile (2026).
/*
    SPDX-FileCopyrightText: 2013-2014 Jan Grulich <jgrulich@redhat.com>
    SPDX-FileCopyrightText: 2014-2015 David Rosca <nowrep@gmail.com>
    SPDX-FileCopyrightText: 2024 ivan tkachenko <me@ratijas.tk>

    SPDX-License-Identifier: LGPL-2.1-only OR LGPL-3.0-only OR LicenseRef-KDE-Accepted-LGPL
*/

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.bluezqt as BluezQt
import org.kde.kcmutils as KCMUtils
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.bluetooth as PlasmaBt

Item {
    id: root
    property bool expanded: true
    QtObject { id: cfg; property bool showNumberOfConnectedDevices: false }

    readonly property alias addDeviceAction: addDeviceAction
    readonly property alias toggleBluetoothAction: toggleBluetoothAction
    readonly property alias toggleBadgeAction: toggleBadgeAction
    readonly property alias configureAction: configureAction


    readonly property real popupHeight: full.wantedHeight
    implicitHeight: popupHeight

    FullRepresentation {
        id: full
        anchors.fill: parent
        plasmoidItem: root
        addDeviceAction: root.addDeviceAction
        toggleBluetoothAction: root.toggleBluetoothAction
        toggleBadgeAction: root.toggleBadgeAction
        configureAction: root.configureAction
    }

    function setBluetoothEnabled(enable: bool): void {
        BluezQt.Manager.bluetoothBlocked = !enable;

        BluezQt.Manager.adapters.forEach(adapter => {
            adapter.powered = enable;
        });
    }

    readonly property list<PlasmaCore.Action> contextualActions: [
        PlasmaCore.Action {
            id: toggleBluetoothAction
            text: i18ndc("plasma_applet_org.kde.plasma.bluetooth", "@option:check", "Enable Bluetooth")
            icon.name: "preferences-system-bluetooth-symbolic"
            priority: PlasmaCore.Action.LowPriority
            checkable: true
            checked: BluezQt.Manager.bluetoothOperational
            visible: BluezQt.Manager.bluetoothBlocked || BluezQt.Manager.adapters.length > 0
            onTriggered: checked => {
                root.setBluetoothEnabled(checked);
            }
        },
        PlasmaCore.Action {
            id: addDeviceAction
            text: i18ndc("plasma_applet_org.kde.plasma.bluetooth", "@action:button", "Pair Device…")
            icon.name: "list-add-symbolic"
            priority: PlasmaCore.Action.HighPriority
            visible: !BluezQt.Manager.bluetoothBlocked
            onTriggered: checked => PlasmaBt.LaunchApp.launchWizard()
        },
        PlasmaCore.Action {
            id: toggleBadgeAction
            text: i18ndc("plasma_applet_org.kde.plasma.bluetooth", "@item:inmenu", "Show badge with number of connected devices")
            icon.name: "draw-number-symbolic"
            checkable: true
            checked: cfg.showNumberOfConnectedDevices
            onTriggered: checked => {
                cfg.showNumberOfConnectedDevices = checked;
            }
        },
        PlasmaCore.Action {
            id: configureAction
            text: i18ndc("plasma_applet_org.kde.plasma.bluetooth", "@action:inmenu", "Configure &Bluetooth…")
            icon.name: "configure-symbolic"
            onTriggered: checked => KCMUtils.KCMLauncher.openSystemSettings("kcm_bluetooth")
        }
    ]

}
