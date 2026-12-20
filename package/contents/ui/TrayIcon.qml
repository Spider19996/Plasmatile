// SPDX-License-Identifier: GPL-3.0-or-later
// Icon in panel and popup. "Uniform": all monochrome in text colour. If the icon theme has
// the small panel variant (Steam e.g. is white only when small, blue when large) it is used
// at every size; ready-made images from programs are desaturated and tinted.
import QtQuick
import QtQuick.Effects
import Qt5Compat.GraphicalEffects
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasmoid

Item {
    id: icon
    property var shell          // Shell.qml: looks up the panel variant
    property var original       // the actual icon
    property string iconName
    property string iconId       // single icons can be excluded from the unification
    // icon chosen by the user: theme icon name or file path; it is kept as it is
    readonly property string custom: {
        const e = Plasmoid.configuration.customIcons.find(x => x.startsWith(iconId + "="))
        return e ? e.slice(iconId.length + 1) : ""
    }
    readonly property bool mono: !custom && Plasmoid.configuration.monoIcons && Plasmoid.configuration.monoOff.indexOf(iconId) < 0
    readonly property string path: mono ? (shell.monoPaths[iconName] || "") : ""

    // Invert colours (e.g. a white logo on a black disc becomes black on white)
    layer.enabled: Plasmoid.configuration.invertList.indexOf(iconId) >= 0
    layer.effect: LevelAdjust { minimumOutput: "#00ffffff"; maximumOutput: "#ff000000" }

    Kirigami.Icon {
        anchors.fill: parent
        visible: !icon.path && !icon.custom.startsWith("/")
        source: icon.custom || icon.original
        isMask: String(source).endsWith("-symbolic.svg")   // own icon files in theme colour
        layer.enabled: icon.mono
        layer.effect: MultiEffect {
            saturation: -1
            brightness: 0.35
            colorization: 1
            colorizationColor: Kirigami.Theme.textColor
        }
    }
    // Panel variant: all white first, then exactly in text colour (Kirigami.Icon does not load such files)
    Image {
        anchors.fill: parent
        visible: icon.path !== ""
        source: icon.path ? "file://" + icon.path : ""
        sourceSize: Qt.size(width, height)
        layer.enabled: true
        layer.effect: MultiEffect {
            brightness: 1
            colorization: 1
            colorizationColor: Kirigami.Theme.textColor
        }
    }
    Image {
        anchors.fill: parent
        visible: icon.custom.startsWith("/")
        source: visible ? "file://" + icon.custom : ""
        sourceSize: Qt.size(width, height)
        fillMode: Image.PreserveAspectFit
    }
    // Claude: 5-hour usage in percent
    Rectangle {
        readonly property int percent: icon.shell && icon.shell.isClaude(icon.iconId) ? icon.shell.claudeUsage.percent : -1
        visible: percent >= 0
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        width: number.implicitWidth + 4; height: number.implicitHeight
        radius: 3
        color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.85)
        PlasmaComponents.Label {
            id: number
            anchors.centerIn: parent
            text: parent.percent + "%"
            color: parent.percent >= 90 ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
            font.pixelSize: Math.max(9, Math.round(icon.height * 0.42))
            font.bold: true
        }
    }
    function lookup() { if (mono) shell.findMono(iconName) }
    onMonoChanged: lookup()
    onIconNameChanged: lookup()
    Component.onCompleted: lookup()
}
