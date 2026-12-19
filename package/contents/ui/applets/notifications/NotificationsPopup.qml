// Modified for Plasmatile (2026).
/*
    SPDX-FileCopyrightText: 2018-2019 Kai Uwe Broulik <kde@privat.broulik.de>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQml

import org.kde.plasma.core as PlasmaCore
import org.kde.kquickcontrolsaddons // For KCMShell
import org.kde.kirigami as Kirigami

import org.kde.coreaddons as KCoreAddons
import org.kde.kcmutils as KCMUtils
import org.kde.config as KConfig

import org.kde.notificationmanager as NotificationManager

import "native" as Notifications
import "global" as NotifGlobals

Item {
    id: root
    property bool expanded: true
    readonly property bool hideOnWindowDeactivate: false
    readonly property int switchWidth: Kirigami.Units.gridUnit * 14
    readonly property int switchHeight: Kirigami.Units.gridUnit * 10
    function closePlasmoid() {}

    onExpandedChanged: {
        if (expanded) {
            NotifGlobals.Globals.popupNotificationsModel.hideInhibitionSummary();
        } else {
            historyModel.lastRead = undefined; // as in the original: reset to "now"
            historyModel.collapseAllGroups();
        }
    }

    FullRepresentation {
        anchors.fill: parent
        appletInterface: root
        notificationSettings: notificationSettings
        clearHistoryAction: clearHistory
        historyModel: historyModel
    }

    NotificationManager.Settings {
        id: notificationSettings
    }

    NotificationManager.Notifications {
        id: historyModel
        showExpired: true
        showDismissed: true
        showJobs: notificationSettings.jobsInNotifications
        sortMode: NotificationManager.Notifications.SortByDate
        groupMode: NotificationManager.Notifications.GroupApplicationsFlat
        groupLimit: 2
        expandUnread: true
        ignoreBlacklistDuringInhibition: true
        blacklistedDesktopEntries: notificationSettings.historyBlacklistedApplications
        blacklistedNotifyRcNames: notificationSettings.historyBlacklistedServices
        urgencies: {
            var urgencies = NotificationManager.Notifications.CriticalUrgency
                          | NotificationManager.Notifications.NormalUrgency;
            if (notificationSettings.lowPriorityHistory) {
                urgencies |= NotificationManager.Notifications.LowUrgency;
            }
            return urgencies;
        }

    }

    Notifications.JobAggregator {
        id: jobAggregator
        sourceModel: NotificationManager.Notifications {
            id: jobAggregatorModel
            showExpired: historyModel.showExpired
            showDismissed: historyModel.showDismissed
            showJobs: historyModel.showJobs
            showNotifications: false
            blacklistedDesktopEntries: historyModel.blacklistedDesktopEntries
            blacklistedNotifyRcNames: historyModel.blacklistedNotifyRcNames
            urgencies: historyModel.urgencies
        }
    }


    PlasmaCore.Action {
        id: clearHistory
        text: i18nd("plasma_applet_org.kde.plasma.notifications", "Clear All Notifications")
        icon.name: "edit-clear-history"
        visible: historyModel.expiredNotificationsCount > 0
        onTriggered: historyModel.clear(NotificationManager.Notifications.ClearExpired)
    }
}
