// SPDX-License-Identifier: GPL-3.0-or-later
// The menu entries as list, buttons or tiles with text; each can be dragged elsewhere.
// Fixed positions instead of a layout so the height is right immediately.
import QtQuick
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "../.."

Item {
    id: items
    required property var actions
    property bool editing: false   // only then draggable, and clicks trigger nothing
    property int view: 0      // 0 tiles with text, 1 buttons only, 2 list
    readonly property real gap: view === 2 ? 0 : Kirigami.Units.smallSpacing
    readonly property int count: actions.menu.length
    readonly property int perRow: view === 2 ? 1 : view === 1 ? Math.max(1, count) : Math.max(1, Math.ceil(count / (count > 3 ? 2 : 1)))
    readonly property real cellHeight: Math.round(Kirigami.Units.gridUnit * (view === 0 ? 4.5 : view === 1 ? 2.5 : 2))
    implicitHeight: count ? Math.ceil(count / perRow) * (cellHeight + gap) - gap : 0

    function rowSize(i) { const row = Math.floor(i / perRow); return Math.min(perRow, count - row * perRow) }
    function cellWidth(i) { return Math.floor((width - (rowSize(i) - 1) * gap) / rowSize(i)) }
    function cellX(i) { return (i % perRow) * (cellWidth(i) + gap) }
    function cellY(i) { return Math.floor(i / perRow) * (cellHeight + gap) }
    function dropAt(from, cx, cy) {
        let best = from, bd = 1e9
        for (let i = 0; i < count; i++) {
            const d = Math.hypot(cellX(i) + cellWidth(i) / 2 - cx, cellY(i) + cellHeight / 2 - cy)
            if (d < bd) { bd = d; best = i }
        }
        if (best === from) return
        const next = actions.menu[best > from ? best + 1 : best]
        actions.move(actions.menu[from].id, next ? next.id : "")
    }

    Repeater {
        model: items.actions.menu
        delegate: PlasmaComponents.AbstractButton {
            id: cell
            required property var modelData
            required property int index
            width: items.cellWidth(index); height: items.cellHeight
            x: items.cellX(index); y: items.cellY(index)
            hoverEnabled: true
            z: drag.active ? 10 : 0
            opacity: drag.active ? 0.7 : 1
            transform: Translate { x: drag.active ? drag.activeTranslation.x : 0; y: drag.active ? drag.activeTranslation.y : 0 }
            background: SoftBackground { button: cell }
            contentItem: Item {
                Grid {
                    anchors.verticalCenter: parent.verticalCenter
                    x: items.view === 2 ? Kirigami.Units.largeSpacing : (parent.width - width) / 2
                    columns: items.view === 0 ? 1 : 2
                    spacing: items.view === 2 ? Kirigami.Units.largeSpacing : Kirigami.Units.smallSpacing
                    horizontalItemAlignment: Grid.AlignHCenter
                    verticalItemAlignment: Grid.AlignVCenter
                    Kirigami.Icon {
                        source: cell.modelData.icon
                        width: items.view === 2 ? Kirigami.Units.iconSizes.smallMedium : Kirigami.Units.iconSizes.medium; height: width
                    }
                    PlasmaComponents.Label {
                        visible: items.view !== 1
                        text: cell.modelData.text
                        width: items.view === 0 ? Math.min(implicitWidth, cell.width - Kirigami.Units.smallSpacing * 2) : implicitWidth
                        elide: Text.ElideRight
                        font: items.view === 0 ? Kirigami.Theme.smallFont : Kirigami.Theme.defaultFont
                    }
                }
            }
            PlasmaComponents.ToolTip { visible: items.view === 1 && cell.hovered; text: cell.modelData.text }
            onClicked: if (!items.editing) modelData.run()
            property point moved
            DragHandler {
                id: drag
                enabled: items.editing
                target: null
                grabPermissions: PointerHandler.CanTakeOverFromAnything
                onActiveTranslationChanged: if (active) cell.moved = Qt.point(activeTranslation.x, activeTranslation.y)
                onActiveChanged: if (!active) items.dropAt(cell.index, cell.x + cell.width / 2 + cell.moved.x, cell.y + cell.height / 2 + cell.moved.y)
            }
        }
    }
}
