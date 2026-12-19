// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.keyboardindicator as KI
TrayModule {
    pluginName: "org.kde.plasma.keyboardindicator"; title: i18n("Keyboard indicator")
    popup: ""
    readonly property var caps: KI.KeyState { key: Qt.Key_CapsLock }
    readonly property var num: KI.KeyState { key: Qt.Key_NumLock }
    icon: caps.locked ? "input-caps-on" : num.locked ? "input-num-on" : "input-keyboard-symbolic"
    status: (caps.locked || num.locked) ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus
}
