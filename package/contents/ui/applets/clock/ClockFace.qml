// SPDX-License-Identifier: GPL-3.0-or-later
// Clock in the panel: digital (time, date below), analog as an icon or analog with a large dial; countdown while a timer is running
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.clock
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "../.."

Item {
    id: face
    property real cell: 22       // size of one icon
    property real across: 40     // thickness of the panel
    property bool vertical: false
    property bool open: false     // the popup is open: the clock lights up and pulses once
    property var timer: null      // running timer: remaining time instead of the clock (the time moves below)
    readonly property bool analog: Plasmoid.configuration.clockAnalog && !timer
    readonly property bool dial: analog && Plasmoid.configuration.clockLarge   // large dial with the date in it
    readonly property bool wide: !analog || dial   // across all rows of the panel
    readonly property bool showDate: Plasmoid.configuration.clockShowDate && across >= 30
    // date upright beside the dial instead of in it: 0 = in the dial, 1 = left, 2 = right
    readonly property int datePlace: dial && showDate ? Plasmoid.configuration.clockDatePlace : 0
    readonly property real strip: datePlace ? Math.ceil(sideDate.implicitHeight) + 3 : 0
    readonly property real dialWidth: vertical ? across : strip + Math.max(across * 2.1, dialLoader.item ? dialLoader.item.wantedWidth : 0)
    implicitWidth: dial ? Math.ceil(dialWidth) : analog ? (vertical ? cell : across) : vertical ? across : text.implicitWidth + Kirigami.Units.smallSpacing * 2
    // vertical panel: upright dial, lying down only if the panel is wide enough for that
    implicitHeight: dial ? (!vertical ? across : Math.round(across >= 120 ? (across - strip) / 2.1 : (across - strip) * (showDate && !datePlace ? 1.7 : 1.4))) : analog ? (vertical ? across : cell) : vertical ? text.implicitWidth + Kirigami.Units.smallSpacing * 2 : across

    // Part under a point of the item: time and date have their own click actions
    function partAt(item, x, y) {
        if (datePlace) {
            const px = face.mapFromItem(item, x, y).x
            return (datePlace === 1 ? px < strip : px >= width - strip) ? "date" : "clock"
        }
        if (dial) {
            // the dial fills this item: compare with the position of the date, plus a small margin
            const d = dialLoader.item ? dialLoader.item.dateItem : null, p = face.mapFromItem(item, x, y)
            return d && showDate && p.x >= d.x - 3 && p.x <= d.x + d.width + 3 && p.y >= d.y - 2 && p.y <= d.y + d.height + 2 ? "date" : "clock"
        }
        return !analog && showDate && text.mapFromItem(item, x, y).y >= dateLabel.y ? "date" : "clock"
    }
    property var pointer: null    // position of the mouse pointer in the panel icon, null = not on it
    readonly property string hovered: pointer ? partAt(face, pointer.x, pointer.y) : ""
    readonly property string tip: Qt.locale().toString(clock.dateTime, Locale.LongFormat)

    Clock { id: clock; trackSeconds: Plasmoid.configuration.clockSeconds }
    // short pulse when the popup opens: only the part that was clicked, time or date
    property real timeScale: 1
    property real dateScale: 1
    component Pulse: SequentialAnimation {
        id: pulse
        required property string part
        NumberAnimation { target: face; property: pulse.part; to: 1.12; duration: 110; easing.type: Easing.OutQuad }
        NumberAnimation { target: face; property: pulse.part; to: 1.0; duration: 260; easing.type: Easing.OutBack }
    }
    Pulse { id: timePulse; part: "timeScale" }
    Pulse { id: datePulse; part: "dateScale" }
    onOpenChanged: if (open) (hovered === "date" ? datePulse : timePulse).restart()

    Column {
        id: text
        visible: !face.analog
        anchors.centerIn: parent
        // vertical panel: rotated, bottom to top on the left, top to bottom on the right
        rotation: !face.vertical ? 0 : Plasmoid.location === PlasmaCore.Types.RightEdge ? 90 : -90
        readonly property real size: face.across * (face.showDate ? 0.42 : 0.6)
        PlasmaComponents.Label {
            scale: face.timeScale
            x: (parent.width - width) * Plasmoid.configuration.clockAlign / 2
            readonly property string format: {
                const f = Qt.locale().timeFormat(Plasmoid.configuration.clockSeconds ? Locale.LongFormat : Locale.ShortFormat)
                return f.replace(/\s*t+$/, "")
            }
            HoverGlow { on: face.hovered === "clock"; x: -parent.x - Kirigami.Units.smallSpacing; width: text.width + Kirigami.Units.smallSpacing * 2; height: parent.height }
            text: face.timer ? face.timer.clock(face.timer.left) : Qt.locale().toString(clock.dateTime, format)
            font.features: ({ "tnum": 1 })
            font.pixelSize: Math.max(8, text.size)
            font.bold: true
            color: face.open || face.timer ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
            Behavior on color { ColorAnimation { duration: 220 } }
        }
        PlasmaComponents.Label {
            id: dateLabel
            scale: face.dateScale
            x: (parent.width - width) * Plasmoid.configuration.clockAlign / 2
            visible: face.showDate
            HoverGlow { on: face.hovered === "date"; x: -parent.x - Kirigami.Units.smallSpacing; width: text.width + Kirigami.Units.smallSpacing * 2; height: parent.height }
            text: face.timer ? Qt.locale().toString(clock.dateTime, Qt.locale().timeFormat(Locale.ShortFormat).replace(/\s*t+$/, "")) : Qt.locale().toString(clock.dateTime, Qt.locale().dateFormat(Locale.ShortFormat))
            font.pixelSize: Math.max(8, text.size * 0.75)
            font.bold: Plasmoid.configuration.clockDateBold && !face.timer   // with a timer the time stands here
            color: face.open ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
            Behavior on color { ColorAnimation { duration: 220 } }
        }
    }
    HoverGlow { z: 1; visible: face.analog && !face.dial; on: face.hovered !== ""; anchors.centerIn: parent; width: Math.min(face.width, face.height); height: width; radius: width / 2 }
    HoverGlow { visible: face.dial; on: face.hovered === "clock"; anchors.fill: dialLoader; radius: dialLoader.item && dialLoader.item.cut || Kirigami.Units.cornerRadius }
    Loader {
        anchors.centerIn: parent
        active: face.analog && !face.dial
        width: Math.min(face.width, face.height); height: width
        scale: face.timeScale
        sourceComponent: AnalogFace { showSecondsHand: Plasmoid.configuration.clockSeconds }
    }
    Loader {
        id: dialLoader
        anchors { fill: parent; leftMargin: face.datePlace === 1 ? face.strip : 0; rightMargin: face.datePlace === 2 ? face.strip : 0 }
        active: face.dial
        sourceComponent: DialFace {
            time: clock.dateTime
            showSeconds: Plasmoid.configuration.clockSeconds
            showDate: face.showDate && !face.datePlace
            octagon: Plasmoid.configuration.clockOctagon
            frame: Plasmoid.configuration.clockFrame
            boldDate: Plasmoid.configuration.clockDateBold
            timeScale: face.timeScale
            dateScale: face.dateScale
            dateHovered: face.hovered === "date"
            color: face.open ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
            Behavior on color { ColorAnimation { duration: 220 } }
        }
    }
    // Date beside the dial: turned upright, as large as the height allows; two lines if one would get too small
    PlasmaComponents.Label {
        id: sideDate
        visible: face.datePlace > 0 && face.height > 0
        readonly property string weekday: dialLoader.item ? dialLoader.item.weekday : ""
        readonly property string dayMonth: dialLoader.item ? dialLoader.item.dayMonth : ""
        // room along the text: leaves space for the light under the pointer and for the pulse
        readonly property real room: !face.vertical ? face.across * 0.8 : face.across * (face.across >= 120 ? 0.32 : 0.88)
        readonly property real oneLine: Math.min(face.across * 0.2, room / Math.max(1, oneMetrics.advanceWidth) * 100)
        readonly property bool two: oneLine < 9
        TextMetrics { id: oneMetrics; font.family: sideDate.font.family; font.bold: sideDate.font.bold; font.pixelSize: 100; text: sideDate.weekday + " " + sideDate.dayMonth }
        TextMetrics { id: twoMetrics; font.family: sideDate.font.family; font.bold: sideDate.font.bold; font.pixelSize: 100; text: sideDate.dayMonth }
        x: (face.datePlace === 1 ? face.strip / 2 - 1 : face.width - face.strip / 2 + 1) - width / 2
        y: (face.height - height) / 2
        rotation: face.datePlace === 1 ? -90 : 90
        // never longer than the clock is high, whatever the font
        scale: Math.min(face.dateScale, face.height / Math.max(1, width + 6))
        text: weekday + (two ? "\n" : " ") + dayMonth
        font.bold: Plasmoid.configuration.clockDateBold
        horizontalAlignment: Text.AlignHCenter
        lineHeight: two ? 0.85 : 1
        font.pixelSize: Math.max(8, Math.floor(two ? Math.min(face.across * 0.3, room / Math.max(1, twoMetrics.advanceWidth) * 100) : oneLine))
        color: Qt.alpha(face.open ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor, 0.8)
        Behavior on color { ColorAnimation { duration: 220 } }
        HoverGlow { on: face.hovered === "date"; anchors { fill: parent; leftMargin: -3; rightMargin: -3 } }
    }
}
