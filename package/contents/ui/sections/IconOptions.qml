// SPDX-License-Identifier: GPL-3.0-or-later
// Appearance of all icons, labelled ("root" is the shell)
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Rectangle {
    id: panel
    required property var root
    implicitHeight: form.implicitHeight + Kirigami.Units.largeSpacing * 2
    radius: Kirigami.Units.largeSpacing
    color: Qt.alpha(Kirigami.Theme.textColor, 0.045)

    GridLayout {
        id: form
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Kirigami.Units.largeSpacing }
        columns: 2
        columnSpacing: Kirigami.Units.largeSpacing

        PlasmaComponents.Label { text: i18n("Size in the panel") }
        RowLayout {
            PlasmaComponents.ToolButton {
                icon.name: "zoom-out"
                enabled: panel.root.iconCell > Kirigami.Units.iconSizes.small
                onClicked: panel.root.resizeIcons(-2)
            }
            PlasmaComponents.Label { text: Math.round(panel.root.iconCell) + " px" }
            PlasmaComponents.ToolButton {
                icon.name: "zoom-in"
                enabled: panel.root.iconCell < panel.root.maxIconCell
                onClicked: panel.root.resizeIcons(2)
            }
        }

        Item { implicitWidth: 1 }
        PlasmaComponents.CheckBox {
            text: i18n("Fit to panel height")
            checked: Plasmoid.configuration.scaleIcons
            onToggled: Plasmoid.configuration.scaleIcons = checked
        }

        PlasmaComponents.Label { text: i18n("Rows/columns") }
        RowLayout {
            spacing: 0
            Repeater {
                model: [i18n("Automatic"), "1", "2"]
                delegate: PlasmaComponents.ToolButton {
                    required property string modelData
                    required property int index
                    text: modelData
                    checkable: true
                    checked: Plasmoid.configuration.iconRows === index
                    onClicked: Plasmoid.configuration.iconRows = index
                }
            }
        }

        PlasmaComponents.Label { text: i18n("Appearance") }
        PlasmaComponents.CheckBox {
            text: i18n("All monochrome")
            checked: Plasmoid.configuration.monoIcons
            onToggled: Plasmoid.configuration.monoIcons = checked
        }

        Item { implicitWidth: 1 }
        RowLayout {
            PlasmaComponents.Label { text: i18n("Numbers") }
            PlasmaComponents.ComboBox {
                readonly property var ids: ["below", "inside", "above", "alternate"]
                model: [i18n("Below the icons"), i18n("On the icons"), i18n("Above the icons"), i18n("Alternately below and above")]
                currentIndex: Plasmoid.configuration.percentBelow ? Math.max(0, ids.indexOf(Plasmoid.configuration.percentSide)) : 1
                onActivated: i => {
                    Plasmoid.configuration.percentBelow = ids[i] !== "inside"
                    if (ids[i] !== "inside") Plasmoid.configuration.percentSide = ids[i]
                }
            }
        }

        Item { implicitWidth: 1 }

        Item { implicitWidth: 1 }
        PlasmaComponents.CheckBox {
            text: i18n("Show names in the popup")
            checked: Plasmoid.configuration.iconLabels
            onToggled: Plasmoid.configuration.iconLabels = checked
        }

        PlasmaComponents.Label { text: i18n("Programs") }
        PlasmaComponents.CheckBox {
            text: i18n("Left click opens the program anew")
            checked: Plasmoid.configuration.trayLaunch
            onToggled: Plasmoid.configuration.trayLaunch = checked
        }
    }
}
