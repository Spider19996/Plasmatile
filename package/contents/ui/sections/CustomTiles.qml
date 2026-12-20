// SPDX-License-Identifier: GPL-3.0-or-later
// Editor of the own tiles; visible in unlocked mode only ("root" is the shell)
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.iconthemes as KIconThemes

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
        delegate: RowLayout {
            id: line
            required property int index
            readonly property var tile: page.root.customTiles[index] || ({})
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
                placeholderText: i18n("Command, e.g. konsole -e htop")
                onEditingFinished: page.change(line.index, "command", text)
            }
            PlasmaComponents.ToolButton {
                icon.name: "edit-delete"
                PlasmaComponents.ToolTip { text: i18n("Remove") }
                onClicked: page.root.saveCustomTiles(page.root.customTiles.filter((t, i) => i !== line.index))
            }
        }
    }
    PlasmaComponents.Button {
        text: i18n("New tile")
        icon.name: "list-add"
        onClicked: page.root.saveCustomTiles(page.root.customTiles.concat([{ id: "custom:" + Date.now(), name: "", icon: "", command: "" }]))
    }
}
