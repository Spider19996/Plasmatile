// SPDX-License-Identifier: GPL-3.0-or-later
// Clock in the panel: digital (time, date below) or analog; countdown while a timer is running
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.clock
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Item {
    id: face
    property real cell: 22       // size of one icon
    property real across: 40     // thickness of the panel
    property bool vertical: false
    property bool open: false     // the popup is open: the clock lights up and pulses once
    property var timer: null      // running timer: remaining time instead of the clock (the time moves below)
    readonly property bool analog: Plasmoid.configuration.clockAnalog && !timer
    readonly property bool wide: !analog   // digital: across all rows of the panel
    readonly property bool showDate: Plasmoid.configuration.clockShowDate && across >= 30
    implicitWidth: analog ? (vertical ? cell : across) : vertical ? across : text.implicitWidth + Kirigami.Units.smallSpacing * 2
    implicitHeight: analog ? (vertical ? across : cell) : vertical ? text.implicitWidth + Kirigami.Units.smallSpacing * 2 : across

    // Part under a point of the item: time and date have their own click actions
    function partAt(item, x, y) {
        return !analog && showDate && text.mapFromItem(item, x, y).y >= dateLabel.y ? "date" : "clock"
    }
    property var pointer: null    // position of the mouse pointer in the panel icon, null = not on it
    readonly property string hovered: pointer ? partAt(face, pointer.x, pointer.y) : ""
    readonly property string tip: Qt.locale().toString(clock.dateTime, Locale.LongFormat)

    component Glow: Rectangle {
        property bool on: false
        z: -1
        radius: Kirigami.Units.cornerRadius
        color: Qt.alpha(Kirigami.Theme.textColor, 0.16)
        opacity: on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
    }

    Clock { id: clock; trackSeconds: Plasmoid.configuration.clockSeconds }
    // short pulse when the popup opens
    SequentialAnimation {
        id: pulse
        NumberAnimation { target: face; property: "scale"; to: 1.12; duration: 110; easing.type: Easing.OutQuad }
        NumberAnimation { target: face; property: "scale"; to: 1.0; duration: 260; easing.type: Easing.OutBack }
    }
    onOpenChanged: if (open) pulse.restart()

    Column {
        id: text
        visible: !face.analog
        anchors.centerIn: parent
        // vertical panel: rotated, bottom to top on the left, top to bottom on the right
        rotation: !face.vertical ? 0 : Plasmoid.location === PlasmaCore.Types.RightEdge ? 90 : -90
        readonly property real size: face.across * (face.showDate ? 0.42 : 0.6)
        PlasmaComponents.Label {
            x: (parent.width - width) * Plasmoid.configuration.clockAlign / 2
            readonly property string format: {
                const f = Qt.locale().timeFormat(Plasmoid.configuration.clockSeconds ? Locale.LongFormat : Locale.ShortFormat)
                return f.replace(/\s*t+$/, "")
            }
            Glow { on: face.hovered === "clock"; x: -parent.x - Kirigami.Units.smallSpacing; width: text.width + Kirigami.Units.smallSpacing * 2; height: parent.height }
            text: face.timer ? face.timer.clock(face.timer.left) : Qt.locale().toString(clock.dateTime, format)
            font.features: ({ "tnum": 1 })
            font.pixelSize: Math.max(8, text.size)
            font.bold: true
            color: face.open || face.timer ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
            Behavior on color { ColorAnimation { duration: 220 } }
        }
        PlasmaComponents.Label {
            id: dateLabel
            x: (parent.width - width) * Plasmoid.configuration.clockAlign / 2
            visible: face.showDate
            Glow { on: face.hovered === "date"; x: -parent.x - Kirigami.Units.smallSpacing; width: text.width + Kirigami.Units.smallSpacing * 2; height: parent.height }
            text: face.timer ? Qt.locale().toString(clock.dateTime, Qt.locale().timeFormat(Locale.ShortFormat).replace(/\s*t+$/, "")) : Qt.locale().toString(clock.dateTime, Qt.locale().dateFormat(Locale.ShortFormat))
            font.pixelSize: Math.max(8, text.size * 0.75)
            color: face.open ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
            Behavior on color { ColorAnimation { duration: 220 } }
        }
    }
    Glow { z: 1; visible: face.analog; on: face.hovered !== ""; anchors.centerIn: parent; width: Math.min(face.width, face.height); height: width; radius: width / 2 }
    Loader {
        anchors.centerIn: parent
        active: face.analog
        width: Math.min(face.width, face.height); height: width
        sourceComponent: AnalogFace { showSecondsHand: Plasmoid.configuration.clockSeconds }
    }
}
