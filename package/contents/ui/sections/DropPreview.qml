// SPDX-License-Identifier: GPL-3.0-or-later
// While dragging, shows where and in which form (button, section, icon) the element will land
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Rectangle {
    id: preview
    required property var root
    required property var dnd
    readonly property var plan: dnd.plan
    readonly property var target: dnd.rect
    readonly property var def: plan ? root.tileDefs[plan.id] : null
    readonly property var entry: plan && plan.form === "icon" ? root.entries.find(e => e.id === plan.id) || root.appletById(plan.id) : null
    readonly property string title: !plan ? "" : entry ? entry.title : root.itemNames[plan.id] || (def ? def.name : plan.id)
    readonly property var icon_: entry ? (entry.applet ? entry.applet.icon : entry.icon)
                                 : def ? (def.iconName ? def.iconName() : def.icon)
                                 : plan && plan.id.startsWith("m:") && root.moduleById(plan.id) ? root.moduleById(plan.id).icon
                                 : plan && plan.id === "audio" ? "audio-volume-high" : plan && plan.id === "brightness" ? "brightness-high" : "view-list-icons"

    visible: !!plan && !!target
    x: target ? target.x : 0
    y: target ? target.y : 0
    width: target ? target.width : 0
    height: target ? target.height : 0
    radius: Kirigami.Units.smallSpacing
    color: Qt.alpha(Kirigami.Theme.highlightColor, 0.35)
    border.width: 2
    border.color: Kirigami.Theme.highlightColor
    // Glide only between targets: when it appears it is placed directly (not flying in from the top left)
    property bool placed: false
    onVisibleChanged: { placed = false; if (visible) Qt.callLater(() => preview.placed = preview.visible) }
    Behavior on x { enabled: preview.placed; NumberAnimation { duration: Kirigami.Units.shortDuration } }
    Behavior on y { enabled: preview.placed; NumberAnimation { duration: Kirigami.Units.shortDuration } }

    GridLayout {
        anchors.centerIn: parent
        visible: !!preview.plan && preview.plan.form !== "hide"
        flow: preview.plan && preview.plan.form === "bar" ? GridLayout.LeftToRight : GridLayout.TopToBottom
        columns: 2
        rows: preview.plan && preview.plan.form === "bar" ? 1 : 2
        Kirigami.Icon {
            source: preview.icon_
            isMask: String(source).endsWith("-symbolic.svg")   // own icon files in theme colour
            Layout.alignment: Qt.AlignCenter
            implicitWidth: Kirigami.Units.iconSizes.medium; implicitHeight: implicitWidth
        }
        PlasmaComponents.Label {
            text: preview.title
            visible: preview.plan && preview.plan.form !== "icon"
            Layout.alignment: Qt.AlignCenter
        }
    }
}
