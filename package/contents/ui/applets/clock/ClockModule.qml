// SPDX-License-Identifier: GPL-3.0-or-later
// Clock with calendar (from KDE's "Digital Clock" and "Analog Clock")
import QtQuick
import "../../modules"

TrayModule {
    pluginName: "org.kde.plasma.digitalclock"; title: i18n("Clock / Date")
    icon: "clock"
    popup: "applets/clock/ClockPopup.qml"
    face: "applets/clock/ClockFace.qml"
}
