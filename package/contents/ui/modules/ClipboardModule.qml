// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.clipboard as Private
TrayModule {
    pluginName: "org.kde.plasma.clipboard"; title: i18n("Clipboard")
    popup: "applets/clipboard/ClipboardPopup.qml"
    icon: "klipper-symbolic"
    status: model.sourceCount === 0 ? PlasmaCore.Types.HiddenStatus : PlasmaCore.Types.ActiveStatus
    readonly property var model: Private.HistoryModel {}
}
