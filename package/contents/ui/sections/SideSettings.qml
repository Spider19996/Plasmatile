// SPDX-License-Identifier: GPL-3.0-or-later
// Settings beside the overview while unlocked: nothing is covered and changes are visible at once ("root" is the shell)
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

QQC2.ScrollView {
    id: scroll
    required property var root
    // selected icon and the zone it is in
    readonly property var found: find()
    function find() {
        if (root.selectedIcon) for (const zone of ["bar", "popup", "hidden"]) {
            const e = root.entriesAt(zone).find(x => x.id === root.selectedIcon)
            if (e) return { entry: e, zone: zone }
        }
        return null
    }
    readonly property bool shown: root.unlocked && root.side !== "" && (root.selectedIcon === "" || find() !== null)   // not "found": it may lag behind and hide the column for a moment
    readonly property bool marker: root.selectedIcon === root.newId && !!found
    contentWidth: availableWidth
    contentHeight: column.implicitHeight
    implicitHeight: column.implicitHeight
    QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

    ColumnLayout {
        id: column
        width: scroll.availableWidth
        spacing: Kirigami.Units.smallSpacing
        RowLayout {
            PlasmaComponents.Label {
                Layout.fillWidth: true
                font.bold: true
                text: scroll.root.side === "options" ? i18n("Icon appearance") : scroll.root.side === "tiles" ? i18n("Edit own tiles") : i18n("Customize")
            }
            PlasmaComponents.ToolButton {
                icon.name: "window-close"
                text: i18n("Close")
                display: PlasmaComponents.AbstractButton.IconOnly
                onClicked: scroll.root.side = ""
            }
        }
        IconOptions { root: scroll.root; visible: scroll.root.side === "options"; Layout.fillWidth: true }
        Rectangle {   // marker for new icons
            visible: scroll.marker
            Layout.fillWidth: true
            implicitHeight: markerOpt.implicitHeight + Kirigami.Units.largeSpacing * 2
            radius: Kirigami.Units.largeSpacing
            color: Qt.alpha(Kirigami.Theme.highlightColor, 0.14)
            ColumnLayout {
                id: markerOpt
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Kirigami.Units.largeSpacing }
                PlasmaComponents.Label { text: i18n("New icons"); font.bold: true }
                PlasmaComponents.CheckBox {
                    text: i18n("New icons appear to the right of the marker")
                    checked: Plasmoid.configuration.newRight
                    onToggled: Plasmoid.configuration.newRight = checked
                }
            }
        }
        IconDetails {
            root: scroll.root
            entry: scroll.found && !scroll.marker ? scroll.found.entry : undefined
            inBar: !!scroll.found && scroll.found.zone === "bar"
            visible: !!entry
            Layout.fillWidth: true
        }
        Loader {
            Layout.fillWidth: true
            active: scroll.shown && scroll.root.side === "tiles"
            visible: active
            sourceComponent: CustomTiles { root: scroll.root }
        }
        Loader {
            Layout.fillWidth: true
            active: scroll.shown && scroll.root.side === "session"
            visible: active
            source: active ? "../applets/session/SessionSettings.qml" : ""
        }
    }
}
