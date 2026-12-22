// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.core as PlasmaCore
import "native"
import "../../modules"
TrayModule {
    pluginName: "org.kde.plasma.diskquota"; title: i18n("Disk quota")
    popup: "applets/diskquota/DiskQuotaPopup.qml"
    readonly property var dq: DiskQuota {}
    icon: dq.iconName
    canAuto: true
    status: dq.status === DiskQuota.NeedsAttentionStatus ? PlasmaCore.Types.NeedsAttentionStatus
          : dq.status === DiskQuota.ActiveStatus ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
}
