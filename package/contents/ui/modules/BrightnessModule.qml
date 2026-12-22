// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.workspace.dbus as DBus
import org.kde.plasma.private.brightnesscontrolplugin
TrayModule {
    pluginName: "org.kde.plasma.brightness"; title: i18n("Brightness & color")
    popup: ""   // permanently part of the overview
    readonly property var nl: DBus.Properties {
        busType: DBus.BusType.Session; service: "org.kde.KWin.NightLight"; path: "/org/kde/KWin/NightLight"; iface: "org.kde.KWin.NightLight"
        readonly property bool enabled: Boolean(properties.enabled)
        readonly property bool running: Boolean(properties.running)
        readonly property bool daylight: Boolean(properties.daylight)
        readonly property int currentTemperature: Number(properties.currentTemperature)
    }
    readonly property var screen: ScreenBrightnessControl { isSilent: true }
    readonly property var keyboard: KeyboardBrightnessControl { isSilent: true }
    icon: (!nl.enabled ? "brightness-high" : !nl.running ? "redshift-status-off" : nl.currentTemperature != 6500 ? (nl.daylight ? "redshift-status-day" : "redshift-status-on") : "brightness-high") + "-symbolic"
    // only without any brightness control does it depend on the night light
    canAuto: !screen.isBrightnessAvailable && !keyboard.isBrightnessAvailable
    status: screen.isBrightnessAvailable || keyboard.isBrightnessAvailable || (nl.running && nl.currentTemperature != 6500)
            ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
    function wheel(delta) {
        if (screen.isBrightnessAvailable) screen.adjustBrightnessStep(delta < 0 ? ScreenBrightnessControl.Decrease : ScreenBrightnessControl.Increase)
    }
}
