// SPDX-License-Identifier: GPL-3.0-or-later
// Menu of the power options (configured only in unlocked mode: SessionSettings.qml)
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    readonly property real popupHeight: items.implicitHeight + Kirigami.Units.smallSpacing * 2    // only as high as needed
    implicitHeight: popupHeight
    SessionActions { id: actions }
    SessionItems {
        id: items
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Kirigami.Units.smallSpacing }
        height: implicitHeight
        actions: actions
        view: Plasmoid.configuration.sessionView
    }
}
