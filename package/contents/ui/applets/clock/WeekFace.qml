// SPDX-License-Identifier: GPL-3.0-or-later
// Calendar week as an icon: number on a calendar sheet
import QtQuick
import org.kde.plasma.clock
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Item {
    id: face
    property real cell: 22
    property real across: 40
    property bool vertical: false
    readonly property bool wide: false
    implicitWidth: cell; implicitHeight: cell
    // ISO 8601: the week belongs to the year that contains its Thursday
    function isoWeek(date) {
        const d = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()))
        d.setUTCDate(d.getUTCDate() + 4 - (d.getUTCDay() || 7))
        return Math.ceil(((d - Date.UTC(d.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7)
    }
    readonly property int week: isoWeek(clock.dateTime)
    Clock { id: clock }

    Rectangle {
        id: sheet
        anchors.centerIn: parent
        width: Math.min(face.width, face.height) - 2; height: width
        radius: 3
        color: "transparent"
        border.width: Math.max(1, Math.round(width / 16))
        border.color: Kirigami.Theme.textColor
        Rectangle { width: parent.width; height: Math.max(3, parent.height * 0.2); radius: parent.radius; color: parent.border.color }
        PlasmaComponents.Label {
            anchors { centerIn: parent; verticalCenterOffset: sheet.height * 0.09 }
            text: face.week
            font.pixelSize: Math.max(7, sheet.height * 0.6)
            font.bold: true
        }
    }
    HoverHandler { id: hover }
    PlasmaComponents.ToolTip { visible: hover.hovered; text: "Kalenderwoche " + face.week }
}
