// Modified for Plasmatile (2026).
/*
 * SPDX-FileCopyrightText: 2015 Dominik Haumann <dhaumann@kde.org>
 *
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */
import QtQuick
import QtQuick.Layouts

import QtQuick.Layouts
import "native"
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras

Item {
    id: quotaApplet
    property bool expanded: true
    readonly property bool inPanel: false
    readonly property bool compactInPanel: false
    QtObject { id: cfg }
    // Plasmatile: as high as the list needs, within limits
    readonly property real popupHeight: Math.min(Math.max(listView.contentHeight, Kirigami.Units.gridUnit * 8), Kirigami.Units.gridUnit * 28)
    implicitHeight: popupHeight






    DiskQuota {
        id: diskQuota
    }

    Item {
        anchors.fill: parent
        id: root

        width: Kirigami.Units.gridUnit * 20

        // HACK: connection to reset currentIndex to -1. Without this, when
        // uninstalling filelight, the selection highlight remains fixed (which is wrong)
        Connections {
            target: diskQuota
            function onCleanUpToolInstalledChanged() {
                if (!diskQuota.cleanUpToolInstalled) {
                    listView.currentIndex = -1
                }
            }
        }

        Loader {
            id: emptyHint

            anchors.centerIn: parent
            width: parent.width - Kirigami.Units.gridUnit * 4

            active: !diskQuota.quotaInstalled || listView.count == 0
            visible: active
            asynchronous: true

            sourceComponent: PlasmaExtras.PlaceholderMessage {
                width: parent.width
                iconName: diskQuota.quotaInstalled ? "edit-none" : "disk-quota"
                text: diskQuota.quotaInstalled ? i18ndc("plasma_applet_org.kde.plasma.diskquota", "@info:status", "No quota restrictions found") : i18ndc("plasma_applet_org.kde.plasma.diskquota", "@info:status", "Quota tool not found")
                explanation: diskQuota.quotaInstalled ? "" : i18ndc("plasma_applet_org.kde.plasma.diskquota", "@info:usagetip", "Please install 'quota'")
            }
        }

        PlasmaComponents3.ScrollView {
            anchors.fill: parent
            ListView {
                id: listView
                model: diskQuota.model
                boundsBehavior: Flickable.StopAtBounds
                highlight: PlasmaExtras.Highlight { }
                highlightMoveDuration: 0
                highlightResizeDuration: 0
                currentIndex: -1
                delegate: ListDelegateItem {
                    enabled: diskQuota.cleanUpToolInstalled
                    width: listView.width
                    mountPoint: model.mountPoint
                    details: model.details
                    iconName: model.icon
                    usedString: model.used
                    freeString: model.free
                    usage: model.usage
                }
            }
        }
    }
}
