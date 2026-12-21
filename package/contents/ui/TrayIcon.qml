// SPDX-License-Identifier: GPL-3.0-or-later
// Icon in panel and popup. "Uniform": all monochrome in text colour. If the icon theme has
// the small panel variant (Steam e.g. is white only when small, blue when large) it is used
// at every size; ready-made images from programs are desaturated and tinted.
import QtQuick
import QtQuick.Effects
import Qt5Compat.GraphicalEffects
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

Item {
    id: icon
    property var shell          // Shell.qml: looks up the panel variant
    property var original       // the actual icon
    property string iconName
    property string iconId       // single icons can be excluded from the unification
    property string tint: ""     // "accent" or "negative" instead of the text colour
    readonly property bool orange: Plasmoid.configuration.orangeList.indexOf(iconId) >= 0   // Claude orange
    readonly property bool tinted: tint !== "" || orange
    readonly property color ink: orange ? "#d97757" : tint === "accent" ? Kirigami.Theme.highlightColor
        : tint === "positive" ? Kirigami.Theme.positiveTextColor
        : tint === "negative" ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
    // icon chosen by the user: theme icon name or file path; it is kept as it is
    readonly property string custom: {
        const e = Plasmoid.configuration.customIcons.find(x => x.startsWith(iconId + "="))
        return e ? e.slice(iconId.length + 1) : ""
    }
    property bool keepColor: false   // show the original colours (icon behind a number)
    readonly property bool mono: !custom && !keepColor && Plasmoid.configuration.monoIcons && Plasmoid.configuration.monoOff.indexOf(iconId) < 0
    readonly property string path: mono ? (shell.monoPaths[iconName] || "") : ""

    // Invert colours (e.g. a white logo on a black disc becomes black on white)
    layer.enabled: Plasmoid.configuration.invertList.indexOf(iconId) >= 0
    layer.effect: LevelAdjust { minimumOutput: "#00ffffff"; maximumOutput: "#ff000000" }

    Kirigami.Icon {
        anchors.fill: parent
        visible: (!icon.path || icon.tinted) && !icon.custom.startsWith("/")
        source: icon.custom || icon.original
        isMask: icon.tinted || String(source).endsWith("-symbolic.svg")   // own icon files in theme colour
        color: icon.ink
        layer.enabled: icon.mono && !icon.tinted   // tinted: coloured directly, the effect would distort it
        layer.effect: MultiEffect {
            saturation: -1
            brightness: 0.35
            colorization: 1
            colorizationColor: icon.ink
        }
    }
    // Panel variant: all white first, then exactly in text colour (Kirigami.Icon does not load such files)
    Image {
        anchors.fill: parent
        visible: icon.path !== "" && !icon.tinted
        source: icon.path ? "file://" + icon.path : ""
        sourceSize: Qt.size(width, height)
        layer.enabled: true
        layer.effect: MultiEffect {
            brightness: 1
            colorization: 1
            colorizationColor: icon.ink
        }
    }
    Image {
        anchors.fill: parent
        visible: icon.custom.startsWith("/")
        source: visible ? "file://" + icon.custom : ""
        sourceSize: Qt.size(width, height)
        fillMode: Image.PreserveAspectFit
    }
    function lookup() { if (mono) shell.findMono(iconName) }
    onMonoChanged: lookup()
    onIconNameChanged: lookup()
    Component.onCompleted: lookup()
}
