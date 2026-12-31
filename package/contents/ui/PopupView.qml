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
    // a block of the general settings: tinted area with a small heading
    component Card: Rectangle {
        property alias title: heading.text
        default property alias content: column.data
        Layout.fillWidth: true
        implicitHeight: column.implicitHeight + Kirigami.Units.largeSpacing * 2
        radius: Kirigami.Units.largeSpacing
        color: Qt.alpha(Kirigami.Theme.textColor, 0.065)
        ColumnLayout {
            id: column
            anchors.fill: parent; anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.smallSpacing
            PlasmaComponents.Label { id: heading; font.bold: true; opacity: 0.7 }
        }
    }
    required property Item root
    // for the drag logic
    readonly property alias overviewCol: overviewCol
    readonly property alias sectionRep: sectionRep
    // Window type like the original tray popup: KWin window rules for normal windows do not apply
    type: PlasmaCore.Dialog.AppletPopup
    visible: root.popupOpen
    // Settings column: on the side with room
    readonly property real sideWidth: Kirigami.Units.gridUnit * 25
    property bool sideLeft: false
    function chooseSide() {
        restY = y
        if (root.vertical) { sideLeft = location === PlasmaCore.Types.RightEdge; return }
        const screen = Plasmoid.containment.screenGeometry, centre = root.mapToGlobal(root.width / 2, 0).x - screen.x
        sideLeft = centre + main.mainWidth / 2 + sideWidth + main.spacing > screen.width && centre > screen.width / 2
    }
    // Horizontal panel: Plasma centres the window again whenever its width or height changes; put it back at once so
    // that the overview stays centred on the widget and does not jump when settings open or change.
    // Computed from the wanted width, as the window follows its content only later.
    function place() {
        const c = Plasmoid.containment
        if (!visible || !c) return
        const screen = c.screenGeometry
        if (root.vertical) {   // the same upwards and downwards: stay at the height the overview had
            if (!side.visible) return
            const free = c.availableScreenRect
            y = Math.round(Math.max(screen.y + free.y, Math.min(restY, screen.y + free.y + free.height - main.wanted - margins.top - margins.bottom)))
            return
        }
        const own = main.mainWidth + margins.left + margins.right
        const left = Math.max(screen.x, Math.min(root.mapToGlobal(root.width / 2, 0).x - own / 2, screen.x + screen.width - own))
        x = Math.round(Math.max(screen.x, Math.min(left - (sideLeft ? main.extra : 0), screen.x + screen.width - own - main.extra)))
    }
    property real restY: 0   // y before the settings column opened
    onXChanged: place()
    onYChanged: place()
    onWidthChanged: Qt.callLater(place)
    onHeightChanged: Qt.callLater(place)
    visualParent: Item {
        parent: popup.root
        // across the panel it spans the whole panel window: the popup starts beside the panel, not on it
        readonly property bool vertical: popup.root.vertical
        readonly property point start: { popup.root.width; popup.root.height; popup.visible; return popup.root.mapToItem(null, 0, 0) }
        width: vertical ? popup.root.Window.width : popup.root.width
        height: vertical ? popup.root.height : popup.root.Window.height
        x: vertical ? -start.x : 0
        y: vertical ? 0 : -start.y
    }
    backgroundHints: PlasmaCore.Dialog.SolidBackground
    // The applet may report Floating (0); then derive the edge from the screen position
    // so the popup opens at the edge of the panel instead of lying above/below it.
    location: {
        if (Plasmoid.location !== PlasmaCore.Types.Floating) return Plasmoid.location
        const p = root.mapToGlobal(0, 0)
        if (root.vertical) return p.x - Screen.virtualX > Screen.width / 2 ? PlasmaCore.Types.RightEdge : PlasmaCore.Types.LeftEdge
        return p.y - Screen.virtualY > Screen.height / 2 ? PlasmaCore.Types.BottomEdge : PlasmaCore.Types.TopEdge
    }
    hideOnWindowDeactivate: !root.pinned && !root.choosingIcon
    onVisibleChanged: if (!visible) { root.popupOpen = false; root.unlocked = false }

    mainItem: RowLayout {
        id: main
        readonly property var view: root.activeApplet !== null ? appletView.item : null
        readonly property real extra: side.visible ? popup.sideWidth + spacing : 0
        // the settings column adds its full width; only on a very small screen the overview gives way
        readonly property real mainWidth: Math.min(view && view.popupWidth ? view.popupWidth : Kirigami.Units.gridUnit * 25 * root.popupColumns, root.maxPopupWidth - extra)
        Layout.minimumWidth: mainWidth + extra
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        // Only the detail view of an applet needs a minimum height; the overview follows its content
        // The dialog window only grows via the minimum and only shrinks via the maximum height: set both
        readonly property real wanted: Math.min(root.maxPopupHeight, root.detail !== "" && root.detail !== "none" ? (powerDetail.implicitHeight > Kirigami.Units.gridUnit * 4 ? powerDetail.implicitHeight : root.powerDetailHeight)
            : root.inDetail ? (view && view.popupHeight ? view.popupHeight : Kirigami.Units.gridUnit * 24) : Math.max(overviewCol.implicitHeight, side.visible ? side.implicitHeight : 0))
        Layout.minimumHeight: wanted
        Layout.preferredHeight: wanted
        Layout.maximumHeight: wanted
        layoutDirection: popup.sideLeft ? Qt.RightToLeft : Qt.LeftToRight
        spacing: Kirigami.Units.largeSpacing

        ColumnLayout {
        Layout.fillWidth: true; Layout.fillHeight: true
        // taller settings make the window grow upwards (panel at the bottom, or no room below): the overview stays put
        readonly property real spare: side.visible ? Math.max(0, main.wanted - overviewCol.implicitHeight) : 0
        Layout.topMargin: root.vertical ? Math.max(0, Math.min(spare, popup.restY - popup.y))
            : popup.location === PlasmaCore.Types.BottomEdge ? spare : 0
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

            // Header (unlocked only): general settings behind one button, and "Done"
            RowLayout {
                visible: root.unlocked
                Layout.fillWidth: true
                PlasmaComponents.ToolButton {
                    text: i18n("General")
                    icon.name: panelOptions.opened ? "arrow-down" : "arrow-right"
                    onClicked: panelOptions.opened = !panelOptions.opened
                }
                Item { Layout.fillWidth: true }
                PlasmaComponents.ToolButton {
                    icon.name: "object-locked"
                    text: i18n("Done")
                    highlighted: true
                    onClicked: root.unlocked = false
                }
            }
            ColumnLayout {
                id: panelOptions
                visible: root.unlocked && opened
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing
                property bool opened: false
                property bool asking: false   // waits for the OK to replace the other panels' settings
                property string note: ""
                property bool busy: false
                onVisibleChanged: if (!visible) { asking = false; note = "" }
                function share() {
                    busy = true
                    SharedSettings.backup(Plasmoid.metaData.version, (ok, text) => {
                        busy = false
                        asking = false
                        if (ok) SharedSettings.setShared(Plasmoid.configuration, true)
                        note = ok ? i18n("Backups of all panels saved in %1", text)
                                  : i18n("The backup failed, nothing was changed: %1", text)
                    })
                }

                Card {
                    title: i18n("Panels")
                    PlasmaComponents.Switch {
                        text: i18n("Same settings for all panels")
                        checked: Plasmoid.configuration.shareSettings
                        QQC2.ToolTip.text: i18n("All Plasmatile panels share arrangement and options. When switched on, the state of this panel applies.")
                        QQC2.ToolTip.visible: hovered
                        onToggled: {
                            panelOptions.note = ""
                            if (checked && SharedSettings.differs(Plasmoid.configuration)) {
                                panelOptions.asking = true
                                checked = Qt.binding(() => Plasmoid.configuration.shareSettings)
                            } else {
                                panelOptions.asking = false
                                SharedSettings.setShared(Plasmoid.configuration, checked)
                            }
                        }
                    }
                    PlasmaComponents.Label {
                        visible: panelOptions.asking
                        Layout.fillWidth: true; wrapMode: Text.Wrap
                        text: i18n("The settings of the other panels are replaced with those of this one. A backup of every panel is saved first.")
                    }
                    RowLayout {
                        visible: panelOptions.asking
                        PlasmaComponents.Button {
                            icon.name: "dialog-ok-apply"; text: i18n("Replace")
                            enabled: !panelOptions.busy
                            onClicked: panelOptions.share()
                        }
                        PlasmaComponents.Button {
                            icon.name: "dialog-cancel"; text: i18n("Cancel")
                            enabled: !panelOptions.busy
                            onClicked: panelOptions.asking = false
                        }
                    }
                    PlasmaComponents.Label {
                        visible: panelOptions.note !== ""
                        Layout.fillWidth: true; wrapMode: Text.WrapAnywhere
                        text: panelOptions.note
                    }
                        PlasmaComponents.Switch {
                            text: i18n("Reverse order on top panels")
                            checked: Plasmoid.configuration.mirrorTop
                            onToggled: Plasmoid.configuration.mirrorTop = checked
                        }
                        PlasmaComponents.Switch {
                            text: i18n("Task manager: line on the other side")
                            checked: Plasmoid.configuration.panelClearFlip
                            onToggled: Plasmoid.configuration.panelClearFlip = checked
                        }
                }
                Card {
                    title: i18n("Background")
                        PlasmaComponents.Switch {
                            text: i18n("Fully transparent panel")
                            checked: Plasmoid.configuration.panelClear
                            onToggled: Plasmoid.configuration.panelClear = checked
                        }
                        PlasmaComponents.Switch {
                            visible: Plasmoid.configuration.panelClear
                            Layout.leftMargin: Kirigami.Units.gridUnit
                            text: i18n("Task manager: only the line, no background")
                            checked: Plasmoid.configuration.panelClearLines
                            onToggled: Plasmoid.configuration.panelClearLines = checked
                        }
                        PlasmaComponents.Switch {
                            visible: Plasmoid.configuration.panelClear
                            Layout.leftMargin: Kirigami.Units.gridUnit
                            text: i18n("Not while it lies over a window")
                            checked: Plasmoid.configuration.panelClearFree
                            onToggled: Plasmoid.configuration.panelClearFree = checked
                            QQC2.ToolTip.text: i18n("A panel that is always visible stays transparent. A panel that hides or dodges windows gets its background back while it lies over a window.")
                            QQC2.ToolTip.visible: hovered
                        }
                }
                Card {
                    title: i18n("Outline")
                        PlasmaComponents.Switch {
                            text: i18n("Outline around the panel")
                            checked: Plasmoid.configuration.panelOutline
                            onToggled: Plasmoid.configuration.panelOutline = checked
                        }
                    OutlineSettings {
                        visible: Plasmoid.configuration.panelOutline
                        Layout.fillWidth: true
                        value: Plasmoid.configuration.panelOutlineColor
                        lineWidth: Plasmoid.configuration.panelOutlineWidth
                        strong: Plasmoid.configuration.panelClear && Plasmoid.configuration.panelClearLines
                        onChosen: v => Plasmoid.configuration.panelOutlineColor = v
                        onWidthChosen: w => Plasmoid.configuration.panelOutlineWidth = w
                        // the popup stays open while a color is picked from the screen
                        onPickingChanged: popup.root.choosingIcon = picking
                    }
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
                            checked: root.side === "options"
                            QQC2.ToolTip.text: i18n("Icon appearance")
                            QQC2.ToolTip.visible: hovered
                            onClicked: root.toggleSide("options")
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

        SideSettings {
            id: side
            root: popup.root
            visible: shown && !root.inDetail
            onVisibleChanged: if (visible) popup.chooseSide()
            Layout.minimumWidth: popup.sideWidth; Layout.maximumWidth: popup.sideWidth
            Layout.fillHeight: true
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
