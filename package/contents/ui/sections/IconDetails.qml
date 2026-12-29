// SPDX-License-Identifier: GPL-3.0-or-later
// Options of the tapped icon ("root" is the shell)
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.iconthemes as KIconThemes

Rectangle {
    id: panel
    required property var root
    property var entry          // { id, title } or undefined
    property bool inBar
    readonly property string entryId: entry ? entry.id : ""
    readonly property bool isFace: entryId === "org.kde.plasma.digitalclock" && inBar || isStrip   // drawn by itself: options for icon colours have no effect
    readonly property bool isStrip: inBar && root.isStrip(entryId)
    onEntryIdChanged: if (entryId === "steam") root.checkSteamPlugin()
    implicitHeight: column.implicitHeight + Kirigami.Units.largeSpacing * 2
    radius: Kirigami.Units.largeSpacing
    color: Qt.alpha(Kirigami.Theme.highlightColor, 0.14)

    ColumnLayout {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Kirigami.Units.largeSpacing }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            text: panel.entry ? panel.entry.title || panel.entry.id : ""
            font.bold: true
            elide: Text.ElideRight
        }
        RowLayout {
            visible: panel.entryId !== "org.kde.plasma.digitalclock" && !panel.isStrip   // the clock shows a dial, not an icon
            PlasmaComponents.Button {
                icon.name: "document-open"
                text: i18n("Choose own icon …")
                onClicked: {
                    dialog.target = panel.entry.id
                    panel.root.choosingIcon = true
                    dialog.open()
                }
            }
            PlasmaComponents.Button {
                visible: !!panel.entry && panel.root.customIcon(panel.entry.id)
                icon.name: "edit-undo"
                text: i18n("Original")
                onClicked: panel.root.setCustomIcon(panel.entry.id, "")
            }
        }
        // joint icon: separate a part again (joining is done by dragging the icons onto each other)
        Repeater {
            model: panel.entry && panel.entry.parts ? panel.entry.parts : []
            delegate: PlasmaComponents.Button {
                required property string modelData
                icon.name: "view-split-left-right"
                text: i18n("Separate: %1", panel.root.comboTitle([modelData]))
                onClicked: panel.root.splitCombo(modelData)
            }
        }
        PlasmaComponents.Button {
            visible: !!panel.entry && !!panel.entry.offline
            icon.name: "edit-delete"
            text: i18n("Forget (program is not running)")
            onClicked: panel.root.forgetTray(panel.entry.id)
        }
        Loader {
            Layout.fillWidth: true
            active: panel.visible && !!panel.entry && panel.entry.id === "org.kde.plasma.lock_logout"
            visible: active
            source: active ? "../applets/session/SessionSettings.qml" : ""
        }
        Loader {
            Layout.fillWidth: true
            active: panel.visible && !!panel.entry && panel.entry.id === "org.kde.plasma.digitalclock"
            visible: active
            source: active ? "../applets/clock/ClockSettings.qml" : ""
        }
        KIconThemes.IconDialog {
            id: dialog
            property string target
            onIconNameChanged: if (iconName) panel.root.setCustomIcon(target, iconName)
            onVisibleChanged: if (!visible) panel.root.choosingIcon = false
        }
        PlasmaComponents.CheckBox {
            visible: panel.inBar && !!panel.entry && panel.root.canAuto(panel.entry.id)
            text: i18n("In the panel only when needed")
            checked: !!panel.entry && Plasmoid.configuration.autoItems.indexOf(panel.entry.id) >= 0
            onToggled: panel.root.toggleAuto(panel.entry.id)
        }
        PlasmaComponents.CheckBox {
            visible: panel.inBar && panel.root.canStrip(panel.entryId)
            text: i18n("Thin line instead of the icon")
            checked: Plasmoid.configuration.stripList.indexOf(panel.entryId) >= 0
            onToggled: panel.root.toggleOff("stripList", panel.entryId)
        }
        RowLayout {
            visible: panel.isStrip
            PlasmaComponents.Label { text: i18n("Style of the line") }
            PlasmaComponents.ComboBox {
                readonly property var ids: ["pill", "plain", "frame", "edge"]
                Layout.fillWidth: true
                model: [i18n("Glowing bar"), i18n("Plain line"), i18n("Line with frame"), i18n("Bar at the panel edge")]
                currentIndex: Math.max(0, ids.indexOf(Plasmoid.configuration.stripStyle))
                onActivated: i => Plasmoid.configuration.stripStyle = ids[i]
            }
        }
        PlasmaComponents.CheckBox {
            visible: Plasmoid.configuration.monoIcons && !panel.isFace
            text: i18n("Make monochrome")
            checked: !!panel.entry && Plasmoid.configuration.monoOff.indexOf(panel.entry.id) < 0
            onToggled: panel.root.toggleOff("monoOff", panel.entry.id)
        }
        PlasmaComponents.CheckBox {
            visible: !!panel.entry && panel.root.isClaude(panel.entry.id)
            text: i18n("Claude orange")
            checked: !!panel.entry && Plasmoid.configuration.orangeList.indexOf(panel.entry.id) >= 0
            onToggled: panel.root.toggleOff("orangeList", panel.entry.id)
        }
        PlasmaComponents.CheckBox {
            visible: !!panel.entry && panel.root.isClaude(panel.entry.id)
            text: i18n("Show Claude usage")
            checked: Plasmoid.configuration.showClaudeUsage
            onToggled: Plasmoid.configuration.showClaudeUsage = checked
        }
        PlasmaComponents.CheckBox {
            visible: !!panel.entry && panel.root.isClaude(panel.entry.id)
            enabled: Plasmoid.configuration.showClaudeUsage
            text: i18n("Notify if the CLI is not signed in")
            checked: Plasmoid.configuration.claudeLoginHint
            onToggled: Plasmoid.configuration.claudeLoginHint = checked
        }
        PlasmaComponents.CheckBox {
            readonly property string what: !panel.entry ? "" : panel.entry.id === "otter-pkg" ? i18n("Show the number of updates")
                : panel.entry.id === "steam" ? i18n("Show download progress and updates")
                : panel.root.isVesktop(panel.entry.id) ? i18n("Show unread messages")
                : panel.root.isHeadset(panel.entry.id) ? i18n("Show the headset battery") : ""
            visible: what !== ""
            text: what
            // Steam needs the Millennium plugin: without it the box stays empty and says why
            readonly property bool lacking: !!panel.entry && panel.entry.id === "steam" && panel.root.steamPlugin !== "ok"
            checked: !!panel.entry && !lacking && panel.root.badgeOn(panel.entry.id)
            onToggled: {
                if (!lacking) return panel.root.toggleOff("badgeOff", panel.entry.id)
                panel.root.checkSteamPlugin()     // may have been installed just now
                steamHint.asked = true
                checked = Qt.binding(() => !!panel.entry && !lacking && panel.root.badgeOn(panel.entry.id))
            }
        }
        PlasmaComponents.Label {
            id: steamHint
            property bool asked: false
            Layout.fillWidth: true
            visible: asked && !!panel.entry && panel.entry.id === "steam" && panel.root.steamPlugin !== "ok"
            wrapMode: Text.WordWrap
            color: Kirigami.Theme.neutralTextColor
            text: panel.root.steamPlugin === "off"
                ? i18n("Enable “Plasmatile Downloads” in Steam under Millennium → Plugins, then restart Steam.")
                : i18n("This needs the Millennium plugin “Plasmatile Downloads”: unpack it from the Plasmatile release into ~/.local/share/millennium/plugins/.")
        }
        PlasmaComponents.CheckBox {
            visible: !!panel.entry && (panel.entry.id === "steam" || panel.root.isVesktop(panel.entry.id))
            enabled: !!panel.entry && panel.root.badgeOn(panel.entry.id) && (panel.entry.id !== "steam" || panel.root.steamPlugin === "ok")
            text: i18n("Show 0 when there is nothing")
            checked: !!panel.entry && Plasmoid.configuration.zeroOn.indexOf(panel.entry.id) >= 0
            onToggled: panel.root.toggleOff("zeroOn", panel.entry.id)
        }
        PlasmaComponents.CheckBox {
            visible: !!panel.entry && panel.entry.id === "org.kde.kdeconnect"
            text: i18n("Show the phone battery")
            checked: Plasmoid.configuration.kdeBattery !== "off"
            onToggled: Plasmoid.configuration.kdeBattery = checked ? "" : "off"
        }
        RowLayout {
            id: batteryChoice
            visible: !!panel.entry && panel.entry.id === "org.kde.kdeconnect" && Plasmoid.configuration.kdeBattery !== "off"
            readonly property var devices: visible && panel.entry.applet ? panel.entry.applet.found : []
            readonly property var ids: [""].concat(devices.map(d => d.id))
            PlasmaComponents.Label { text: i18n("Battery on the icon") }
            PlasmaComponents.ComboBox {
                model: [i18n("Automatic")].concat(batteryChoice.devices.map(d => d.name))
                currentIndex: Math.max(0, batteryChoice.ids.indexOf(Plasmoid.configuration.kdeBattery))
                onActivated: i => Plasmoid.configuration.kdeBattery = batteryChoice.ids[i]
            }
        }
        PlasmaComponents.CheckBox {
            visible: Plasmoid.configuration.trayLaunch && !!panel.entry && !panel.entry.applet && !panel.entry.toggle && !panel.isFace
            text: i18n("Left click opens the program anew")
            checked: !!panel.entry && Plasmoid.configuration.trayLaunchOff.indexOf(panel.entry.id) < 0
            onToggled: panel.root.toggleOff("trayLaunchOff", panel.entry.id)
        }
        PlasmaComponents.CheckBox {
            visible: !panel.isFace
            text: i18n("Invert colors")
            checked: !!panel.entry && Plasmoid.configuration.invertList.indexOf(panel.entry.id) >= 0
            onToggled: panel.root.toggleOff("invertList", panel.entry.id)
        }
    }
}
