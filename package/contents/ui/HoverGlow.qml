// SPDX-License-Identifier: GPL-3.0-or-later
// Soft light behind whatever is under the pointer in the panel (icons, time, date)
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    property bool on: false
    z: -1
    radius: Kirigami.Units.cornerRadius
    color: Qt.alpha(Kirigami.Theme.textColor, 0.16)
    opacity: on ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
}
