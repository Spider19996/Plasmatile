// Modified for Plasmatile (2026).
/*
    SPDX-FileCopyrightText: 2012-2013 Daniel Nicoletti <dantti12@gmail.com>
    SPDX-FileCopyrightText: 2014 Jan Grulich <jgrulich@redhat.com>
    SPDX-FileCopyrightText: 2021 Nate Graham <nate@kde.org>
    SPDX-FileCopyrightText: 2023 Mike Noe <noeerover@gmail.com>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts // fullRepresentation sizing
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.config // KAuthorized
import org.kde.kcmutils // KCMLauncher
import org.kde.plasma.printmanager as PrintManager

Item {
    id: root
    property bool expanded: true
    readonly property bool inPanel: false

    
    property alias serverUnavailable: printersModel.serverUnavailable
    property string printersModelError: ""
    property int printerCount

    PrintManager.PrinterModel {
        id: printersModel
        onError: (lastError, errorTitle, errorMsg) => {
            printersModelError = errorTitle;
        }

        onRowsInserted: printerCount = rowCount()
        onRowsRemoved: printerCount = rowCount()
    }

    PrintManager.JobSortFilterModel {
        id: activeJobsFilterModel

        sourceModel: PrintManager.JobModel {
            id: jobsModel
        }
    }

    // HACK: CUPS fails to signal job queue changes at random times
    // Start a timer to reload the queue if it's not empty
    // When/if it goes empty, stop the timer
    Timer {
        interval: 10000
        repeat: true
        running: activeJobsFilterModel.activeCount > 0

        onTriggered: jobsModel.getJobs()
    }

    FullRepresentation {
        anchors.fill: parent
        focus: true
        // as a desktop widget, we need to start with a reasonable size
        Layout.preferredWidth: inPanel ? -1 : Kirigami.Units.gridUnit * 24
        Layout.preferredHeight: inPanel ? -1 : Kirigami.Units.gridUnit * 24
        printerJobsModel: jobsModel
    }



    // Overwrite default configure menu item
    PlasmaCore.Action {
        id: configAction
        text: i18nd("plasma_applet_org.kde.plasma.printmanager", "&Configure Printers…")
        icon.name: "configure"
        enabled: KAuthorized.authorizeControlModule("kcm_printer_manager")
        onTriggered: KCMLauncher.openSystemSettings("kcm_printer_manager")
    }

}
