// SPDX-License-Identifier: GPL-3.0-or-later
// Settings of the power options; visible in unlocked mode only
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: page
    readonly property real popupHeight: implicitHeight
    spacing: 0
    SessionActions { id: actions }

    function flip(key, id) {
        const l = Plasmoid.configuration[key].filter(x => x !== id)
        if (l.length === Plasmoid.configuration[key].length) l.push(id)
        Plasmoid.configuration[key] = l
    }

    SessionItems {
        Layout.fillWidth: true
        Layout.preferredHeight: implicitHeight
        actions: actions
        view: Plasmoid.configuration.sessionView
        editing: true
    }
        RowLayout {
            PlasmaComponents.Label { text: i18n("View") }
            Repeater {
                model: [i18n("Buttons with text"), i18n("Buttons"), i18n("List")]
                delegate: PlasmaComponents.ToolButton {
                    required property string modelData
                    required property int index
                    text: modelData
                    checkable: true
                    checked: Plasmoid.configuration.sessionView === index
                    onClicked: Plasmoid.configuration.sessionView = index
                }
            }
        }
        Repeater {
            model: actions.list
            delegate: RowLayout {
                required property var modelData
                Kirigami.Icon { source: modelData.icon; implicitWidth: Kirigami.Units.iconSizes.small; implicitHeight: implicitWidth }
                PlasmaComponents.Label { text: modelData.text; Layout.fillWidth: true }
                PlasmaComponents.CheckBox {
                    text: i18n("Menu")
                    checked: Plasmoid.configuration.sessionHidden.indexOf(modelData.id) < 0
                    onToggled: page.flip("sessionHidden", modelData.id)
                }
                PlasmaComponents.CheckBox {
                    text: i18n("Panel")
                    checked: Plasmoid.configuration.sessionButtons.indexOf(modelData.id) >= 0
                    onToggled: {
                        page.flip("sessionButtons", modelData.id)
                        // a ticked button should also be visible, wherever the icon was before
                        if (checked) for (const key of ["barHidden", "iconsHidden"])
                            Plasmoid.configuration[key] = Plasmoid.configuration[key].filter(x => x !== "org.kde.plasma.lock_logout")
                    }
                }
            }
        }
        // Behaviour as a tile
        GridLayout {
            columns: 2
            Repeater {
                model: [{ label: i18n("Tile: left click"), key: "sessionTileLeft" }, { label: i18n("Tile: right click"), key: "sessionTileRight" }]
                delegate: PlasmaComponents.Label {
                    required property var modelData
                    required property int index
                    text: modelData.label
                    Layout.row: index; Layout.column: 0
                }
            }
            Repeater {
                model: ["sessionTileLeft", "sessionTileRight"]
                delegate: PlasmaComponents.ComboBox {
                    required property string modelData
                    required property int index
                    Layout.row: index; Layout.column: 1
                    readonly property var ids: ["menu"].concat(actions.list.map(a => a.id))
                    model: [i18n("Open menu")].concat(actions.list.map(a => a.text))
                    currentIndex: Math.max(0, ids.indexOf(Plasmoid.configuration[modelData]))
                    onActivated: i => Plasmoid.configuration[modelData] = ids[i]
                }
            }
        }
        PlasmaComponents.Label {
            Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: i18n("Menu: shown in the power menu. Panel: additionally a button of its own in the panel. Order: drag the entries above.")
            opacity: 0.7
            font: Kirigami.Theme.smallFont
        }
}
