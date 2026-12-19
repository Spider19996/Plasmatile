// SPDX-License-Identifier: GPL-3.0-or-later
// "Peek at Desktop" (after KDE's applet; C++ in native/showdesktop)
import QtQuick
import "native"
import "../../modules"

TrayModule {
    pluginName: "org.kde.plasma.showdesktop"; title: "Blick auf die Arbeitsfläche"
    readonly property ShowDesktop desktop: ShowDesktop {}
    icon: "user-desktop"
    tileLabel: "Arbeitsfläche"
    tileOn: desktop.showingDesktop
    highlight: desktop.showingDesktop
    activateOnDrag: true
    function activate() { desktop.toggleDesktop() }
    tileAction: () => desktop.toggleDesktop()
}
