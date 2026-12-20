// SPDX-License-Identifier: GPL-3.0-or-later
// Popup of an own tile: what its command printed
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

ColumnLayout {
    property var module: null
    readonly property real popupHeight: Kirigami.Units.gridUnit * 18

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents.BusyIndicator {
            visible: !!module && module.running
            implicitHeight: Kirigami.Units.iconSizes.smallMedium; implicitWidth: implicitHeight
        }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: !module ? "" : module.running ? i18n("Running…")
                : module.exitCode <= 0 ? module.command : i18n("Failed (code %1)", module.exitCode)
        }
        PlasmaComponents.ToolButton {
            icon.name: "view-refresh"
            enabled: !!module && !module.running
            PlasmaComponents.ToolTip { text: i18n("Run again") }
            onClicked: module.run(false)
        }
        PlasmaComponents.ToolButton {
            icon.name: "edit-copy"
            PlasmaComponents.ToolTip { text: i18n("Copy") }
            onClicked: { area.selectAll(); area.copy(); area.deselect() }
        }
    }
    QQC2.ScrollView {
        Layout.fillWidth: true; Layout.fillHeight: true
        PlasmaComponents.TextArea {
            id: area
            readOnly: true
            textFormat: TextEdit.PlainText
            wrapMode: TextEdit.Wrap
            font.family: "monospace"
            text: module ? module.result : ""
        }
    }
}
