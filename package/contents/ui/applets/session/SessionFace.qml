// SPDX-License-Identifier: GPL-3.0-or-later
// Panel: one icon (opens the menu) or the chosen buttons side by side plus a menu button
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Item {
    id: face
    property real cell: 22
    property real across: 40
    property bool vertical: false
    property var openMenu: () => {}
    SessionActions { id: actions }
    readonly property var chosen: actions.list.filter(a => Plasmoid.configuration.sessionButtons.indexOf(a.id) >= 0)
    readonly property bool wide: chosen.length > 0
    readonly property real side: Math.min(across, Math.max(cell, Kirigami.Units.iconSizes.smallMedium))
    // Menu button: own chevron pointing in the direction the menu opens
    readonly property int menuTurn: Plasmoid.location === PlasmaCore.Types.TopEdge ? 180 : Plasmoid.location === PlasmaCore.Types.LeftEdge ? 90 : Plasmoid.location === PlasmaCore.Types.RightEdge ? -90 : 0
    implicitWidth: !wide ? cell : vertical ? across : buttons.implicitWidth
    implicitHeight: !wide ? cell : vertical ? buttons.implicitHeight : across

    Kirigami.Icon { anchors.fill: parent; visible: !face.wide; source: "system-shutdown" }
    Grid {
        id: buttons
        visible: face.wide
        anchors.centerIn: parent
        columns: face.vertical ? 1 : -1
        rows: face.vertical ? -1 : 1
        Repeater {
            model: face.wide ? face.chosen.concat([{ text: i18n("All power options"), icon: "", menu: true, run: face.openMenu }]) : []
            delegate: PlasmaComponents.ToolButton {
                required property var modelData
                width: modelData.menu && !face.vertical ? Math.round(face.side * 0.65) : face.side
                height: modelData.menu && face.vertical ? Math.round(face.side * 0.65) : face.side
                padding: 0
                display: PlasmaComponents.AbstractButton.IconOnly
                text: modelData.text
                onClicked: modelData.run()
                PlasmaComponents.ToolTip { text: parent.text }
                // drawn by ourselves: the icon inside the button would otherwise keep its default size
                contentItem: Item {
                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: face.side; height: width
                        source: modelData.icon
                    }
                }
                Item {
                    visible: !!modelData.menu
                    anchors.centerIn: parent
                    rotation: face.menuTurn
                    readonly property real arm: Math.round(face.side * 0.3)
                    Repeater {
                        model: [-1, 1]
                        delegate: Rectangle {
                            required property int modelData
                            width: parent.arm; height: Math.max(2, Math.round(face.side * 0.08)); radius: height / 2
                            antialiasing: true
                            color: Kirigami.Theme.textColor
                            x: modelData * width * 0.35 - width / 2; y: -height / 2
                            rotation: modelData * 45
                        }
                    }
                }
            }
        }
    }
}
