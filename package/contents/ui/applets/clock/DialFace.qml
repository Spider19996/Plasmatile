// SPDX-License-Identifier: GPL-3.0-or-later
// Large analog clock: rectangular or octagonal dial that uses the full height (vertical panel: width) of the panel
import QtQuick
import QtQuick.Shapes
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "../.."

Item {
    id: dial
    property date time
    property bool showSeconds: false
    property bool showDate: true
    property bool boldDate: false
    property bool octagon: false    // corners cut off
    property bool frame: false      // line around the dial
    property bool dateHovered: false
    property real timeScale: 1    // pulse of the clock without the date, and of the date alone
    property real dateScale: 1
    scale: timeScale
    property color color: Kirigami.Theme.textColor
    readonly property alias dateItem: dateLabel

    readonly property real hw: width / 2 - 1
    readonly property real hh: height / 2 - 1
    readonly property real r: Math.max(1, Math.min(hw, hh))
    readonly property real cut: octagon ? r * 0.55 : 0    // length of a cut corner along the edges
    readonly property bool landscape: width >= height
    readonly property real line: Math.max(1, r * 0.03)
    readonly property real shortTick: Math.max(2, r * 0.13)
    readonly property real longTick: r * 0.42
    readonly property real numberSize: Math.max(8, Math.round(r * 0.36))
    readonly property real gap: Math.max(1, r * 0.06)
    // width the landscape dial needs so that the date fits between the centre and the 3
    readonly property real wantedWidth: 2 * ((showDate ? dateLabel.implicitWidth : 0) + three.implicitWidth + shortTick + gap * 3 + r * 0.16) + 2

    // the lines at 3 and 9 are as long as the room next to the date allows
    readonly property real sideTick: landscape ? Math.max(shortTick, Math.min(longTick, shortTick + (width - wantedWidth) / 2)) : shortTick

    // day and month in the order and with the separators of the locale, without the year
    readonly property string weekday: Qt.locale().toString(time, "ddd").replace(".", "").toUpperCase()
    readonly property string dayMonth: Qt.locale().toString(time, Qt.locale().dateFormat(Locale.ShortFormat).replace(/y+/, "").replace(/^[^dM]+|[^dM.]+$/g, ""))

    // Places for the date: 0 = in front of the 3 (upright dial: above the 6), 1 = opposite. It moves to the one that
    // the hour and minute hands cover less.
    readonly property real dateNearX: landscape ? three.x - gap - dateLabel.width : (width - dateLabel.width) / 2
    readonly property real dateNearY: landscape ? (height - dateLabel.height) / 2 : (height / 2 + r * 0.08 + six.y - dateLabel.height) / 2 + gap
    function dateX(spot) { return spot && landscape ? width - dateNearX - dateLabel.width : dateNearX }
    function dateY(spot) { return spot && !landscape ? height - dateNearY - dateLabel.height : dateNearY }
    readonly property real hourAngle: (time.getHours() % 12) * 30 + time.getMinutes() / 2
    readonly property real minuteAngle: time.getMinutes() * 6
    // length of a hand that lies over the date in a place (the line from the centre cut with the rectangle)
    function covered(spot, angle, length, thickness) {
        const a = angle * Math.PI / 180, m = thickness / 2, x = dateX(spot) - width / 2, y = dateY(spot) - height / 2
        let from = 0, to = length
        for (const [d, low, high] of [[Math.sin(a), x - m, x + dateLabel.width + m], [-Math.cos(a), y - m, y + dateLabel.height + m]]) {
            if (Math.abs(d) < 1e-6) { if (low > 0 || high < 0) return 0; continue }
            from = Math.max(from, Math.min(low / d, high / d)); to = Math.min(to, Math.max(low / d, high / d))
        }
        return Math.max(0, to - from)
    }
    function coveredBoth(spot) { return covered(spot, hourAngle, hourHand.length, hourHand.thickness) + covered(spot, minuteAngle, minuteHand.length, minuteHand.thickness) }
    readonly property int freeSpot: showDate && coveredBoth(0) > coveredBoth(1) ? 1 : 0
    property int spot: 0
    onFreeSpotChanged: move.restart()
    SequentialAnimation {
        id: move
        NumberAnimation { target: dateLabel; property: "opacity"; to: 0; duration: 200 }
        ScriptAction { script: dial.spot = dial.freeSpot }
        NumberAnimation { target: dateLabel; property: "opacity"; to: 1; duration: 200 }
    }

    // Lines from the edge of the dial towards the centre, at the true angle of each minute
    function ticks(hours) {
        const lines = []
        const point = (s, c, inset) => {
            const k = Math.min(Math.abs(s) < 1e-6 ? Infinity : (hw - inset) / Math.abs(s), Math.abs(c) < 1e-6 ? Infinity : (hh - inset) / Math.abs(c),
                               cut > 0 ? (hw + hh - cut - inset * Math.SQRT2) / (Math.abs(s) + Math.abs(c)) : Infinity)   // sloping edge
            return Qt.point(width / 2 + s * k, height / 2 - c * k)
        }
        for (let m = 0; m < 60; m++) {
            if ((m % 5 === 0) !== hours) continue
            const a = m * Math.PI / 30, s = Math.sin(a), c = Math.cos(a)
            // the numbers stand at 12, 3, 6 and 9: shorter line there
            lines.push([point(s, c, 0), point(s, c, !hours || m % 30 === 0 ? shortTick : m % 15 === 0 ? sideTick : longTick)])
        }
        return lines
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.alpha(dial.color, 0.4); strokeWidth: Math.max(0.8, dial.line * 0.7); fillColor: "transparent"; capStyle: ShapePath.FlatCap
            PathMultiline { paths: dial.ticks(false) }
        }
        ShapePath {
            strokeColor: Qt.alpha(dial.color, 0.75); strokeWidth: dial.line; fillColor: "transparent"; capStyle: ShapePath.FlatCap
            PathMultiline { paths: dial.ticks(true) }
        }
        ShapePath {
            strokeColor: dial.frame ? Qt.alpha(dial.color, 0.75) : "transparent"; strokeWidth: dial.line; fillColor: "transparent"
            PathPolyline {
                path: {
                    const l = 1, t = 1, r = dial.width - 1, b = dial.height - 1, c = dial.cut
                    return [Qt.point(l + c, t), Qt.point(r - c, t), Qt.point(r, t + c), Qt.point(r, b - c), Qt.point(r - c, b), Qt.point(l + c, b), Qt.point(l, b - c), Qt.point(l, t + c), Qt.point(l + c, t)]
                }
            }
        }
    }

    component Number: PlasmaComponents.Label {
        property real dx: 0
        property real dy: 0
        x: (dial.width - width) / 2 + dx * (dial.hw - dial.sideTick - dial.gap - implicitWidth / 2)
        y: (dial.height - height) / 2 + dy * (dial.hh - dial.shortTick - dial.gap - dial.numberSize * 0.37)
        font.pixelSize: dial.numberSize
        font.bold: true
        color: Qt.alpha(dial.color, 0.8)
    }
    Number { text: "12"; dy: -1 }
    Number { id: three; text: "3"; dx: 1 }
    Number { id: six; text: "6"; dy: 1 }
    Number { text: "9"; dx: -1 }

    // Date in the dial
    PlasmaComponents.Label {
        id: dateLabel
        visible: dial.showDate
        scale: dial.dateScale
        // stays put while the clock around it pulses
        transform: Scale {
            origin { x: dial.width / 2 - dateLabel.x; y: dial.height / 2 - dateLabel.y }
            xScale: 1 / dial.timeScale; yScale: xScale
        }
        x: dial.dateX(dial.spot)
        y: dial.dateY(dial.spot)
        text: dial.weekday + "\n" + dial.dayMonth
        horizontalAlignment: Text.AlignHCenter
        lineHeight: 0.85
        font.pixelSize: Math.max(8, Math.round(dial.r * 0.26))
        font.bold: dial.boldDate
        color: Qt.alpha(dial.color, 0.8)
        HoverGlow { on: dial.dateHovered; anchors { fill: parent; leftMargin: -2; rightMargin: -2 } }
    }

    // Hand: thin at the centre, then a thick rounded bar
    component DialHand: Item {
        id: hand
        property real length
        property real thickness
        x: dial.width / 2; y: dial.height / 2
        Rectangle { x: -width / 2; y: -hand.length * 0.4; width: Math.max(1, hand.thickness * 0.5); height: hand.length * 0.4; color: dial.color; antialiasing: true }
        Rectangle { x: -width / 2; y: -hand.length; width: hand.thickness; height: hand.length * 0.8; radius: width / 2; color: dial.color; antialiasing: true }
    }
    DialHand {
        id: hourHand
        length: dial.r * 0.55; thickness: Math.max(2.5, dial.r * 0.09)
        rotation: dial.hourAngle
    }
    DialHand {
        id: minuteHand
        length: dial.r * 0.92; thickness: Math.max(2, dial.r * 0.075)
        rotation: dial.minuteAngle
    }
    Item {
        visible: dial.showSeconds
        x: dial.width / 2; y: dial.height / 2
        rotation: dial.time.getSeconds() * 6
        Rectangle { x: -width / 2; y: -dial.r; width: dial.line; height: dial.r * 1.16; color: dial.color; antialiasing: true }
    }
    Rectangle { anchors.centerIn: parent; width: Math.max(3, dial.r * 0.1); height: width; radius: width / 2; color: dial.color }
}
