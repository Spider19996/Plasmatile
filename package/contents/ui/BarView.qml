// SPDX-License-Identifier: GPL-3.0-or-later
// Plasmatile: the icons in the panel
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Window
import QtQml.Models
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.systemtray as SystemTray
import "modules"
import "sections"
import "applets/notifications/global" as NotifGlobals
import "applets/clock"
import "shared"
MouseArea {
    id: bar
    required property Item root
    readonly property alias grid: row
    readonly property alias arrow: arrow
    onClicked: root.togglePopup()

    // Like the original system tray: several rows depending on panel height and icon size.
    // Icons fill one column from top to bottom first, then the next one.
    GridLayout {
        id: row
        // fitted to the panel height, chosen by hand (iconSize) or small (0)
        readonly property real cell: root.iconCell
        // rows (horizontal) or columns (vertical)
        readonly property int rowCount: Plasmoid.configuration.iconRows > 0 ? Plasmoid.configuration.iconRows : Math.max(1, Math.floor((root.thickness + columnSpacing) / (cell + rowSpacing)))
        x: root.vertical ? (root.width - width) / 2 : 1
        y: root.vertical ? 1 : (root.height - height) / 2
        rows: root.vertical ? -1 : rowCount
        columns: root.vertical ? rowCount : -1
        flow: root.vertical ? GridLayout.LeftToRight : GridLayout.TopToBottom
        columnSpacing: Kirigami.Units.smallSpacing
        rowSpacing: Kirigami.Units.smallSpacing
        Repeater {
            id: barRep
            model: root.barIds
            delegate: BarIcon {
                root: bar.root
                grid: row
                rep: barRep
                toggleArrow: arrow
            }
        }
    }   // end of GridLayout

    // target slot while dragging an icon
    Rectangle {
        visible: !!root.dnd.barDrop
        x: root.dnd.barDrop ? row.x + root.dnd.barDrop.x : 0
        y: root.dnd.barDrop ? row.y + root.dnd.barDrop.y : 0
        width: row.cell; height: row.cell
        radius: 3
        color: Qt.alpha(Kirigami.Theme.highlightColor, 0.4)
        border.width: 1; border.color: Kirigami.Theme.highlightColor
    }

    // Always present switch: opens/closes the overview (quick settings).
    // Deliberately outside the grid (no layout feedback flicker). If the last column
    // is incomplete (with two rows: odd number of icons) the arrow sits at its top right,
    // otherwise centred to the right of the icons.
    Item {
        id: arrow
        readonly property bool placed: Plasmoid.configuration.toggleAt >= 0
        visible: !placed && !root.openBtnOff
        DragHandler {
            id: arrowDrag
            target: null
            grabPermissions: PointerHandler.CanTakeOverFromAnything
            onActiveTranslationChanged: if (active) root.dnd.dragBar(root.toggleId, arrow, activeTranslation, row, barRep, arrow)
            onActiveChanged: if (!active) root.dnd.dropBar()
        }
        transform: [
            Translate { x: arrowDrag.active ? arrowDrag.activeTranslation.x : 0; y: arrowDrag.active ? arrowDrag.activeTranslation.y : 0 },
            Translate {
                x: root.dnd.shiftX("bar:" + root.toggleId); y: root.dnd.shiftY("bar:" + root.toggleId)
                Behavior on x { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            }
        ]
        z: arrowDrag.active ? 100 : 0
        opacity: arrowDrag.active ? 0.7 : 1
        readonly property bool joins: row.rowCount > 1 && root.shownCount > row.rowCount && root.tailIds.length % row.rowCount !== 0
        width: row.cell; height: row.cell
        // vertical: to the right in the incomplete last row, otherwise centred below
        x: root.vertical ? (joins ? row.x + row.width - width : (root.width - width) / 2)
                         : (joins ? row.x + row.width - width : row.x + row.width + (row.width > 0 ? row.columnSpacing : 0))
        y: root.vertical ? (joins ? row.y + row.height - height : row.y + row.height + (row.height > 0 ? row.rowSpacing : 0))
                         : (joins ? row.y : (root.height - height) / 2)
        HoverHandler { id: arrowHover }
        HoverGlow { on: arrowHover.hovered; anchors { fill: parent; margins: -2 } }
        TileGlyph { anchors.fill: parent; open: root.popupOpen }
        MouseArea {
            anchors.fill: parent
            onClicked: root.togglePopup()
        }
    }
}
