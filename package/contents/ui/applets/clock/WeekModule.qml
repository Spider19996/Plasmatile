// SPDX-License-Identifier: GPL-3.0-or-later
// Calendar week as its own icon; a click opens the calendar
import QtQuick
import "../../modules"

TrayModule {
    pluginName: "plasmatile.week"; title: i18n("Week number")
    icon: "view-calendar-week"
    popup: "applets/clock/ClockPopup.qml"
    face: "applets/clock/WeekFace.qml"
}
