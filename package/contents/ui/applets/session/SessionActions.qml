// SPDX-License-Identifier: GPL-3.0-or-later
// The actions (Plasma session management, as in KDE's "Lock/Logout")
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.private.sessions

QtObject {
    id: actions
    readonly property SessionManagement session: SessionManagement {}
    readonly property var all: [
        { id: "lock", text: i18n("Lock"), icon: "system-lock-screen", can: session.canLock, run: () => session.lock() },
        { id: "switch", text: i18n("Switch user"), icon: "system-switch-user", can: session.canSwitchUser, run: () => session.switchUser() },
        { id: "suspend", text: i18n("Sleep"), icon: "system-suspend", can: session.canSuspend, run: () => session.suspend() },
        { id: "hibernate", text: i18n("Hibernate"), icon: "system-suspend-hibernate", can: session.canHibernate, run: () => session.hibernate() },
        { id: "logout", text: i18n("Log out"), icon: "system-log-out", can: session.canLogout, run: () => session.requestLogout() },
        { id: "reboot", text: i18n("Restart"), icon: "system-reboot", can: session.canReboot, run: () => session.requestReboot() },
        { id: "shutdown", text: i18n("Shut down"), icon: "system-shutdown", can: session.canShutdown, run: () => session.requestShutdown() }
    ].filter(a => a.can)
    // in the order the user dragged them into
    readonly property var list: {
        const o = Plasmoid.configuration.sessionOrder
        const known = o.map(id => all.find(a => a.id === id)).filter(a => a)
        return known.concat(all.filter(a => o.indexOf(a.id) < 0))
    }
    readonly property var menu: list.filter(a => Plasmoid.configuration.sessionHidden.indexOf(a.id) < 0)
    function move(id, before) {   // before = "" means at the end
        const ids = list.map(a => a.id).filter(x => x !== id)
        const at = before ? ids.indexOf(before) : -1
        ids.splice(at < 0 ? ids.length : at, 0, id)
        Plasmoid.configuration.sessionOrder = ids
    }
}
