// SPDX-License-Identifier: GPL-3.0-or-later
// Plasmatile: one icon in the panel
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
                Item {
                    id: slot
    required property Item root
    required property Item grid             // the GridLayout of the panel
    required property var rep               // its Repeater
    required property Item toggleArrow
                    required property string modelData
                    required property int index
                    readonly property var applet: root.appletById(modelData)
                    readonly property var sni: root.sniMap[modelData]
                    readonly property bool isToggle: modelData === root.toggleId
                    readonly property bool isClock: !!applet && applet.pluginName === "org.kde.plasma.digitalclock"
                    readonly property bool isCombo: root.comboMembers.indexOf(modelData) >= 0
                    readonly property bool comboHost: isCombo && root.comboHost() === modelData
                    readonly property var parts: comboHost ? root.comboParts : []
                    readonly property bool shown: ((isToggle && !root.openBtnOff) || (applet && !root.isHidden(applet)) || !!sni) && (!isCombo || comboHost)
                    // mic and camera keep half a cell each; screen sharing gets its own half-cell column beside them
                    // in a horizontal panel the combined icon takes all rows: microphone above, camera below, each as large as it fits
                    readonly property bool tall: comboHost && !root.vertical
                    readonly property real comboSize: slot.below ? iconArea.height / 2 : tall ? Math.min(grid.cell, root.thickness / 2) : grid.cell / 2
                    visible: shown
                    // vertical panel: a full-width item (line, clock) widens the column, the others stay in its middle
                    Layout.alignment: root.vertical ? Qt.AlignHCenter : Qt.AlignLeft | Qt.AlignVCenter
                    // In the last, incomplete column one cell lower: the toggleArrow sits at the top right
                    readonly property bool belowArrow: !root.vertical && !toggleArrow.placed && toggleArrow.joins && root.tailIds.indexOf(modelData) >= 0 && root.tailIds.indexOf(modelData) >= root.tailIds.length - root.tailIds.length % grid.rowCount
                    readonly property real lift: belowArrow ? grid.cell + grid.rowSpacing : 0
                    readonly property var faceItem: faceLoader.item
                    readonly property bool wide: !!faceItem && faceItem.wide    // takes all rows
                    readonly property bool strip: !!applet && root.isStrip(modelData)   // thin line instead of the icon, takes all rows
                    readonly property real stripSize: 14    // easier to hit than the line itself
                    // numbers below the icons: all icons (except the clock and other faces) are smaller and leave room for them
                    readonly property bool below: Plasmoid.configuration.percentBelow && !faceItem && !comboHost && !strip   // the combined icon has no number: it uses the full height
                    // numbers outside the icon: below, above, or in turns (percentSide)
                    readonly property bool above: {
                        const side = Plasmoid.configuration.percentSide
                        if (!below || side !== "alternate") return below && side === "above"
                        let n = 0
                        for (let i = 0; i < Math.min(index, rep.count); i++) { const o = rep.itemAt(i); if (o && o.shown && o.below) n++ }
                        return n % 2 === 1
                    }
                    Item { id: iconArea; anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: slot.below ? Math.round(grid.cell * (slot.above ? 0.36 : 0.02)) : 0 }
                        height: slot.below ? Math.round(grid.cell * 0.64) : parent.height }
                    Layout.rowSpan: !root.vertical && (wide || tall || strip) ? grid.rowCount : 1
                    Layout.columnSpan: root.vertical && (wide || strip) ? grid.rowCount : 1
                    Layout.preferredHeight: strip ? (root.vertical ? stripSize : root.thickness) : tall ? root.thickness : !faceItem ? grid.cell : root.vertical ? faceItem.implicitHeight : wide ? root.thickness : grid.cell
                    Layout.preferredWidth: !shown ? 0 : strip ? (root.vertical ? root.thickness : stripSize) : comboHost ? Math.round(comboSize * (parts.length >= 3 ? 2 : 1)) : !faceItem ? grid.cell : root.vertical ? (wide ? root.thickness : grid.cell) : faceItem.implicitWidth
                    // Claude: 5-hour and weekly usage on the faded icon, one below the other
                    readonly property int usage: root.isClaude(modelData) ? root.claudeUsage.percent : -1
                    readonly property int week: usage < 0 ? -1 : root.claudeUsage.week
                    // KDE Connect: battery of the phone, shown the same way
                    readonly property int charge: applet && applet.battery !== undefined ? applet.battery : root.isHeadset(modelData) && root.badgeOn(modelData) ? root.headsetCharge : -1
                    // headset without a battery value: "OFF", but only below the icon, never on top of it
                    readonly property string badge: applet && applet.badge ? applet.badge
                        : !below || !root.badgeOn(modelData) ? ""
                        : modelData === "otter-pkg" ? root.otterCount
                        : modelData === "steam" ? (root.steamCounter ? root.steamCounter.progress || root.steamCounter.count || (root.steamPlugin === "ok" ? root.zero(modelData) : "") : "")
                        : root.isVesktop(modelData) ? (root.vesktopCounter ? root.vesktopCounter.count || root.zero(modelData) : "")
                        : root.headsetSilent && root.isHeadset(modelData) ? i18nc("headset without battery value", "OFF") : ""
                    PlasmaComponents.Label {
                        id: usageLabel
                        visible: slot.usage >= 0 || slot.charge >= 0 || slot.badge !== ""
                        width: grid.cell; height: slot.below ? Math.round(grid.cell * 0.34) : grid.cell
                        y: slot.below && !slot.above ? grid.cell - height : 0
                        z: 2
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        textFormat: Text.StyledText
                        // every number gets its own colour: yellow from 70 %, red from 90 %
                        function tint(v) { return v >= 90 ? Kirigami.Theme.negativeTextColor : v >= 70 ? "#f5c400" : Kirigami.Theme.textColor }
                        function part(v) { return "<font color=\"" + tint(v) + "\">" + v + "%</font>" }
                        function num(v) { return "<font color=\"" + tint(v) + "\">" + v + "</font>" }
                        // below the icon on one line: "31/81%"
                        text: slot.badge !== "" ? slot.badge : slot.charge >= 0 ? slot.charge + "%"
                              : slot.below ? num(slot.usage) + (slot.week < 0 ? "" : "/" + num(slot.week)) + "%"
                              : part(slot.usage) + (slot.week < 0 ? "" : "<br>" + part(slot.week))
                        lineHeight: 0.85
                        color: slot.charge >= 0 ? (slot.applet && slot.applet.charging ? Kirigami.Theme.positiveTextColor : slot.charge <= 15 ? Kirigami.Theme.negativeTextColor
                                                  : slot.charge <= 30 ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.textColor)
                             : Kirigami.Theme.textColor
                        font.pixelSize: slot.below ? Math.round(Math.max(8, grid.cell * 0.28)) : Math.round(Math.max(8, grid.cell * 0.33))
                        font.weight: Font.Black
                        font.features: ({ "tnum": 1 })
                        style: slot.below ? Text.Normal : Text.Outline; styleColor: Kirigami.Theme.backgroundColor
                    }

                    // Joint icon: which part lies at a point
                    function partIndex(x, y) {
                        const n = parts.length
                        return n >= 3 && x > width / 2 ? 2 : n > 1 && y > height / 2 ? 1 : 0
                    }
                    // Hover like the clock; the clock and the power buttons light up their own parts
                    HoverGlow {
                        readonly property Item part: slot.comboHost && hover.hovered ? partRep.itemAt(slot.partIndex(hover.point.position.x, hover.point.position.y)) : null
                        on: hover.hovered && !slot.isClock && !slot.wide && !slot.strip
                        x: (part ? part.x : 0) - 2; y: (part ? part.y : 0) - 2
                        width: (part ? part.width : slot.width) + 4; height: (part ? part.height : slot.height) + 4
                    }
                    Rectangle { // active (e.g. Peek at Desktop)
                        anchors.fill: parent
                        visible: !!slot.applet && slot.applet.highlight === true && !slot.strip
                        radius: 3
                        color: Qt.alpha(Kirigami.Theme.highlightColor, 0.35)
                    }
                    DropArea { // drag something over the icon to bring it to the desktop
                        anchors.fill: parent
                        enabled: !!slot.applet && slot.applet.activateOnDrag === true
                        onEntered: dragOpen.start()
                        onExited: dragOpen.stop()
                        Timer { id: dragOpen; interval: 250; onTriggered: slot.applet.activate() }
                    }
                    TileGlyph { anchors.fill: iconArea; visible: slot.isToggle; open: root.popupOpen }
                    Loader {
                        id: faceLoader
                        anchors.fill: parent
                        z: 1    // the face's own buttons lie above the click area
                        Component.onCompleted: if (slot.applet && slot.applet.face) setSource(Qt.resolvedUrl(slot.applet.face),
                            Object.assign(slot.applet.pluginName === "org.kde.plasma.lock_logout" ? { openMenu: () => root.open(slot.applet) } : slot.applet.pluginName === "org.kde.plasma.digitalclock" ? { open: Qt.binding(() => root.popupOpen), timer: Qt.binding(() => root.clockTimer), pointer: Qt.binding(() => hover.hovered ? hover.point.position : null) } : {}, { cell: Qt.binding(() => grid.cell), across: Qt.binding(() => root.thickness), vertical: Qt.binding(() => root.vertical) }))
                    }
                    BarStrip {
                        anchors.fill: parent
                        visible: slot.strip
                        look: Plasmoid.configuration.stripStyle
                        hovered: hover.hovered
                        pressed: click.pressed
                        active: !!slot.applet && slot.applet.highlight === true
                        vertical: root.vertical
                    }
                    // a) Tray module (taken from the original): icon live from the module
                    TrayIcon {
                        anchors.fill: iconArea
                        opacity: slot.below || (slot.charge < 0 && slot.badge === "") ? 1 : 0.5
                        keepColor: !slot.below && (slot.charge >= 0 || slot.badge !== "")
                        visible: !!slot.applet && !slot.faceItem && !slot.comboHost && !slot.strip
                        shell: root
                        iconId: slot.modelData
                        original: slot.applet ? slot.applet.icon : ""
                        tint: slot.applet && slot.applet.tint ? slot.applet.tint : ""
                        iconName: slot.applet ? String(slot.applet.icon) : ""
                    }
                    // joint icon: two parts one above the other, a third beside them
                    Repeater {
                        id: partRep
                        model: slot.parts
                        delegate: TrayIcon {
                            required property string modelData
                            required property int index
                            readonly property var ap: root.appletById(modelData)
                            readonly property var sn: root.sniMap[modelData]
                            readonly property bool side: slot.parts.length >= 3 && index === 2
                            x: side ? slot.comboSize : 0
                            y: iconArea.y + (side || slot.parts.length === 1 ? (iconArea.height - height) / 2 : index === 0 ? 0 : iconArea.height - height)
                            width: slot.comboSize; height: width
                            shell: root
                            iconId: modelData
                            original: ap ? ap.icon : sn ? sn.icon : "media-record-symbolic"
                            tint: ap && ap.tint ? ap.tint : modelData === root.shareId ? (sn ? "negative" : "text") : ""
                            iconName: ap ? String(ap.icon) : sn ? sn.iconName : "media-record-symbolic"
                        }
                    }
                    // b) StatusNotifierItem of an app
                    TrayIcon {
                        anchors.fill: iconArea
                        opacity: slot.below || (slot.usage < 0 && slot.charge < 0) ? 1 : 0.5
                        keepColor: !slot.below && (slot.usage >= 0 || slot.charge >= 0)
                        visible: !slot.applet && !!slot.sni && !slot.comboHost
                        shell: root
                        iconId: slot.modelData
                        original: slot.sni ? slot.sni.icon : ""
                        iconName: slot.sni ? slot.sni.iconName : ""
                    }
                    PlasmaCore.ToolTipArea { // Claude: usage, modules: their own text
                        anchors.fill: parent
                        // it lies on top and takes the hover events: icons and clock get the pointer from here
                        HoverHandler { id: hover }
                        z: 2
                        readonly property string moduleTip: slot.comboHost ? slot.parts.map(id => { const x = root.appletById(id); return x ? x.title + ": " + (x.tip || (x.status === PlasmaCore.Types.ActiveStatus ? i18n("active") : i18n("not in use"))) : (id === root.shareId ? root.comboTitle([id]) + ": " + (root.sniMap[id] ? i18n("active") : i18n("not in use")) : id) }).join("
")
                                                          : slot.applet && slot.applet.tip ? slot.applet.tip : ""
                        // not while the popup is open: the tooltip would cover it
                        active: !root.popupOpen && (slot.isClock || slot.strip || moduleTip !== "" || root.isClaude(slot.modelData) && root.claudeUsage.lines.length > 0)
                        mainText: slot.comboHost ? root.comboTitle(slot.parts) : slot.strip && slot.applet.highlight ? i18n("Restore") : slot.applet ? slot.applet.title : slot.sni ? slot.sni.title || "Claude" : ""
                        subText: slot.isClock && slot.faceItem ? slot.faceItem.tip : slot.applet ? moduleTip : root.claudeUsage.lines.join("\n")
                        // the clock's tooltip gets out of the way quickly
                        timeout: slot.isClock ? 1500 : -1
                        onContainsMouseChanged: {
                            if (containsMouse && active) root.claudeUsage.read()
                            else if (!containsMouse && slot.isClock) hideImmediately()
                        }
                    }
                    // Icons can be dragged to another position directly in the panel at any time
                    DragHandler {
                        id: dh
                        enabled: true
                        target: null
                        grabPermissions: PointerHandler.CanTakeOverFromAnything
                        onActiveTranslationChanged: if (active) root.dnd.dragBar(slot.modelData, slot, activeTranslation, grid, rep, toggleArrow)
                        onActiveChanged: if (!active) root.dnd.dropBar()
                    }
                    // first the dragged item follows the pointer, then the others (and the dropped one) slide smoothly
                    transform: [
                        Translate { x: dh.active ? dh.activeTranslation.x : 0; y: (dh.active ? dh.activeTranslation.y : 0) + slot.lift },
                        Translate {
                            x: root.dnd.shiftX("bar:" + slot.modelData); y: root.dnd.shiftY("bar:" + slot.modelData)
                            Behavior on x { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            Behavior on y { enabled: root.dnd.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        }
                    ]
                    z: dh.active ? 100 : 0
                    opacity: dh.active ? 0.7 : 1
                    MouseArea {
                        id: click
                        anchors.fill: parent
                        anchors.margins: slot.strip ? -1 : 0    // reaches the edge of the widget, so the screen corner works too
                        enabled: !root.editMode
                        // Only handle right click for app icons; otherwise it belongs to the widget menu (unlock arrangement)
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | (slot.sni && !slot.applet || slot.comboHost ? Qt.RightButton : Qt.NoButton)
                        onWheel: wheel => { if (slot.applet) slot.applet.wheel(wheel.angleDelta.y); else if (slot.sni) root.backend.sniScroll(slot.sni.source, wheel.angleDelta.y); else wheel.accepted = false }
                        pressAndHoldInterval: slot.isClock ? Plasmoid.configuration.clockHoldTime : Qt.styleHints.mousePressAndHoldInterval
                        // Clock: time and date have an action each for clicking and for holding (choosable)
                        onPressAndHold: mouse => {
                            const id = mouse.button === Qt.LeftButton && slot.isClock ? root.clockAction(slot.faceItem, slot, mouse, "Hold") : "none"
                            if (id !== "none") root.clockActions.run(id)
                            else mouse.accepted = false   // everything else: holding still counts as a click
                        }
                        onClicked: mouse => {
                            if (slot.isToggle) { if (mouse.button === Qt.LeftButton) root.togglePopup(); return }
                            if (slot.isClock) {
                                if (mouse.button === Qt.LeftButton) root.clockActions.run(root.clockAction(slot.faceItem, slot, mouse, "Click"))
                                return
                            }
                            if (slot.comboHost) {   // joint icon: the part under the pointer
                                const pid = slot.parts[slot.partIndex(mouse.x, mouse.y)]
                                const ap = root.appletById(pid), sn = root.sniMap[pid]
                                if (ap) {
                                    if (mouse.button === Qt.MiddleButton) ap.middle()
                                    else if (mouse.button === Qt.LeftButton) { if (root.popupOpen && root.activeApplet === ap) root.popupOpen = false; else root.open(ap) }
                                } else if (sn) {
                                    if (mouse.button === Qt.RightButton) root.showSniMenu(sn.source, slot)
                                    else if (mouse.button === Qt.LeftButton) root.sniActivate(sn, slot)
                                }
                                return
                            }
                            if (slot.applet) {
                                // shared microphone/camera icon: the upper half is the microphone, the lower one the camera
                                const ap = slot.applet
                                if (mouse.button === Qt.MiddleButton) ap.middle()
                                else if (mouse.button === Qt.LeftButton) { if (root.popupOpen && root.activeApplet === ap) root.popupOpen = false; else root.open(ap) }
                                return
                            }
                            if (!slot.sni) return
                            if (mouse.button === Qt.RightButton) { root.showSniMenu(slot.sni.source, slot); return }
                            if (mouse.button === Qt.LeftButton) { root.sniActivate(slot.sni, slot); return }
                            const pos = mapToGlobal(0, 0)
                            root.backend.sniAct(slot.sni.source, "SecondaryActivate", pos.x, pos.y)
                        }
                    }
                }
