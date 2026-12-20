// SPDX-License-Identifier: GPL-3.0-or-later
// Editor of the own tiles; visible in unlocked mode only ("root" is the shell)
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.iconthemes as KIconThemes
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: page
    required property var root

    function change(index, key, value) {
        const l = root.customTiles.slice()
        if (!l[index] || l[index][key] === value) return
        l[index] = Object.assign({}, l[index], { [key]: value })
        root.saveCustomTiles(l)
    }

    property int choosing: -1
    KIconThemes.IconDialog {
        id: iconDialog
        onIconNameChanged: if (iconName && page.choosing >= 0) page.change(page.choosing, "icon", iconName)
        onVisibleChanged: if (!visible) page.root.choosingIcon = false
    }

    // model = number of tiles: the fields stay (and keep the focus) while a tile changes
    Repeater {
        model: page.root.customTiles.length
        delegate: ColumnLayout {
            id: line
            required property int index
            readonly property var tile: page.root.customTiles[index] || ({})
            readonly property bool repeatable: tile.output !== "terminal" && tile.root !== true
            Layout.fillWidth: true
            RowLayout {
            PlasmaComponents.ToolButton {
                icon.name: line.tile.icon || "system-run"
                PlasmaComponents.ToolTip { text: i18n("Choose icon") }
                onClicked: { page.choosing = line.index; page.root.choosingIcon = true; iconDialog.open() }
            }
            PlasmaComponents.TextField {
                Layout.preferredWidth: page.width * 0.25
                text: line.tile.name || ""
                placeholderText: i18n("Name")
                onEditingFinished: page.change(line.index, "name", text)
            }
            PlasmaComponents.TextField {
                Layout.fillWidth: true
                text: line.tile.command || ""
                placeholderText: i18n("Command, e.g. sudo apt update")
                onEditingFinished: page.change(line.index, "command", text)
            }
            PlasmaComponents.ToolButton {
                icon.name: "edit-delete"
                PlasmaComponents.ToolTip { text: i18n("Remove") }
                onClicked: page.root.saveCustomTiles(page.root.customTiles.filter((t, i) => i !== line.index))
            }
            }
            Flow {
                Layout.fillWidth: true
                Layout.bottomMargin: Kirigami.Units.largeSpacing
                spacing: Kirigami.Units.smallSpacing
                PlasmaComponents.Label { text: i18n("Output"); height: outputBox.height; verticalAlignment: Text.AlignVCenter }
                PlasmaComponents.ComboBox {
                    id: outputBox
                    readonly property var keys: ["none", "terminal", "popup", "notify"]
                    model: [i18n("None"), i18n("Terminal"), i18n("In the popup"), i18n("Notification")]
                    currentIndex: Math.max(0, keys.indexOf(line.tile.output))
                    onActivated: i => page.change(line.index, "output", keys[i])
                }
                PlasmaComponents.CheckBox {
                    height: outputBox.height
                    text: i18n("As root")
                    checked: line.tile.root === true
                    onToggled: page.change(line.index, "root", checked)
                }
                PlasmaComponents.CheckBox {
                    height: outputBox.height
                    text: i18n("Mark success")
                    enabled: line.tile.output !== "terminal"
                    checked: line.tile.mark === true
                    onToggled: page.change(line.index, "mark", checked)
                }
                PlasmaComponents.Label { text: i18n("Repeat"); height: outputBox.height; verticalAlignment: Text.AlignVCenter; enabled: line.repeatable }
                PlasmaComponents.ComboBox {
                    readonly property var seconds: [0, 10, 60, 300, 1800, 3600]
                    model: [i18n("Off"), i18n("10 seconds"), i18n("1 minute"), i18n("5 minutes"), i18n("30 minutes"), i18n("1 hour")]
                    enabled: line.repeatable
                    currentIndex: Math.max(0, seconds.indexOf(line.tile.every || 0))
                    onActivated: i => page.change(line.index, "every", seconds[i])
                    PlasmaComponents.ToolTip { text: i18n("Runs the command regularly and shows its last line on the tile") }
                }
            }
        }
    }
    PlasmaComponents.Button {
        text: i18n("New tile")
        icon.name: "list-add"
        onClicked: page.root.saveCustomTiles(page.root.customTiles.concat([{ id: "custom:" + Date.now(), name: "", icon: "", command: "" }]))
    }
}
