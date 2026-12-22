// SPDX-License-Identifier: GPL-3.0-or-later
// Plasmatile: the popup with the quick settings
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
PlasmaCore.Dialog {
    id: popup
    required property Item root
    // for the drag logic
    readonly property alias overviewCol: overviewCol
    readonly property alias sectionRep: sectionRep
    // Window type like the original tray popup: KWin window rules for normal windows do not apply
    type: PlasmaCore.Dialog.AppletPopup
    visible: root.popupOpen
    visualParent: root
    backgroundHints: PlasmaCore.Dialog.SolidBackground
    // The applet may report Floating (0); then derive the edge from the screen position
    // so the popup opens at the edge of the panel instead of lying above/below it.
    location: {
        if (Plasmoid.location !== PlasmaCore.Types.Floating) return Plasmoid.location
        const p = root.mapToGlobal(0, 0)
        if (root.vertical) return p.x - Screen.virtualX > Screen.width / 2 ? PlasmaCore.Types.RightEdge : PlasmaCore.Types.LeftEdge
        const h = Screen.desktopAvailableHeight || Screen.height
        return p.y > h / 2 ? PlasmaCore.Types.BottomEdge : PlasmaCore.Types.TopEdge
    }
    hideOnWindowDeactivate: !root.pinned && !root.choosingIcon
    onVisibleChanged: if (!visible) { root.popupOpen = false; root.unlocked = false }

    mainItem: ColumnLayout {
        readonly property var view: root.activeApplet !== null ? appletView.item : null
        Layout.minimumWidth: view && view.popupWidth ? view.popupWidth : Kirigami.Units.gridUnit * 25 * root.popupColumns
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        // Only the detail view of an applet needs a minimum height; the overview follows its content
        // The dialog window only grows via the minimum and only shrinks via the maximum height: set both
        readonly property real wanted: root.detail !== "" && root.detail !== "none" ? (powerDetail.implicitHeight > Kirigami.Units.gridUnit * 4 ? Math.min(powerDetail.implicitHeight, root.maxPopupHeight) : root.powerDetailHeight) : root.inDetail ? (view && view.popupHeight ? view.popupHeight : Kirigami.Units.gridUnit * 24) : Math.min(overviewCol.implicitHeight, root.maxPopupHeight)
        Layout.minimumHeight: wanted
        Layout.preferredHeight: wanted
        Layout.maximumHeight: wanted
        spacing: Kirigami.Units.largeSpacing

        // detail view of an applet (full original functionality)
        ColumnLayout {
            visible: root.activeApplet !== null
            Layout.fillWidth: true; Layout.fillHeight: true
            Loader {
                id: appletView
                Layout.fillWidth: true; Layout.fillHeight: true
                readonly property string file: root.activeApplet !== null ? root.activeApplet.popup || root.activeApplet.view : ""
                active: file !== ""
                source: active ? Qt.resolvedUrl(file) : ""
                onLoaded: if (item.module !== undefined) item.module = Qt.binding(() => root.activeApplet)
            }
        }

        // Power detail view (code from KDE's battery applet)
        ColumnLayout {
            id: powerDetail
            visible: root.detail !== "" && root.detail !== "none"
            Layout.fillWidth: true; Layout.fillHeight: true
            Loader {
                Layout.fillWidth: true
                active: root.detail !== "" && root.detail !== "none"
                source: Qt.resolvedUrl("applets/power/PowerSection.qml")
                onLoaded: item.mode = Qt.binding(() => root.detail)
            }
            Item { Layout.fillHeight: true }
        }

        // Overview (scrolls if it gets higher than the screen)
        QQC2.ScrollView {
            id: ovScroll
            visible: root.activeApplet === null && root.detail === ""
            Layout.fillWidth: true; Layout.fillHeight: true
            contentWidth: availableWidth
            QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff
        Item {
            width: ovScroll.availableWidth
            implicitHeight: overviewCol.implicitHeight
        ColumnLayout {
            id: overviewCol
            width: ovScroll.availableWidth
            spacing: Kirigami.Units.largeSpacing

            // Header (unlocked only): general setting for all panels and "Done"
            RowLayout {
                visible: root.unlocked
                Layout.fillWidth: true
                ColumnLayout {
                PlasmaComponents.Switch {
                    text: i18n("Same settings for all panels")
                    checked: Plasmoid.configuration.shareSettings
                    QQC2.ToolTip.text: i18n("All Plasmatile panels share arrangement and options. When switched on, the state of this panel applies.")
                    QQC2.ToolTip.visible: hovered
                    onToggled: SharedSettings.setShared(Plasmoid.configuration, checked)
                }
                PlasmaComponents.Switch {
                    text: i18n("Reverse order on top panels")
                    checked: Plasmoid.configuration.mirrorTop
                    onToggled: Plasmoid.configuration.mirrorTop = checked
                }
                }
                Item { Layout.fillWidth: true }
                PlasmaComponents.ToolButton {
                    visible: root.unlocked
                    icon.name: "object-locked"
                    text: i18n("Done")
                    highlighted: true
                    onClicked: root.unlocked = false
                }
            }

            // Sections in changeable order
            GridLayout {
                id: secGrid
                Layout.fillWidth: true
                columns: root.popupColumns
                uniformCellWidths: true
                columnSpacing: Kirigami.Units.largeSpacing
                rowSpacing: Kirigami.Units.largeSpacing
            Repeater {
                id: sectionRep
                model: root.sectionIds
                delegate: Item {
                    id: sec
                    required property int index
                    required property string modelData
                    Layout.fillWidth: true
                    readonly property bool off: root.itemOff(modelData)
                    visible: !off
                    readonly property int gridRow: Math.max(0, root.sectionRows.findIndex(r => r.indexOf(modelData) >= 0))
                    readonly property var mates: root.sectionRows[gridRow] || []
                    Layout.row: root.mirrored ? Math.max(0, root.sectionRows.length - 1 - gridRow) : gridRow
                    Layout.column: Math.max(0, mates.indexOf(modelData))
                    Layout.columnSpan: mates.length > 1 ? 1 : root.popupColumns
                    Layout.alignment: Qt.AlignTop
                    // When unlocked the sections shrink to buttons so they are easy to move
                    property bool opened: false // Volume: expanded in order to hide devices
                    readonly property bool collapsed: root.unlocked && !opened && modelData !== "tiles" && modelData !== "icons"
                    readonly property var drag: secDrag.active ? secDrag : boxDrag.active ? boxDrag : null
                    implicitHeight: collapsed ? Math.max(box.implicitHeight, side.implicitHeight)
                                              : Math.max(secLoader.item ? secLoader.item.implicitHeight : 0, root.unlocked ? side.implicitHeight : 0)
                    transform: [
                        Translate { x: sec.drag ? sec.drag.activeTranslation.x : 0; y: sec.drag ? sec.drag.activeTranslation.y : 0 },
                        Translate {
                            x: root.dnd.shiftX("sec:" + sec.modelData); y: root.dnd.shiftY("sec:" + sec.modelData)
                            Behavior on x { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            Behavior on y { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        }
                    ]
                    z: drag ? 50 : 0
                    opacity: drag ? (root.dnd.plan && root.dnd.plan.form !== "bar" ? 0.3 : 0.6) : 1
                    Component { id: compMod; Loader { Component.onCompleted: setSource(Qt.resolvedUrl("sections/ModuleSection.qml"), { root: root, module: root.moduleById(sec.modelData) }) } }
                    PlasmaComponents.ToolButton {
                        id: box
                        visible: sec.collapsed
                        padding: Kirigami.Units.smallSpacing
                        background: SoftBackground { button: box }
                        anchors { left: parent.left; right: side.left; rightMargin: Kirigami.Units.smallSpacing; top: parent.top; bottom: parent.bottom }
                        icon.name: root.sectionIcon(sec.modelData)
                        text: root.itemNames[sec.modelData] || sec.modelData
                        DragHandler {
                            id: boxDrag
                            target: null
                            grabPermissions: PointerHandler.CanTakeOverFromAnything
                            onActiveTranslationChanged: if (active) root.dnd.dragSection(sec, activeTranslation)
                            onActiveChanged: if (!active) root.dnd.drop()
                        }
                    }
                    Loader {
                        id: secLoader
                        visible: !sec.collapsed
                        Binding { target: secLoader.item ? secLoader.item.item : null; property: "editing"; value: root.unlocked && sec.opened; when: sec.modelData === "audio" && !!secLoader.item && !!secLoader.item.item }
                        Binding { target: secLoader.item ? secLoader.item.item : null; property: "flexible"; value: !root.unlocked && root.bottomRow.length === 1 && root.bottomRow[0] === "audio"; when: sec.modelData === "audio" && !!secLoader.item && !!secLoader.item.item }
                        Binding { target: secLoader.item ? secLoader.item.item : null; property: "editing"; value: root.unlocked && sec.opened; when: sec.modelData === "m:org.kde.plasma.lock_logout" && !!secLoader.item && !!secLoader.item.item }
                        anchors { left: parent.left; right: side.visible ? side.left : parent.right; rightMargin: side.visible ? Kirigami.Units.smallSpacing : 0; top: parent.top }
                        sourceComponent: sec.modelData === "tiles" ? compTiles : sec.modelData === "brightness" ? compBrightness
                                       : sec.modelData === "audio" ? compAudio : sec.modelData === "profile" ? compProfile : sec.modelData === "awake" ? compAwake
                                       : sec.modelData === "icons" ? compIcons : compMod
                    }
                    // dashed frame + handle while unlocked
                    Rectangle {
                        anchors.fill: parent; anchors.margins: -Kirigami.Units.smallSpacing
                        z: -1
                        visible: root.unlocked
                        color: Qt.alpha(Kirigami.Theme.textColor, 0.04); radius: Kirigami.Units.largeSpacing
                    }
                    Column {
                        id: side
                        visible: root.unlocked
                        anchors { right: parent.right; top: parent.top }
                        spacing: Kirigami.Units.smallSpacing
                        PlasmaComponents.ToolButton {
                            visible: sec.modelData === "m:org.kde.plasma.mediacontroller"
                            icon.name: Plasmoid.configuration.mediaShowArt ? "view-visible" : "view-hidden"
                            QQC2.ToolTip.text: Plasmoid.configuration.mediaShowArt ? i18n("Hide cover art") : i18n("Show cover art")
                            QQC2.ToolTip.visible: hovered
                            onClicked: Plasmoid.configuration.mediaShowArt = !Plasmoid.configuration.mediaShowArt
                        }
                        PlasmaComponents.ToolButton {
                            visible: sec.modelData === "m:org.kde.plasma.lock_logout"
                            icon.name: "configure"
                            checkable: true
                            checked: sec.opened
                            QQC2.ToolTip.text: i18n("Customize")
                            QQC2.ToolTip.visible: hovered
                            onClicked: sec.opened = !sec.opened
                        }
                        PlasmaComponents.ToolButton {
                            visible: sec.modelData === "audio"
                            icon.name: "view-visible"
                            checkable: true
                            checked: sec.opened
                            QQC2.ToolTip.text: i18n("Show/hide devices")
                            QQC2.ToolTip.visible: hovered
                            onClicked: sec.opened = !sec.opened
                        }
                        PlasmaComponents.ToolButton { // all icon options, labelled, in one box
                            visible: sec.modelData === "icons"
                            icon.name: "configure"
                            checkable: true
                            checked: root.iconOptions
                            QQC2.ToolTip.text: i18n("Icon appearance")
                            QQC2.ToolTip.visible: hovered
                            onClicked: root.iconOptions = !root.iconOptions
                        }
                        Kirigami.Icon {
                            source: "handle-sort"
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Kirigami.Units.iconSizes.smallMedium; height: width
                        DragHandler {
                            id: secDrag
                            yAxis.enabled: true; xAxis.enabled: true
                            grabPermissions: PointerHandler.CanTakeOverFromAnything
                            target: null
                            onActiveTranslationChanged: if (active) root.dnd.dragSection(sec, activeTranslation)
                            onActiveChanged: if (!active) root.dnd.drop()
                        }
                        }
                    }
                }
            }

            }

        }
        DropPreview { root: popup.root.dnd.root; dnd: popup.root.dnd }
        }
        }
    }

    // Sections from their own files (sections/)
    readonly property Component compTiles: Component { Loader { Component.onCompleted: setSource(Qt.resolvedUrl("sections/TilesSection.qml"), { root: root }) } }
    readonly property Component compIcons: Component { Loader { Component.onCompleted: setSource(Qt.resolvedUrl("sections/IconsSection.qml"), { root: root }) } }
    // Brightness & colour: code from KDE's brightness applet (applets/brightness)
    readonly property Component compBrightness: Component {
        Loader { source: Qt.resolvedUrl("applets/brightness/BrightnessSection.qml") }
    }

    // Volume: code from KDE's volume applet (applets/volume), connected to PulseAudio directly
    readonly property Component compAudio: Component {
        Loader {
            Component.onCompleted: setSource(Qt.resolvedUrl("applets/volume/VolumeSection.qml"))
        }
    }
    // Power profile / keep awake as own section (code from KDE's battery applet, see power/)
    readonly property Component compProfile: Component {
        Loader { source: Qt.resolvedUrl("applets/power/PowerSection.qml"); onLoaded: item.mode = "profile" }
    }
    readonly property Component compAwake: Component {
        Loader { source: Qt.resolvedUrl("applets/power/PowerSection.qml"); onLoaded: item.mode = "inhibit" }
    }
}
