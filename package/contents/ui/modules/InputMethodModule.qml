// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.workspace.keyboardlayout as Keyboards
TrayModule {
    pluginName: "org.kde.plasma.manage-inputmethod"; title: i18n("Input method")
    popup: ""
    icon: "input-keyboard-virtual-symbolic"
    status: Keyboards.KWinVirtualKeyboard.available ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus
    function activate() {   // Logic as in the original
        if (!Keyboards.KWinVirtualKeyboard.available) return
        if (Keyboards.KWinVirtualKeyboard.visible) Keyboards.KWinVirtualKeyboard.active = false
        else Keyboards.KWinVirtualKeyboard.mode = (Keyboards.KWinVirtualKeyboard.mode + 1) % 3
    }
}
