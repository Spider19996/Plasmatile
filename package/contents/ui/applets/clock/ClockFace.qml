// SPDX-License-Identifier: GPL-3.0-or-later
// Clock in the panel: digital (time, date below) or analog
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
    readonly property bool analog: Plasmoid.configuration.clockAnalog
    readonly property bool wide: !analog   // digital: across all rows of the panel
    readonly property bool showDate: Plasmoid.configuration.clockShowDate && across >= 30
    implicitWidth: analog ? (vertical ? cell : across) : vertical ? across : text.implicitWidth + Kirigami.Units.smallSpacing * 2
    implicitHeight: analog ? (vertical ? across : cell) : vertical ? text.implicitWidth + Kirigami.Units.smallSpacing * 2 : across

    Clock { id: clock; trackSeconds: Plasmoid.configuration.clockSeconds }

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
            text: Qt.locale().toString(clock.dateTime, format)
            font.pixelSize: Math.max(8, text.size)
            font.bold: true
        }
        PlasmaComponents.Label {
            x: (parent.width - width) * Plasmoid.configuration.clockAlign / 2
            visible: face.showDate
            text: Qt.locale().toString(clock.dateTime, Qt.locale().dateFormat(Locale.ShortFormat))
            font.pixelSize: Math.max(8, text.size * 0.75)
        }
    }
    Loader {
        anchors.centerIn: parent
        active: face.analog
        width: Math.min(face.width, face.height); height: width
        sourceComponent: AnalogFace { showSecondsHand: Plasmoid.configuration.clockSeconds }
    }
    HoverHandler { id: hover }
    PlasmaComponents.ToolTip {
        visible: hover.hovered
        text: Qt.locale().toString(clock.dateTime, Locale.LongFormat)
    }
}
