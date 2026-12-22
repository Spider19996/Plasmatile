// SPDX-License-Identifier: GPL-3.0-or-later
// Plasmatile: replacement for the system tray (a containment like the original).
// The actual interface is in Shell.qml.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

ContainmentItem {
    // Horizontal panel: width follows content; vertical panel: height follows content
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    Layout.minimumWidth: vertical ? 0 : shell.implicitWidth
    Layout.preferredWidth: vertical ? -1 : Layout.minimumWidth
    Layout.minimumHeight: vertical ? shell.implicitHeight : 0
    Layout.preferredHeight: vertical ? Layout.minimumHeight : -1

    Shell {
        id: shell
        anchors.fill: parent
    }
}
