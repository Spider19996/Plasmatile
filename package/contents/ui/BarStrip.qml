// SPDX-License-Identifier: GPL-3.0-or-later
// Thin line in place of a panel icon, like "Show desktop" at the end of the Windows taskbar.
// Four looks (stripStyle): "pill" (default), "plain", "frame" and "edge". Colours come from the colour scheme.
import QtQuick
import QtQuick.Effects
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

Item {
    id: strip
    property bool hovered: false
    property bool pressed: false
    property bool active: false     // e.g. windows are minimized: the line takes the accent colour
    property bool vertical: false   // vertical panel: the line lies flat
    property string look: "pill"

    readonly property color accent: Kirigami.Theme.hoverColor   // the bright accent of the task manager's bars, highlightColor can be darker
    readonly property color text: Kirigami.Theme.textColor
    readonly property real along: vertical ? width : height     // across the panel
    readonly property real across: vertical ? height : width
    // Other widgets keep a margin to the edge of the panel, the look "edge" goes beyond it like the task manager
    readonly property real gap: {
        const w = Window.window
        return w && w.thickness > along ? Math.min(Math.round((w.thickness - along) / 2), Kirigami.Units.gridUnit) : 0
    }

    // Area behind the line, only under the pointer
    Rectangle {
        readonly property real over: strip.look === "edge" ? strip.gap : -1
        anchors.fill: parent
        anchors.topMargin: strip.vertical ? 0 : -over
        anchors.bottomMargin: anchors.topMargin
        anchors.leftMargin: strip.vertical ? -over : 0
        anchors.rightMargin: anchors.leftMargin
        visible: strip.look !== "pill"
        radius: strip.look === "edge" ? 0 : Kirigami.Units.cornerRadius
        color: strip.look === "plain" ? Qt.alpha(strip.text, strip.pressed ? 0.28 : 0.16) : Qt.alpha(strip.accent, strip.pressed ? 0.4 : strip.look === "edge" ? 0.18 : 0.25)
        border.width: strip.look === "frame" ? 1 : 0
        border.color: strip.accent
        opacity: strip.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
    }

    Rectangle {
        id: line
        property real length: strip.look === "edge" ? strip.across
            : Math.round(strip.along * (strip.look === "plain" ? 0.7 : strip.look === "frame" ? 0.52 : strip.pressed ? 0.5 : strip.hovered ? 0.7 : 0.38))
        readonly property real thick: strip.look === "edge" || strip.look === "pill" ? 3 : 1
        readonly property bool flat: strip.vertical !== (strip.look === "edge")
        // "edge": at the side of the panel that faces the screen, where the task manager has its bars
        readonly property int place: Plasmoid.location
        width: flat ? length : thick
        height: flat ? thick : length
        x: strip.look === "edge" && strip.vertical ? (place === PlasmaCore.Types.RightEdge ? -strip.gap : strip.width + strip.gap - width) : Math.round((strip.width - width) / 2)
        y: strip.look === "edge" && !strip.vertical ? (place === PlasmaCore.Types.TopEdge ? strip.height + strip.gap - height : -strip.gap) : Math.round((strip.height - height) / 2)
        radius: strip.look === "edge" ? 0 : thick / 2
        color: strip.active || strip.hovered && strip.look !== "plain" ? strip.accent : strip.text
        opacity: strip.hovered ? (strip.look === "frame" ? 0 : 1) : strip.active ? 1 : 0.4
        Behavior on length { enabled: strip.look === "pill"; NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
    }

    // "pill": glow under the pointer
    RectangularShadow {
        anchors.fill: line
        z: -1
        visible: strip.look === "pill" && opacity > 0
        radius: line.radius
        blur: 9
        spread: 1
        color: Qt.alpha(strip.accent, 0.7)
        opacity: strip.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
    }
}
