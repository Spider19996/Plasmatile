// Modified for Plasmatile (2026).
/*
    SPDX-FileCopyrightText: 2011 Viranch Mehta <viranch.mehta@gmail.com>
    SPDX-FileCopyrightText: 2012 Jacopo De Simoi <wilderkde@gmail.com>
    SPDX-FileCopyrightText: 2014 David Edmundson <davidedmundson@kde.org>
    SPDX-FileCopyrightText: 2016 Kai Uwe Broulik <kde@privat.broulik.de>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

import org.kde.kcmutils // For KCMLauncher
import org.kde.config // KAuthorized
import "native"

Item {
    id: devicenotifier
    property bool expanded: true
    readonly property bool inPanel: false
    readonly property bool compactInPanel: false
    // Settings of the original applet (default values, in memory only)
    QtObject { id: cfg; property bool removableDevices: true; property bool nonRemovableDevices: false; property bool allDevices: false; property bool popupOnNewDevice: false }

    DeviceFilterControl {
        id: filterModel

        filterType: {
            if (cfg.allDevices) {
                return DeviceFilterControl.All
            } else if (cfg.removableDevices) {
                return DeviceFilterControl.Removable
            } else {
                return DeviceFilterControl.Unremovable
            }
        }

        onLastUdiChanged: {
            if (lastDeviceAdded) {
                if (cfg.popupOnNewDevice) {
                    filterModel.dismissUsbDeviceAddedNotification();
                    devicenotifier.expanded = true;
                }
            }
        }
    }

    Timer {
        id: popupIconTimer
        interval: 3000
        onTriggered: devicenotifier.popupIcon = ""
    }

    readonly property bool openAutomounterKcmAuthorized: KAuthorized.authorizeControlModule("device_automounter_kcm")

    
    property bool itemClicked: false
    property int currentIndex: -1
    property int mountedRemovables: 0

    property string popupIcon: ""

    signal unmountAllRequested

    // QTBUG-50380: As soon as the item gets removed from the model, all of ListView's
    // properties (count, contentHeight) pretend the delegate doesn't exist anymore
    // causing our "No devices" heading to overlap with the remaining device
    property bool isMessageHighlightAnimatorRunning: false




    FullRepresentation {
        anchors.fill: parent
        model: filterModel
        appletInterface: devicenotifier
    }

    PlasmaCore.Action {
        id: configureAction
        icon.name: "configure"
        text: i18ndc("plasma_applet_org.kde.plasma.devicenotifier", "Open auto mounter kcm", "Configure Removable Devices…")
        visible: devicenotifier.openAutomounterKcmAuthorized
        onTriggered: KCMLauncher.openSystemSettings("kcm_device_automounter")
    }

    PlasmaCore.ActionGroup {
        id: devicesGroup
    }
    readonly property list<PlasmaCore.Action> contextualActions: [
        PlasmaCore.Action {
            text: i18nd("plasma_applet_org.kde.plasma.devicenotifier", "Remove All")
            visible: filterModel.unmountableCount > 0
            onTriggered: filterModel.unmountAllRemovables()
        },
        PlasmaCore.Action {
            isSeparator: true
        },
        PlasmaCore.Action {
            text: i18nd("plasma_applet_org.kde.plasma.devicenotifier", "Removable Devices")
            icon.name: "drive-removable-media"
            checkable: true
            checked: cfg.removableDevices
            actionGroup: devicesGroup
            onTriggered: {
                if (!checked) {
                    return;
                }
                cfg.removableDevices = true;
                cfg.nonRemovableDevices = false;
                cfg.allDevices = false;
            }
        },
        PlasmaCore.Action {
            text: i18nd("plasma_applet_org.kde.plasma.devicenotifier", "Non Removable Devices")
            icon.name: "drive-harddisk"
            checkable: true
            checked: cfg.nonRemovableDevices
            actionGroup: devicesGroup
            onTriggered: {
                if (!checked) {
                    return;
                }
                cfg.removableDevices = false;
                cfg.nonRemovableDevices = true;
                cfg.allDevices = false;
            }
        },
        PlasmaCore.Action {
            text: i18nd("plasma_applet_org.kde.plasma.devicenotifier", "All Devices")
            checkable: true
            checked: cfg.allDevices
            actionGroup: devicesGroup
            onTriggered: {
                if (!checked) {
                    return;
                }
                cfg.removableDevices = false;
                cfg.nonRemovableDevices = false;
                cfg.allDevices = true;
            }
        },
        PlasmaCore.Action {
            isSeparator: true
        },
        PlasmaCore.Action {
            text: i18nd("plasma_applet_org.kde.plasma.devicenotifier", "Show popup when new device is plugged in")
            checkable: true
            checked: cfg.popupOnNewDevice
            onTriggered: {
                cfg.popupOnNewDevice = checked;
            }
        },
        PlasmaCore.Action {
            isSeparator: true
        }
    ]

    onExpandedChanged: {
        filterModel.isVisible = devicenotifier.expanded;
        popupEventSlot(devicenotifier.expanded);
    }

    Component.onCompleted: filterModel.isVisible = devicenotifier.expanded // Plasmatile: open from the start

    function popupEventSlot(popped) {
        if (!popped) {
            // reset the property that lets us remember if an item was clicked
            // (versus only hovered) for autohide purposes
            devicenotifier.itemClicked = true;
            devicenotifier.currentIndex = -1;
        }
    }

    function symbolicizeIconName(iconName) {
        const symbolicSuffix = "-symbolic";
        if (iconName.endsWith(symbolicSuffix)) {
            return iconName;
        }

        return iconName + symbolicSuffix;
    }
}
