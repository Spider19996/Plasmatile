// SPDX-License-Identifier: GPL-3.0-or-later
// Calm button background without a frame: slightly tinted rounded area; "on" in the accent colour
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    property Item button: parent
    property bool on: false
    radius: Kirigami.Units.largeSpacing
    color: on ? Qt.alpha(Kirigami.Theme.highlightColor, button && button.hovered ? 0.38 : 0.28)
              : Qt.alpha(Kirigami.Theme.textColor, button && button.pressed ? 0.16 : button && button.hovered ? 0.12 : 0.065)
    Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
}
