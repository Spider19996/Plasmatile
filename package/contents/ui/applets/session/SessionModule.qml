// SPDX-License-Identifier: GPL-3.0-or-later
// Power options: actions as in KDE's "Lock/Logout"
import QtQuick
import org.kde.plasma.plasmoid
import "../../modules"

TrayModule {
    pluginName: "org.kde.plasma.lock_logout"; title: i18n("Power options")
    icon: "system-shutdown"
    popup: "applets/session/SessionPopup.qml"
    face: "applets/session/SessionFace.qml"
    // As a tile: left and right click are selectable (an action or the menu)
    readonly property SessionActions actions: SessionActions {}
    function actionFor(id) { const a = actions.all.find(x => x.id === id); return a ? a.run : null }
    tileAction: actionFor(Plasmoid.configuration.sessionTileLeft)
    tileAlt: actionFor(Plasmoid.configuration.sessionTileRight)
}
