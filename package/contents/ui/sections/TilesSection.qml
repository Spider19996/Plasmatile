// SPDX-License-Identifier: GPL-3.0-or-later
// Tile grid (moved out of Shell.qml; "root" is the shell)
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import ".."

Flow {
    required property var root
    id: tileGrid
    // as many tiles per row as fit; when wrapping spread evenly
    readonly property var shownTiles: root.tileIds.filter(id => !root.itemOff(id))
    readonly property var layout_: root.spread(shownTiles.length, Math.floor((width + spacing) / (Kirigami.Units.gridUnit * 4.2 + spacing)))
    readonly property int perRow: layout_.perRow
    property bool sessionOpen: false   // unlocked: settings of the power tile
    property bool customOpen: false    // unlocked: editor of the own tiles
    spacing: Kirigami.Units.smallSpacing
    Component.onCompleted: root.dnd.tileGrid = tileGrid
    Repeater {
        id: tileRep
        model: root.tileIds
        delegate: PlasmaComponents.ToolButton {
            id: tile
            required property string modelData
            readonly property var def: root.tileDefs[modelData]
            readonly property bool off: root.itemOff(modelData)
            visible: !off
            readonly property bool on: def.isOn ? def.isOn() : root.backend[def.prop]
            text: def.label ? def.label() : def.name
            icon.name: def.iconName ? def.iconName() : def.icon
            leftPadding: Kirigami.Units.smallSpacing / 2; rightPadding: leftPadding
            topPadding: Kirigami.Units.smallSpacing; bottomPadding: topPadding
            background: SoftBackground { button: tile; on: tile.on }
            // own representation: small font, two lines if need be, so that many fit into one row
            contentItem: ColumnLayout {
                spacing: 0
                Kirigami.Icon {
                    source: tile.icon.name
                    isMask: String(source).endsWith("-symbolic.svg")   // own icon files in theme colour
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: Kirigami.Units.iconSizes.medium; implicitHeight: implicitWidth
                }
                PlasmaComponents.Label {
                    text: tile.text
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    // rather a bit smaller than breaking in the middle of a word
                    wrapMode: Text.WordWrap
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 8
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font: Kirigami.Theme.smallFont
                }
            }
            onClicked: { if (!root.unlocked) def.set(!on); else if (modelData.startsWith("m:custom:")) tileGrid.customOpen = true; else if (def.applet === "org.kde.plasma.lock_logout") tileGrid.sessionOpen = !tileGrid.sessionOpen }
            // Right click: submenu (details or original applet), left click: quick toggle
            TapHandler {
                acceptedButtons: Qt.RightButton
                enabled: !root.unlocked
                onTapped: { if (tile.def.alt) tile.def.alt(); else if (tile.def.detail) { root.activeApplet = null; root.detail = tile.def.detail } else root.openByPlugin(tile.def.applet) }
            }
            width: off ? 0 : root.cellWidth(tileGrid.width, tileGrid.layout_.inRow(tileGrid.shownTiles.indexOf(modelData)), tileGrid.spacing)
            height: Kirigami.Units.gridUnit * 4
            transform: [
                Translate { x: tileDrag.active ? tileDrag.activeTranslation.x : 0; y: tileDrag.active ? tileDrag.activeTranslation.y : 0 },
                Translate {
                    x: root.dnd.shiftX("tile:" + tile.modelData); y: root.dnd.shiftY("tile:" + tile.modelData)
                    Behavior on x { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Behavior on y { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                }
            ]
            z: tileDrag.active ? 50 : 0
            opacity: tileDrag.active ? (root.dnd.plan && root.dnd.plan.form !== "tile" ? 0.3 : 0.6) : 1
            DragHandler {
                id: tileDrag
                Component.onDestruction: if (active) root.dnd.cancel()
                enabled: root.unlocked
                target: null
                grabPermissions: PointerHandler.CanTakeOverFromAnything
                onActiveTranslationChanged: if (active) root.dnd.dragTile(tile.modelData, tile, activeTranslation)
                onActiveChanged: if (!active) root.dnd.drop()
            }
        }
    }
    PlasmaComponents.Button {
        visible: tileGrid.root.unlocked
        width: tileGrid.width
        text: i18n("Edit own tiles")
        icon.name: "document-edit"
        checkable: true
        checked: tileGrid.customOpen
        onClicked: tileGrid.customOpen = !tileGrid.customOpen
    }
    Loader {
        readonly property var root: tileGrid.root
        active: tileGrid.customOpen && root.unlocked
        visible: active
        width: tileGrid.width
        sourceComponent: CustomTiles { root: tileGrid.root }
    }
    Loader {
        active: tileGrid.sessionOpen && tileGrid.root.unlocked && !tileGrid.root.itemOff("m:org.kde.plasma.lock_logout")
        visible: active
        width: tileGrid.width
        source: active ? "../applets/session/SessionSettings.qml" : ""
    }
}
