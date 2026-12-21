// SPDX-License-Identifier: GPL-3.0-or-later
// Any module as its own section in the overview: embeds the module's popup directly.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

QQC2.Frame {
    id: frame
    required property var root
    required property var module
    property bool editing: false
    readonly property bool session: !!module && module.pluginName === "org.kde.plasma.lock_logout"
    Layout.fillWidth: true
    // The media player without cover image only needs a flat bar
    readonly property bool compact: !!module && module.pluginName === "org.kde.plasma.mediacontroller" && !Plasmoid.configuration.mediaShowArt
    // These popups are only as high as their content needs
    readonly property bool flexible: !!module && ["org.kde.plasma.networkmanagement", "org.kde.plasma.bluetooth", "org.kde.plasma.diskquota"].indexOf(module.pluginName) >= 0
    implicitHeight: compact ? (compactLoader.item ? compactLoader.item.implicitHeight : 0) : (session || flexible || (!!module && module.pluginName === "plasmatile.microphone")) && popupLoader.item ? popupLoader.item.popupHeight : Kirigami.Units.gridUnit * 16
    padding: 0
    // compact media bar and power buttons entirely without a frame
    Binding { target: frame.background; property: "visible"; value: !frame.compact && !frame.session; when: !!frame.background }
    Loader {
        id: popupLoader
        anchors.fill: parent
        clip: true
        active: !frame.compact && !!frame.module && frame.module.popup !== ""
        source: active ? Qt.resolvedUrl("../" + (frame.session && frame.editing ? "applets/session/SessionSettings.qml" : frame.module.popup)) : ""
        onLoaded: if (item && item.module !== undefined) item.module = Qt.binding(() => frame.module)
    }
    Loader {
        id: compactLoader
        anchors { left: parent.left; right: parent.right }
        active: frame.compact
        sourceComponent: MediaCompact { model: frame.module.model }
    }
}
