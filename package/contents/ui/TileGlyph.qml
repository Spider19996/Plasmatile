// SPDX-License-Identifier: GPL-3.0-or-later
// Open button: four small tiles, the top right one stands on its tip
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: glyph
    property bool open: false
    readonly property real side: Math.round(Math.min(width, height) * 0.8)
    Item {
        anchors.centerIn: parent
        width: glyph.side; height: glyph.side
        rotation: glyph.open ? 90 : 0
        Behavior on rotation { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.InOutQuad } }
        Repeater {
            model: 4
            delegate: Rectangle {
                required property int index
                readonly property bool special: index === 1
                width: Math.floor(glyph.side * (special ? 0.38 : 0.44)); height: width
                x: (index % 2) * (glyph.side - width) - (special ? 0.5 : 0)
                y: Math.floor(index / 2) * (glyph.side - height) + (special ? 0.5 : 0)
                rotation: special ? 45 : 0
                radius: Math.max(1, width * 0.28)
                antialiasing: true
                color: special || glyph.open ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
            }
        }
    }
}
