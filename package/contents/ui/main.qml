// SPDX-License-Identifier: GPL-3.0-or-later
// Plasmatile: replacement for the system tray (a containment like the original).
// The actual interface is in Shell.qml. In development mode (./dev.sh)
// main.qml reloads it on every change without touching plasmashell or the panel.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support

ContainmentItem {
    id: host

    // Horizontal panel: width follows content; vertical panel: height follows content
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    Layout.minimumWidth: !vertical && loader.item ? loader.item.implicitWidth : 0
    Layout.preferredWidth: vertical ? -1 : Layout.minimumWidth
    Layout.minimumHeight: vertical && loader.item ? loader.item.implicitHeight : 0
    Layout.preferredHeight: vertical ? Layout.minimumHeight : -1

    property string stamp: ""
    property bool stampChecked: false   // load only after the first look at /tmp/plasmatile-stamp (C++ plugins only once)

    Loader {
        id: loader
        anchors.fill: parent
        active: host.stampChecked
        // Hot reload: dev.sh puts all QML files into ui/dev-<stamp>/; new path = everything is re-read
        source: Qt.resolvedUrl(host.stamp ? "dev-" + host.stamp + "/Shell.qml" : "Shell.qml")
        onLoaded: item.host = host
    }

    // Hot reload: dev.sh writes a new stamp to /tmp/plasmatile-stamp on every change.
    // Without this file nothing happens (a cheap cat call every 2 s).
    P5Support.DataSource {
        id: sh
        engine: "executable"
        connectedSources: []
        onNewData: (src, data) => {
            const out = (data.stdout || "").trim()
            disconnectSource(src)
            if (out && out !== host.stamp) host.stamp = out
            host.stampChecked = true
        }
    }
    Component.onCompleted: sh.connectSource("cat /tmp/plasmatile-stamp 2>/dev/null # start")
    Timer {
        interval: 2000; repeat: true; running: true
        onTriggered: sh.connectSource("cat /tmp/plasmatile-stamp 2>/dev/null # " + Date.now())
    }
}
