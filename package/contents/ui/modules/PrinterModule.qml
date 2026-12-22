// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.printmanager as PrintManager
TrayModule {
    pluginName: "org.kde.plasma.printmanager"; title: i18n("Printers")
    popup: "applets/printmanager/PrinterPopup.qml"
    icon: "printer-symbolic"
    property int printerCount: 0
    readonly property var printers: PrintManager.PrinterModel {
        id: pm
        onRowsInserted: printerCount = rowCount()
        onRowsRemoved: printerCount = rowCount()
    }
    readonly property var jobs: PrintManager.JobSortFilterModel { sourceModel: PrintManager.JobModel {} }
    canAuto: true
    status: jobs.activeCount > 0 ? PlasmaCore.Types.ActiveStatus
          : (printerCount > 0 || pm.serverUnavailable) ? PlasmaCore.Types.PassiveStatus : PlasmaCore.Types.HiddenStatus
}
