// SPDX-License-Identifier: GPL-3.0-or-later
// Icon zones (panel / popup / hidden) (moved out of Shell.qml; "root" is the shell)
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import ".."

ColumnLayout {
    required property var root
    id: zonesCol
    spacing: Kirigami.Units.smallSpacing
    readonly property var zoneDefs: [
        { key: "bar", title: i18n("In the panel") },
        { key: "popup", title: i18n("In the popup") },
        { key: "hidden", title: i18n("Hidden") }
    ]
    IconOptions {
        root: zonesCol.root
        visible: zonesCol.root.unlocked && zonesCol.root.iconOptions
        Layout.fillWidth: true
    }
    Repeater {
        id: zoneRep
        readonly property Item column: zonesCol
        Component.onCompleted: root.dnd.zones = zoneRep
        onItemAdded: (i, item) => { if (item.modelData.key === "hidden") root.dnd.hidden = item }
        model: zonesCol.zoneDefs
        delegate: ColumnLayout {
            id: zone
            required property var modelData
            // A new list recreates all icons. While unlocked only take it over if it differs, and never during a drag
            readonly property var fresh: root.entriesAt(modelData.key)
            readonly property bool dragging: !!root.dnd.plan
            property var items: []
            function sig(l) { return l.map(e => [e.id, e.title, e.sni ? e.sni.iconName + e.sni.status : String(e.applet ? e.applet.icon : "")].join("|")).join() }
            function take() { if (!root.unlocked || (!dragging && sig(fresh) !== sig(items))) items = fresh }
            onFreshChanged: take()
            onDraggingChanged: take()
            Component.onCompleted: items = fresh
            readonly property alias grid: zoneGrid
            visible: root.unlocked ? true : (modelData.key === "popup" && items.length > 0)
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing
            PlasmaComponents.Label { visible: root.unlocked; text: zone.modelData.title; font.bold: true }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: zoneGrid.implicitHeight + (root.unlocked ? Kirigami.Units.smallSpacing * 2 : 0)
                Layout.minimumHeight: root.unlocked ? Kirigami.Units.gridUnit * 2 : 0
                color: root.unlocked ? Qt.alpha(Kirigami.Theme.textColor, 0.045) : "transparent"
                radius: Kirigami.Units.largeSpacing
                Flow {
                    id: zoneGrid
                    anchors { fill: parent; margins: root.unlocked ? Kirigami.Units.smallSpacing : 0 }
                    // one row while all fit; when wrapping spread evenly
                    readonly property real minCell: Kirigami.Units.gridUnit * (Plasmoid.configuration.iconLabels ? 4.2 : 2.5)
                    readonly property var layout_: root.spread(zone.items.length, Math.floor((width + spacing) / (minCell + spacing)))
                    readonly property int perRow: layout_.perRow
                    spacing: Kirigami.Units.smallSpacing
                    Repeater {
                        model: zone.items
                        delegate: PlasmaComponents.ToolButton {
                            id: cell
                            required property var modelData
                            required property int index
                            width: root.cellWidth(zoneGrid.width, zoneGrid.layout_.inRow(index), zoneGrid.spacing)
                            height: Kirigami.Units.gridUnit * (Plasmoid.configuration.iconLabels ? 4 : 2.5)
                            padding: Kirigami.Units.smallSpacing
                            background: SoftBackground { button: cell; on: root.unlocked && root.selectedIcon === cell.modelData.id }
                            transform: Translate {
                                x: cellDrag.active ? cellDrag.activeTranslation.x : root.dnd.shiftX("icon:" + cell.modelData.id)
                                y: cellDrag.active ? cellDrag.activeTranslation.y : root.dnd.shiftY("icon:" + cell.modelData.id)
                            }
                            z: cellDrag.active ? 50 : 0
                            opacity: cellDrag.active ? 0.6 : 1
                            contentItem: ColumnLayout {
                                id: cellCol
                                spacing: 0
                                TileGlyph {
                                    visible: !!cell.modelData.toggle
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitWidth: Kirigami.Units.iconSizes.medium; implicitHeight: implicitWidth
                                }
                                TrayIcon {
                                    visible: !cell.modelData.toggle
                                    shell: root
                                    iconId: cell.modelData.id
                                    tint: cell.modelData.applet && cell.modelData.applet.tint ? cell.modelData.applet.tint : ""
                                    original: (cell.modelData.applet ? cell.modelData.applet.icon : cell.modelData.icon) || "application-x-executable"
                                    iconName: cell.modelData.applet ? String(cell.modelData.applet.icon) : cell.modelData.sni ? cell.modelData.sni.iconName : ""
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitWidth: Kirigami.Units.iconSizes.medium; implicitHeight: implicitWidth
                                }
                                PlasmaComponents.Label {
                                    text: cell.modelData.title || cell.modelData.id
                                    visible: Plasmoid.configuration.iconLabels
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                    font: Kirigami.Theme.smallFont
                                }
                            }
                            readonly property string moduleTip: modelData.applet && modelData.applet.tip ? modelData.applet.tip : ""
                            QQC2.ToolTip.text: (cell.modelData.title || cell.modelData.id) + (moduleTip ? "\n" + moduleTip : "")
                            QQC2.ToolTip.visible: (!Plasmoid.configuration.iconLabels || moduleTip !== "") && hovered && !root.dnd.plan && !cellDrag.active
                            Kirigami.Icon { // "only when needed" badge
                                visible: root.unlocked && zone.modelData.key === "bar" && root.isAuto(cell.modelData.id)
                                anchors { top: parent.top; right: parent.right; margins: 2 }
                                width: Kirigami.Units.iconSizes.small; height: width
                                source: "chronometer"
                            }
                            onClicked: {
                                if (modelData.toggle) return
                                if (root.unlocked) {
                                    root.selectedIcon = root.selectedIcon === modelData.id ? "" : modelData.id
                                    return
                                }
                                if (modelData.applet) { root.open(modelData.applet); return }
                                root.sniActivate(modelData.sni, cell)
                            }
                            // Right/middle click and mouse wheel for app icons (as in the original)
                            TapHandler {
                                acceptedButtons: Qt.RightButton | Qt.MiddleButton
                                onTapped: (point, button) => {
                                    if (root.unlocked || !cell.modelData.sni) return
                                    if (button === Qt.RightButton) root.showSniMenu(cell.modelData.sni.source, cell)
                                    else { const p = cell.mapToGlobal(0, 0); root.backend.sniAct(cell.modelData.sni.source, "SecondaryActivate", p.x, p.y) }
                                }
                            }
                            WheelHandler {
                                onWheel: event => { if (cell.modelData.sni) root.backend.sniScroll(cell.modelData.sni.source, event.angleDelta.y) }
                            }
                            DragHandler {
                                id: cellDrag
                                Component.onDestruction: if (active) root.dnd.cancel()
                                enabled: root.unlocked
                                target: null
                                grabPermissions: PointerHandler.CanTakeOverFromAnything
                                onActiveTranslationChanged: if (active) root.dnd.dragIcon(cell.modelData.id, cell, activeTranslation)
                                onActiveChanged: if (!active) root.dnd.drop()
                            }
                        }
                    }
                }
            }
            IconDetails {
                root: zonesCol.root
                entry: zone.items.find(e => e.id === zonesCol.root.selectedIcon)
                inBar: zone.modelData.key === "bar"
                visible: zonesCol.root.unlocked && !!entry
                Layout.fillWidth: true
            }
        }
    }
}
