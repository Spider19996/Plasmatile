// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.notificationmanager as NotificationManager
import "native" as Notifications
import "global" as NotifGlobals
import "../../modules"
TrayModule {
    pluginName: "org.kde.plasma.notifications"; title: i18n("Notifications")
    popup: "applets/notifications/NotificationsPopup.qml"
    readonly property var history: NotificationManager.Notifications {
        showExpired: true; showDismissed: true; showJobs: true
        groupMode: NotificationManager.Notifications.GroupDisabled
    }
    readonly property bool inhibited: NotifGlobals.Globals.inhibited || !NotificationManager.Server.valid
    readonly property int unread: Math.min(99, history.unreadNotificationsCount)
    icon: (inhibited ? "notifications-disabled" : unread > 0 ? "notification-active" : "notification-inactive") + "-symbolic"
    canAuto: true
    status: (history.activeJobsCount > 0 || history.unreadNotificationsCount > 0 || history.dismissedResidentNotificationsCount > 0 || NotifGlobals.Globals.inhibited)
            ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
    readonly property var clearConn: Connections {
        target: NotifGlobals.Globals
        function onClearHistoryRequested() {
            if (history.expiredNotificationsCount > 0 || history.activeNotificationsCount > 0) {
                history.clear(NotificationManager.Notifications.ClearExpired)
                NotifGlobals.Globals.shortcuts.showNotificationsHistoryCleaned()
            }
        }
    }
    function middle() { NotifGlobals.Globals.toggleDoNotDisturbMode() }
}
