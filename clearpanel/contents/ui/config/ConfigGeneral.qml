// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import ".."

KCM.SimpleKCM {
    id: page
    property alias cfg_followPlasmatile: follow.checked
    property alias cfg_panelOutline: outline.checked
    property string cfg_panelOutlineColor
    property int cfg_panelOutlineWidth
    property alias cfg_panelClear: clear.checked
    property alias cfg_panelClearLines: lines.checked
    property alias cfg_panelClearFlip: flip.checked
    property alias cfg_panelClearFree: free.checked

    ColumnLayout {
        QQC2.CheckBox { id: follow; text: i18n("Take the settings from Plasmatile on the same monitor") }
        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: follow.checked
            text: i18n("If there is a Plasmatile on the same monitor, its settings for the panel apply instead of these.")
        }
        QQC2.CheckBox { id: flip; text: i18n("Task manager: line on the other side") }
        QQC2.CheckBox { id: outline; text: i18n("Outline around the panel") }
        OutlineSettings {
            Layout.leftMargin: Kirigami.Units.gridUnit
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            visible: outline.checked
            value: page.cfg_panelOutlineColor
            lineWidth: page.cfg_panelOutlineWidth
            strong: clear.checked && lines.checked
            onChosen: v => page.cfg_panelOutlineColor = v
            onWidthChosen: w => page.cfg_panelOutlineWidth = w
        }
        QQC2.CheckBox { id: clear; text: i18n("Fully transparent panel") }
        QQC2.CheckBox {
            id: lines
            Layout.leftMargin: Kirigami.Units.gridUnit
            enabled: clear.checked
            text: i18n("Task manager: only the line, no background")
        }
        QQC2.CheckBox {
            id: free
            Layout.leftMargin: Kirigami.Units.gridUnit
            enabled: clear.checked
            text: i18n("Not while it lies over a window")
            QQC2.ToolTip.text: i18n("A panel that is always visible stays transparent. A panel that hides or dodges windows gets its background back while it lies over a window.")
            QQC2.ToolTip.visible: hovered
        }
    }
}
