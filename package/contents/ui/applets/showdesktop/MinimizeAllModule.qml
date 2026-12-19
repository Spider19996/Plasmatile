// SPDX-License-Identifier: GPL-3.0-or-later
// "Minimize all windows" (logic: MinimizeAllController from KDE's applet)
import QtQuick
import "../../modules"

TrayModule {
    pluginName: "org.kde.plasma.minimizeall"; title: "Fenster minimieren"
    readonly property MinimizeAllController controller: MinimizeAllController {}
    icon: "window-duplicate"
    tileLabel: controller.active ? "Wiederherstellen" : "Fenster minimieren"
    tileOn: controller.active
    highlight: controller.active
    activateOnDrag: true
    function activate() { controller.toggle() }
    tileAction: () => controller.toggle()
}
